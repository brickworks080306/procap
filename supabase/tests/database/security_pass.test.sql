-- Security pass (2026-12-17): profile photo paths stay in the person's own folder; a verifier cannot approve their own
-- company; a late group member cannot open older chat files; visitors cannot look people up; uploads are capped.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

-- 1 member since the start, 2 joined the group later, 3 verifier.
insert into auth.users (id, phone, aud, role)
select ('5ec00000-0000-0000-0000-00000000000' || n)::uuid, '945500000' || n, 'authenticated', 'authenticated'
from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('5ec00000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('5ec00000-0000-0000-0000-000000000002', 'Late', 'jaipur', true),
  ('5ec00000-0000-0000-0000-000000000003', 'Verifier', 'jaipur', true);
insert into public.staff_members (user_id, role) values ('5ec00000-0000-0000-0000-000000000003', 'verifier');

create function pg_temp.act_as(person int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '5ec00000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;

-- A group with one photo sent before person 2 joined and one after.
insert into public.conversations (id, kind, title, created_by)
values ('5ec0c000-0000-0000-0000-000000000001', 'group', 'Team', '5ec00000-0000-0000-0000-000000000001');
insert into public.conversation_members (conversation_id, user_id, joined_at) values
  ('5ec0c000-0000-0000-0000-000000000001', '5ec00000-0000-0000-0000-000000000001', now() - interval '2 hours'),
  ('5ec0c000-0000-0000-0000-000000000001', '5ec00000-0000-0000-0000-000000000002', now() - interval '30 minutes');
insert into public.messages (id, conversation_id, sender_id, kind, media_path, media_width, media_height, created_at) values
  ('5ec0a000-0000-0000-0000-000000000001', '5ec0c000-0000-0000-0000-000000000001', '5ec00000-0000-0000-0000-000000000001',
   'photo', '5ec0c000-0000-0000-0000-000000000001/5ec0a000-0000-0000-0000-000000000001.jpg', 10, 10, now() - interval '1 hour'),
  ('5ec0a000-0000-0000-0000-000000000002', '5ec0c000-0000-0000-0000-000000000001', '5ec00000-0000-0000-0000-000000000001',
   'photo', '5ec0c000-0000-0000-0000-000000000001/5ec0a000-0000-0000-0000-000000000002.jpg', 10, 10, now() - interval '10 minutes');
insert into storage.objects (bucket_id, name) values
  ('chat-media', '5ec0c000-0000-0000-0000-000000000001/5ec0a000-0000-0000-0000-000000000001.jpg'),
  ('chat-media', '5ec0c000-0000-0000-0000-000000000001/5ec0a000-0000-0000-0000-000000000002.jpg');

set local role authenticated;

select pg_temp.act_as(1);
select throws_ok(
  $$update public.profiles set avatar_path = '5ec00000-0000-0000-0000-000000000001/../../event-archive/events/x.gz'
    where id = '5ec00000-0000-0000-0000-000000000001'$$,
  '23514', null, 'a profile photo path cannot climb out of the person''s folder');
select throws_ok(
  $$update public.profiles set avatar_path = '5ec00000-0000-0000-0000-000000000001/a/b.jpg'
    where id = '5ec00000-0000-0000-0000-000000000001'$$,
  '23514', null, '... or reach into a sub-folder');
select lives_ok(
  $$update public.profiles set avatar_path = '5ec00000-0000-0000-0000-000000000001/avatar'
    where id = '5ec00000-0000-0000-0000-000000000001'$$,
  'the app''s own photo path still works');

select is((select count(*) from storage.objects where bucket_id = 'chat-media'), 2::bigint,
  'a member since the start opens both chat photos');
select pg_temp.act_as(2);
select results_eq(
  $$select name from storage.objects where bucket_id = 'chat-media'$$,
  $$values ('5ec0c000-0000-0000-0000-000000000001/5ec0a000-0000-0000-0000-000000000002.jpg')$$,
  'someone who joined later opens only the photo sent since they joined');

-- A verifier applies for a company and tries to approve it themselves.
select pg_temp.act_as(3);
insert into storage.objects (bucket_id, name) values ('business-documents', '5ec00000-0000-0000-0000-000000000003/rera.jpg');
create temporary table own on commit drop as
  select public.submit_business_application('Self Homes Pvt Ltd', 'jaipur', '08QWERT9876K1Z3', 'RAJ/P/2019/1234',
    '5ec00000-0000-0000-0000-000000000003/rera.jpg', 'Plot 12, Tonk Road, Jaipur 302018', null, 'Self', '9876543210',
    'self@example.com') as id;
select throws_ok(
  format('select public.review_business_application(%s, true)', (select id from own)),
  '42501', 'admin_needed', 'a verifier cannot approve their own company');

-- Upload cap: 25 tour files a day.
select pg_temp.act_as(1);
insert into storage.objects (bucket_id, name)
select 'tours', '5ec00000-0000-0000-0000-000000000001/v' || n || '.mp4' from generate_series(1, 25) n;
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('tours', '5ec00000-0000-0000-0000-000000000001/v26.mp4')$$,
  '42501', null, 'the 26th tour file in a day is refused');
select pg_temp.act_as(2);
select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('tours', '5ec00000-0000-0000-0000-000000000002/v1.mp4')$$,
  'another person''s uploads are counted separately');

-- Visitors who are not signed in.
reset role;
select ok(not has_function_privilege('anon', 'public.people_levels(uuid[])', 'execute'),
  'a visitor cannot look up whether an id is a live account');
select ok(not has_function_privilege('anon', 'public.team_members(uuid, timestamptz, uuid)', 'execute'),
  '... or call the team functions');

select * from finish();
rollback;
