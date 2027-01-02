-- Archive and delete your own posts: only the author, only their own visible posts; archived posts are seen only by
-- the author in their archive; moderators' decisions cannot be undone by the author, nor the author's by a release.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '940000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '940000000002', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true);
insert into public.posts (id, author_id, body) values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Plots in Vaishali'),
  ('e0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'Villa on Tonk Road'),
  ('e0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'Taken down');
update public.posts set hidden_at = now(), hidden_reason = 'removed' where id = 'e0000000-0000-0000-0000-000000000003';

-- Someone else cannot touch Asha's post.
set local role authenticated;
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is(public.archive_my_post('e0000000-0000-0000-0000-000000000001'), false, 'someone else cannot archive the post');
select is(public.delete_my_post('e0000000-0000-0000-0000-000000000001'), false, 'or delete it');
select is((select count(*)::int from public.posts where id = 'e0000000-0000-0000-0000-000000000001'), 1,
  'and it is still in their feed');

-- Asha archives one post and deletes the other.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(public.archive_my_post('e0000000-0000-0000-0000-000000000001'), true, 'the author archives her post');
select is(public.delete_my_post('e0000000-0000-0000-0000-000000000002'), true, 'and deletes another');
select is((select count(*)::int from public.posts where author_id = 'a0000000-0000-0000-0000-000000000001'), 0,
  'neither shows on her own profile or feed');
select results_eq($$select id from public.my_archived_posts()$$,
  $$values ('e0000000-0000-0000-0000-000000000001'::uuid)$$,
  'her archive lists only the archived post, not the deleted or removed ones');
select is(public.archive_my_post('e0000000-0000-0000-0000-000000000003'), false,
  'a post moderators took down cannot be archived');
select is(public.delete_my_post('e0000000-0000-0000-0000-000000000003'), false, 'or deleted');
select is(public.restore_my_post('e0000000-0000-0000-0000-000000000003'), false, 'or brought back');

-- Ravi sees neither, and his archive is his own.
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from public.posts where author_id = 'a0000000-0000-0000-0000-000000000001'), 0,
  'others see neither the archived nor the deleted post');
select is((select count(*)::int from public.my_archived_posts()), 0, 'others'' archives never list her posts');
select is(public.restore_my_post('e0000000-0000-0000-0000-000000000001'), false, 'others cannot bring her post back');

-- A moderator releasing a report on the archived post leaves it archived.
reset role;
select private.set_item_hidden('post', 'e0000000-0000-0000-0000-000000000001', null);
select is((select hidden_reason from public.posts where id = 'e0000000-0000-0000-0000-000000000001'), 'archived',
  'a moderator''s release does not put an archived post back');

-- Asha puts the archived post back, undoes the delete, and deletes straight from the archive.
set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(public.restore_my_post('e0000000-0000-0000-0000-000000000001'), true, 'the author puts the post back');
select is(public.restore_my_post('e0000000-0000-0000-0000-000000000002'), true, 'and undoes the delete');
select is((select count(*)::int from public.posts where author_id = 'a0000000-0000-0000-0000-000000000001'), 2,
  'both are on her profile again');
select public.archive_my_post('e0000000-0000-0000-0000-000000000001');
select is(public.delete_my_post('e0000000-0000-0000-0000-000000000001'), true, 'an archived post can be deleted');

set local role anon;
select throws_ok($$select public.archive_my_post('e0000000-0000-0000-0000-000000000002')$$,
  '42501', null, 'signed-out visitors cannot archive');

select * from finish();
rollback;
