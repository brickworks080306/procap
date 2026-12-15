-- Fixes the daily invite limit of the team tree (found in the security review). The limit counted the rows in
-- team_links, so a script could invite someone, take the invite back and repeat without end, sending a team_invite
-- notification to every person in the app each day. Each new invite is now also written to a private log nobody
-- can delete from, and the limit counts that log.

drop trigger team_links_rate_limit on public.team_links;
drop index public.team_links_leader_idx;

create table private.team_invite_log (
  leader_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);
-- Not served by the API (private schema); row-level security with no rules shuts it to everyone else as well.
alter table private.team_invite_log enable row level security;
create index team_invite_log_leader_idx on private.team_invite_log (leader_id, created_at desc);

-- 50 invites a day is more than any real leader sends, and stops a script inviting everyone.
create trigger team_invite_log_rate_limit before insert on private.team_invite_log
  for each row execute function private.enforce_rate_limit('leader_id', '50', '1 day');

-- The limit looks back one day; older rows only take space.
select cron.schedule('prune-team-invite-log', '20 3 * * *', $$delete from private.team_invite_log where created_at < now() - interval '1 day'$$);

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
  if found then
    insert into private.team_invite_log (leader_id) values (me);
  end if;
end;
$$;
