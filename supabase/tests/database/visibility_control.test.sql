-- Visibility control (docs/plans/visibility-control-plan.md): only admins and moderators set a person's, company's,
-- team's or group's level; every change is logged; a post takes its company's level, else its author's own, else
-- the nearest team leader's; each level moves posts and tours a day in the feeds and doubles or halves a group's
-- weight on the Groups page; nobody else can read the levels.
begin;
create extension if not exists pgtap with schema extensions;
select plan(29);

-- 01 admin, 02 moderator, 03 verifier, 04 viewer (personalised feed), 05 viewer (newest first), 06 A, 07 B, 08 C,
-- 09 team leader L, 10 M under L, 11 N under M.
insert into auth.users (id, phone, aud, role)
select ('b0059000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '948000' || lpad(n::text, 4, '0'),
  'authenticated', 'authenticated'
from generate_series(1, 11) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('b0059000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Vis Person ' || lpad(n::text, 2, '0'),
  'jaipur', true
from generate_series(1, 11) n;
insert into public.staff_members (user_id, role) values
  ('b0059000-0000-0000-0000-000000000001', 'admin'),
  ('b0059000-0000-0000-0000-000000000002', 'moderator'),
  ('b0059000-0000-0000-0000-000000000003', 'verifier');
insert into public.consents (user_id, kind, granted, notice_version)
  values ('b0059000-0000-0000-0000-000000000004', 'personalised_feed', true, '2026-11-14');
insert into public.companies (id, name, city) values ('b0059100-0000-0000-0000-000000000001', 'Vis Homes', 'jaipur');
insert into public.company_members (company_id, user_id, role)
  values ('b0059100-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000007', 'editor');
insert into public.team_links (leader_id, member_id, accepted_at) values
  ('b0059000-0000-0000-0000-000000000009', 'b0059000-0000-0000-0000-000000000010', now()),
  ('b0059000-0000-0000-0000-000000000010', 'b0059000-0000-0000-0000-000000000011', now());

-- Other content in the database would compete with these for the feeds' pages.
update public.posts set hidden_at = now(), hidden_reason = 'held' where hidden_at is null;
delete from public.tours;
insert into public.posts (id, author_id, body, company_id, created_at) values
  ('b0059200-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000006', 'A post', null, now()),
  ('b0059200-0000-0000-0000-000000000002', 'b0059000-0000-0000-0000-000000000007', 'B post', null, now()),
  ('b0059200-0000-0000-0000-000000000003', 'b0059000-0000-0000-0000-000000000008', 'C post', null, now()),
  ('b0059200-0000-0000-0000-000000000004', 'b0059000-0000-0000-0000-000000000007', 'Company post', 'b0059100-0000-0000-0000-000000000001', now()),
  ('b0059200-0000-0000-0000-000000000005', 'b0059000-0000-0000-0000-000000000010', 'M post', null, now()),
  ('b0059200-0000-0000-0000-000000000006', 'b0059000-0000-0000-0000-000000000011', 'N post', null, now()),
  ('b0059200-0000-0000-0000-000000000007', 'b0059000-0000-0000-0000-000000000009', 'L post', null, now()),
  ('b0059200-0000-0000-0000-000000000008', 'b0059000-0000-0000-0000-000000000005', 'Older post', null, now() - interval '1 day');
insert into public.tours (id, author_id, video_path) values
  ('b0059300-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000006', 'b0059000/a.mp4'),
  ('b0059300-0000-0000-0000-000000000002', 'b0059000-0000-0000-0000-000000000007', 'b0059000/b.mp4'),
  ('b0059300-0000-0000-0000-000000000003', 'b0059000-0000-0000-0000-000000000008', 'b0059000/c.mp4');
insert into public.community_groups (id, name, city, created_by) values
  ('b0059400-0000-0000-0000-000000000001', 'Big quiet group', 'vistest', 'b0059000-0000-0000-0000-000000000006'),
  ('b0059400-0000-0000-0000-000000000002', 'Middle group', 'vistest', 'b0059000-0000-0000-0000-000000000006'),
  ('b0059400-0000-0000-0000-000000000003', 'Small raised group', 'vistest', 'b0059000-0000-0000-0000-000000000006');
update public.community_groups set member_count = case id
    when 'b0059400-0000-0000-0000-000000000001' then 10 when 'b0059400-0000-0000-0000-000000000002' then 4 else 3 end
  where city = 'vistest';

-- The feeds' random exploration bonus (2 points), worked out here because viewers cannot call it.
create temp table picks as
select s.id, case when private.explore_pick('b0059000-0000-0000-0000-000000000004', s.id, now()::date) then 2 else 0 end as bonus
from (values ('b0059200-0000-0000-0000-000000000001'::uuid), ('b0059200-0000-0000-0000-000000000002'),
             ('b0059200-0000-0000-0000-000000000003'), ('b0059300-0000-0000-0000-000000000001'),
             ('b0059300-0000-0000-0000-000000000002')) s (id);
grant select on picks to authenticated;

-- Who may set levels, and the checks on what they send.
select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
set local role authenticated;
select throws_ok($t$select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, 'Top builder')$t$,
  '42501', null, 'people who are not staff cannot set levels');
select throws_ok($t$select * from private.visibility_levels$t$, '42501', null, 'nobody in the app reads the levels');
select throws_ok($t$select * from public.visibility_list('person')$t$, '42501', null, 'people who are not staff cannot list levels');

select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000003", "role": "authenticated"}', true);
select throws_ok($t$select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, 'Top builder')$t$,
  '42501', null, 'verifiers cannot set levels');

select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
select throws_ok($t$select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, ' a ')$t$,
  '22023', null, 'a reason is required');
select throws_ok($t$select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 6::smallint, 'Top builder')$t$,
  '22023', null, 'levels run from 1 to 5');
select throws_ok($t$select * from public.set_visibility_level('person', array(select gen_random_uuid() from generate_series(1, 101)), 5::smallint, 'Top builder')$t$,
  '22023', null, 'at most 100 at once');
select throws_ok($t$select * from public.set_visibility_level('post', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, 'Top builder')$t$,
  '22023', null, 'only people, companies, teams and groups');
select throws_ok($t$select * from public.set_visibility_level('person', array['b0059100-0000-0000-0000-000000000001'::uuid], 5::smallint, 'Top builder')$t$,
  'P0002', null, 'the person must exist');
select results_eq($t$select subject_id, old_level from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, 'Top builder')$t$,
  $t$values ('b0059000-0000-0000-0000-000000000006'::uuid, 3::smallint)$t$,
  'a moderator raises a person, and learns the old level for undo');
select is((select count(*)::int from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 5::smallint, 'Top builder')),
  0, 'setting the same level again changes nothing');

select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
select lives_ok($t$
  select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000008'::uuid], 1::smallint, 'Spam');
  select * from public.set_visibility_level('team', array['b0059000-0000-0000-0000-000000000009'::uuid], 1::smallint, 'Spam team');
  select * from public.set_visibility_level('company', array['b0059100-0000-0000-0000-000000000001'::uuid], 4::smallint, 'Partner');
  select * from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000010'::uuid], 4::smallint, 'Helpful');
  select * from public.set_visibility_level('group', array['b0059400-0000-0000-0000-000000000001'::uuid], 1::smallint, 'Quiet');
  select * from public.set_visibility_level('group', array['b0059400-0000-0000-0000-000000000003'::uuid], 5::smallint, 'Active');
$t$, 'an admin sets people, a team, a company and groups');

-- The background job works out each person's and each post's level.
reset role;
select private.refresh_visibility();
select results_eq($t$select person_id, level::int from private.author_levels where person_id::text like 'b0059000%' order by person_id$t$,
  $t$values ('b0059000-0000-0000-0000-000000000006'::uuid, 5), ('b0059000-0000-0000-0000-000000000008', 1),
            ('b0059000-0000-0000-0000-000000000010', 4), ('b0059000-0000-0000-0000-000000000011', 1)$t$,
  'own level first, then the nearest team leader''s; a leader''s team level is not their own');
select results_eq($t$select post_id, level::int from private.post_levels where post_id::text like 'b0059200%' order by post_id$t$,
  $t$values ('b0059200-0000-0000-0000-000000000001'::uuid, 5), ('b0059200-0000-0000-0000-000000000003', 1),
            ('b0059200-0000-0000-0000-000000000004', 4), ('b0059200-0000-0000-0000-000000000005', 4),
            ('b0059200-0000-0000-0000-000000000006', 1)$t$,
  'a company post takes the company''s level, other posts their author''s');
select is((select ranked_at from private.post_levels where post_id = 'b0059200-0000-0000-0000-000000000001'),
  now() + interval '2 days', 'a Level 5 post ranks as if 2 days newer');
insert into public.posts (id, author_id, body)
  values ('b0059200-0000-0000-0000-000000000009', 'b0059000-0000-0000-0000-000000000006', 'A second post');
select is((select level from private.post_levels where post_id = 'b0059200-0000-0000-0000-000000000009'),
  5::smallint, 'a new post takes its level at once');

-- The feeds.
select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
set local role authenticated;
select is((select score from public.ranked_feed() where post_id = 'b0059200-0000-0000-0000-000000000001')
        - (select score from public.ranked_feed() where post_id = 'b0059200-0000-0000-0000-000000000002'),
  (4 + (select bonus from picks where id = 'b0059200-0000-0000-0000-000000000001')
      - (select bonus from picks where id = 'b0059200-0000-0000-0000-000000000002'))::numeric,
  'in the Home feed a Level 5 post scores 4 points (2 days) above an equal Level 3 post');
select is((select score from public.ranked_feed() where post_id = 'b0059200-0000-0000-0000-000000000003')
        - (select score from public.ranked_feed() where post_id = 'b0059200-0000-0000-0000-000000000002'),
  (-4 + (select bonus from picks where id = 'b0059200-0000-0000-0000-000000000003')
       - (select bonus from picks where id = 'b0059200-0000-0000-0000-000000000002'))::numeric,
  'and a Level 1 post 4 points below, still in the feed');
select is((select score from public.ranked_tours() where tour_id = 'b0059300-0000-0000-0000-000000000001')
        - (select score from public.ranked_tours() where tour_id = 'b0059300-0000-0000-0000-000000000002'),
  (1 + (select bonus from picks where id = 'b0059300-0000-0000-0000-000000000001')
      - (select bonus from picks where id = 'b0059300-0000-0000-0000-000000000002'))::numeric,
  'in Tours a Level 5 tour scores 1 point (2 days) above an equal Level 3 tour');

select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000005", "role": "authenticated"}', true);
select results_eq($t$select post_id from public.ranked_feed()$t$,
  $t$values ('b0059200-0000-0000-0000-000000000009'::uuid), ('b0059200-0000-0000-0000-000000000001'),
            ('b0059200-0000-0000-0000-000000000005'), ('b0059200-0000-0000-0000-000000000004'),
            ('b0059200-0000-0000-0000-000000000007'), ('b0059200-0000-0000-0000-000000000002'),
            ('b0059200-0000-0000-0000-000000000008'), ('b0059200-0000-0000-0000-000000000006'),
            ('b0059200-0000-0000-0000-000000000003')$t$,
  'the newest-first feed moves each post a day per level');
select results_eq($t$select f.post_id from public.ranked_feed() first_page
    cross join lateral (select * from public.ranked_feed(first_page.scored_as_of, first_page.score, first_page.post_id)) f
    where first_page.post_id = 'b0059200-0000-0000-0000-000000000004'$t$,
  $t$values ('b0059200-0000-0000-0000-000000000007'::uuid), ('b0059200-0000-0000-0000-000000000002'),
            ('b0059200-0000-0000-0000-000000000008'), ('b0059200-0000-0000-0000-000000000006'),
            ('b0059200-0000-0000-0000-000000000003')$t$,
  'and its next page carries on after the cursor');
select results_eq($t$select tour_id from public.ranked_tours()$t$,
  $t$values ('b0059300-0000-0000-0000-000000000001'::uuid), ('b0059300-0000-0000-0000-000000000002'),
            ('b0059300-0000-0000-0000-000000000003')$t$,
  'newest-first Tours move a day per level too');

-- The Groups page: weight = members × 2 per level above 3, ÷ 2 per level below.
select results_eq($t$select id from public.city_groups('vistest')$t$,
  $t$values ('b0059400-0000-0000-0000-000000000003'::uuid), ('b0059400-0000-0000-0000-000000000002'),
            ('b0059400-0000-0000-0000-000000000001')$t$,
  'a Level 5 group of 3 (weight 12) comes before a Level 3 group of 4 and a Level 1 group of 10 (2.5)');
select results_eq($t$select id from public.city_groups('vistest', 'b0059400-0000-0000-0000-000000000003')$t$,
  $t$values ('b0059400-0000-0000-0000-000000000002'::uuid), ('b0059400-0000-0000-0000-000000000001')$t$,
  'the next page carries on after the last group');

-- Staff lists.
select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
select results_eq($t$select subject_id, level::int from public.visibility_list('person') where subject_id::text like 'b0059000%' order by subject_id$t$,
  $t$values ('b0059000-0000-0000-0000-000000000006'::uuid, 5), ('b0059000-0000-0000-0000-000000000008', 1),
            ('b0059000-0000-0000-0000-000000000010', 4)$t$,
  'moderators list the people not at Level 3');
select results_eq($t$select new_level, reason, changed_by_name from public.visibility_history('person', 'b0059000-0000-0000-0000-000000000006')$t$,
  $t$values (5::smallint, 'Top builder', 'Vis Person 02')$t$,
  'and see who changed a level, to what and why');
select results_eq($t$select subject_id, level from public.visibility_search('person', 'Vis Person 06')$t$,
  $t$values ('b0059000-0000-0000-0000-000000000006'::uuid, 5::smallint)$t$,
  'and find people by name with their level');

-- Back to Level 3.
select results_eq($t$select subject_id, old_level from public.set_visibility_level('person', array['b0059000-0000-0000-0000-000000000006'::uuid], 3::smallint, 'Undo')$t$,
  $t$values ('b0059000-0000-0000-0000-000000000006'::uuid, 5::smallint)$t$,
  'a level goes back to 3');
reset role;
select private.refresh_visibility();
select is((select count(*)::int from private.post_levels where post_id = 'b0059200-0000-0000-0000-000000000001'), 0,
  'and its posts rank normally again');

select * from finish();
rollback;
