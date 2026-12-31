-- A like or comment sends the post's new counts on the post's own private channel, which only people who may see the
-- post may join, and nobody may send on.
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, phone, aud, role)
  select ('e2000000-0000-0000-0000-00000000000' || n)::uuid, '913100000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('e2000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 3) n;
-- Person 3 is a private account nobody follows; person 1 posts in the open.
update public.profiles set private_account = true where id = 'e2000000-0000-0000-0000-000000000003';
insert into public.posts (id, author_id, body) values
  ('e2100000-0000-0000-0000-000000000001', 'e2000000-0000-0000-0000-000000000001', 'Plot 42 is free'),
  ('e2100000-0000-0000-0000-000000000003', 'e2000000-0000-0000-0000-000000000003', 'Only for my followers');

set local role authenticated;
set local request.jwt.claims = '{"sub": "e2000000-0000-0000-0000-000000000002", "role": "authenticated"}';
insert into public.post_likes (post_id) values ('e2100000-0000-0000-0000-000000000001');
reset role;

select results_eq(
  $$select event, (payload - 'id')::text, private from realtime.messages where topic = 'post:e2100000-0000-0000-0000-000000000001'$$,
  $$values ('counts', '{"like_count": 1, "comment_count": 0}', true)$$,
  'a like sends the new counts, privately, on the post''s channel');

update public.posts set body = 'Plot 42 is still free' where id = 'e2100000-0000-0000-0000-000000000001';
select is((select count(*)::integer from realtime.messages where topic = 'post:e2100000-0000-0000-0000-000000000001'), 1,
  'editing the text sends nothing');

set local role authenticated;
set local request.jwt.claims = '{"sub": "e2000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select set_config('realtime.topic', 'post:e2100000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from realtime.messages where topic = 'post:e2100000-0000-0000-0000-000000000001'), 1,
  'someone who can see the post may join its channel');
select throws_ok($$insert into realtime.messages (topic, extension, event, payload, private)
                   values ('post:e2100000-0000-0000-0000-000000000001', 'broadcast', 'counts', '{}', true)$$,
  '42501', null, 'nobody may send on it');

reset role;
update public.posts set like_count = 5 where id = 'e2100000-0000-0000-0000-000000000003';
set local role authenticated;
set local request.jwt.claims = '{"sub": "e2000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select set_config('realtime.topic', 'post:e2100000-0000-0000-0000-000000000003', true);
select is((select count(*)::integer from realtime.messages where topic = 'post:e2100000-0000-0000-0000-000000000003'), 0,
  'someone who may not see a private account''s post may not join its channel');

select set_config('realtime.topic', 'post:not-a-post', true);
select is((select count(*)::integer from realtime.messages where topic = 'post:not-a-post'), 0,
  'a channel name that is not a post id lets nobody in, without an error');

select * from finish();
rollback;
