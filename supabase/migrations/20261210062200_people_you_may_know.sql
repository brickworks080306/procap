-- People you may know, scored like the Home feed instead of listed newest first. Mutual connections count most
-- (2·ln(1 + mutuals), at most 5), then the same company (+3), the same city (+1), a verified tick (+1), following me
-- (+1.5) or followed by me (+1). With the personalised-feed consent, authors whose posts I engage with rise or sink
-- by the same hourly `feed_interests` signal the feed uses (PRD consent table: "Personalised feed and suggestions").
-- Every candidate source is capped, so the work per request stays bounded however large the network grows.
create or replace function public.connection_suggestions()
returns table (person_id uuid, full_name text, avatar_path text, city text, company_name text)
language sql
stable
security definer
set search_path = ''
as $$
  with me as (
    select id, city, lower(company_name) as company, private.has_consent(id, 'personalised_feed') as personalised
    from public.profiles where id = (select auth.uid()) and deleted_at is null and suspended_at is null
  ),
  friends as (
    select l.friend from (
      (select c.addressee_id as friend from public.connections c, me
       where c.requester_id = me.id and c.status = 'accepted' order by c.connected_at desc limit 200)
      union all
      (select c.requester_id from public.connections c, me
       where c.addressee_id = me.id and c.status = 'accepted' order by c.created_at desc limit 200)
    ) l
    join public.profiles f on f.id = l.friend
    where f.deleted_at is null and f.suspended_at is null
  ),
  -- Each friend's 50 newest connections on each side, counted per person: how many friends we share.
  mutuals as (
    select x.person, count(*) as n
    from friends,
      lateral (
        (select c.addressee_id as person from public.connections c
         where c.requester_id = friends.friend and c.status = 'accepted' order by c.connected_at desc limit 50)
        union all
        (select c.requester_id from public.connections c
         where c.addressee_id = friends.friend and c.status = 'accepted' order by c.created_at desc limit 50)
      ) x
    group by x.person
    order by n desc
    limit 100
  ),
  candidates as (
    select person as id from mutuals
    union
    (select p.id from public.profiles p, me
     where me.company is not null and lower(p.company_name) = me.company and p.deleted_at is null
     order by p.created_at desc limit 50)
    union
    (select p.id from public.profiles p, me
     where p.city = me.city and p.deleted_at is null order by p.created_at desc limit 50)
    union
    (select f.follower_id from public.follows f, me where f.followee_id = me.id order by f.created_at desc limit 50)
    union
    (select f.followee_id from public.follows f, me where f.follower_id = me.id order by f.created_at desc limit 50)
    union
    (select i.subject::uuid from public.feed_interests i, me
     where me.personalised and i.user_id = me.id and i.kind = 'author' and i.score > 0
     order by i.score desc limit 50)
  ),
  scored as (
    select p.id, p.created_at,
      -- least() skips nulls, so no mutuals must be 0 before it, or it would score the maximum.
      least(5, 2 * ln(1 + coalesce(m.n, 0)))
      + case when me.company is not null and lower(p.company_name) = me.company then 3 else 0 end
      + case when p.city = me.city then 1 else 0 end
      + case when p.verified then 1 else 0 end
      + case when exists (select 1 from public.follows f where f.follower_id = p.id and f.followee_id = me.id) then 1.5 else 0 end
      + case when exists (select 1 from public.follows f where f.follower_id = me.id and f.followee_id = p.id) then 1 else 0 end
      + case when me.personalised then private.interest_points(
          (select i.score from public.feed_interests i where i.user_id = me.id and i.kind = 'author' and i.subject = p.id::text))
        else 0 end as score
    from candidates
    cross join me
    join public.profiles p on p.id = candidates.id
    left join mutuals m on m.person = p.id
    where p.id <> me.id and p.deleted_at is null and p.suspended_at is null
      -- Anyone linked to me is left out, except a request of mine I withdrew (hidden from me, as if deleted).
      and not exists (select 1 from public.connections c
                      where least(c.requester_id, c.addressee_id) = least(me.id, p.id)
                        and greatest(c.requester_id, c.addressee_id) = greatest(me.id, p.id)
                        and not (c.requester_id = me.id and c.withdrawn))
  )
  select p.id, p.full_name, p.avatar_path, p.city, p.company_name
  from scored s join public.profiles p on p.id = s.id
  order by s.score desc, s.created_at desc, s.id desc
  limit 20;
$$;
