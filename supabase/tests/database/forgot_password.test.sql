-- Forgot password: the server function finds an account by username, phone or email; a number with 3 accounts still
-- gets a reset code; a code can be checked without using it up while the person picks an account, and wrong tries
-- still count; nobody but the server can look accounts up, and lookups are limited per network address.
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

-- 1-3 three accounts made by phone on one number, 4 an email account, 5 an older phone account.
insert into auth.users (id, phone, email, email_confirmed_at, encrypted_password, aud, role) values
  ('7a570000-0000-0000-0000-000000000001', null, '7a570000-0000-0000-0000-000000000001@accounts.procap.brickbytes.in', now(), '', 'authenticated', 'authenticated'),
  ('7a570000-0000-0000-0000-000000000002', null, '7a570000-0000-0000-0000-000000000002@accounts.procap.brickbytes.in', now(), '', 'authenticated', 'authenticated'),
  ('7a570000-0000-0000-0000-000000000003', null, '7a570000-0000-0000-0000-000000000003@accounts.procap.brickbytes.in', now(), '', 'authenticated', 'authenticated'),
  ('7a570000-0000-0000-0000-000000000004', null, 'meena@example.com', now(), '', 'authenticated', 'authenticated'),
  ('7a570000-0000-0000-0000-000000000005', '919833300005', null, null, '', 'authenticated', 'authenticated');
insert into private.account_phones (user_id, phone) values
  ('7a570000-0000-0000-0000-000000000001', '919833300001'),
  ('7a570000-0000-0000-0000-000000000002', '919833300001'),
  ('7a570000-0000-0000-0000-000000000003', '919833300001');
insert into public.usernames (user_id, username) values
  ('7a570000-0000-0000-0000-000000000001', 'kiran.home'),
  ('7a570000-0000-0000-0000-000000000002', 'kiran.work'),
  ('7a570000-0000-0000-0000-000000000004', 'meena.realty');

create function pg_temp.call_from(ip text, role text) returns void language sql as $$
  select set_config('request.headers', json_build_object('cf-connecting-ip', ip)::text, true),
         set_config('request.jwt.claims', json_build_object('role', role)::text, true);
$$;

set local role service_role;
select pg_temp.call_from('10.0.0.1', 'service_role');
select results_eq($$select username, phone, email from public.reset_target('Kiran.Home', '198.51.100.20')$$,
  $$values ('kiran.home', '919833300001', null::text)$$, 'a username finds its account and the phone to send the code to');
select is((select count(*)::int from public.reset_target('+91 98333 00001', '198.51.100.20')), 3,
  'a phone number finds every account on it');
select results_eq($$select username, phone, email from public.reset_target('MEENA@example.com', '198.51.100.20')$$,
  $$values ('meena.realty', null::text, 'meena@example.com')$$, 'an email finds its account, to send the code by email');
select results_eq($$select phone from public.reset_target('9833300005', '198.51.100.20')$$, $$values ('919833300005')$$,
  'an older phone account is found by its number');
select is_empty($$select * from public.reset_target('7a570000-0000-0000-0000-000000000001@accounts.procap.brickbytes.in', '198.51.100.20')$$,
  'the internal login address finds nothing');

select is(public.issue_phone_code('919833300001', '123456', '198.51.100.21'), 'number_full',
  'a full number gets no sign-up code');
select is(public.issue_phone_code('919833300001', '123456', '198.51.100.21', true), 'ok',
  '... but does get a reset code');
select is(public.use_phone_code('919833300001', '123456', true), 'ok', 'a code can be checked while the person picks an account');
select is(public.use_phone_code('919833300001', '123456'), 'ok', '... and then still used once');
select is(public.use_phone_code('919833300001', '123456', true), 'expired', '... and never again');

reset role;
insert into private.staff_sign_in_attempts (attempt_key) select 'reset-ip:203.0.113.30' from generate_series(1, 10);
set local role service_role;
select throws_ok($$select * from public.reset_target('kiran.home', '203.0.113.30')$$, 'too_many_tries',
  'one network address can look up at most 10 accounts an hour');
reset role;
select ok(not has_function_privilege('anon', 'public.reset_target(text, text)', 'execute')
  and not has_function_privilege('authenticated', 'public.reset_target(text, text)', 'execute'),
  'only the server can look accounts up');

select * from finish();
rollback;
