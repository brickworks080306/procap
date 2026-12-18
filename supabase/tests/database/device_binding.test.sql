-- Phones (devices) people sign in on. Several accounts may share one phone (decided 2026-12-18: switch accounts).
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '910000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '910000000002', 'authenticated', 'authenticated');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$select public.register_device('11111111-1111-4111-8111-111111111111', 'android')$$,
  'the first account to sign in on a phone is bound to it'
);
select lives_ok(
  $$select public.register_device('11111111-1111-4111-8111-111111111111', 'android')$$,
  'the same account can sign in on its phone again'
);
select lives_ok(
  $$select public.register_device('22222222-2222-4222-8222-222222222222', 'ios')$$,
  'one account can use a second phone (for example a new phone)'
);
select throws_ok(
  $$select public.register_device('not-a-device-id', 'android')$$,
  '23514', null,
  'a malformed device id is refused'
);
select throws_ok($$select * from public.devices$$, '42501', null, 'the app cannot read the devices table');

set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select lives_ok(
  $$select public.register_device('11111111-1111-4111-8111-111111111111', 'android')$$,
  'a second account can sign in on the same phone'
);

reset role;
select is(
  (select count(*)::int from public.devices where device_id = '11111111-1111-4111-8111-111111111111'),
  2,
  'the phone is listed once for each account on it'
);

set local role anon;
select throws_ok(
  $$select public.register_device('33333333-3333-4333-8333-333333333333', 'android')$$,
  '42501', null,
  'anonymous visitors cannot register a phone'
);

select * from finish();
rollback;
