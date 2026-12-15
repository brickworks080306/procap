-- Levels for the rings around photos in the feed, chats and profiles, asked for a page of people at a time rather
-- than one call per photo. Replaces person_level(). Ranks are public, as on the city leaderboard; the points behind
-- them are not. Closed accounts are left out.
create function public.people_levels(people uuid[])
returns table (person_id uuid, level smallint)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, private.current_level(p.id)
  from public.profiles p
  where p.id = any (people[1:100]) and p.deleted_at is null and p.suspended_at is null;
$$;
revoke execute on function public.people_levels (uuid[]) from public;
grant execute on function public.people_levels (uuid[]) to authenticated;

drop function public.person_level(uuid);
