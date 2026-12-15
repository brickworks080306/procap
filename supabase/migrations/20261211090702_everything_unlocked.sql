-- Every feature is open to every user from the first day, decided by the owner on 2026-12-11. Levels still count
-- points, rank people and colour the ring around their photo; the one unlock left is selling your own courses
-- (Platinum), which arrives with creator courses. Replaces the Bronze (stories, community groups, joining a team),
-- Silver (building a team) and Gold (boosting your own posts) checks.

drop trigger stories_need_level_2 on public.stories;
drop trigger community_groups_need_level_2 on public.community_groups;
drop trigger community_group_members_need_level_2 on public.community_group_members;
drop function private.require_level_2();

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
  insert into public.team_links (leader_id, member_id) values (me, person) on conflict do nothing;
end;
$$;

create or replace function public.accept_team_invite(leader uuid)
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

drop policy "Gold members boost their own posts" on public.boosts;
create policy "People boost their own posts" on public.boosts for insert to authenticated
  with check (
    company_id is null
    and starts_on >= (now() at time zone 'Asia/Kolkata')::date
    and exists (select 1 from public.posts p where p.id = boosts.post_id and p.author_id = (select auth.uid())
                and p.company_id is null and p.hidden_at is null)
  );

-- A person's level, for the coloured ring around their photo. Ranks are public, as on the city leaderboard; the
-- points behind them stay private.
create function public.person_level(person uuid)
returns smallint
language sql
stable
security definer
set search_path = ''
as $$
  select private.current_level(person) where private.is_active_account(person);
$$;
revoke execute on function public.person_level (uuid) from public;
grant execute on function public.person_level (uuid) to authenticated;

-- The boost policy that needed it is gone; only server functions read levels now.
revoke execute on function private.current_level (uuid) from authenticated;
