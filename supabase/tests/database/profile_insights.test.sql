-- Profile insights: views, shares and visits count everyone, once a day, never your own, and only what you may see;
-- likes, comments, saves and follows feed the counters; visitor names follow the visit_names switch both ways; the
-- roll-up hides groups under 5 people; nobody reads anyone else's insights or the private tables.
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

-- 1 owner, 2 shows their name on visits, 3 does not, 4 a private account, 5 to 8 more viewers in Jaipur, 9 in Ajmer.
insert into auth.users (id, phone, aud, role)
select ('a1000000-0000-0000-0000-00000000000' || n)::uuid, '946700000' || n, 'authenticated', 'authenticated'
from generate_series(1, 9) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('a1000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, case when n = 9 then 'ajmer' else 'jaipur' end, true
from generate_series(1, 9) n;
update public.profiles set private_account = true where id = 'a1000000-0000-0000-0000-000000000004';
insert into public.consents (user_id, kind, granted, notice_version) values
  ('a1000000-0000-0000-0000-000000000002', 'visit_names', true, '2026-12-15'),
  ('a1000000-0000-0000-0000-000000000003', 'visit_names', false, '2026-12-15');
insert into public.posts (id, author_id, body) values
  ('a1000100-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'Plots on Ajmer Road'),
  ('a1000100-0000-0000-0000-000000000004', 'a1000000-0000-0000-0000-000000000004', 'Private post');

create function pg_temp.as_person(n integer) returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub": "a1000000-0000-0000-0000-00000000000' || n || '", "role": "authenticated"}', true)
$$;
create function pg_temp.totals() returns text language sql security definer as $$
  select coalesce((select views || ' views, ' || reached || ' reached, ' || shares || ' shares, ' || saves || ' saves'
                   from private.post_totals where post_id = 'a1000100-0000-0000-0000-000000000001'), 'none')
$$;
create function pg_temp.owner_day() returns text language sql security definer as $$
  select coalesce((select profile_visits || ' visits, ' || post_views || ' views, ' || likes || ' likes, ' || comments
                   || ' comments, ' || shares || ' shares, +' || followers_gained || ' -' || followers_lost
                   from private.insights_daily where person_id = 'a1000000-0000-0000-0000-000000000001'), 'none')
$$;
grant execute on function pg_temp.totals(), pg_temp.owner_day() to authenticated;

set local role authenticated;

-- Views.
select pg_temp.as_person(2);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001', 'a1000100-0000-0000-0000-000000000001']::uuid[]);
select is(pg_temp.totals(), '1 views, 1 reached, 0 shares, 0 saves', 'a view counts once, even listed twice');
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select is(pg_temp.totals(), '1 views, 1 reached, 0 shares, 0 saves', 'the same person counts once a day');
-- Person 3 never turned on the personalised feed, and still counts.
select pg_temp.as_person(3);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select is(pg_temp.totals(), '2 views, 2 reached, 0 shares, 0 saves', 'everyone counts, whatever their feed choice');
select pg_temp.as_person(1);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select is(pg_temp.totals(), '2 views, 2 reached, 0 shares, 0 saves', 'nobody counts their own views');
select pg_temp.as_person(3);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000004']::uuid[]);
reset role;
select is((select count(*)::integer from private.post_views where post_id = 'a1000100-0000-0000-0000-000000000004'), 0,
  'a private account''s post counts only for people who may see it');
set local role authenticated;
select throws_ok($$select public.count_post_views(array_fill('a1000100-0000-0000-0000-000000000001'::uuid, array[51]))$$,
  '22023', null, 'at most 50 posts a call');

-- Shares: once a day; a person who shares without viewing is reached too.
select public.count_post_share('a1000100-0000-0000-0000-000000000001');
select public.count_post_share('a1000100-0000-0000-0000-000000000001');
select is(pg_temp.totals(), '2 views, 2 reached, 1 shares, 0 saves', 'a share counts once a day');
select pg_temp.as_person(5);
select public.count_post_share('a1000100-0000-0000-0000-000000000001');
select is(pg_temp.totals(), '2 views, 3 reached, 2 shares, 0 saves', 'sharing without viewing reaches a new person');
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select is(pg_temp.totals(), '3 views, 3 reached, 2 shares, 0 saves', 'their later view is not a second person reached');

-- Likes, comments, saves, follows.
insert into public.post_likes (post_id) values ('a1000100-0000-0000-0000-000000000001');
insert into public.post_comments (post_id, body) values ('a1000100-0000-0000-0000-000000000001', 'Nice');
insert into public.saved_posts (post_id) values ('a1000100-0000-0000-0000-000000000001');
select is(pg_temp.totals(), '3 views, 3 reached, 2 shares, 1 saves', 'a save counts');
delete from public.saved_posts where post_id = 'a1000100-0000-0000-0000-000000000001';
select is(pg_temp.totals(), '3 views, 3 reached, 2 shares, 0 saves', 'an unsave takes it back');
insert into public.follows (followee_id) values ('a1000000-0000-0000-0000-000000000001');
delete from public.follows where followee_id = 'a1000000-0000-0000-0000-000000000001';
select pg_temp.as_person(1);
insert into public.post_likes (post_id) values ('a1000100-0000-0000-0000-000000000001');
select is(pg_temp.owner_day(), '0 visits, 3 views, 1 likes, 1 comments, 2 shares, +1 -1',
  'likes, comments, shares and follows feed the day; the owner''s own like does not');

-- Profile visits.
select public.count_profile_visit('a1000000-0000-0000-0000-000000000001');
select pg_temp.as_person(2);
select public.count_profile_visit('a1000000-0000-0000-0000-000000000001');
select public.count_profile_visit('a1000000-0000-0000-0000-000000000001');
select pg_temp.as_person(3);
select public.count_profile_visit('a1000000-0000-0000-0000-000000000001');
select is(pg_temp.owner_day(), '2 visits, 3 views, 1 likes, 1 comments, 2 shares, +1 -1',
  'a visit counts once a day per visitor, never your own');

-- Names, both ways. The owner shows no name yet: every visitor is private to them.
select pg_temp.as_person(1);
select is((select named_visitors || ' named, ' || private_visitors || ' private, ' || shows_names from public.my_insights(7)),
  '0 named, 2 private, false', 'someone who hides their name sees no visitor names');
select is((select count(*)::integer from public.profile_visitors()), 0, 'and their visitor list is empty');
reset role;
insert into public.consents (user_id, kind, granted, notice_version)
values ('a1000000-0000-0000-0000-000000000001', 'visit_names', true, '2026-12-15');
set local role authenticated;
select is((select named_visitors || ' named, ' || private_visitors || ' private, ' || shows_names from public.my_insights(7)),
  '1 named, 1 private, true', 'once they show theirs, they see visitors who show theirs');
select is((select string_agg(full_name, ', ') from public.profile_visitors()), 'Person 2',
  'the list names only visitors who show their name');

-- The tiles.
select is((select profile_visits || ' visits, ' || post_views || ' views, ' || engagement || ' engagement, '
                  || followers_net || ' net, ' || coalesce(reached::text, 'no reach yet') from public.my_insights(7)),
  '2 visits, 3 views, 4 engagement, 0 net, no reach yet', 'the tiles add up the days');
select is((select count(*)::integer from public.my_insights_trend(30)), 30, 'the trend has a row per day');
select is((select reached || ' reached, ' || shares || ' shares' from public.my_top_posts(7)), '3 reached, 2 shares',
  'top posts carry their totals');
select is((select views || ' views, ' || likes || ' likes, ' || comments || ' comments, ' || saves || ' saves'
           from public.post_insights('a1000100-0000-0000-0000-000000000001')),
  '3 views, 2 likes, 1 comments, 0 saves', 'a post''s own insights');
select is((select views || ' views, ' || reactions || ' reactions' from public.post_insights_trend('a1000100-0000-0000-0000-000000000001')),
  '3 views, 4 reactions', 'a post''s day: its views, and likes, comments and shares by others');
select is((select likes || ' likes, ' || comments || ' comments, ' || shares || ' shares' from public.my_insights_trend(7)
           where day = private_today.d), '1 likes, 1 comments, 2 shares', 'the days tell likes, comments and shares apart')
from (select (now() at time zone 'Asia/Kolkata')::date as d) private_today;
select throws_ok($$select public.my_insights(14)$$, '22023', null, 'only 7, 30 or 90 days');

-- Nobody reads anyone else's.
select pg_temp.as_person(2);
select throws_ok($$select * from public.post_insights('a1000100-0000-0000-0000-000000000001')$$, '42501', null,
  'nobody reads insights of someone else''s post');
select throws_ok($$select * from public.post_insights_trend('a1000100-0000-0000-0000-000000000001')$$, '42501', null,
  'nor its days');
select throws_ok($$select * from private.post_daily$$, '42501', null, 'the posts'' days are closed');
select ok(not has_function_privilege('anon', 'public.post_insights_trend(uuid)', 'execute'), 'strangers cannot read a post''s days');
select is((select profile_visits from public.my_insights(7)), 0, 'my_insights is always the caller''s own');
select throws_ok($$select * from private.post_views$$, '42501', null, 'the private tables are closed');
select throws_ok($$select * from private.insights_daily$$, '42501', null, 'the daily counters are closed');
select ok(not has_function_privilege('anon', 'public.count_post_views(uuid[])', 'execute'), 'strangers cannot count views');
select ok(not has_function_privilege('anon', 'public.my_insights(integer)', 'execute'), 'strangers cannot read insights');

-- The roll-up: 6 viewers in Jaipur and 1 in Ajmer.
select pg_temp.as_person(6);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select pg_temp.as_person(7);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select pg_temp.as_person(8);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
select pg_temp.as_person(9);
select public.count_post_views(array['a1000100-0000-0000-0000-000000000001']::uuid[]);
reset role;
select private.refresh_insights_rollup();
select private.refresh_insights_rollup();
set local role authenticated;
select pg_temp.as_person(1);
select is((select reached from public.my_insights(30)), 7, 'people reached comes from the roll-up, sharers included');
select is((select string_agg(label || ' ' || people, ', ') from public.my_audience(30) where kind = 'city'), 'jaipur 6',
  'a city with fewer than 5 people is hidden');
select is((select string_agg(label || ' ' || people, ', ') from public.my_audience(30) where kind = 'level'), '1 7',
  'levels are counted too');
select pg_temp.as_person(2);
select is((select count(*)::integer from public.my_audience(30)), 0, 'nobody reads another person''s audience');

-- A post from 40 days ago shows its last 30 days.
reset role;
update public.posts set created_at = now() - interval '40 days' where id = 'a1000100-0000-0000-0000-000000000001';
set local role authenticated;
select pg_temp.as_person(1);
select is((select count(*)::integer from public.post_insights_trend('a1000100-0000-0000-0000-000000000001')), 30,
  'at most the last 30 days');

select * from finish();
rollback;
