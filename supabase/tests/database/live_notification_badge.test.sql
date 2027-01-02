-- A new notification, or a new message in one of their chats, sends a bare signal on the person's own private
-- channel, which only they may read.
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, phone, aud, role)
  select ('e1000000-0000-0000-0000-00000000000' || n)::uuid, '913000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('e1000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 3) n;
insert into public.follows (follower_id, followee_id) values
  ('e1000000-0000-0000-0000-000000000002', 'e1000000-0000-0000-0000-000000000001'),
  ('e1000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000002');

delete from realtime.messages where topic like 'user:e1000000-%'; -- the signals of those two follows

insert into public.notifications (user_id, kind, payload)
  values ('e1000000-0000-0000-0000-000000000001', 'post_liked', '{"post": "secret"}');

select results_eq(
  $$select event, (payload - 'id')::text, private from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'$$,
  $$values ('notification', '{}', true)$$,
  'a new notification sends one private signal that carries nothing (Realtime adds only a message id)');

-- Person 2 writes to person 1: person 1 gets a "chat" signal, the sender none, and person 3 (not in the chat) none.
set local role authenticated;
set local request.jwt.claims = '{"sub": "e1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
create temporary table chat on commit drop as
  select public.start_direct_conversation('e1000000-0000-0000-0000-000000000001') as id;
insert into public.messages (conversation_id, body) select id, 'Plot 42 is free' from chat;
reset role;
select results_eq(
  $$select topic, (payload - 'id')::text from realtime.messages where event = 'chat' and topic like 'user:e1000000-%'$$,
  $$values ('user:e1000000-0000-0000-0000-000000000001', '{}')$$,
  'a new message signals the other member only, and carries nothing');
select is((select count(*)::integer from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000003'), 0,
  'nobody outside the chat is signalled');

set local role authenticated;
set local request.jwt.claims = '{"sub": "e1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select set_config('realtime.topic', 'user:e1000000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'), 2,
  'the person may read their own channel');
select throws_ok($$insert into realtime.messages (topic, extension, event, payload, private)
                   values ('user:e1000000-0000-0000-0000-000000000001', 'broadcast', 'notification', '{}', true)$$,
  '42501', null, 'nobody may send on it');

set local request.jwt.claims = '{"sub": "e1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::integer from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'), 0,
  'someone else may not join it');

select * from finish();
rollback;
