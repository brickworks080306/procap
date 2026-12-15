-- People like you also liked (2026-12-10), step 2 of the feed plan: the Home feed and Tours also lift what the
-- people with the most similar taste engaged with lately, so two people who engage with the same things see some of
-- each other's finds, in proportion to how alike they are, never a copy of each other's feed.
--
-- Nightly, each person's 20 most similar people are worked out from the last 30 days: cosine similarity of the sets
-- of posts and tours each engaged with (viewed, liked, shared, saved, commented), counting only pairs sharing two or
-- more. As tastes drift the overlap fades and the list follows. When a feed page is built, what those people viewed
-- (1), liked (3) or shared (5) in the last 7 days pulls by similarity × that weight, at most +2: below a strong
-- interest of the person's own.
--
-- Only people with the personalised-feed consent are compared or used, on both sides (PRD consent table); nobody
-- can read the list, and a feed never says whose activity lifted a post.

create table public.similar_people (
  user_id uuid not null references public.profiles (id) on delete cascade,
  similar_id uuid not null references public.profiles (id) on delete cascade,
  similarity real not null check (similarity > 0 and similarity <= 1),
  primary key (user_id, similar_id)
);

alter table public.similar_people enable row level security;
revoke all on public.similar_people from anon, authenticated;

create function private.refresh_similar_people()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.similar_people;
  with engaged as (
    select distinct x.user_id, x.subject_type, x.subject_id from (
      select e.user_id, e.subject_type, e.subject_id from public.events e
      where e.occurred_at > now() - interval '30 days' and e.subject_type in ('post', 'tour')
        and e.name in ('view', 'like', 'share') and e.subject_id is not null
      union all
      select l.user_id, 'post', l.post_id from public.post_likes l where l.created_at > now() - interval '30 days'
      union all
      select s.user_id, 'post', s.post_id from public.saved_posts s where s.created_at > now() - interval '30 days'
      union all
      select c.author_id, 'post', c.post_id from public.post_comments c where c.created_at > now() - interval '30 days'
    ) x
  ),
  people as (
    select person.user_id from (select distinct user_id from engaged) person
    join public.profiles p on p.id = person.user_id and p.deleted_at is null and p.suspended_at is null
    where private.has_consent(person.user_id, 'personalised_feed')
  ),
  counted as (
    select e.*, count(*) over (partition by e.user_id) as engaged_count,
           -- A post everyone saw says little about taste and would make the pairs explode: 200 people per item.
           row_number() over (partition by e.subject_type, e.subject_id order by hashtext(e.user_id::text)) as nth
    from engaged e join people using (user_id)
  ),
  pairs as (
    select a.user_id, b.user_id as similar_id,
           count(*) / sqrt(max(a.engaged_count)::numeric * max(b.engaged_count)) as similarity
    from counted a
    join counted b on b.subject_type = a.subject_type and b.subject_id = a.subject_id and b.user_id <> a.user_id
    where a.nth <= 200 and b.nth <= 200
    group by a.user_id, b.user_id
    having count(*) >= 2
  ),
  ranked as (
    select p.*, row_number() over (partition by p.user_id order by p.similarity desc, p.similar_id) as nth from pairs p
  )
  insert into public.similar_people (user_id, similar_id, similarity)
  select user_id, similar_id, least(1, similarity) from ranked where nth <= 20;
end;
$$;
revoke execute on function private.refresh_similar_people () from public;

select cron.schedule('refresh-similar-people', '50 2 * * *', $$select private.refresh_similar_people()$$);

-- What a person's similar people viewed, liked or shared in the 7 days before as_of, with how strongly it pulls.
-- Reads at most 100 recent actions from each of 20 people, so a page costs the same however big ProCap grows.
create function private.peer_picks(person uuid, kind text, as_of timestamptz)
returns table (subject_id uuid, pull numeric)
language sql
stable
set search_path = ''
as $$
  select e.subject_id, sum(peer.similarity * case e.name when 'view' then 1 when 'like' then 3 else 5 end)::numeric
  from (
    select s.similar_id, s.similarity from public.similar_people s
    where s.user_id = person and private.has_consent(s.similar_id, 'personalised_feed')
    order by s.similarity desc limit 20
  ) peer
  cross join lateral (
    select e.subject_id, e.name from public.events e
    where e.user_id = peer.similar_id and e.subject_type = kind and e.name in ('view', 'like', 'share')
      and e.subject_id is not null and e.occurred_at <= as_of and e.occurred_at > as_of - interval '7 days'
    order by e.occurred_at desc limit 100
  ) e
  group by e.subject_id
$$;
revoke execute on function private.peer_picks (uuid, text, timestamptz) from public;

-------------------------------------------------------------------------------
-- Home feed: as in 20261210064501_interest_first_ranking, plus up to 200 posts my similar people engaged with in
-- the last 7 days (from the last 14 days) as candidates, and +0 to +2 for their pull.
-------------------------------------------------------------------------------

create or replace function public.ranked_feed(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
returns table (post_id uuid, score numeric, scored_as_of timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  my_city text;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return; -- not signed in, or no live profile
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    return query
      select p.id, floor(extract(epoch from p.created_at) * 1000), as_of
      from public.posts p
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      where p.created_at <= as_of and p.hidden_at is null
        -- The extra bound lets the index scan start at the cursor's millisecond.
        and (after_score is null or p.created_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
        and (after_score is null or (floor(extract(epoch from p.created_at) * 1000), p.id) < (after_score, after_id))
      order by floor(extract(epoch from p.created_at) * 1000) desc, p.id desc
      limit 10;
    return;
  end if;

  return query
    with network as (
      select case when c.requester_id = me then c.addressee_id else c.requester_id end as person, 1.5 as boost
      from public.connections c
      where me in (c.requester_id, c.addressee_id) and c.status = 'accepted'
      union all
      select f.followee_id, 1.0 from public.follows f where f.follower_id = me
    ),
    boosts as (
      select person, sum(boost) as boost from network group by person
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
          + case when not coalesce(i.known, false) and private.explore_pick(me, p.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join interest i on i.id = p.id
      left join peers pk on pk.subject_id = p.id
      left join public.view_counts vc on vc.subject_type = 'post' and vc.subject_id = p.id
      left join seen s on s.id = p.id
      where not exists (select 1 from not_interested n where n.id = p.id)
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
$$;

-------------------------------------------------------------------------------
-- Tours: likewise, plus up to 100 tours my similar people engaged with, and +0 to +2 for their pull.
-------------------------------------------------------------------------------

create or replace function public.ranked_tours(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
returns table (tour_id uuid, score numeric, scored_as_of timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  my_city text;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return;
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    return query
      select t.id, floor(extract(epoch from t.created_at) * 1000), as_of
      from public.tours t
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      where t.created_at <= as_of
        and (after_score is null or (floor(extract(epoch from t.created_at) * 1000), t.id) < (after_score, after_id))
      order by floor(extract(epoch from t.created_at) * 1000) desc, t.id desc
      limit 5;
    return;
  end if;

  return query
    with network as (
      select case when c.requester_id = me then c.addressee_id else c.requester_id end as person, 1.5 as boost
      from public.connections c
      where me in (c.requester_id, c.addressee_id) and c.status = 'accepted'
      union all
      select f.followee_id, 1.0 from public.follows f where f.follower_id = me
    ),
    boosts as (
      select person, sum(boost) as boost from network group by person
    ),
    peers as (
      select pp.subject_id, pp.pull from private.peer_picks(me, 'tour', as_of) pp
    ),
    candidates as (
      (select t.id from public.tours t where t.created_at <= as_of order by t.created_at desc, t.id desc limit 300)
      union
      (select t.id from peers pk join public.tours t on t.id = pk.subject_id where t.created_at <= as_of
       order by pk.pull desc limit 100)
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
          + case when not coalesce(i.known, false) and private.explore_pick(me, t.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join interest i on i.id = t.id
      left join peers pk on pk.subject_id = t.id
      left join public.view_counts vc on vc.subject_type = 'tour' and vc.subject_id = t.id
      left join seen s on s.id = t.id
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
$$;
