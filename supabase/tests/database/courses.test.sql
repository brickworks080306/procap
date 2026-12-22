-- Courses: only Platinum members submit them, with every file uploaded first; each waits for a moderator; nobody but
-- the creator and moderators sees a course, its lessons or its files until it is approved; after approval everyone
-- sees it and its cover, and plays its lessons only when it is free; a removed course takes its files with it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

-- 1 Platinum creator, 2 Bronze member, 3 viewer, 4 moderator.
insert into auth.users (id, phone, aud, role)
select ('c0e50000-0000-0000-0000-00000000000' || n)::uuid, '947100000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('c0e50000-0000-0000-0000-000000000001', 'Creator', 'jaipur', true),
  ('c0e50000-0000-0000-0000-000000000002', 'Bronze', 'jaipur', true),
  ('c0e50000-0000-0000-0000-000000000003', 'Viewer', 'jaipur', true),
  ('c0e50000-0000-0000-0000-000000000004', 'Moderator', 'jaipur', true);
insert into public.point_events (user_id, source, source_key, points) values
  ('c0e50000-0000-0000-0000-000000000001', 'streak_week', 'test: reach Platinum', 4000),
  ('c0e50000-0000-0000-0000-000000000002', 'streak_week', 'test: reach Bronze', 200),
  ('c0e50000-0000-0000-0000-000000000004', 'streak_week', 'test: reach Platinum', 4000);
insert into public.staff_members (user_id, role) values ('c0e50000-0000-0000-0000-000000000004', 'moderator');
delete from public.storage_cleanup_queue;

create function pg_temp.act_as(person integer) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'c0e50000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;
grant execute on function pg_temp.act_as(integer) to authenticated;

-- The course c0e51…1 with a cover and two lessons, uploaded by the creator.
insert into storage.objects (bucket_id, name) values
  ('course-files', 'c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/cover.jpg'),
  ('course-files', 'c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/lesson-1.mp4'),
  ('course-files', 'c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/lesson-2.mp4');

set local role authenticated;

-- Submitting.
select pg_temp.act_as(2);
select throws_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000009', 'RERA basics', 'Learn it', 9900, '[{"title": "One", "duration_ms": 30000}]')$$,
  '42501', 'level_too_low', 'below Platinum nobody submits a course');
select pg_temp.act_as(1);
select throws_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000009', 'RERA basics', 'Learn it', 9900, '[{"title": "One", "duration_ms": 30000}]')$$,
  '22023', 'files_missing', 'a course whose files are not uploaded is refused');
select throws_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000001', 'RERA basics', 'Learn it', 9900, '[]')$$,
  '22023', 'lessons_needed', 'a course needs at least one lesson');
select throws_ok($$insert into public.courses (id, title, description, price_paise, status) values
    ('c0e51000-0000-0000-0000-000000000008', 'Sneaky', 'Approved by myself', 0, 'approved')$$,
  '42501', null, 'nobody writes a course directly, so nobody skips review');
select throws_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000001', 'RERA basics', 'Learn it', 9900,
    '[{"title": "What RERA is", "duration_ms": 45000}, {"title": "Checking a project", "duration_ms": 302000}]')$$,
  '23514', null, 'a lesson may not run over 5 minutes');
select lives_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000001', '  RERA basics  ', 'Everything a new associate needs', 9900,
    '[{"title": "What RERA is", "duration_ms": 45000}, {"title": "Checking a project", "duration_ms": 300000}]')$$,
  'a Platinum member submits a course once its files are up, lessons up to 5 minutes');
select results_eq($$select status, title, price_paise from public.courses$$,
  $$values ('pending'::text, 'RERA basics'::text, 9900)$$, 'it waits for review, and the creator sees it');
select results_eq($$select position::integer, title from public.course_lessons order by position$$,
  $$values (1, 'What RERA is'::text), (2, 'Checking a project'::text)$$, 'its lessons keep their order');
select throws_ok($$update public.courses set status = 'approved'$$, '42501', null, 'the creator cannot approve their own course');

-- Before approval it is hidden from everyone else.
select pg_temp.act_as(3);
select is((select count(*)::integer from public.courses), 0, 'a pending course is hidden from other people');
select is((select count(*)::integer from public.course_lessons), 0, '... and so are its lessons');
select is((select count(*)::integer from storage.objects where bucket_id = 'course-files'), 0, '... and its files');
select throws_ok($$select public.review_course('c0e51000-0000-0000-0000-000000000001', true)$$,
  '42501', null, 'only moderators review courses');

-- Review.
select pg_temp.act_as(4);
select is((select count(*)::integer from storage.objects where bucket_id = 'course-files'), 3, 'moderators open a pending course''s files');
select throws_ok($$select public.review_course('c0e51000-0000-0000-0000-000000000001', false, '  ')$$,
  'P0001', 'note_needed', 'a rejection says why');
select lives_ok($$select public.review_course('c0e51000-0000-0000-0000-000000000001', true)$$, 'a moderator approves the course');
select throws_ok($$select public.review_course('c0e51000-0000-0000-0000-000000000001', false, 'Too late')$$,
  'P0001', 'course_not_found', 'a course is reviewed once');

-- After approval.
select pg_temp.act_as(3);
select results_eq($$select title, status from public.courses$$, $$values ('RERA basics'::text, 'approved'::text)$$,
  'everyone sees an approved course');
select is((select count(*)::integer from public.course_lessons), 2, '... with its lessons');
select results_eq($$select storage.filename(name) from storage.objects where bucket_id = 'course-files'$$,
  $$values ('cover.jpg'::text)$$, 'a paid course shows its cover but its lessons wait for buying');
select throws_ok($$select reviewed_by from public.courses$$, '42501', null, 'who reviewed a course stays with staff');
reset role;
update public.courses set price_paise = 0 where id = 'c0e51000-0000-0000-0000-000000000001';
set local role authenticated;
select is((select count(*)::integer from storage.objects where bucket_id = 'course-files'), 3, 'a free course''s lessons play for everyone');

reset role;
select results_eq($$select kind, subject_id from public.notifications where user_id = 'c0e50000-0000-0000-0000-000000000001'$$,
  $$values ('course_approved'::text, 'c0e51000-0000-0000-0000-000000000001'::uuid)$$, 'the creator is told it was approved');

-- A moderator never reviews their own course.
insert into public.courses (id, creator_id, title, description, price_paise)
values ('c0e51000-0000-0000-0000-000000000004', 'c0e50000-0000-0000-0000-000000000004', 'Mine', 'My course', 0);
-- Two more today, so the creator's next submission is the fourth.
insert into public.courses (id, creator_id, title, description, price_paise) values
  ('c0e51000-0000-0000-0000-000000000002', 'c0e50000-0000-0000-0000-000000000001', 'Second', 'Two', 0),
  ('c0e51000-0000-0000-0000-000000000003', 'c0e50000-0000-0000-0000-000000000001', 'Third', 'Three', 0);
set local role authenticated;
select pg_temp.act_as(4);
select throws_ok($$select public.review_course('c0e51000-0000-0000-0000-000000000004', true)$$,
  '42501', 'own_course', 'nobody approves their own course');
select pg_temp.act_as(1);
select throws_ok($$select public.submit_course('c0e51000-0000-0000-0000-000000000005', 'Fourth', 'Four', 0, '[{"title": "One", "duration_ms": 30000}]')$$,
  'P0001', 'rate_limited', 'at most 3 courses a day');

-- Removing a course queues its files for deletion.
select lives_ok($$delete from public.courses where id = 'c0e51000-0000-0000-0000-000000000001'$$, 'a creator removes their own course');
reset role;
select results_eq($$select object_name from public.storage_cleanup_queue where bucket_id = 'course-files' order by object_name$$,
  $$values ('c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/cover.jpg'::text),
           ('c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/lesson-1.mp4'::text),
           ('c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000001/lesson-2.mp4'::text)$$,
  'its cover and lesson videos are queued for deletion');

-- Uploading: only a course's own file names, only into the creator's folder.
set local role authenticated;
select pg_temp.act_as(1);
select lives_ok($$insert into storage.objects (bucket_id, name, owner_id) values ('course-files',
  'c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000007/lesson-3.mp4', auth.uid()::text)$$,
  'a creator uploads a lesson into their own folder');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values ('course-files',
  'c0e50000-0000-0000-0000-000000000001/c0e51000-0000-0000-0000-000000000007/x/cover.jpg', auth.uid()::text)$$,
  '42501', null, 'no other file names, so nothing unreviewed reaches readers');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values ('course-files',
  'c0e50000-0000-0000-0000-000000000002/c0e51000-0000-0000-0000-000000000007/cover.jpg', auth.uid()::text)$$,
  '42501', null, 'nobody uploads into another person''s folder');
reset role;

select * from finish();
rollback;
