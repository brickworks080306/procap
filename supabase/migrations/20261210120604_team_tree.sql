-- Team tree on the profile: who a person works under and who works under them.
--
-- A leader adds someone with invite_to_team(); that person accepts with accept_team_invite(), so nobody can claim
-- someone as theirs. Each person is under at most one leader and can lead many; a loop (someone ending up under
-- their own team) is refused. Adding people needs Silver (level 3) and joining needs Bronze (level 2), from the PRD
-- rank ladder. Either side can end a link or an invite at any time by deleting it.
--
-- Each person chooses who sees their team: only themselves, the people who follow them, or everyone (followers
-- unless they choose). A link shows to its two people, and to others only when both people's choices allow it, so
-- the tree simply stops where someone keeps their team to themselves.

create table public.team_links (
  leader_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  member_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- Null while the invite waits for the member.
  accepted_at timestamptz,
  primary key (leader_id, member_id),
  check (leader_id <> member_id)
);
-- One leader per person; also finds the leader when walking up the tree.
create unique index team_links_one_leader on public.team_links (member_id) where accepted_at is not null;
-- A leader's team, newest first, already in page order.
create index team_links_team_idx on public.team_links (leader_id, created_at desc, member_id desc) where accepted_at is not null;
-- A leader's recent invites, counted by the rate limit.
create index team_links_leader_idx on public.team_links (leader_id, created_at desc);
-- Invites waiting for a person.
create index team_links_invites_idx on public.team_links (member_id, created_at desc) where accepted_at is null;

create table public.team_settings (
  user_id uuid primary key default auth.uid() references public.profiles (id) on delete cascade,
  visibility text not null check (visibility in ('only_me', 'followers', 'everyone'))
);

alter table public.team_settings enable row level security;
revoke all on public.team_settings from anon, authenticated;
grant select on public.team_settings to authenticated;
create policy "People read their own team setting"
  on public.team_settings for select to authenticated
  using (user_id = (select auth.uid()));

-- Saves the caller's choice; the only way to write one.
create function public.set_team_visibility(choice text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.team_settings (user_id, visibility) values ((select auth.uid()), choice)
  on conflict (user_id) do update set visibility = excluded.visibility;
$$;
revoke execute on function public.set_team_visibility (text) from public;
grant execute on function public.set_team_visibility (text) to authenticated;

-- Whether the reader may see [owner]'s team links, by the owner's choice.
create function private.can_see_team(owner uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select owner = (select auth.uid())
    or case coalesce((select s.visibility from public.team_settings s where s.user_id = owner), 'followers')
         when 'everyone' then true
         when 'followers' then exists (
           select 1 from public.follows f where f.follower_id = (select auth.uid()) and f.followee_id = owner)
         else false
       end
$$;
revoke execute on function private.can_see_team (uuid) from public;
grant execute on function private.can_see_team (uuid) to authenticated;

alter table public.team_links enable row level security;
revoke all on public.team_links from anon, authenticated;
grant select, delete on public.team_links to authenticated;
create policy "People see their own links and invites, and others' links both people show"
  on public.team_links for select to authenticated
  using ((select auth.uid()) in (leader_id, member_id)
         or (accepted_at is not null and private.can_see_team(leader_id) and private.can_see_team(member_id)));
create policy "Either person ends a link or an invite"
  on public.team_links for delete to authenticated
  using ((select auth.uid()) in (leader_id, member_id));

-- 50 invites a day is more than any real leader sends, and stops a script inviting everyone.
create trigger team_links_rate_limit before insert on public.team_links
  for each row execute function private.enforce_rate_limit('leader_id', '50', '1 day');

create function private.notify_team_invite()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify(new.member_id, 'team_invite', actor_id => new.leader_id);
  return new;
end;
$$;
create trigger team_links_notify after insert on public.team_links
  for each row execute function private.notify_team_invite();

-- Invites [person] into the caller's team. Repeats change nothing.
create function public.invite_to_team(person uuid)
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
revoke execute on function public.invite_to_team (uuid) from public;
grant execute on function public.invite_to_team (uuid) to authenticated;

-- Accepts [leader]'s invite: the caller leaves any leader they had, joins this one, and other invites are dropped.
create function public.accept_team_invite(leader uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if not exists (select 1 from public.team_links l where l.leader_id = leader and l.member_id = me and l.accepted_at is null) then
    raise exception 'invite_not_found';
  end if;
  if private.current_level(me) < 2 then
    raise exception 'level_too_low' using errcode = '42501', hint = 'Reach level 2 (Bronze) first';
  end if;
  -- Accepts run one at a time, so two at once cannot close a loop that neither sees alone.
  perform pg_advisory_xact_lock(hashtext('team_links'));
  if exists (
    with recursive up as (
      select leader as id
      union
      select l.leader_id from up join public.team_links l on l.member_id = up.id and l.accepted_at is not null
    )
    select 1 from up where up.id = me
  ) then
    raise exception 'team_loop';
  end if;
  delete from public.team_links l where l.member_id = me and (l.accepted_at is not null or l.leader_id <> leader);
  update public.team_links l set accepted_at = now() where l.leader_id = leader and l.member_id = me;
  perform private.notify(leader, 'team_joined', actor_id => me);
end;
$$;
revoke execute on function public.accept_team_invite (uuid) from public;
grant execute on function public.accept_team_invite (uuid) to authenticated;

-- The people above [person], from the top down, as far as the reader may see. Runs as the reader, so the read rules
-- decide where the chain stops.
create function public.team_leaders(person uuid)
returns table (person_id uuid, full_name text, avatar_path text, depth integer)
language sql
stable
security invoker
set search_path = ''
as $$
  with recursive up as (
    select p.id, p.full_name, p.avatar_path, 1 as depth
    from public.team_links l join public.profiles p on p.id = l.leader_id
    where l.member_id = person and l.accepted_at is not null
    union all
    select p.id, p.full_name, p.avatar_path, up.depth + 1
    from up
    join public.team_links l on l.member_id = up.id and l.accepted_at is not null
    join public.profiles p on p.id = l.leader_id
    where up.depth < 20
  )
  select * from up order by depth desc;
$$;
revoke execute on function public.team_leaders (uuid) from public;
grant execute on function public.team_leaders (uuid) to authenticated;

-- The people directly under [person], newest first, 20 at a time, each saying whether the reader may open a team
-- under them.
create function public.team_members(person uuid, before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, avatar_path text, since timestamptz, leads_team boolean)
language sql
stable
security invoker
set search_path = ''
as $$
  select p.id, p.full_name, p.avatar_path, l.created_at,
         exists (select 1 from public.team_links s where s.leader_id = p.id and s.accepted_at is not null)
  from public.team_links l
  join public.profiles p on p.id = l.member_id
  where l.leader_id = person and l.accepted_at is not null
    and (before_at is null or (l.created_at, l.member_id) < (before_at, before_id))
  order by l.created_at desc, l.member_id desc
  limit 20;
$$;
revoke execute on function public.team_members (uuid, timestamptz, uuid) from public;
grant execute on function public.team_members (uuid, timestamptz, uuid) to authenticated;

-- Invites waiting for the caller, newest first, 20 at a time.
create function public.my_team_invites(before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, avatar_path text, since timestamptz)
language sql
stable
security invoker
set search_path = ''
as $$
  select p.id, p.full_name, p.avatar_path, l.created_at
  from public.team_links l
  join public.profiles p on p.id = l.leader_id
  where l.member_id = (select auth.uid()) and l.accepted_at is null
    and (before_at is null or (l.created_at, l.leader_id) < (before_at, before_id))
  order by l.created_at desc, l.leader_id desc
  limit 20;
$$;
revoke execute on function public.my_team_invites (timestamptz, uuid) from public;
grant execute on function public.my_team_invites (timestamptz, uuid) to authenticated;
