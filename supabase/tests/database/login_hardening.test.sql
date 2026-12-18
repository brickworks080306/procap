-- Login hardening (security review 2026-12-18): password log-in and sign-up codes are limited per network address,
-- a stranger cannot lock someone out from one address, ProCap sends at most 3,000 sign-up codes a day, look-alike
-- ProCap names are reserved and a renamed username stays its owner's for 14 days.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

insert into auth.users (id, phone, email, email_confirmed_at, encrypted_password, aud, role) values
  ('7a560000-0000-0000-0000-000000000001', null, 'asha@example.com', now(), extensions.crypt('asha-pass-1', extensions.gen_salt('bf')), 'authenticated', 'authenticated'),
  ('7a560000-0000-0000-0000-000000000002', null, 'ravi@example.com', now(), extensions.crypt('ravi-pass-2', extensions.gen_salt('bf')), 'authenticated', 'authenticated');
insert into public.usernames (user_id, username, changed_at) values
  ('7a560000-0000-0000-0000-000000000001', 'asha.old', now() - interval '30 days');

create function pg_temp.call_from(ip text, role text) returns void language sql as $$
  select set_config('request.headers', json_build_object('cf-connecting-ip', ip)::text, true),
         set_config('request.jwt.claims', json_build_object('role', role)::text, true);
$$;
create function pg_temp.act_as(person int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '7a560000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;

-- Password log-in.
insert into private.staff_sign_in_attempts (attempt_key) select 'login-ip:203.0.113.7' from generate_series(1, 30);
insert into private.staff_sign_in_attempts (attempt_key) select 'login:asha.old:198.51.100.1' from generate_series(1, 10);
set local role anon;
select pg_temp.call_from('203.0.113.7', 'anon');
select throws_ok($$select * from public.login_handle('asha.old', 'asha-pass-1')$$, 'too_many_tries',
  'after 30 tries from one network address in 15 minutes, logging in from it waits');
select throws_ok($$select * from public.login_handle('asha.old', 'asha-pass-1', '192.0.2.50')$$, 'too_many_tries',
  '... and a visitor cannot dodge that by naming another address');
select pg_temp.call_from('198.51.100.1', 'anon');
select throws_ok($$select * from public.login_handle('asha.old', 'asha-pass-1')$$, 'too_many_tries',
  'after 10 tries for one name from one address, that address waits');
select pg_temp.call_from('198.51.100.2', 'anon');
select results_eq($$select email from public.login_handle('ASHA.OLD', 'asha-pass-1')$$, $$values ('asha@example.com')$$,
  '... but the person still logs in from their own address');
select is_empty($$select * from public.login_handle('nobody.at.all', 'any-pass-1')$$, 'an unknown name returns nothing');
reset role;
set local role service_role;
select pg_temp.call_from('10.0.0.1', 'service_role');
select results_eq($$select email from public.login_handle('ravi@example.com', 'ravi-pass-2', '198.51.100.9')$$,
  $$values ('ravi@example.com')$$, 'the website logs people in, passing their address');
reset role;
select ok(exists (select 1 from private.staff_sign_in_attempts where attempt_key = 'login-ip:198.51.100.9'),
  '... which is the address that is counted');
select ok(not has_function_privilege('anon', 'private.caller_ip(text)', 'execute'), 'visitors cannot call the address helper');

-- Sign-up codes.
insert into private.staff_sign_in_attempts (attempt_key) select 'sms-ip-hour:203.0.113.8' from generate_series(1, 5);
set local role service_role;
select pg_temp.call_from('10.0.0.1', 'service_role');
select is(public.issue_phone_code('919822200001', '123456', '203.0.113.8'), 'too_many_codes',
  'one network address gets at most 5 sign-up codes an hour, whatever the numbers');
select is(public.issue_phone_code('919822200001', '123456', '203.0.113.9'), 'ok', 'another address still gets a code');
reset role;
insert into private.phone_codes (phone, code_hash, expires_at, sent_at)
values ('919822200002', 'x', now(), (select array_agg(now() - interval '3 hours') from generate_series(1, 10)));
set local role service_role;
select is(public.issue_phone_code('919822200002', '123456', '203.0.113.10'), 'too_many_codes',
  'one number gets at most 10 codes a day');
reset role;
insert into private.staff_sign_in_attempts (attempt_key) select 'sms-all-day' from generate_series(1, 3000);
set local role service_role;
select is(public.issue_phone_code('919822200003', '123456', '203.0.113.11'), 'busy',
  'ProCap sends at most 3,000 sign-up codes a day, so strangers cannot run up the SMS bill');
reset role;
select ok(not has_function_privilege('anon', 'public.issue_phone_code(text, text, text, boolean)', 'execute'),
  'visitors cannot make sign-up codes themselves');
select ok(exists (select 1 from cron.job where jobname = 'forget-phone-codes'), 'old sign-up codes are deleted every day');

-- Usernames.
set local role authenticated;
select pg_temp.act_as(2);
select throws_ok($$select public.set_my_username('procapindia')$$, 'username_reserved', 'a name containing procap is reserved');
select throws_ok($$select public.set_my_username('brick_bytes.jaipur')$$, 'username_reserved', '... also with dots or underscores');
select throws_ok($$select public.set_my_username('pr0cap.team1')$$, 'username_reserved', '... also written with a zero');
select pg_temp.act_as(1);
select public.set_my_username('asha.new');
select pg_temp.act_as(2);
select throws_ok($$select public.set_my_username('asha.old')$$, 'username_taken',
  'a name its owner just changed away from stays theirs for 14 days');
select ok(not public.username_available('asha.old'), '... and the signup screen shows it as taken');

select * from finish();
rollback;
