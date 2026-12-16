-- Stories: followers see a live story and can watch it again; the first look marks it seen; strangers see nothing;
-- it leaves the row after 24 hours and its photo can no longer be fetched.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

-- Asha (1) posts; Ravi (2) follows her; Meena (3) does not.
insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9330000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('a0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true),
  ('a0000000-0000-0000-0000-000000000003', 'Meena', 'jaipur', true);
-- Stories and community groups need level 2 (Bronze); these people have it.
insert into public.point_events (user_id, source, source_key, points)
  select id, 'streak_week', 'test: reach Bronze', 200 from public.profiles where created_at >= now();
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$insert into public.stories (id, media_path) values ('c0000000-0000-0000-0000-000000000001',
  'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg')$$, 'Asha posts a story into her folder');
select throws_ok($$insert into public.stories (id, media_path) values ('c0000000-0000-0000-0000-000000000002',
  'a0000000-0000-0000-0000-000000000003/c0000000-0000-0000-0000-000000000002.jpg')$$, '42501', null,
  'nobody posts into someone else''s folder');
select throws_ok($$insert into public.stories (id, media_path, expires_at) values ('c0000000-0000-0000-0000-000000000003',
  'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000003.jpg', now() + interval '3 days')$$, '42501', null,
  'nobody makes a story last longer than 24 hours');
select lives_ok($$insert into public.stories (id, media_path) values ('c0000000-0000-0000-0000-000000000004',
  'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000004.mp4')$$, 'Asha posts a video story too');
delete from public.stories where id = 'c0000000-0000-0000-0000-000000000004';
select results_eq($$select author_name, seen from public.stories_row()$$, $$values ('Asha'::text, true)$$,
  'the author sees her own story, already seen');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select author_name, seen from public.stories_row()$$, $$values ('Asha'::text, false)$$,
  'a follower sees it, not yet seen');
select ok(private.can_fetch_story_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'and may fetch its photo');
select lives_ok($$insert into public.story_views (story_id) values ('c0000000-0000-0000-0000-000000000001')$$, 'watching marks it');
select results_eq($$select seen from public.stories_row()$$, $$values (true)$$, 'the row shows it as seen');
select ok(private.can_fetch_story_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'and it can be watched again');

select is((select view_count from public.stories_row()), 0, 'a viewer does not see how many others viewed');
select is((select count(*) from public.story_views), 1::bigint, 'a viewer sees only their own view');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*) from public.story_views), 1::bigint, 'the author sees who viewed');
select is((select view_count from public.stories_row()), 1, 'and how many');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select count(*) from public.stories), 0::bigint, 'someone who does not follow sees no stories');
select throws_ok($$insert into public.story_views (story_id) values ('c0000000-0000-0000-0000-000000000001')$$, '42501', null,
  'and cannot mark one as seen');

-- A day later the story is gone for followers.
reset role;
update public.stories set created_at = now() - interval '25 hours', expires_at = now() - interval '1 hour';
set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.stories_row()), 0::bigint, 'an expired story leaves the row');
select ok(not private.can_fetch_story_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'and its photo can no longer be fetched');
reset role;

select is((select allowed_mime_types from storage.buckets where id = 'stories'), array['image/jpeg', 'video/mp4'],
  'the stories bucket takes photos and videos, nothing else');
select * from finish();
rollback;
