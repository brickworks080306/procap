-- Property tours: signed-in people see tours by people they can see; visitors see none; nobody adds, changes or
-- removes a tour through the API; a deleted account's tours disappear; a removed tour's video and cover are queued for
-- deletion.
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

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
select throws_ok($$insert into public.tours (author_id, video_path)
  values ('e4000000-0000-0000-0000-000000000002', 'e4000000-0000-0000-0000-000000000002/c.mp4')$$,
  '42501', null, 'nobody adds a tour through the API');
select throws_ok($$update public.tours set caption = 'changed' where id = 'e4100000-0000-0000-0000-000000000001'$$,
  '42501', null, 'nobody changes a tour through the API');
select throws_ok($$delete from public.tours where id = 'e4100000-0000-0000-0000-000000000001'$$,
  '42501', null, 'nobody removes a tour through the API');

set local request.jwt.claims = '{"sub": "e4000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$update public.tours set caption = 'mine' where id = 'e4100000-0000-0000-0000-000000000001'$$,
  '42501', null, 'not even its author changes a tour through the API yet');
reset role;

set local role anon;
select throws_ok($$select id from public.tours$$, '42501', null, 'visitors who are not signed in see no tours');
reset role;

delete from public.tours where id = 'e4100000-0000-0000-0000-000000000001';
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
select is((select count(*)::integer from pg_policies where schemaname = 'storage' and tablename = 'objects'
  and (qual like '%''tours''%' or with_check like '%''tours''%')), 0, 'no upload rule for tour videos yet');

select * from finish();
rollback;
