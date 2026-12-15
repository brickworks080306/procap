-- Daily limits on actions that notify someone now count a log of the actions, not the rows they leave behind.
-- Found in the security review: the limits on follows, follow requests and connection requests counted rows that
-- the person can delete (unfollow, withdraw, remove), so a script could repeat the pair without end and notify every
-- person in the app each day. Team invites had the same hole (fixed in 20261211045014_team_invite_limit.sql with a
-- log of their own); they move onto this shared log, and that one is dropped.
--
-- private.enforce_rate_limit() stays for tables whose rows people cannot delete (posts, comments, reports, messages).

create table private.action_log (
  user_id uuid not null references public.profiles (id) on delete cascade,
  action text not null,
  created_at timestamptz not null default now()
);
-- Not served by the API (private schema); row-level security with no rules shuts it to everyone else as well.
alter table private.action_log enable row level security;
create index action_log_user_idx on private.action_log (user_id, action, created_at desc);

-- A trigger: logs the action of the person in column tg_argv[0] as tg_argv[1], raising 'rate_limited' (which the app
-- explains) when they already did it tg_argv[2] times within tg_argv[3]. Rows with no person are not limited.
create function private.enforce_action_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  person uuid := (to_jsonb(new) ->> tg_argv[0])::uuid;
  max_rows integer := tg_argv[2]::integer;
  recent integer;
begin
  if person is null then
    return new;
  end if;
  -- One person's actions of one kind run one at a time, so a burst of parallel requests cannot slip past.
  perform pg_advisory_xact_lock(hashtext(tg_argv[1] || person::text));
  select count(*) into recent from (
    select 1 from private.action_log a
    where a.user_id = person and a.action = tg_argv[1] and a.created_at > now() - tg_argv[3]::interval
    limit max_rows
  ) counted;
  if recent >= max_rows then
    raise exception 'rate_limited' using hint = format('At most %s per %s.', max_rows, tg_argv[3]);
  end if;
  insert into private.action_log (user_id, action) values (person, tg_argv[1]);
  return new;
end;
$$;
revoke execute on function private.enforce_action_limit () from public;

drop trigger follows_rate_limit on public.follows;
create trigger follows_rate_limit before insert on public.follows
  for each row execute function private.enforce_action_limit('follower_id', 'follow', '200', '1 day');

drop trigger follow_requests_rate_limit on public.follow_requests;
create trigger follow_requests_rate_limit before insert on public.follow_requests
  for each row execute function private.enforce_action_limit('requester_id', 'follow_request', '200', '1 day');

drop trigger connections_rate_limit on public.connections;
create trigger connections_rate_limit before insert on public.connections
  for each row execute function private.enforce_action_limit('requester_id', 'connection_request', '50', '1 day');

drop trigger team_invite_log_rate_limit on private.team_invite_log;
create trigger team_links_rate_limit before insert on public.team_links
  for each row execute function private.enforce_action_limit('leader_id', 'team_invite', '50', '1 day');

-- Invites [person] into the caller's team. Repeats change nothing.
create or replace function public.invite_to_team(person uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if person = me or not private.is_active_account(person) then
    raise exception 'person_not_found';
  end if;
  if private.current_level(me) < 3 then
    raise exception 'silver_needed' using errcode = '42501', hint = 'Reach level 3 (Silver) first';
  end if;
  insert into public.team_links (leader_id, member_id) values (me, person) on conflict do nothing;
end;
$$;

select cron.unschedule('prune-team-invite-log');
drop table private.team_invite_log;

-- The longest limit looks back one day; older rows only take space.
select cron.schedule('prune-action-log', '20 3 * * *', $$delete from private.action_log where created_at < now() - interval '1 day'$$);
