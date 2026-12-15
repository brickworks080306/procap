-- Step 3 of levels: stories and community groups are open at every level, active invitees pay their inviter once, and the city
-- leaderboard shows only your city's top people, worked out by the background job.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, phone, aud, role)
select ('c1000000-0000-0000-0000-00000000000' || n)::uuid, '94300000000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) as n;
insert into public.profiles (id, full_name, city, confirmed_adult, created_at) values
  ('c1000000-0000-0000-0000-000000000001', 'Asha', 'testcity', true, now() - interval '30 days'),
  ('c1000000-0000-0000-0000-000000000002', 'Ravi', 'testcity', true, now() - interval '10 days'),
  ('c1000000-0000-0000-0000-000000000003', 'Neha', 'testcity', true, now() - interval '2 days'),
  ('c1000000-0000-0000-0000-000000000004', 'Om', 'othertown', true, now() - interval '30 days');

-- Unlocks: since 2026-12-11 everything is open from level 1. Ravi has no points, Asha has 250 (level 2).
insert into public.point_events (user_id, source, source_key, points)
values ('c1000000-0000-0000-0000-000000000001', 'streak_week', 'seed', 250);

set local role authenticated;
set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select lives_ok($$insert into public.stories (id, media_path) values
  ('d1000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000002/d1000000-0000-0000-0000-000000000001.jpg')$$,
  'at level 1, stories are open');
select lives_ok($$select public.create_community_group('Ravi rentals')$$, '... and new community groups');
select is((select array_agg(level order by person_id) from public.people_levels(
    array['c1000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000002']::uuid[])),
  array[2, 1]::smallint[], 'anyone sees people''s levels, for their photo rings; level 1 with no points');
reset role;
update public.profiles set deleted_at = now() where id = 'c1000000-0000-0000-0000-000000000004';
set local role authenticated;
select is((select count(*)::integer from public.people_levels(array['c1000000-0000-0000-0000-000000000004']::uuid[])), 0,
  'a closed account shows no level');
reset role;
update public.profiles set deleted_at = null where id = 'c1000000-0000-0000-0000-000000000004';
set local role authenticated;

set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temp table made on commit drop as select public.create_community_group('Vaishali resale') as id;
select ok((select id from made) is not null, 'Asha makes a community group');

set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select lives_ok(format('select public.join_community_group(%L)', (select id from made)), 'at level 1, joining one is open');
reset role;
select is((select count(*)::integer from public.community_group_members where group_id = (select id from made)), 2,
  'so the group has its creator and Ravi');

-- Team points: Ravi (joined 10 days ago) and Neha (2 days ago) were invited by Asha.
insert into public.invites (invitee_id, inviter_id) values
  ('c1000000-0000-0000-0000-000000000002', 'c1000000-0000-0000-0000-000000000001'),
  ('c1000000-0000-0000-0000-000000000003', 'c1000000-0000-0000-0000-000000000001');
select private.touch_streak('c1000000-0000-0000-0000-000000000003');
select is((select count(*)::integer from public.point_events where source = 'team_member'), 0,
  'an invitee active in their first week does not pay yet');
select private.touch_streak('c1000000-0000-0000-0000-000000000002');
select is((select points from public.point_events where source = 'team_member' and user_id = 'c1000000-0000-0000-0000-000000000001'),
  50, 'still active after a week: the inviter gets 50');
insert into public.point_events (user_id, source, source_key, points)
values ('c1000000-0000-0000-0000-000000000002', 'streak_day', 'another day', 5);
select is((select count(*)::integer from public.point_events where source = 'team_member'), 1, 'once per person');

-- Leaderboard.
insert into public.point_events (user_id, source, source_key, points, created_at)
values ('c1000000-0000-0000-0000-000000000004', 'streak_week', 'old', 900, now() - interval '30 days');
select private.refresh_points_leaderboard();

set local role authenticated;
set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select array_agg(full_name || ':' || points order by place) from public.city_leaderboard(true)),
  array['Asha:300', 'Ravi:10', 'Neha:5'], 'all time: my city only, most points first');
select is((select level from public.city_leaderboard(true) where full_name = 'Asha'), 2::smallint, 'with each level');
set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select is((select count(*)::integer from public.city_leaderboard(false)), 0, 'this week leaves out last month');
select is((select count(*)::integer from public.city_leaderboard(true)), 1, 'all time keeps it');
select throws_ok($$select * from public.points_leaderboard$$, '42501', null, 'the table itself is closed');

select * from finish();
rollback;
