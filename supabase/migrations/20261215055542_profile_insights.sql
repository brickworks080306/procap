-- Profile insights (docs/plans/profile-insights-plan.md): everyone sees how their profile and posts do.
-- - Views, people reached and shares count everyone who saw or shared, whatever their personalised-feed choice; the
--   owner sees totals only. One view per person per post per day, one visit per person per profile per day, and
--   nobody counts their own.
-- - Visitor names work both ways through the new visit_names switch: only someone who shows their own name sees the
--   names of visitors who also show theirs.
-- - The screen reads counters and an hourly roll-up, never counting rows live.

alter table public.consents
  drop constraint consents_kind_check,
  add constraint consents_kind_check check (kind in (
    'core', 'personalised_feed', 'ad_targeting', 'location', 'chat_analysis', 'recruiter_visibility', 'public_web_profile',
    'visit_names'
  ));

-------------------------------------------------------------------------------
-- Tables
-------------------------------------------------------------------------------

-- One row per post and person who saw or shared it: the source of "people reached" and the once-a-day rule.
create table private.post_views (
  post_id uuid not null references public.posts (id) on delete cascade,
  viewer_id uuid not null references public.profiles (id) on delete cascade,
  views integer not null default 0,
  last_seen_on date,
  last_shared_on date,
  primary key (post_id, viewer_id)
);
-- The hourly roll-up finds recent rows by their last day seen or shared.
create index post_views_recent_idx on private.post_views ((greatest(last_seen_on, last_shared_on)));

-- Each post's totals, kept as counters.
create table private.post_totals (
  post_id uuid primary key references public.posts (id) on delete cascade,
  views integer not null default 0,
  reached integer not null default 0,
  shares integer not null default 0,
  saves integer not null default 0
);

-- One row per profile and visitor.
create table private.profile_visits (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  visitor_id uuid not null references public.profiles (id) on delete cascade,
  visits integer not null default 1,
  last_visited_at timestamptz not null default now(),
  primary key (profile_id, visitor_id)
);
create index profile_visits_recent_idx on private.profile_visits (profile_id, last_visited_at desc, visitor_id desc);

-- Each person's day, as counters (India time).
create table private.insights_daily (
  person_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  profile_visits integer not null default 0,
  post_views integer not null default 0,
  likes integer not null default 0,
  comments integer not null default 0,
  shares integer not null default 0,
  followers_gained integer not null default 0,
  followers_lost integer not null default 0,
  primary key (person_id, day)
);

-- The hourly roll-up: people reached in the last 7, 30 and 90 days, and who they were (cities, levels).
create table private.insights_reach (
  person_id uuid not null references public.profiles (id) on delete cascade,
  days smallint not null check (days in (7, 30, 90)),
  reached integer not null,
  primary key (person_id, days)
);
create table private.insights_audience (
  person_id uuid not null references public.profiles (id) on delete cascade,
  days smallint not null check (days in (7, 30, 90)),
  kind text not null check (kind in ('city', 'level')),
  label text not null,
  people integer not null,
  primary key (person_id, days, kind, label)
);

alter table private.post_views enable row level security;
alter table private.post_totals enable row level security;
alter table private.profile_visits enable row level security;
alter table private.insights_daily enable row level security;
alter table private.insights_reach enable row level security;
alter table private.insights_audience enable row level security;
revoke all on private.post_views, private.post_totals, private.profile_visits, private.insights_daily,
  private.insights_reach, private.insights_audience from public, anon, authenticated;

-------------------------------------------------------------------------------
-- Counting
-------------------------------------------------------------------------------

create function private.india_today()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'Asia/Kolkata')::date;
$$;

-- Adds to a person's counters for today.
create function private.add_insights(
  person uuid, add_visits integer default 0, add_views integer default 0, add_likes integer default 0,
  add_comments integer default 0, add_shares integer default 0, add_gained integer default 0, add_lost integer default 0
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.insights_daily as d
    (person_id, day, profile_visits, post_views, likes, comments, shares, followers_gained, followers_lost)
  values (person, private.india_today(), add_visits, add_views, add_likes, add_comments, add_shares, add_gained, add_lost)
  on conflict (person_id, day) do update set
    profile_visits = d.profile_visits + excluded.profile_visits,
    post_views = d.post_views + excluded.post_views,
    likes = d.likes + excluded.likes,
    comments = d.comments + excluded.comments,
    shares = d.shares + excluded.shares,
    followers_gained = d.followers_gained + excluded.followers_gained,
    followers_lost = d.followers_lost + excluded.followers_lost;
$$;

-- Posts the app showed on screen (up to 50 a call). A post counts once a day per person, and only if they may see it.
create function public.count_post_views(post_ids uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today date := private.india_today();
begin
  if me is null or not private.is_active_account(me) then
    return;
  end if;
  if coalesce(cardinality(post_ids), 0) > 50 then
    raise exception 'At most 50 posts at a time' using errcode = '22023';
  end if;
  with seen as (
    select distinct p.id, p.author_id from public.posts p
    where p.id = any (post_ids) and p.author_id <> me and p.hidden_at is null and private.can_see_content(p.author_id)
  ),
  counted as (
    insert into private.post_views as v (post_id, viewer_id, views, last_seen_on)
    select s.id, me, 1, today from seen s
    on conflict (post_id, viewer_id) do update set views = v.views + 1, last_seen_on = today
      where v.last_seen_on is null or v.last_seen_on < today
    -- A person reached for the first time: a new row (one only shared before was counted then).
    returning v.post_id, v.views = 1 and v.last_shared_on is null as is_new
  ),
  totals as (
    insert into private.post_totals as t (post_id, views, reached)
    select c.post_id, 1, case when c.is_new then 1 else 0 end from counted c
    on conflict (post_id) do update set views = t.views + excluded.views, reached = t.reached + excluded.reached
  )
  insert into private.insights_daily as d (person_id, day, post_views)
  select s.author_id, today, count(*) from counted c join seen s on s.id = c.post_id group by s.author_id
  on conflict (person_id, day) do update set post_views = d.post_views + excluded.post_views;
end;
$$;

-- A share of a post, once a day per person.
create function public.count_post_share(post uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today date := private.india_today();
  author uuid;
  is_new boolean;
begin
  if me is null or not private.is_active_account(me) then
    return;
  end if;
  select p.author_id into author from public.posts p
  where p.id = post and p.hidden_at is null and private.can_see_content(p.author_id);
  if author is null or author = me then
    return;
  end if;
  insert into private.post_views as v (post_id, viewer_id, last_shared_on) values (post, me, today)
  on conflict (post_id, viewer_id) do update set last_shared_on = today
    where v.last_shared_on is null or v.last_shared_on < today
  -- A new row is a person reached for the first time.
  returning v.xmax = 0 into is_new;
  if not found then
    return;
  end if;
  insert into private.post_totals as t (post_id, shares, reached) values (post, 1, case when is_new then 1 else 0 end)
  on conflict (post_id) do update set shares = t.shares + 1, reached = t.reached + excluded.reached;
  perform private.add_insights(author, add_shares => 1);
end;
$$;

-- An opened profile, once a day per visitor.
create function public.count_profile_visit(profile uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or profile = me or not private.is_active_account(me) or not private.is_active_account(profile) then
    return;
  end if;
  insert into private.profile_visits as v (profile_id, visitor_id) values (profile, me)
  on conflict (profile_id, visitor_id) do update set visits = v.visits + 1, last_visited_at = now()
    where (v.last_visited_at at time zone 'Asia/Kolkata')::date < private.india_today();
  if found then
    perform private.add_insights(profile, add_visits => 1);
  end if;
end;
$$;

revoke execute on function public.count_post_views (uuid[]), public.count_post_share (uuid),
  public.count_profile_visit (uuid) from public, anon;
grant execute on function public.count_post_views (uuid[]), public.count_post_share (uuid),
  public.count_profile_visit (uuid) to authenticated;
revoke execute on function private.add_insights (uuid, integer, integer, integer, integer, integer, integer, integer)
  from public, anon, authenticated;

-- Likes, comments, saves and follows feed the counters. Nobody's own like or comment counts.
create function private.insights_on_like()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  author uuid;
begin
  select p.author_id into author from public.posts p where p.id = new.post_id;
  if author is not null and author <> new.user_id then
    perform private.add_insights(author, add_likes => 1);
  end if;
  return null;
end;
$$;
create trigger insights_on_like after insert on public.post_likes
  for each row execute function private.insights_on_like();

create function private.insights_on_comment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  author uuid;
begin
  select p.author_id into author from public.posts p where p.id = new.post_id;
  if author is not null and author <> new.author_id then
    perform private.add_insights(author, add_comments => 1);
  end if;
  return null;
end;
$$;
create trigger insights_on_comment after insert on public.post_comments
  for each row execute function private.insights_on_comment();

create function private.insights_on_save()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into private.post_totals as t (post_id, saves) values (new.post_id, 1)
    on conflict (post_id) do update set saves = t.saves + 1;
  else
    update private.post_totals set saves = greatest(saves - 1, 0) where post_id = old.post_id;
  end if;
  return null;
end;
$$;
create trigger insights_on_save after insert or delete on public.saved_posts
  for each row execute function private.insights_on_save();

create function private.insights_on_follow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    perform private.add_insights(new.followee_id, add_gained => 1);
  -- A closed account's follows go with it: that is not someone choosing to leave.
  elsif private.is_active_account(old.follower_id) and private.is_active_account(old.followee_id) then
    perform private.add_insights(old.followee_id, add_lost => 1);
  end if;
  return null;
end;
$$;
create trigger insights_on_follow after insert or delete on public.follows
  for each row execute function private.insights_on_follow();

-------------------------------------------------------------------------------
-- The hourly roll-up
-------------------------------------------------------------------------------

-- For everyone whose posts were seen since yesterday: people reached in each period, and their top cities and
-- levels. A city or level with fewer than 5 people is left out, so nobody can be picked out.
-- ponytail: levels are worked out per viewer here; keep a level per person if this gets slow.
create function private.refresh_insights_rollup()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  today date := private.india_today();
begin
  drop table if exists refreshed, viewers;
  create temporary table refreshed on commit drop as
    select distinct p.author_id as person_id
    from private.post_views v join public.posts p on p.id = v.post_id
    where greatest(v.last_seen_on, v.last_shared_on) >= today - 1;

  create temporary table viewers on commit drop as
    select distinct p.author_id as person_id, d.days::smallint as days, v.viewer_id
    from refreshed r
    join public.posts p on p.author_id = r.person_id
    join private.post_views v on v.post_id = p.id
    cross join (values (7), (30), (90)) d (days)
    where greatest(v.last_seen_on, v.last_shared_on) > today - d.days;

  delete from private.insights_reach i using refreshed r where i.person_id = r.person_id;
  insert into private.insights_reach (person_id, days, reached)
  select r.person_id, d.days::smallint,
         (select count(*) from viewers w where w.person_id = r.person_id and w.days = d.days)
  from refreshed r cross join (values (7), (30), (90)) d (days);

  delete from private.insights_audience a using refreshed r where a.person_id = r.person_id;
  insert into private.insights_audience (person_id, days, kind, label, people)
  select w.person_id, w.days, 'city', pr.city, count(*)
  from viewers w join public.profiles pr on pr.id = w.viewer_id and pr.deleted_at is null
  group by w.person_id, w.days, pr.city
  having count(*) >= 5;
  insert into private.insights_audience (person_id, days, kind, label, people)
  select w.person_id, w.days, 'level', private.current_level(w.viewer_id)::text, count(*)
  from viewers w
  group by w.person_id, w.days, private.current_level(w.viewer_id)
  having count(*) >= 5;
end;
$$;
revoke execute on function private.refresh_insights_rollup () from public, anon, authenticated;

select cron.schedule('refresh-insights', '17 * * * *', 'select private.refresh_insights_rollup()');

-------------------------------------------------------------------------------
-- Reading, always the caller's own
-------------------------------------------------------------------------------

create function private.require_insight_days(days integer)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if days is null or days not in (7, 30, 90) then
    raise exception 'Period must be 7, 30 or 90 days' using errcode = '22023';
  end if;
end;
$$;

-- The four tiles for the last [days] days and the [days] before them. People reached has no earlier figure, and is
-- null until the first hourly roll-up. Visitors who show no name are counted apart; a person who shows no name of
-- their own sees every visitor that way.
create function public.my_insights(days integer)
returns table (
  profile_visits integer, previous_profile_visits integer,
  post_views integer, previous_post_views integer,
  reached integer,
  engagement integer, previous_engagement integer,
  followers_net integer, previous_followers_net integer,
  named_visitors integer, private_visitors integer,
  shows_names boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today date := private.india_today();
  mine_named boolean;
begin
  perform private.require_insight_days(days);
  if me is null then
    raise exception 'Sign in first' using errcode = '42501';
  end if;
  mine_named := private.has_consent(me, 'visit_names');
  return query
    with periods as (
      select
        coalesce(sum(d.profile_visits) filter (where d.day > today - days), 0)::integer as visits,
        coalesce(sum(d.profile_visits) filter (where d.day <= today - days), 0)::integer as prev_visits,
        coalesce(sum(d.post_views) filter (where d.day > today - days), 0)::integer as views,
        coalesce(sum(d.post_views) filter (where d.day <= today - days), 0)::integer as prev_views,
        coalesce(sum(d.likes + d.comments + d.shares) filter (where d.day > today - days), 0)::integer as engagement,
        coalesce(sum(d.likes + d.comments + d.shares) filter (where d.day <= today - days), 0)::integer as prev_engagement,
        coalesce(sum(d.followers_gained - d.followers_lost) filter (where d.day > today - days), 0)::integer as net,
        coalesce(sum(d.followers_gained - d.followers_lost) filter (where d.day <= today - days), 0)::integer as prev_net
      from private.insights_daily d
      where d.person_id = me and d.day > today - 2 * days
    ),
    visitors as (
      select
        count(*) filter (where mine_named and private.has_consent(v.visitor_id, 'visit_names'))::integer as named,
        count(*) filter (where not (mine_named and private.has_consent(v.visitor_id, 'visit_names')))::integer as hidden
      from private.profile_visits v
      join public.profiles p on p.id = v.visitor_id and p.deleted_at is null and p.suspended_at is null
      where v.profile_id = me and v.last_visited_at >= (today - days + 1)::timestamp at time zone 'Asia/Kolkata'
    )
    select pe.visits, pe.prev_visits, pe.views, pe.prev_views,
           (select r.reached from private.insights_reach r where r.person_id = me and r.days = my_insights.days),
           pe.engagement, pe.prev_engagement, pe.net, pe.prev_net, vi.named, vi.hidden, mine_named
    from periods pe, visitors vi;
end;
$$;

-- One row per day of the period, oldest first, for the trend line.
create function public.my_insights_trend(days integer)
returns table (day date, profile_visits integer, post_views integer, engagement integer, followers_net integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today date := private.india_today();
begin
  perform private.require_insight_days(days);
  return query
    select g.on_day, coalesce(d.profile_visits, 0), coalesce(d.post_views, 0),
           coalesce(d.likes + d.comments + d.shares, 0), coalesce(d.followers_gained - d.followers_lost, 0)
    from (select (today - n)::date as on_day from generate_series(0, days - 1) n) g
    left join private.insights_daily d on d.person_id = me and d.day = g.on_day
    order by g.on_day;
end;
$$;

-- The caller's 5 posts from the period that reached the most people. photo is the post's first photo, as stored.
create function public.my_top_posts(days integer)
returns table (
  post_id uuid, body text, photo jsonb, created_at timestamptz,
  views integer, reached integer, likes integer, comments integer, shares integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  perform private.require_insight_days(days);
  return query
    select p.id, p.body, p.photos -> 0, p.created_at, coalesce(t.views, 0), coalesce(t.reached, 0),
           p.like_count, p.comment_count, coalesce(t.shares, 0)
    from public.posts p
    left join private.post_totals t on t.post_id = p.id
    where p.author_id = me and p.hidden_at is null
      and p.created_at >= (private.india_today() - days + 1)::timestamp at time zone 'Asia/Kolkata'
    order by coalesce(t.reached, 0) desc, p.created_at desc
    limit 5;
end;
$$;

-- Who saw the caller's posts in the period, from the hourly roll-up: cities and levels with 5 people or more.
create function public.my_audience(days integer)
returns table (kind text, label text, people integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_insight_days(days);
  return query
    select a.kind, a.label, a.people from private.insights_audience a
    where a.person_id = auth.uid() and a.days = my_audience.days
    order by a.kind, a.people desc, a.label;
end;
$$;

-- One of the caller's own posts.
create function public.post_insights(post uuid)
returns table (
  views integer, reached integer, likes integer, comments integer, shares integer, saves integer,
  boost_views integer, boost_reached integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.posts p where p.id = post and p.author_id = auth.uid()) then
    raise exception 'Not your post' using errcode = '42501';
  end if;
  return query
    select coalesce(t.views, 0), coalesce(t.reached, 0), p.like_count, p.comment_count, coalesce(t.shares, 0),
           coalesce(t.saves, 0),
           (select coalesce(sum(v.views), 0)::integer from public.boosts b join public.boost_views v on v.boost_id = b.id
            where b.post_id = post),
           (select count(*)::integer from public.boosts b join public.boost_views v on v.boost_id = b.id
            where b.post_id = post)
    from public.posts p
    left join private.post_totals t on t.post_id = p.id
    where p.id = post;
end;
$$;

-- Visitors who show their names, newest first, 20 a page; empty for a caller who shows no name of their own.
create function public.profile_visitors(before_at timestamptz default null, before_id uuid default null)
returns table (visitor_id uuid, full_name text, avatar_path text, city text, visited_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or not private.has_consent(me, 'visit_names') then
    return;
  end if;
  return query
    select v.visitor_id, p.full_name, p.avatar_path, p.city, v.last_visited_at
    from private.profile_visits v
    join public.profiles p on p.id = v.visitor_id and p.deleted_at is null and p.suspended_at is null
    where v.profile_id = me
      and (before_at is null or (v.last_visited_at, v.visitor_id) < (before_at, before_id))
      and private.has_consent(v.visitor_id, 'visit_names')
    order by v.last_visited_at desc, v.visitor_id desc
    limit 20;
end;
$$;

revoke execute on function public.my_insights (integer), public.my_insights_trend (integer), public.my_top_posts (integer),
  public.my_audience (integer), public.post_insights (uuid), public.profile_visitors (timestamptz, uuid) from public, anon;
grant execute on function public.my_insights (integer), public.my_insights_trend (integer), public.my_top_posts (integer),
  public.my_audience (integer), public.post_insights (uuid), public.profile_visitors (timestamptz, uuid) to authenticated;
