-- Google sign-in: an account gets a profile only once it has a checked phone number or a checked email (Google checks
-- the email), with the core notice agreed and a registered phone, like every account.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

-- An account with an email that is not checked yet, and no phone.
insert into auth.users (id, email, aud, role)
values ('9009e000-0000-0000-0000-000000000001', 'asha@example.com', 'authenticated', 'authenticated');
insert into public.devices (device_id, user_id, platform)
values ('9009e000-0000-4000-8000-000000000001', '9009e000-0000-0000-0000-000000000001', 'android');
insert into public.consents (user_id, kind, granted, notice_version)
values ('9009e000-0000-0000-0000-000000000001', 'core', true, '2026-11-13');

set local role authenticated;
set local request.jwt.claims = '{"sub": "9009e000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok(
  $$insert into public.profiles (id, full_name, city, confirmed_adult)
    values ('9009e000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true)$$,
  '42501', null, 'an account with no checked phone or email cannot create a profile');

reset role;
-- What Supabase Auth records once Google (or an email code) confirms the address.
update auth.users set email_confirmed_at = now() where id = '9009e000-0000-0000-0000-000000000001';
set local role authenticated;
select lives_ok(
  $$insert into public.profiles (id, full_name, city, confirmed_adult)
    values ('9009e000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true)$$,
  'with its email checked, it creates its profile');

reset role;
select ok(not has_function_privilege('anon', 'private.has_checked_contact(uuid)', 'execute'),
  'visitors cannot ask whether an account has a checked contact');

select * from finish();
rollback;
