-- Groups: connections join at once (strangers are invited, see group_invites.test.sql), admins add and remove, anyone leaves, a group always keeps an admin.
-- Ticks: delivered and read times move forward only, never past the newest message, and are pushed to the chat.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 7) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 7) n;
-- Person 1 is connected with 2 to 6; person 7 is a stranger.
insert into public.connections (requester_id, addressee_id, status, connected_at)
  select 'a0000000-0000-0000-0000-000000000001', ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'accepted', now()
  from generate_series(2, 6) n;

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temporary table grp on commit drop as select public.create_group('Jaipur plots team', array[
  'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000004',
  'a0000000-0000-0000-0000-000000000005']::uuid[]) as id;
grant select on grp to authenticated;

create temporary table empty_chat on commit drop as
  select public.create_group('Empty', array['a0000000-0000-0000-0000-000000000002']::uuid[]) as id;
select public.mark_chat_seen((select id from empty_chat), now() + interval '1 year', true);
select is((select read_up_to from public.conversation_members where conversation_id = (select id from empty_chat)
  and user_id = 'a0000000-0000-0000-0000-000000000001'), null, 'a chat with no messages cannot be marked read into the future');
select is((select count(*) from public.conversation_members where conversation_id = (select id from grp)), 5::bigint,
  'a group of five: the creator and four connections');
select is((select role from public.conversation_members where conversation_id = (select id from grp)
  and user_id = 'a0000000-0000-0000-0000-000000000001'), 'admin', 'the creator is admin');
select lives_ok($$select public.create_group('Strangers', array['a0000000-0000-0000-0000-000000000007']::uuid[])$$,
  'a group can be made with a stranger in the list');
select ok(not exists (select 1 from public.conversation_members where user_id = 'a0000000-0000-0000-0000-000000000007'),
  'but the stranger is not put in it: they are invited instead (group_invites.test.sql)');
select throws_ok($$select public.create_group('   ', array['a0000000-0000-0000-0000-000000000002']::uuid[])$$,
  '23514', null, 'a group needs a name');

insert into public.messages (conversation_id, body) select id, 'Site visit at 5' from grp;
select results_eq($$select kind, title from public.my_chats()$$, $$values ('group', 'Jaipur plots team')$$,
  'the chat list shows the group by its name');

-- Members chat; the stranger cannot.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select lives_ok($$insert into public.messages (conversation_id, body) select id, 'Coming' from grp$$, 'a member writes in the group');
select is((select count(*) from public.messages), 2::bigint, 'members read the group''s messages');
select throws_ok($$select public.add_group_members((select id from grp), array['a0000000-0000-0000-0000-000000000006']::uuid[])$$,
  'P0001', 'not_admin', 'only admins add people');
select throws_ok($$select public.remove_group_member((select id from grp), 'a0000000-0000-0000-0000-000000000002')$$,
  'P0001', 'not_admin', 'only admins remove people');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000007", "role": "authenticated"}';
select is((select count(*) from public.messages), 0::bigint, 'someone outside the group reads nothing');

-- Admin adds and removes.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
-- The two messages so far were sent an hour ago, before person 6 joins.
reset role;
update public.messages set created_at = now() - interval '1 hour' where conversation_id = (select id from grp);
update public.conversations set last_message_at = now() - interval '1 hour' where id = (select id from grp);
set local role authenticated;
select lives_ok($$select public.add_group_members((select id from grp), array['a0000000-0000-0000-0000-000000000006']::uuid[])$$,
  'the admin adds a connection');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000006", "role": "authenticated"}';
select is((select count(*) from public.messages), 0::bigint, 'someone added later cannot read messages from before they joined, like WhatsApp');
select is((select last_message_preview from public.my_chats()), '', '... nor see the last one in their chat list');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$select public.remove_group_member((select id from grp), 'a0000000-0000-0000-0000-000000000002')$$,
  'the admin removes someone');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.messages), 0::bigint, 'someone removed no longer reads the group');

-- The admin leaves: the longest-standing member becomes admin.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select public.remove_group_member((select id from grp), 'a0000000-0000-0000-0000-000000000001');
reset role;
select is((select count(*) from public.conversation_members where conversation_id = (select id from grp) and role = 'admin'), 1::bigint,
  'when the last admin leaves, someone else becomes admin');
set local role authenticated;

-- Ticks
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select public.mark_chats_delivered();
select results_eq(
  $$select delivered_up_to = c.last_message_at, read_up_to is null from public.conversation_members m
    join public.conversations c on c.id = m.conversation_id where m.user_id = 'a0000000-0000-0000-0000-000000000004'$$,
  $$values (true, true)$$,
  'opening the chat list marks messages delivered, not read'
);
select public.mark_chat_seen((select id from grp), now() + interval '1 day', true);
select results_eq(
  $$select read_up_to = c.last_message_at from public.conversation_members m
    join public.conversations c on c.id = m.conversation_id where m.user_id = 'a0000000-0000-0000-0000-000000000004'$$,
  $$values (true)$$,
  'opening the chat marks it read, but never past the newest message (a phone clock cannot read the future)'
);
select public.mark_chat_seen((select id from grp), now() - interval '1 day', true);
select results_eq(
  $$select read_up_to = c.last_message_at from public.conversation_members m
    join public.conversations c on c.id = m.conversation_id where m.user_id = 'a0000000-0000-0000-0000-000000000004'$$,
  $$values (true)$$,
  'read times never go backwards'
);
select throws_ok(
  $$update public.conversation_members set read_up_to = now() where user_id = 'a0000000-0000-0000-0000-000000000004'$$,
  '42501', null, 'ticks change only through mark_chat_seen'
);
reset role;
select ok(
  exists (select 1 from realtime.messages where topic = 'conversation:' || (select id from grp) and event = 'receipt'
    and payload ->> 'user_id' = 'a0000000-0000-0000-0000-000000000004'),
  'members see ticks change live on the chat''s channel'
);
select is(
  (select count(*) from realtime.messages where topic = 'conversation:' || (select id from grp) and event = 'receipt'
    and payload ->> 'user_id' = 'a0000000-0000-0000-0000-000000000004'),
  2::bigint,
  'a mark that changes nothing sends nothing'
);

select * from finish();
rollback;
