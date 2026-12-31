-- A new notification sends a bare signal on the person's own private channel, which only they may read.
begin;
create extension if not exists pgtap with schema extensions;
select plan(4);

insert into auth.users (id, phone, aud, role) values
  ('e1000000-0000-0000-0000-000000000001', '9130000001', 'authenticated', 'authenticated'),
  ('e1000000-0000-0000-0000-000000000002', '9130000002', 'authenticated', 'authenticated');

insert into public.notifications (user_id, kind, payload)
  values ('e1000000-0000-0000-0000-000000000001', 'post_liked', '{"post": "secret"}');

select results_eq(
  $$select event, (payload - 'id')::text, private from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'$$,
  $$values ('notification', '{}', true)$$,
  'a new notification sends one private signal that carries nothing (Realtime adds only a message id)');

set local role authenticated;
set local request.jwt.claims = '{"sub": "e1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select set_config('realtime.topic', 'user:e1000000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'), 1,
  'the person may read their own channel');
select throws_ok($$insert into realtime.messages (topic, extension, event, payload, private)
                   values ('user:e1000000-0000-0000-0000-000000000001', 'broadcast', 'notification', '{}', true)$$,
  '42501', null, 'nobody may send on it');

set local request.jwt.claims = '{"sub": "e1000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::integer from realtime.messages where topic = 'user:e1000000-0000-0000-0000-000000000001'), 0,
  'someone else may not join it');

select * from finish();
rollback;
