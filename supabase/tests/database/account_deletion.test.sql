-- Account deletion: the person disappears at once; can restore within 30 days; after 30 days the account and its rows
-- are gone, while groups they created live on with a new admin. Data export holds the person's own rows only.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);
-- The queue is shared with local app and web test runs; this test looks only at what it queues itself.
delete from public.storage_cleanup_queue;

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '910000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '910000000002', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true);
-- Stories and community groups need level 2 (Bronze); these people have it.
insert into public.point_events (user_id, source, source_key, points)
  select id, 'streak_week', 'test: reach Bronze', 200 from public.profiles where created_at >= now();
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000002'),
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
insert into public.posts (body) values ('Asha''s plot listing');
create temporary table grp on commit drop as
  select public.create_group('Asha''s team', array['b0000000-0000-0000-0000-000000000002']::uuid[]) as id;
grant select on grp to authenticated;
insert into public.messages (conversation_id, body) select id, 'Welcome' from grp;
select public.create_community_group('Asha only', 'My phone is 98xxxxxxxx');

select results_eq(
  $$select jsonb_array_length(d -> 'posts'), d -> 'profile' ->> 'full_name', jsonb_array_length(d -> 'messages_sent'),
      jsonb_array_length(d -> 'follows') from public.export_my_data() d$$,
  $$values (1, 'Asha', 1, 1)$$,
  'Download my data holds the person''s profile, posts, messages and follows'
);
select ok((select (public.export_my_data() -> 'profile') ? 'share_code'), '... with their own profile fields');

reset role;
insert into auth.sessions (id, user_id) values ('f0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001');
set local role authenticated;
select public.delete_my_account();
select isnt(public.my_account_deleted_at(), null, 'the person knows their account is deleted (to offer Restore)');
select throws_ok($$insert into public.messages (conversation_id, body) select id, 'Still here' from grp$$, '42501', null,
  'a deleted account cannot send chat messages (from another phone or the API)');
reset role;
select is((select count(*) from auth.sessions where user_id = 'a0000000-0000-0000-0000-000000000001'), 0::bigint,
  'deleting signs the account out on every phone');
set local role authenticated;
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.posts), 0::bigint, 'a deleted account''s posts disappear at once');
select is((select count(*) from public.profiles where full_name = 'Asha'), 0::bigint, '... and so does the profile');
select is((select count(*) from public.my_friends()), 0::bigint, '... and the friend');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select public.restore_my_account();
select is(public.my_account_deleted_at(), null, 'signing back in within 30 days can restore the account');
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.posts), 1::bigint, '... with everything back');

-- Deleted 31 days ago: the daily job removes it for good.
reset role;
insert into storage.objects (bucket_id, name) values
  ('avatars', 'a0000000-0000-0000-0000-000000000001/photo.jpg'),
  ('avatars', 'b0000000-0000-0000-0000-000000000002/photo.jpg');
update public.profiles set deleted_at = now() - interval '31 days' where id = 'a0000000-0000-0000-0000-000000000001';
select is(private.purge_deleted_accounts(), 1, 'accounts deleted over 30 days ago are removed');
select is((select count(*) from public.posts where author_id = 'a0000000-0000-0000-0000-000000000001'), 0::bigint,
  'their rows are gone');
select is((select role from public.conversation_members where conversation_id = (select id from grp)), 'admin',
  'a group they created lives on, with its remaining member as admin');
select is((select last_message_preview from public.conversations where id = (select id from grp)), '',
  'their last message does not stay behind in the chat list');
select is((select count(*) from public.community_groups where name = 'Asha only'), 0::bigint,
  'a group left with no members is removed with its text');
set local role authenticated;
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.notifications where actor_id = 'a0000000-0000-0000-0000-000000000001'), 0::bigint,
  'and nobody is notified about them any more');
reset role;
select is((select count(*) from cron.job where jobname = 'purge-deleted-accounts'), 1::bigint, 'the removal runs every day');
select results_eq($$select bucket_id, object_name from public.storage_cleanup_queue$$,
  $$values ('avatars', 'a0000000-0000-0000-0000-000000000001/photo.jpg')$$,
  'their stored files (and nobody else''s) are queued for deletion through the storage API');
set local role authenticated;
select throws_ok($$select * from public.storage_cleanup_queue$$, '42501', null, 'the queue is server only');
reset role;

select * from finish();
rollback;
