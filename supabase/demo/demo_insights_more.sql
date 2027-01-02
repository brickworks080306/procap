-- Demo project only, after demo_bulk.sql and demo_profiles.sql: a busy Insights screen for the demo login
-- (+91 99999 00001). Made-up people (ids d5) saw the popular posts, most of them in the first days, and the daily
-- counts are added up from that. Then, until the demo is over, an hourly job lets a few more of them look, so today is
-- never empty. Only the demo login's own numbers change. Running it again adds nothing twice, and restarts the 48 hours.
-- Stop the job early with: select cron.unschedule('demo-insights-turn');
begin;
create or replace function demo.chance(seed text) returns double precision language sql immutable set search_path = ''
  as $$ select (pg_catalog.hashtextextended(seed, 7) & 1048575) / 1048576.0 $$;

-- Adds up the demo login's totals and days from who saw the posts.
create or replace function demo.add_up_insights(me uuid) returns void language plpgsql set search_path = '' as $$
begin
  insert into private.post_totals (post_id, views, reached, shares, saves)
  select p.id, sum(v.views), count(*), count(*) / 45, count(*) / 32
  from public.posts p join private.post_views v on v.post_id = p.id
  where p.author_id = me and p.like_count >= 50
  group by p.id
  on conflict (post_id) do update set views = excluded.views, reached = excluded.reached,
    shares = excluded.shares, saves = greatest(private.post_totals.saves, excluded.saves);

  create temporary table post_days on commit drop as
  select p.id as post_id, v.last_seen_on as day, sum(v.views)::integer as views,
         sum(v.views)::numeric / t.views as part, p.like_count, p.comment_count, t.shares
  from public.posts p
  join private.post_totals t on t.post_id = p.id
  join private.post_views v on v.post_id = p.id and v.last_seen_on is not null
  where p.author_id = me and p.like_count >= 50
  group by p.id, v.last_seen_on, t.views, t.shares;

  insert into private.post_daily (post_id, day, views, reactions)
  select d.post_id, d.day, d.views, round(d.part * (d.like_count + d.comment_count + d.shares)) from post_days d
  on conflict (post_id, day) do update set views = excluded.views, reactions = excluded.reactions;

  insert into private.insights_daily as i
    (person_id, day, profile_visits, post_views, likes, comments, shares, followers_gained, followers_lost)
  select me, d.day, round(sum(d.views) / 22.0), sum(d.views), round(sum(d.part * d.like_count)),
         round(sum(d.part * d.comment_count)), round(sum(d.part * d.shares)), round(sum(d.views) / 70.0),
         (sum(d.views) % 3)
  from post_days d
  group by d.day
  on conflict (person_id, day) do update set
    profile_visits = greatest(i.profile_visits, excluded.profile_visits),
    post_views = greatest(i.post_views, excluded.post_views),
    likes = greatest(i.likes, excluded.likes), comments = greatest(i.comments, excluded.comments),
    shares = greatest(i.shares, excluded.shares),
    followers_gained = greatest(i.followers_gained, excluded.followers_gained),
    followers_lost = greatest(i.followers_lost, excluded.followers_lost);
  drop table post_days;
end;
$$;

-- About 30 more made-up people see each of the six newest popular posts, and three visit the profile.
create or replace function demo.insights_turn(until timestamptz) returns void language plpgsql set search_path = '' as $$
declare
  me uuid := (select id from auth.users where phone = '919999900001');
begin
  if now() >= until then
    perform cron.unschedule('demo-insights-turn');
    return;
  end if;
  insert into private.post_views (post_id, viewer_id, views, last_seen_on)
  select p.id, who.id, 1, private.india_today()
  from (select id from public.posts where author_id = me and like_count >= 50 and hidden_at is null
        order by created_at desc limit 6) p
  cross join lateral (
    select pr.id from public.profiles pr
    where pr.id::text like 'd5000000-%'
      and not exists (select 1 from private.post_views v where v.post_id = p.id and v.viewer_id = pr.id)
    order by demo.chance(pr.id::text || p.id::text || now()::text) limit 20 + floor(random() * 25)
  ) who
  on conflict do nothing;
  insert into private.profile_visits as v (profile_id, visitor_id)
  select me, id from public.profiles where id::text like 'd5000000-%' order by demo.chance(id::text || now()::text) limit 3
  on conflict (profile_id, visitor_id) do update set visits = v.visits + 1, last_visited_at = now();
  perform demo.add_up_insights(me);
end;
$$;
revoke all on function demo.chance(text), demo.add_up_insights(uuid), demo.insights_turn(timestamptz)
  from public, anon, authenticated;

do $$
declare
  me uuid := (select id from auth.users where phone = '919999900001');
  today date := private.india_today();
begin
  if me is null then
    raise exception 'Demo login not found';
  end if;
  -- Five to nine people saw a post for each one who liked it; most came in its first days.
  insert into private.post_views (post_id, viewer_id, views, last_seen_on, last_shared_on)
  select seen.post_id, seen.viewer_id, seen.views, seen.day, case when seen.shared then seen.day end
  from (
    select p.id as post_id, pr.id as viewer_id,
           1 + (demo.chance('again' || pr.id || p.id) < 0.3)::integer as views,
           (p.created_at at time zone 'Asia/Kolkata')::date
             + floor(-ln(1 - demo.chance('day' || pr.id || p.id)) * 3.2)::integer as day,
           demo.chance('share' || pr.id || p.id) < 0.022 as shared,
           row_number() over (partition by p.id order by demo.chance('who' || pr.id || p.id)) as place,
           p.like_count * (5 + 4 * demo.chance('reach' || p.id)) as reach
    from public.posts p cross join public.profiles pr
    where p.author_id = me and p.like_count >= 50 and p.hidden_at is null and pr.id::text like 'd5000000-%'
  ) seen
  where seen.place <= seen.reach and seen.day <= today
  on conflict (post_id, viewer_id) do nothing;

  -- 240 visitors over two weeks, 30 of them with their names showing.
  insert into private.profile_visits (profile_id, visitor_id, visits, last_visited_at)
  select me, id, 1 + floor(demo.chance('visits' || id) * 3)::integer, now() - demo.chance('visited' || id) * interval '14 days'
  from public.profiles where id::text like 'd5000000-%' order by demo.chance('visitor' || id) limit 240
  on conflict (profile_id, visitor_id) do nothing;
  insert into public.consents (user_id, kind, granted, notice_version)
  select id, 'visit_names', true, '2026-12-15'
  from (select id from public.profiles where id::text like 'd5000000-%' order by demo.chance('visitor' || id) limit 30) named
  where not private.has_consent(id, 'visit_names');

  perform demo.add_up_insights(me);
end
$$;
select private.refresh_insights_rollup();
select cron.schedule('demo-insights-turn', '5 * * * *', format('select demo.insights_turn(%L)', now() + interval '48 hours'));
commit;
