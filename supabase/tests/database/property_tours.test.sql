-- Property tours: signed-in people see tours by people they can see; visitors see none; people add and remove only
-- their own tours, with files from their own folder, and nobody changes one; a deleted account's tours disappear; a
-- removed tour's video and cover are queued for deletion.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, phone, aud, role) values
  ('e4000000-0000-0000-0000-000000000001', '945000200001', 'authenticated', 'authenticated'),
  ('e4000000-0000-0000-0000-000000000002', '945000200002', 'authenticated', 'authenticated'),
  ('e4000000-0000-0000-0000-000000000003', '945000200003', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('e4000000-0000-0000-0000-000000000001', 'Tour Maker', 'jaipur', true),
  ('e4000000-0000-0000-0000-000000000002', 'Tour Watcher', 'jaipur', true),
  ('e4000000-0000-0000-0000-000000000003', 'Gone Maker', 'jaipur', true);
insert into public.tours (id, author_id, caption, video_path, poster_path) values
  ('e4100000-0000-0000-0000-000000000001', 'e4000000-0000-0000-0000-000000000001', '3 BHK walkthrough', 'e4000000-0000-0000-0000-000000000001/a.mp4', 'e4000000-0000-0000-0000-000000000001/a.jpg'),
  ('e4100000-0000-0000-0000-000000000002', 'e4000000-0000-0000-0000-000000000003', 'Villa', 'e4000000-0000-0000-0000-000000000003/b.mp4', null);
update public.profiles set deleted_at = now() where id = 'e4000000-0000-0000-0000-000000000003';

set local role authenticated;
set local request.jwt.claims = '{"sub": "e4000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select id from public.tours where id::text like 'e41%'$$,
  $$values ('e4100000-0000-0000-0000-000000000001'::uuid)$$,
  'a signed-in person sees the tour by an active account, and not the deleted account''s');
select lives_ok($$insert into public.tours (id, caption, video_path, poster_path, duration_ms) values ('e4100000-0000-0000-0000-000000000003',
  'Plot walk', 'e4000000-0000-0000-0000-000000000002/e4100000-0000-0000-0000-000000000003.mp4',
  'e4000000-0000-0000-0000-000000000002/e4100000-0000-0000-0000-000000000003.jpg', 42000)$$,
  'a person posts a tour from their own folder');
select is((select author_id from public.tours where id = 'e4100000-0000-0000-0000-000000000003'),
  'e4000000-0000-0000-0000-000000000002'::uuid, 'as themselves');
select is((select duration_ms from public.tours where id = 'e4100000-0000-0000-0000-000000000003'), 42000,
  'with how long its video plays, for the ranking');
select throws_ok($$insert into public.tours (id, video_path, duration_ms) values ('e4100000-0000-0000-0000-000000000007',
  'e4000000-0000-0000-0000-000000000002/e4100000-0000-0000-0000-000000000007.mp4', 300000)$$,
  '42501', null, 'nobody claims a length the app could not upload');
select throws_ok($$insert into public.tours (id, author_id, video_path) values ('e4100000-0000-0000-0000-000000000004',
  'e4000000-0000-0000-0000-000000000001', 'e4000000-0000-0000-0000-000000000001/e4100000-0000-0000-0000-000000000004.mp4')$$,
  '42501', null, 'nobody posts a tour as someone else');
select throws_ok($$insert into public.tours (id, video_path) values ('e4100000-0000-0000-0000-000000000005',
  'e4000000-0000-0000-0000-000000000001/a.mp4')$$,
  '42501', null, 'nobody points a tour at someone else''s video');
select throws_ok($$insert into public.tours (id, video_path, poster_path) values ('e4100000-0000-0000-0000-000000000006',
  'e4000000-0000-0000-0000-000000000002/e4100000-0000-0000-0000-000000000006.mp4', 'e4000000-0000-0000-0000-000000000001/a.jpg')$$,
  '42501', null, 'nor at someone else''s cover');
select ok(exists (select 1 from pg_trigger where tgname = 'tours_rate_limit' and tgrelid = 'public.tours'::regclass),
  'posting tours has a daily limit');
select throws_ok($$update public.tours set caption = 'changed' where id = 'e4100000-0000-0000-0000-000000000001'$$,
  '42501', null, 'nobody changes a tour through the API');
select is_empty($$delete from public.tours where id = 'e4100000-0000-0000-0000-000000000001' returning id$$,
  'nobody removes someone else''s tour');

set local request.jwt.claims = '{"sub": "e4000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$update public.tours set caption = 'mine' where id = 'e4100000-0000-0000-0000-000000000001'$$,
  '42501', null, 'not even its author changes a tour after posting');
select isnt_empty($$delete from public.tours where id = 'e4100000-0000-0000-0000-000000000001' returning id$$,
  'its author removes it');
reset role;

set local role anon;
select throws_ok($$select id from public.tours$$, '42501', null, 'visitors who are not signed in see no tours');
reset role;

select is((select count(*)::integer from public.storage_cleanup_queue
  where bucket_id = 'tours' and object_name = 'e4000000-0000-0000-0000-000000000001/a.mp4'), 1,
  'a removed tour''s video is queued for deletion');
select is((select count(*)::integer from public.storage_cleanup_queue
  where bucket_id = 'tours' and object_name = 'e4000000-0000-0000-0000-000000000001/a.jpg'), 1,
  'and so is its cover');
delete from public.tours where id = 'e4100000-0000-0000-0000-000000000002';
select is((select count(*)::integer from public.storage_cleanup_queue
  where bucket_id = 'tours' and object_name like 'e4000000-0000-0000-0000-000000000003/%'), 1,
  'a tour without a cover queues only its video');

select is((select public from storage.buckets where id = 'tours'), true, 'tour videos are public, like post photos');
set local role authenticated;
set local request.jwt.claims = '{"sub": "e4000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select lives_ok($$insert into storage.objects (bucket_id, name) values ('tours', 'e4000000-0000-0000-0000-000000000002/new.mp4')$$,
  'a person uploads a tour video into their own folder');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('tours', 'e4000000-0000-0000-0000-000000000001/new.mp4')$$,
  '42501', null, 'and into nobody else''s');
reset role;

select * from finish();
rollback;
