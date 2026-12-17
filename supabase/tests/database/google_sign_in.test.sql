-- Google sign-in: an account made with Google gets a profile only once it has confirmed a phone number (one phone,
-- one account), with the core notice agreed and a registered phone, like every account.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

-- A Google account: an email, no phone yet.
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
  '42501', null, 'a Google account cannot create a profile before confirming a phone number');

reset role;
-- What Supabase Auth does once the code sent to the new number is confirmed.
update auth.users set phone = '919000000001', phone_confirmed_at = now() where id = '9009e000-0000-0000-0000-000000000001';
set local role authenticated;
select lives_ok(
  $$insert into public.profiles (id, full_name, city, confirmed_adult)
    values ('9009e000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true)$$,
  'with its phone confirmed, it creates its profile');

reset role;
select ok(not has_function_privilege('anon', 'private.has_confirmed_phone(uuid)', 'execute'),
  'visitors cannot ask whether an account has a phone');

select * from finish();
rollback;
