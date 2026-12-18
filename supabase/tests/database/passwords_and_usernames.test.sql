-- Passwords and usernames: unique usernames with Instagram-style rules; log in by username, phone or email and
-- password without saying who is on ProCap; up to 3 accounts per phone number; SMS codes hashed and used once;
-- several accounts on one device; a checked email is enough for a profile.
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

-- 1 an older account that logs in with its phone, 2 and 3 accounts made by phone on the same number,
-- 4 an email account, 5 an account with no password yet.
insert into auth.users (id, phone, email, email_confirmed_at, encrypted_password, aud, role) values
  ('7a550000-0000-0000-0000-000000000001', '919811100001', null, null, extensions.crypt('first-pass-1', extensions.gen_salt('bf')), 'authenticated', 'authenticated'),
  ('7a550000-0000-0000-0000-000000000002', null, '7a550000-0000-0000-0000-000000000002@accounts.procap.brickbytes.in', now(), extensions.crypt('second-pass-2', extensions.gen_salt('bf')), 'authenticated', 'authenticated'),
  ('7a550000-0000-0000-0000-000000000003', null, '7a550000-0000-0000-0000-000000000003@accounts.procap.brickbytes.in', now(), extensions.crypt('third-pass-3', extensions.gen_salt('bf')), 'authenticated', 'authenticated'),
  ('7a550000-0000-0000-0000-000000000004', null, 'neha@example.com', now(), extensions.crypt('email-pass-4', extensions.gen_salt('bf')), 'authenticated', 'authenticated'),
  ('7a550000-0000-0000-0000-000000000005', '919811100005', null, null, '', 'authenticated', 'authenticated');

create function pg_temp.act_as(person int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '7a550000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;

-- Accounts 2 and 3 are made by the signup server function (service role) on account 1's number.
set local role service_role;
select is(public.finish_phone_account('7a550000-0000-0000-0000-000000000002', '919811100001', 'Ravi.Sharma'), 'ok',
  'a second account on a number gets its username and number');
select is(public.finish_phone_account('7a550000-0000-0000-0000-000000000003', '919811100001', 'ravi.sharma'), 'username_taken',
  'a username is unique, whatever the capital letters');
select is(public.finish_phone_account('7a550000-0000-0000-0000-000000000003', '919811100001', 'ravi_business'), 'ok',
  'a third account on the same number is allowed');
select is(public.issue_phone_code('919811100001', '123456'), 'number_full', 'a fourth account on the number is refused');
select is(public.issue_phone_code('919811100009', '123456'), 'ok', 'a code goes to a new number');
select is(public.use_phone_code('919811100009', '654321'), 'wrong_code', 'a wrong code is refused');
select is(public.use_phone_code('919811100009', '123456'), 'ok', 'the right code works');
select is(public.use_phone_code('919811100009', '123456'), 'expired', '... once only');
reset role;
select isnt((select code_hash from private.phone_codes where phone = '919811100009'), '123456', 'codes are stored hashed');

-- Usernames.
set local role authenticated;
select pg_temp.act_as(5);
select throws_ok($$select public.set_my_username('ravi_business')$$, 'username_taken', 'someone else''s username is refused');
select pg_temp.act_as(1);
select is(public.set_my_username('Asha.Meena'), 'asha.meena', 'a person picks a username, saved in small letters');
select throws_ok($$select public.set_my_username('ab')$$, 'username_invalid', 'too short is refused');
select throws_ok($$select public.set_my_username('asha..meena')$$, 'username_invalid', 'two dots in a row are refused');
select throws_ok($$select public.set_my_username('procap.help')$$, 'username_reserved', 'names that look like ProCap are refused');
select throws_ok($$select public.set_my_username('asha.new')$$, 'username_too_soon', 'a change within 14 days is refused');
select ok(not public.username_available('ASHA.MEENA') and public.username_available('asha.other'),
  'the signup screen can ask whether a username is free');

-- Log in.
reset role;
set local role anon;
select results_eq($$select phone from public.login_handle('919811100001', 'first-pass-1')$$, $$values ('919811100001')$$,
  'an older account logs in with its phone number and password');
select results_eq($$select email from public.login_handle('98111 00001', 'second-pass-2')$$,
  $$values ('7a550000-0000-0000-0000-000000000002@accounts.procap.brickbytes.in')$$,
  'the same number and another password open the second account on it');
select results_eq($$select email from public.login_handle('Ravi_Business', 'third-pass-3')$$,
  $$values ('7a550000-0000-0000-0000-000000000003@accounts.procap.brickbytes.in')$$, 'a username and password log in');
select results_eq($$select email from public.login_handle('Neha@Example.com', 'email-pass-4')$$, $$values ('neha@example.com')$$,
  'an email and password log in');
select is_empty($$select * from public.login_handle('ravi_business', 'wrong-pass')$$, 'a wrong password returns nothing');
select is_empty($$select * from public.login_handle('nobody.here', 'any-pass-1')$$, '... the same as an unknown name');
select is_empty($$select * from public.login_handle('7a550000-0000-0000-0000-000000000002@accounts.procap.brickbytes.in', 'second-pass-2')$$,
  'the internal login address is not a way in');
select throws_ok($$select count(*) from (select public.login_handle('ravi_business', 'wrong-' || n) from generate_series(1, 9) n) t$$,
  'too_many_tries', 'after 10 tries for one name in 15 minutes, logging in waits');
select throws_ok($$select public.issue_phone_code('919811100008', '123456')$$, '42501', null,
  'visitors cannot make SMS codes themselves');

-- Several accounts on one device; a checked email is enough for a profile.
reset role;
set local role authenticated;
select pg_temp.act_as(1);
select public.register_device('7a55d000-0000-4000-8000-000000000001', 'android');
select pg_temp.act_as(4);
select lives_ok($$select public.register_device('7a55d000-0000-4000-8000-000000000001', 'android')$$,
  'a second account signs in on the same phone');
reset role;
insert into public.consents (user_id, kind, granted, notice_version) values ('7a550000-0000-0000-0000-000000000004', 'core', true, '2026-11-13');
set local role authenticated;
select lives_ok($$insert into public.profiles (id, full_name, city, confirmed_adult) values ('7a550000-0000-0000-0000-000000000004', 'Neha', 'jaipur', true)$$,
  'an account with a checked email creates its profile');

reset role;
select ok(has_function_privilege('service_role', 'public.username_available(text)', 'execute'),
  'the phone-signup server function can check whether a username is free');

select * from finish();
rollback;
