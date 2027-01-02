-- Charts in Insights: each post's days, and likes, comments and shares apart in the person's own days.

-- Each post's day, as counters (India time). [reactions] are likes, comments and shares by other people.
create table private.post_daily (
  post_id uuid not null references public.posts (id) on delete cascade,
  day date not null,
  views integer not null default 0,
  reactions integer not null default 0,
  primary key (post_id, day)
);
alter table private.post_daily enable row level security;
revoke all on private.post_daily from public, anon, authenticated;

create function private.add_post_reaction(post uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.post_daily as d (post_id, day, reactions) values (post, private.india_today(), 1)
  on conflict (post_id, day) do update set reactions = d.reactions + 1;
$$;
revoke execute on function private.add_post_reaction (uuid) from public, anon, authenticated;

-- The counting functions as before, now also filling the post's day.
create or replace function public.count_post_views(post_ids uuid[])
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
  ),
  days as (
    insert into private.post_daily as d (post_id, day, views)
    select c.post_id, today, 1 from counted c
    on conflict (post_id, day) do update set views = d.views + 1
  )
  insert into private.insights_daily as d (person_id, day, post_views)
  select s.author_id, today, count(*) from counted c join seen s on s.id = c.post_id group by s.author_id
  on conflict (person_id, day) do update set post_views = d.post_views + excluded.post_views;
end;
$$;

create or replace function public.count_post_share(post uuid)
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
  perform private.add_post_reaction(post);
end;
$$;

create or replace function private.insights_on_like()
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
    perform private.add_post_reaction(new.post_id);
  end if;
  return null;
end;
$$;

create or replace function private.insights_on_comment()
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
    perform private.add_post_reaction(new.post_id);
  end if;
  return null;
end;
$$;

-- One row per day of the period, oldest first. A new result shape needs a new function.
drop function public.my_insights_trend (integer);
create function public.my_insights_trend(days integer)
returns table (
  day date, profile_visits integer, post_views integer, engagement integer, followers_net integer,
  likes integer, comments integer, shares integer
)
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
           coalesce(d.likes + d.comments + d.shares, 0), coalesce(d.followers_gained - d.followers_lost, 0),
           coalesce(d.likes, 0), coalesce(d.comments, 0), coalesce(d.shares, 0)
    from (select (today - n)::date as on_day from generate_series(0, days - 1) n) g
    left join private.insights_daily d on d.person_id = me and d.day = g.on_day
    order by g.on_day;
end;
$$;

-- One of the caller's own posts, day by day since it was posted, at most the last 30 days, oldest first.
create function public.post_insights_trend(post uuid)
returns table (day date, views integer, reactions integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  today date := private.india_today();
  posted date;
begin
  select (p.created_at at time zone 'Asia/Kolkata')::date into posted
  from public.posts p where p.id = post and p.author_id = auth.uid();
  if posted is null then
    raise exception 'Not your post' using errcode = '42501';
  end if;
  return query
    select g.on_day, coalesce(d.views, 0), coalesce(d.reactions, 0)
    from (select (today - n)::date as on_day from generate_series(0, least(today - posted, 29)) n) g
    left join private.post_daily d on d.post_id = post and d.day = g.on_day
    order by g.on_day;
end;
$$;

revoke execute on function public.my_insights_trend (integer), public.post_insights_trend (uuid) from public, anon;
grant execute on function public.my_insights_trend (integer), public.post_insights_trend (uuid) to authenticated;
