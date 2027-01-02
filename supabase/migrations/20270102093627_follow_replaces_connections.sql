-- ProCap has one link between people: Follow (docs/adr/0026-follow-replaces-connections.md). Two people who follow
-- each other are friends: they see each other on the friends map, and chat without the stranger limit.
-- public.connections keeps its rows but nothing reads it any more, except the person's own data export.

-- Carry the links over quietly: no notifications, daily limits or "new followers" in insights for old links.
alter table public.follows disable trigger user;
alter table public.follow_requests disable trigger user;

-- People who share their area agreed to show it to connections. Anyone else they already follow could now become a
-- friend just by following back, so keep those people off their map. They can change it under "Hide my area".
insert into public.map_hidden_from (user_id, hidden_from)
select f.follower_id, f.followee_id
from public.follows f
where private.has_consent(f.follower_id, 'location') and not private.are_connected(f.follower_id, f.followee_id)
on conflict do nothing;

-- Connected people follow each other.
insert into public.follows (follower_id, followee_id, created_at)
select pair.follower, pair.followee, pair.connected_at
from public.connections c,
  lateral (values (c.requester_id, c.addressee_id, c.connected_at), (c.addressee_id, c.requester_id, c.connected_at))
    as pair (follower, followee, connected_at)
where c.status = 'accepted'
on conflict do nothing;

-- An unanswered request becomes what Follow would have done: a follow, or a follow request to a private account.
insert into public.follows (follower_id, followee_id, created_at)
select c.requester_id, c.addressee_id, c.created_at
from public.connections c join public.profiles p on p.id = c.addressee_id
where c.status = 'pending' and not p.private_account
on conflict do nothing;
insert into public.follow_requests (requester_id, target_id, created_at)
select c.requester_id, c.addressee_id, c.created_at
from public.connections c join public.profiles p on p.id = c.addressee_id
where c.status = 'pending' and p.private_account
  and not exists (select 1 from public.follows f where f.follower_id = c.requester_id and f.followee_id = c.addressee_id)
on conflict do nothing;
delete from public.follow_requests r
using public.follows f where f.follower_id = r.requester_id and f.followee_id = r.target_id;

update public.notifications n
set kind = case when n.kind = 'connection_requested' and p.private_account then 'follow_requested' else 'new_follower' end
from public.profiles p
where p.id = n.user_id and n.kind in ('connection_requested', 'connection_accepted');

alter table public.follows enable trigger user;
alter table public.follow_requests enable trigger user;

create function private.are_friends(person_a uuid, person_b uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.follows f where f.follower_id = person_a and f.followee_id = person_b)
    and exists (select 1 from public.follows f where f.follower_id = person_b and f.followee_id = person_a);
$$;
revoke execute on function private.are_friends(uuid, uuid) from public, anon, authenticated;

-- Following a private account always asks first, so only public ones can be followed directly.
drop policy "People follow public accounts they can see, and connections, as themselves" on public.follows;
create policy "People follow public accounts they can see, as themselves" on public.follows
  for insert to authenticated
  with check (
    follower_id = (select auth.uid())
    and exists (select 1 from public.profiles p where p.id = followee_id and not p.private_account)
  );

create or replace function private.can_see_content(author uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select author = (select auth.uid())
    or not coalesce((select p.private_account from public.profiles p where p.id = author), false)
    or exists (select 1 from public.follows f where f.follower_id = (select auth.uid()) and f.followee_id = author)
$$;

-- The signed-in person's friends, newest first, 20 at a time.
create function public.my_friends(before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, avatar_path text, city text, company_name text, followed_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select p.id, p.full_name, p.avatar_path, p.city, p.company_name, f.created_at
  from public.follows f
  join public.follows back on back.follower_id = f.followee_id and back.followee_id = f.follower_id
  join public.profiles p on p.id = f.followee_id and p.deleted_at is null and p.suspended_at is null
  where f.follower_id = (select auth.uid())
    and (before_at is null or (f.created_at, p.id) < (before_at, before_id))
  order by f.created_at desc, p.id desc
  limit 20;
$$;
revoke execute on function public.my_friends(timestamptz, uuid) from public, anon;
grant execute on function public.my_friends(timestamptz, uuid) to authenticated;

create or replace function private.joins_without_asking(person uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.follows f where f.follower_id = person and f.followee_id = (select auth.uid()));
$function$;

create or replace function public.follow_person(person uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  me uuid := auth.uid();
  target public.profiles;
begin
  select * into target from public.profiles p where p.id = person and p.deleted_at is null and p.suspended_at is null;
  if target.id is null or person = me then
    raise exception 'person_not_found';
  end if;
  if exists (select 1 from public.follows f where f.follower_id = me and f.followee_id = person) then
    return 'following';
  end if;
  if target.private_account then
    insert into public.follow_requests (requester_id, target_id) values (me, person) on conflict do nothing;
    return 'requested';
  end if;
  insert into public.follows (follower_id, followee_id) values (me, person) on conflict do nothing;
  return 'following';
end;
$function$;

create or replace function public.start_direct_conversation(other_person uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  me uuid := auth.uid();
  pair text;
  conversation uuid;
  stranger boolean;
begin
  if me is null or other_person is null or other_person = me then
    raise exception 'invalid_person';
  end if;
  if (select count(*) from public.profiles where id in (me, other_person) and deleted_at is null and suspended_at is null) <> 2 then
    raise exception 'person_not_found';
  end if;
  pair := least(me::text, other_person::text) || ':' || greatest(me::text, other_person::text);
  select id into conversation from public.conversations where direct_key = pair;
  if conversation is not null then
    return conversation;
  end if;
  stranger := not private.are_friends(me, other_person);
  if stranger then
    -- One at a time per person, so parallel requests cannot pass the limit together.
    perform pg_advisory_xact_lock(hashtext('stranger-chats:' || me::text));
    -- 5 free chats with people who are not friends, for good (more come with packs and premium later).
    if (select count(*) from public.conversations where created_by = me and started_with_stranger) >= 5 then
      raise exception 'stranger_chat_limit';
    end if;
  end if;
  -- Two people starting the same chat at once: the second insert waits for the first, then finds it.
  insert into public.conversations (direct_key, created_by, started_with_stranger) values (pair, me, stranger)
    on conflict (direct_key) do nothing
    returning id into conversation;
  if conversation is null then
    select id into conversation from public.conversations where direct_key = pair;
    return conversation;
  end if;
  insert into public.conversation_members (conversation_id, user_id) values (conversation, me), (conversation, other_person);
  return conversation;
end;
$function$;

create or replace function public.friends_on_map()
 RETURNS TABLE(person_id uuid, full_name text, avatar_path text, lat numeric, lng numeric, updated_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p.id, p.full_name, p.avatar_path, a.lat, a.lng, a.updated_at
  from public.follows mine
  join public.follows back on back.follower_id = mine.followee_id and back.followee_id = mine.follower_id
  join public.profiles p on p.id = mine.followee_id and p.deleted_at is null and p.suspended_at is null
  join public.location_areas a on a.user_id = p.id and a.updated_at > now() - interval '7 days'
  where mine.follower_id = (select auth.uid())
    and exists (select 1 from public.profiles me where me.id = (select auth.uid()) and me.deleted_at is null and me.suspended_at is null)
    and private.has_consent(p.id, 'location')
    and not exists (select 1 from public.map_hidden_from h where h.user_id = p.id and h.hidden_from = (select auth.uid()))
  order by a.updated_at desc
  limit 500;
$function$;

create or replace function public.people_you_may_know()
 RETURNS TABLE(person_id uuid, full_name text, avatar_path text, city text, company_name text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with me as (
    select id, city, lower(company_name) as company, private.has_consent(id, 'personalised_feed') as personalised
    from public.profiles where id = (select auth.uid()) and deleted_at is null and suspended_at is null
  ),
  followed as (
    select f.followee_id as person from public.follows f
    join me on f.follower_id = me.id
    join public.profiles p on p.id = f.followee_id and p.deleted_at is null and p.suspended_at is null
    order by f.created_at desc limit 200
  ),
  -- The 50 newest people each of them follows, counted per person: how many people I follow also follow them.
  mutuals as (
    select x.person, count(*) as n
    from followed,
      lateral (select f.followee_id as person from public.follows f
               where f.follower_id = followed.person order by f.created_at desc limit 50) x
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
      + case when me.personalised then private.interest_points(
          (select i.score from public.feed_interests i where i.user_id = me.id and i.kind = 'author' and i.subject = p.id::text))
        else 0 end as score
    from candidates
    cross join me
    join public.profiles p on p.id = candidates.id
    left join mutuals m on m.person = p.id
    where p.id <> me.id and p.deleted_at is null and p.suspended_at is null
      and not exists (select 1 from public.follows f where f.follower_id = me.id and f.followee_id = p.id)
      and not exists (select 1 from public.follow_requests r where r.requester_id = me.id and r.target_id = p.id)
  )
  select p.id, p.full_name, p.avatar_path, p.city, p.company_name
  from scored s join public.profiles p on p.id = s.id
  order by s.score desc, s.created_at desc, s.id desc
  limit 20;
$function$;

revoke execute on function public.people_you_may_know() from public, anon;
grant execute on function public.people_you_may_know() to authenticated;

-- Loads pgvector, without which the hosted database refuses ranked_feed's hnsw.iterative_scan setting.
select '[1]'::extensions.vector;

create or replace function public.ranked_feed(as_of timestamp with time zone DEFAULT NULL::timestamp with time zone, after_score numeric DEFAULT NULL::numeric, after_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(post_id uuid, score numeric, scored_as_of timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
 SET "hnsw.iterative_scan" TO 'relaxed_order'
AS $function$
declare
  me uuid := auth.uid();
  my_city text;
  my_vector extensions.vector;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return; -- not signed in, or no live profile
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    -- Newest first, each post moved a day per visibility level: the next 10 posts at Level 3 and the next 10 at
    -- other levels, merged. Both walk an index from the cursor.
    return query
      select merged.id, merged.key, as_of from (
        (select p.id, floor(extract(epoch from p.created_at) * 1000) as key
         from public.posts p
         join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
         where p.created_at <= as_of and p.hidden_at is null and (not author.private_account or private.can_see_content(author.id))
           and not exists (select 1 from private.post_levels l where l.post_id = p.id)
           -- The extra bound lets the index scan start at the cursor's millisecond.
           and (after_score is null or p.created_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
           and (after_score is null or (floor(extract(epoch from p.created_at) * 1000), p.id) < (after_score, after_id))
         order by 2 desc, p.id desc
         limit 10)
        union all
        (select p.id, floor(extract(epoch from l.ranked_at) * 1000)
         from private.post_levels l
         join public.posts p on p.id = l.post_id
         join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
         where p.created_at <= as_of and p.hidden_at is null and (not author.private_account or private.can_see_content(author.id))
           and (after_score is null or l.ranked_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
           and (after_score is null or (floor(extract(epoch from l.ranked_at) * 1000), p.id) < (after_score, after_id))
         order by 2 desc, p.id desc
         limit 10)
      ) merged
      order by merged.key desc, merged.id desc
      limit 10;
    return;
  end if;

  -- The person's vector, only in the similar_content experiment's vectors arm: null leaves the ranking as before.
  select v.embedding into my_vector from public.person_vectors v
  where v.user_id = me and private.experiment_arm(me, 'similar_content') = 'vectors';

  return query
    with boosts as (
      select f.followee_id as person,
        case when exists (select 1 from public.follows back where back.follower_id = f.followee_id and back.followee_id = me)
          then 2.5 else 1.0 end as boost
      from public.follows f where f.follower_id = me
    ),
    mine as (
      select i.kind, i.subject, i.score from public.feed_interests i where i.user_id = me
    ),
    peers as (
      select pp.subject_id, pp.pull from private.peer_picks(me, 'post', as_of) pp
    ),
    candidates as (
      (select p.id from public.posts p join boosts b on b.person = p.author_id
       where p.created_at <= as_of and p.created_at > as_of - interval '7 days'
       order by p.created_at desc limit 500)
      union
      (select p.id from public.posts p
       join (select m.subject::uuid as author_id from mine m where m.kind = 'author' and m.score > 0
             order by m.score desc limit 50) a using (author_id)
       where p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by p.created_at desc limit 300)
      union
      (select h.post_id from public.post_hashtags h
       join (select m.subject as tag from mine m where m.kind = 'hashtag' and m.score > 0
             order by m.score desc limit 20) t using (tag)
       where h.post_created_at <= as_of and h.post_created_at > as_of - interval '7 days'
       order by h.post_created_at desc limit 300)
      union
      (select p.id from peers pk join public.posts p on p.id = pk.subject_id
       where p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by pk.pull desc limit 200)
      union
      (select p.id from public.posts p
       where p.city = my_city and p.created_at <= as_of and p.created_at > as_of - interval '3 days'
       order by p.created_at desc limit 300)
      union
      -- 40 is what the index returns by default (hnsw.ef_search); iterative scanning keeps the date filter from
      -- leaving fewer.
      (select e.post_id from public.post_embeddings e join public.posts p on p.id = e.post_id
       where my_vector is not null and p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by e.embedding operator(extensions.<#>) my_vector limit 40)
      union
      -- Raised posts also reach people who don't follow their author.
      (select l.post_id from private.post_levels l join public.posts p on p.id = l.post_id
       where l.level > 3 and p.created_at <= as_of and l.ranked_at > as_of - interval '7 days'
       order by l.ranked_at desc limit 200)
      union
      (select p.id from public.posts p where p.created_at <= as_of order by p.created_at desc, p.id desc limit 200)
    ),
    seen as (
      select recent.subject_id as id, case when bool_or(recent.name = 'view') then 2 else 3 end as penalty
      from (
        select e.subject_id, e.name from public.events e
        where e.user_id = me and e.occurred_at <= as_of and e.occurred_at > as_of - interval '3 days'
          and e.subject_type = 'post' and e.name in ('view', 'skip')
        order by e.occurred_at desc limit 1000
      ) recent
      group by recent.subject_id
    ),
    not_interested as (
      select e.subject_id as id from public.events e
      where e.user_id = me and e.name = 'hide' and e.subject_type = 'post' and e.occurred_at > now() - interval '60 days'
      order by e.occurred_at desc limit 500
    ),
    -- How close each candidate is to the person's vector, as a rank among the candidates from 0 (furthest) to 1
    -- (closest): the model's similarities sit in a narrow band, so a rank is steadier than a threshold.
    closeness as (
      select e.post_id as id, percent_rank() over (order by e.embedding operator(extensions.<#>) my_vector desc) as rank
      from candidates c join public.post_embeddings e on e.post_id = c.id
      where my_vector is not null
    ),
    -- Per post: its interest points (a kind with several tags, like hashtags, counts their average) and whether
    -- any tag beyond format and language, which nearly every post shares, is one I have met.
    interest as (
      select per_kind.id, sum(private.tag_weight(per_kind.kind) * per_kind.points) as points,
             bool_or(per_kind.kind not in ('format', 'language')) as known
      from (
        select c.id, tag.kind, avg(private.interest_points(m.score)) as points
        from candidates c
        join public.posts p on p.id = c.id
        cross join lateral private.post_tags(p) tag
        join mine m on m.kind = tag.kind and m.subject = tag.subject
        group by c.id, tag.kind
      ) per_kind
      group by per_kind.id
    ),
    base as (
      select p.id, p.author_id,
        coalesce(i.points, 0)
          + case when p.city = my_city then 0.5 else 0 end
          + coalesce(b.boost, 0)
          + least(2, 4.0 * (p.like_count + 2 * p.comment_count) / (coalesce(vc.views, 0) + 20))
          + least(2, coalesce(pk.pull, 0))
          -- Posts with no vector (photos only, Hindi script) sit in the middle.
          + case when my_vector is null then 0 else 2 * coalesce(cl.rank, 0.5) end
          + case when not coalesce(i.known, false) and private.explore_pick(me, p.id, as_of::date) then 2 else 0 end
          -- Visibility level: a day (2 points) per level away from 3.
          + 2 * (coalesce(lv.level, 3) - 3)
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join interest i on i.id = p.id
      left join peers pk on pk.subject_id = p.id
      left join closeness cl on cl.id = p.id
      left join public.view_counts vc on vc.subject_type = 'post' and vc.subject_id = p.id
      left join private.post_levels lv on lv.post_id = p.id
      left join seen s on s.id = p.id
      where not exists (select 1 from not_interested n where n.id = p.id)
        -- A private account's posts only for me and its followers: exactly the people in boosts.
        and (not author.private_account or author.id = me or b.person is not null)
    ),
    scored as (
      select b.id,
        (b.score - 3 * greatest(0, row_number() over (partition by b.author_id order by b.score desc, b.id desc) - 2))::numeric(20, 9) as score
      from base b
    )
    select s.id, s.score, as_of from scored s
    where after_score is null or (s.score, s.id) < (after_score, after_id)
    order by s.score desc, s.id desc
    limit 10;
end;
$function$;

create or replace function public.ranked_tours(as_of timestamp with time zone DEFAULT NULL::timestamp with time zone, after_score numeric DEFAULT NULL::numeric, after_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(tour_id uuid, score numeric, scored_as_of timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  me uuid := auth.uid();
  my_city text;
  my_vector extensions.vector;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return;
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    -- Newest first, each tour moved a day per visibility level, merged as in ranked_feed.
    return query
      select merged.id, merged.key, as_of from (
        (select t.id, floor(extract(epoch from t.created_at) * 1000) as key
         from public.tours t
         join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
         where t.created_at <= as_of and (not author.private_account or private.can_see_content(author.id))
           and not exists (select 1 from private.tour_levels l where l.tour_id = t.id)
           and (after_score is null or (floor(extract(epoch from t.created_at) * 1000), t.id) < (after_score, after_id))
         order by 2 desc, t.id desc
         limit 5)
        union all
        (select t.id, floor(extract(epoch from l.ranked_at) * 1000)
         from private.tour_levels l
         join public.tours t on t.id = l.tour_id
         join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
         where t.created_at <= as_of and (not author.private_account or private.can_see_content(author.id))
           and (after_score is null or (floor(extract(epoch from l.ranked_at) * 1000), t.id) < (after_score, after_id))
         order by 2 desc, t.id desc
         limit 5)
      ) merged
      order by merged.key desc, merged.id desc
      limit 5;
    return;
  end if;

  -- The person's vector, only in the similar_content experiment's vectors arm: null leaves the ranking as before.
  select v.embedding into my_vector from public.person_vectors v
  where v.user_id = me and private.experiment_arm(me, 'similar_content') = 'vectors';

  return query
    with boosts as (
      select f.followee_id as person,
        case when exists (select 1 from public.follows back where back.follower_id = f.followee_id and back.followee_id = me)
          then 2.5 else 1.0 end as boost
      from public.follows f where f.follower_id = me
    ),
    peers as (
      select pp.subject_id, pp.pull from private.peer_picks(me, 'tour', as_of) pp
    ),
    candidates as (
      (select t.id from public.tours t where t.created_at <= as_of order by t.created_at desc, t.id desc limit 300)
      union
      (select t.id from peers pk join public.tours t on t.id = pk.subject_id where t.created_at <= as_of
       order by pk.pull desc limit 100)
      union
      -- Raised tours also reach people who don't follow their author.
      (select l.tour_id from private.tour_levels l join public.tours t on t.id = l.tour_id
       where l.level > 3 and t.created_at <= as_of and l.ranked_at > as_of - interval '7 days'
       order by l.ranked_at desc limit 100)
    ),
    seen as (
      select recent.subject_id as id, case when bool_or(recent.name = 'view') then 2 else 3 end as penalty
      from (
        select e.subject_id, e.name from public.events e
        where e.user_id = me and e.occurred_at <= as_of and e.occurred_at > as_of - interval '3 days'
          and e.subject_type = 'tour' and e.name in ('view', 'skip')
        order by e.occurred_at desc limit 1000
      ) recent
      group by recent.subject_id
    ),
    -- How close each candidate is to the person's vector, as a rank among the candidates from 0 (furthest) to 1
    -- (closest): the model's similarities sit in a narrow band, so a rank is steadier than a threshold.
    closeness as (
      select e.tour_id as id, percent_rank() over (order by e.embedding operator(extensions.<#>) my_vector desc) as rank
      from candidates c join public.tour_embeddings e on e.tour_id = c.id
      where my_vector is not null
    ),
    interest as (
      select per_kind.id, sum(private.tag_weight(per_kind.kind) * per_kind.points) as points,
             bool_or(per_kind.kind <> 'language') as known
      from (
        select c.id, tag.kind, avg(private.interest_points(i.score)) as points
        from candidates c
        join public.tours t on t.id = c.id
        cross join lateral private.tour_tags(t) tag
        join public.feed_interests i on i.user_id = me and i.kind = tag.kind and i.subject = tag.subject
        group by c.id, tag.kind
      ) per_kind
      group by per_kind.id
    ),
    base as (
      select t.id, t.author_id,
        coalesce(i.points, 0)
          + case when author.city = my_city then 0.5 else 0 end
          + coalesce(b.boost, 0)
          + 2.0 * coalesce(vc.views, 0) / (coalesce(vc.views, 0) + coalesce(vc.skips, 0) + 5)
          + least(2, coalesce(pk.pull, 0))
          + case when my_vector is null then 0 else 2 * coalesce(cl.rank, 0.5) end
          + case when not coalesce(i.known, false) and private.explore_pick(me, t.id, as_of::date) then 2 else 0 end
          -- Visibility level: a day (half a point) per level away from 3.
          + 0.5 * (coalesce(lv.level, 3) - 3)
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join interest i on i.id = t.id
      left join peers pk on pk.subject_id = t.id
      left join closeness cl on cl.id = t.id
      left join public.view_counts vc on vc.subject_type = 'tour' and vc.subject_id = t.id
      left join private.tour_levels lv on lv.tour_id = t.id
      left join seen s on s.id = t.id
      where not author.private_account or author.id = me or b.person is not null
    ),
    scored as (
      select b.id,
        (b.score - 3 * greatest(0, row_number() over (partition by b.author_id order by b.score desc, b.id desc) - 2))::numeric(20, 9) as score
      from base b
    )
    select s.id, s.score, as_of from scored s
    where after_score is null or (s.score, s.id) < (after_score, after_id)
    order by s.score desc, s.id desc
    limit 5;
end;
$function$;

drop trigger connections_notify on public.connections;
drop trigger connections_rate_limit on public.connections;
drop policy "People see the connections and requests they are part of" on public.connections;
revoke all on public.connections from anon, authenticated;
drop function public.connection_status(uuid);
drop function public.accept_connection(uuid);
drop function public.remove_connection(uuid);
drop function public.request_connection(uuid);
drop function public.connection_requests();
drop function public.connection_suggestions();
drop function public.my_connections(timestamptz, uuid);
drop function private.notify_connection();
drop function private.are_connected(uuid, uuid);
