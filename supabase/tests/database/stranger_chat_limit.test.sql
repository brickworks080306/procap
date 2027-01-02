-- Five free chats with people who are not friends; the sixth is blocked; chats with friends are not limited.
-- Chat messages can be reported only by members.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 9) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 9) n;
-- Person 1 is friends with person 9.
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000009'),
  ('a0000000-0000-0000-0000-000000000009', 'a0000000-0000-0000-0000-000000000001');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$select public.start_direct_conversation(('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid) from generate_series(2, 6) n$$,
  'five chats with people who are not friends are free'
);
select throws_ok(
  $$select public.start_direct_conversation('a0000000-0000-0000-0000-000000000007')$$,
  'P0001', 'stranger_chat_limit', 'the sixth is blocked'
);
select lives_ok($$select public.start_direct_conversation('a0000000-0000-0000-0000-000000000002')$$,
  'opening one of the five again still works');
select lives_ok($$select public.start_direct_conversation('a0000000-0000-0000-0000-000000000009')$$,
  'a chat with a friend is not limited');

-- Someone else can still start a chat with person 1; it counts against their own allowance.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000008", "role": "authenticated"}';
select lives_ok($$select public.start_direct_conversation('a0000000-0000-0000-0000-000000000001')$$,
  'the limit is per person: others can still message person 1');

-- Reports on messages
insert into public.messages (id, conversation_id, body)
  values ('30000000-0000-0000-0000-000000000001', public.start_direct_conversation('a0000000-0000-0000-0000-000000000001'), 'Send money first');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok(
  $$insert into public.reports (subject_type, subject_id, reason) values ('message', '30000000-0000-0000-0000-000000000001', 'scam')$$,
  'a chat member reports a message'
);
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok(
  $$insert into public.reports (subject_type, subject_id, reason) values ('message', '30000000-0000-0000-0000-000000000001', 'scam')$$,
  '42501', null, 'someone outside the chat cannot report its messages'
);

select * from finish();
rollback;
