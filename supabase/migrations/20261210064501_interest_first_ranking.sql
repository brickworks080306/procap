-- Interest-first ranking (2026-12-10) for the Home feed and the Tours tab, replacing the business-first boosts:
-- listings and verified authors no longer jump the queue. What a person sees follows what they engage with.
--
-- Every post and tour carries tags: its author, locality, hashtags, property type (plot, flat, villa, house,
-- commercial, read from its words), price band, format (text, photo, listing, visit, rental) and language. Each
-- person gets an interest score per tag, rebuilt hourly from their own actions over 60 days, with older actions
-- fading (an action two weeks old counts half), so a feed follows changing interests without anyone resetting it:
--   view +1 (a tour's view +1 more for each full watch, up to +2 more), scroll past −1, like or save +3,
--   comment +4, share +5, "Not interested" −8.
-- About 15% of posts on tags the person has never met get a bonus, so new interests can show up (exploration).
--
-- As before, all of this only with the personalised-feed consent (PRD consent table); without it, newest first.

-- A tour's length, set by the upload tool, so the server can tell how much of it a person watched.
alter table public.tours add column duration_ms integer check (duration_ms between 1 and 600000);

alter table public.feed_interests drop constraint feed_interests_kind_check;
alter table public.feed_interests add constraint feed_interests_kind_check
  check (kind in ('author', 'locality', 'hashtag', 'property_type', 'price_band', 'format', 'language'));

-------------------------------------------------------------------------------
-- Tags
-------------------------------------------------------------------------------

-- The kind of property a text talks about, in English or Hindi; the first match wins.
create function private.property_type(body text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when body ~* '\m(plots?|land)\M|प्लॉट|भूखंड|जमीन' then 'plot'
    when body ~* '\m(villas?|bungalows?|kothi)\M|विला|कोठी|बंगला' then 'villa'
    when body ~* '\m(shops?|showrooms?|offices?|commercial)\M|दुकान|शोरूम|ऑफिस' then 'commercial'
    when body ~* '\m(flats?|apartments?|[1-9] ?bhk)\M|फ्लैट|अपार्टमेंट' then 'flat'
    when body ~* '\m(houses?|duplex)\M|मकान' then 'house'
  end
$$;

-- Price bands in lakh rupees; prices are paise.
create function private.price_band(price_paise bigint)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when price_paise is null then null
    when price_paise < 25 * 100000 * 100::bigint then 'under_25l'
    when price_paise < 50 * 100000 * 100::bigint then '25l_50l'
    when price_paise < 100 * 100000 * 100::bigint then '50l_1cr'
    when price_paise < 200 * 100000 * 100::bigint then '1cr_2cr'
    else '2cr_plus'
  end
$$;

-- Hindi when the text has Devanagari letters.
create function private.text_language(body text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when body is null then null when body ~ '[ऀ-ॿ]' then 'hi' else 'en' end
$$;

create function private.post_tags(p public.posts)
returns table (kind text, subject text)
language sql
stable
set search_path = ''
as $$
  select 'author', p.author_id::text
  union all select 'locality', lower(p.locality) where p.locality is not null
  union all select 'hashtag', h.tag from public.post_hashtags h where h.post_id = p.id
  union all select 'property_type', private.property_type(p.body) where private.property_type(p.body) is not null
  union all select 'price_band', private.price_band(p.price_paise) where p.price_paise is not null
  union all select 'format', coalesce(p.listing_kind, case when p.photos <> '[]'::jsonb then 'photo' else 'text' end)
  union all select 'language', private.text_language(p.body) where p.body is not null
$$;

create function private.tour_tags(t public.tours)
returns table (kind text, subject text)
language sql
stable
set search_path = ''
as $$
  select 'author', t.author_id::text
  union all select 'locality', lower(t.locality) where t.locality is not null
  union all select 'property_type', private.property_type(t.caption) where private.property_type(t.caption) is not null
  union all select 'language', private.text_language(t.caption) where t.caption is not null
$$;

-- Whether a post or tour new to a person gets the exploration bonus on a given day: a fixed ~15% pick, so a page
-- and the next agree, and tomorrow brings a different pick.
create function private.explore_pick(person uuid, item uuid, day date)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select abs(hashtextextended(person::text || item::text || day::text, 0)) % 100 < 15
$$;

-- How much each tag kind counts, times the interest points (−2 to +1.5) of the person's score for it.
create function private.tag_weight(kind text)
returns numeric
language sql
immutable
set search_path = ''
as $$
  select case kind
    when 'author' then 1.0 when 'locality' then 1.0 when 'hashtag' then 0.8 when 'property_type' then 0.8
    when 'price_band' then 0.6 else 0.5 end
$$;

revoke execute on function private.property_type (text), private.price_band (bigint), private.text_language (text),
  private.post_tags (public.posts), private.tour_tags (public.tours), private.explore_pick (uuid, uuid, date),
  private.tag_weight (text) from public;

-------------------------------------------------------------------------------
-- Signals, refreshed hourly (same job as before)
-------------------------------------------------------------------------------

create or replace function private.refresh_feed_signals()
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
    select e.user_id, e.subject_type, e.subject_id, e.occurred_at, e.name,
           -- Clients write properties, so only a number is read, and never below zero.
           case when jsonb_typeof(e.properties -> 'dwell_ms') = 'number'
                then greatest(0, (e.properties ->> 'dwell_ms')::numeric) end as dwell_ms,
           case e.name when 'view' then 1.0 when 'skip' then -1.0 when 'share' then 5.0 else -8.0 end as weight
    from public.events e
    where e.occurred_at > now() - interval '60 days'
      and e.subject_type in ('post', 'tour') and e.name in ('view', 'skip', 'share', 'hide') and e.subject_id is not null
    union all
    select l.user_id, 'post', l.post_id, l.created_at, 'like', null, 3.0
    from public.post_likes l where l.created_at > now() - interval '60 days'
    union all
    select s.user_id, 'post', s.post_id, s.created_at, 'save', null, 3.0
    from public.saved_posts s where s.created_at > now() - interval '60 days'
    union all
    select c.author_id, 'post', c.post_id, c.created_at, 'comment', null, 4.0
    from public.post_comments c where c.created_at > now() - interval '60 days'
  ),
  consenting as (
    select person.user_id from (select distinct user_id from signals) person
    where private.has_consent(person.user_id, 'personalised_feed')
  ),
  -- Halved for every 14 days of age.
  faded as (
    select s.*, s.weight * power(0.5, extract(epoch from now() - s.occurred_at) / 1209600.0) as points
    from signals s join consenting using (user_id)
  ),
  tagged as (
    select f.user_id, tag.kind, tag.subject, f.points
    from faded f
    join public.posts p on f.subject_type = 'post' and p.id = f.subject_id
    cross join lateral private.post_tags(p) tag
    union all
    select f.user_id, tag.kind, tag.subject,
           -- A tour watched to the end counts once more, watched again up to twice more.
           f.points * case when f.name = 'view' and t.duration_ms is not null
                           then 1 + least(2, coalesce(f.dwell_ms, 0) / t.duration_ms) else 1 end
    from faded f
    join public.tours t on f.subject_type = 'tour' and t.id = f.subject_id
    cross join lateral private.tour_tags(t) tag
  )
  insert into public.feed_interests (user_id, kind, subject, score)
  select user_id, kind, subject, sum(points)
  from tagged
  where not (kind = 'author' and subject = user_id::text)
  group by user_id, kind, subject;
end;
$$;

-------------------------------------------------------------------------------
-- Home feed
-------------------------------------------------------------------------------

-- One page (10), paged as before. Candidates: my network's posts from the last 7 days, posts from the 50 authors
-- and with the 20 hashtags I am most drawn to (last 14 and 7 days), my city's posts from the last 3, and the
-- newest 200. Each is scored:
--   the weighted interest points of its tags (see private.tag_weight), +0.5 from my city,
--   +1.5 from a connection, +1 from someone I follow, up to +2 for likes and comments per view,
--   +2 for an exploration pick among posts whose author, place, hashtags, property type and price I never met,
--   −2 if I saw it in the last 3 days (−3 if I only scrolled past), −3 for each post beyond an author's second,
--   −1 for every 12 hours of age. Posts I marked "Not interested" never come back.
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
          + case when not coalesce(i.known, false) and private.explore_pick(me, p.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join interest i on i.id = p.id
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
-- Tours
-------------------------------------------------------------------------------

-- One page (5) of the Tours tab, paged like the Home feed, over the newest 300 tours:
--   the weighted interest points of its tags, +0.5 author in my city, +1.5 connection, +1 followed,
--   up to +2 for how often people watch it rather than scroll past, +2 for an exploration pick among tours whose
--   author, place and property type I never met, −2 if I saw it in the last 3 days (−3 if I only scrolled past),
--   −3 beyond an author's second, −1 for every 2 days of age.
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
          + case when not coalesce(i.known, false) and private.explore_pick(me, t.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join interest i on i.id = t.id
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
