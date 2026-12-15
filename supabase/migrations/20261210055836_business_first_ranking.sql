-- Business-first ranking (2026-12-10) for the Home feed and the Tours tab: property listings, verified associates
-- and the localities and people each person shows interest in come first; posts already seen or skipped sink; no
-- author fills a page. Still rules over a bounded set of recent candidates, scored per request (plan Task 3.4); the
-- learned per-person signals are worked out hourly in the background, never while someone waits.
--
-- Everything learned comes from the person's own views, skips, likes, comments and saves, and only while their
-- personalised-feed consent is on (PRD consent table). Without it both lists are plain newest first.

-------------------------------------------------------------------------------
-- Signals, refreshed hourly. Read only by the ranking functions below.
-------------------------------------------------------------------------------

-- How much each person is drawn to an author or a locality: views +1, skips −1, likes and saves +3, comments +4,
-- over the last 30 days. Negative when they keep scrolling past.
create table public.feed_interests (
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('author', 'locality')),
  -- An author's id, or a locality in lower case.
  subject text not null,
  score real not null,
  primary key (user_id, kind, subject)
);

-- Distinct people who viewed or skipped each post and tour over the last 30 days: the "per view" in likes per view.
create table public.view_counts (
  subject_type text not null check (subject_type in ('post', 'tour')),
  subject_id uuid not null,
  views integer not null,
  skips integer not null,
  primary key (subject_type, subject_id)
);

alter table public.feed_interests enable row level security;
alter table public.view_counts enable row level security;
revoke all on public.feed_interests, public.view_counts from anon, authenticated;

create function private.refresh_feed_signals()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.view_counts;
  insert into public.view_counts (subject_type, subject_id, views, skips)
  select e.subject_type, e.subject_id,
         count(distinct e.user_id) filter (where e.name = 'view'),
         count(distinct e.user_id) filter (where e.name = 'skip')
  from public.events e
  where e.occurred_at > now() - interval '30 days'
    and e.subject_type in ('post', 'tour') and e.name in ('view', 'skip') and e.subject_id is not null
  group by e.subject_type, e.subject_id;

  delete from public.feed_interests;
  with signals as (
    select e.user_id, e.subject_type, e.subject_id, case e.name when 'view' then 1.0 else -1.0 end as weight
    from public.events e
    where e.occurred_at > now() - interval '30 days'
      and e.subject_type in ('post', 'tour') and e.name in ('view', 'skip') and e.subject_id is not null
    union all
    select l.user_id, 'post', l.post_id, 3.0 from public.post_likes l where l.created_at > now() - interval '30 days'
    union all
    select s.user_id, 'post', s.post_id, 3.0 from public.saved_posts s where s.created_at > now() - interval '30 days'
    union all
    select c.author_id, 'post', c.post_id, 4.0 from public.post_comments c where c.created_at > now() - interval '30 days'
  ),
  consenting as (
    select person.user_id from (select distinct user_id from signals) person
    where private.has_consent(person.user_id, 'personalised_feed')
  ),
  subjects as (
    select s.user_id, s.weight, coalesce(p.author_id, t.author_id) as author_id,
           lower(coalesce(p.locality, t.locality)) as locality
    from signals s
    join consenting using (user_id)
    left join public.posts p on s.subject_type = 'post' and p.id = s.subject_id
    left join public.tours t on s.subject_type = 'tour' and t.id = s.subject_id
    where coalesce(p.author_id, t.author_id) is not null
  )
  insert into public.feed_interests (user_id, kind, subject, score)
  select user_id, 'author', author_id::text, sum(weight) from subjects where author_id <> user_id group by user_id, author_id
  union all
  select user_id, 'locality', locality, sum(weight) from subjects where locality is not null group by user_id, locality;
end;
$$;
revoke execute on function private.refresh_feed_signals () from public;

select cron.schedule('refresh-feed-signals', '25 * * * *', $$select private.refresh_feed_signals()$$);

-- An interest score turned into ranking points: growing slowly (the tenth view adds less than the first), at most
-- +1.5, and down to −2 for someone the person keeps skipping.
create function private.interest_points(score real)
returns numeric
language sql
immutable
set search_path = ''
as $$
  select (case when score is null then 0
               when score >= 0 then least(1.5, ln(1 + score))
               else greatest(-2, -ln(1 - score)) end)::numeric
$$;
revoke execute on function private.interest_points (real) from public;

-------------------------------------------------------------------------------
-- Home feed
-------------------------------------------------------------------------------

-- One page (10) of the Home feed: post ids with their score, best first. Pages are stable: the first page is scored
-- as of now and returns that time; later pages pass it back with the last post's score and id as the cursor.
-- "Already seen" counts only views from before that time, so scrolling the first page never reorders the next.
--
-- Candidates: my network's posts from the last 7 days, listings in my city from the last 7 days, my city's posts
-- from the last 3, and the newest 200. Each is scored:
--   +2 a listing, rental or site visit (business first), +1 its author is verified, +1 from my city,
--   up to +2 for a locality I keep looking at, +1.5 from a connection, +1 from someone I follow,
--   −2 to +1.5 for how drawn I am to the author, up to +2 for likes and comments per view,
--   −2 if I saw it in the last 3 days (−3 if I only scrolled past), −3 for each post beyond an author's second,
--   −1 for every 12 hours of age.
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
    candidates as (
      (select p.id from public.posts p join boosts b on b.person = p.author_id
       where p.created_at <= as_of and p.created_at > as_of - interval '7 days'
       order by p.created_at desc limit 500)
      union
      (select p.id from public.posts p
       where p.city = my_city and p.listing_kind is not null
         and p.created_at <= as_of and p.created_at > as_of - interval '7 days'
       order by p.created_at desc limit 300)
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
    base as (
      select p.id, p.author_id,
        case when p.listing_kind is not null then 2 else 0 end
          + case when author.verified then 1 else 0 end
          + case when p.city = my_city then 1 else 0 end
          + least(2, ln(1 + greatest(coalesce(li.score, 0), 0)))
          + coalesce(b.boost, 0)
          + private.interest_points(ai.score)
          + least(2, 4.0 * (p.like_count + 2 * p.comment_count) / (coalesce(vc.views, 0) + 20))
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join public.feed_interests ai on ai.user_id = me and ai.kind = 'author' and ai.subject = p.author_id::text
      left join public.feed_interests li on li.user_id = me and li.kind = 'locality' and li.subject = lower(p.locality)
      left join public.view_counts vc on vc.subject_type = 'post' and vc.subject_id = p.id
      left join seen s on s.id = p.id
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
-- Tours
-------------------------------------------------------------------------------

-- One page (5) of the Tours tab, paged like the Home feed. Every tour is a property, so there is no listing boost;
-- tours stay useful longer than posts, so age counts −1 for every 2 days. Over the newest 300 tours:
--   +1 verified author, +1 author in my city, up to +2 for a locality I keep looking at, +1.5 connection,
--   +1 followed, −2 to +1.5 for how drawn I am to the author, up to +2 for how often people watch it rather than
--   scroll past, −2 if I saw it in the last 3 days (−3 if I only scrolled past), −3 beyond an author's second.
create function public.ranked_tours(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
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
    candidates as (
      select t.id from public.tours t where t.created_at <= as_of order by t.created_at desc, t.id desc limit 300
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
    base as (
      select t.id, t.author_id,
        case when author.verified then 1 else 0 end
          + case when author.city = my_city then 1 else 0 end
          + least(2, ln(1 + greatest(coalesce(li.score, 0), 0)))
          + coalesce(b.boost, 0)
          + private.interest_points(ai.score)
          + 2.0 * coalesce(vc.views, 0) / (coalesce(vc.views, 0) + coalesce(vc.skips, 0) + 5)
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join public.feed_interests ai on ai.user_id = me and ai.kind = 'author' and ai.subject = t.author_id::text
      left join public.feed_interests li on li.user_id = me and li.kind = 'locality' and li.subject = lower(t.locality)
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

revoke execute on function public.ranked_tours (timestamptz, numeric, uuid) from public, anon;
grant execute on function public.ranked_tours (timestamptz, numeric, uuid) to authenticated;
