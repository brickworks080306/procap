-- Replying to a story: a text message that remembers the story. Only someone who can see the story can point at it, and
-- only in a chat with its author.
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '920000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '920000000002', 'authenticated', 'authenticated'),
  ('c0000000-0000-0000-0000-000000000003', '920000000003', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true),
  ('c0000000-0000-0000-0000-000000000003', 'Neha', 'jaipur', true);
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000002');
set local session_replication_role = replica;
insert into public.stories (id, author_id, media_path, created_at, expires_at) values
  ('50000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000002', 'b/1.jpg', now(), now() + interval '1 day'),
  ('50000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', 'b/2.jpg', now() - interval '2 days', now() - interval '1 day'),
  ('50000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'a/3.jpg', now(), now() + interval '1 day');
set local session_replication_role = origin;

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temporary table chats on commit drop as
  select public.start_direct_conversation('b0000000-0000-0000-0000-000000000002') as ravi,
         public.start_direct_conversation('c0000000-0000-0000-0000-000000000003') as neha;
grant select on chats to authenticated;

select lives_ok(
  format($$insert into public.messages (conversation_id, body, story_id) values (%L, 'Lovely flat!', '50000000-0000-0000-0000-000000000001')$$,
    (select ravi from chats)),
  'a follower replies to a live story');
select throws_ok(
  format($$insert into public.messages (conversation_id, body, story_id) values (%L, 'Hi', '50000000-0000-0000-0000-000000000002')$$,
    (select ravi from chats)),
  '42501', null, 'not to one that has expired');
select throws_ok(
  format($$insert into public.messages (conversation_id, body, story_id) values (%L, 'Hi', '50000000-0000-0000-0000-000000000001')$$,
    (select neha from chats)),
  '42501', null, 'not in a chat its author is not in');
select throws_ok(
  format($$insert into public.messages (conversation_id, body, story_id) values (%L, 'Hi', '50000000-0000-0000-0000-000000000003')$$,
    (select ravi from chats)),
  '42501', null, 'not to your own story');
select throws_ok(
  format($$insert into public.messages (id, conversation_id, kind, media_path, media_width, media_height, story_id)
    values ('30000000-0000-0000-0000-000000000001', %1$L, 'photo', %1$L || '/30000000-0000-0000-0000-000000000001.jpg', 10, 10,
      '50000000-0000-0000-0000-000000000001')$$, (select ravi from chats)),
  '23514', null, 'a reply is always text');

set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select body, story_id from public.messages$$,
  $$values ('Lovely flat!', '50000000-0000-0000-0000-000000000001'::uuid)$$, 'the author reads it with the story it answers');

select * from finish();
rollback;
