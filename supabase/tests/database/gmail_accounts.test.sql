-- Several accounts per Gmail: at most 3; only the account that proved the Gmail (its email or Google sign-in) sees
-- the others it may open; links are made only by the server function.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

-- 1 holds asha@gmail.com; 2, 3 and 4 were made by phone; 5 signs in with Google as ravi@gmail.com; 6 has its own email.
insert into auth.users (id, email, email_confirmed_at, aud, role)
  select ('a3000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid,
    case n when 1 then 'asha@gmail.com' when 6 then 'own@gmail.com'
      else 'a3' || n || '@accounts.procap.brickbytes.in' end,
    now(), 'authenticated', 'authenticated'
  from generate_series(1, 6) n;
insert into auth.identities (provider_id, user_id, identity_data, provider)
  values ('google-ravi', 'a3000000-0000-0000-0000-000000000005', '{"email": "ravi@gmail.com", "sub": "google-ravi"}', 'google');
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a3000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 6) n;

select is(public.link_account_email('a3000000-0000-0000-0000-000000000002', 'Asha@Gmail.com'), 'ok',
  'an account made by phone is linked to a Gmail (in any case)');
select is(public.link_account_email('a3000000-0000-0000-0000-000000000003', 'asha@gmail.com'), 'ok', '... and a second');
select is(public.link_account_email('a3000000-0000-0000-0000-000000000004', 'asha@gmail.com'), 'email_full',
  'a fourth account on one Gmail is refused');
select is(public.link_account_email('a3000000-0000-0000-0000-000000000006', 'asha@gmail.com'), 'has_email',
  'an account with its own email is not linked to another');
select is(public.link_account_email('a3000000-0000-0000-0000-000000000004', 'ravi@gmail.com'), 'ok',
  'a Gmail held through a Google sign-in counts too');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a3000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select results_eq($$select user_id::text from public.my_email_accounts()$$,
  $$values ('a3000000-0000-0000-0000-000000000001'), ('a3000000-0000-0000-0000-000000000002'), ('a3000000-0000-0000-0000-000000000003')$$,
  'the Gmail''s holder sees its accounts, itself first');
select is(public.my_linked_email(), 'asha@gmail.com', 'the holder''s own Gmail shows in Settings');
set local request.jwt.claims = '{"sub": "a3000000-0000-0000-0000-000000000005", "role": "authenticated"}';
select results_eq($$select user_id::text from public.my_email_accounts()$$,
  $$values ('a3000000-0000-0000-0000-000000000005'), ('a3000000-0000-0000-0000-000000000004')$$,
  'a Google sign-in sees the accounts on its Gmail');

set local request.jwt.claims = '{"sub": "a3000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is_empty($$select * from public.my_email_accounts()$$,
  'a linked account cannot open the others: only the Gmail''s holder can');
select is(public.my_linked_email(), 'asha@gmail.com', 'a linked account sees its Gmail in Settings');
select throws_ok($$select public.link_account_email('a3000000-0000-0000-0000-000000000002', 'x@gmail.com')$$,
  '42501', null, 'people cannot link emails themselves');

reset role;
update public.profiles set deleted_at = now() where id = 'a3000000-0000-0000-0000-000000000003';
select is(public.link_account_email('a3000000-0000-0000-0000-000000000004', 'asha@gmail.com'), 'ok',
  'a deleted account frees its place; a linked account may move to another Gmail');
select is((select email from private.account_emails where user_id = 'a3000000-0000-0000-0000-000000000004'),
  'asha@gmail.com', '... and keeps only one Gmail');

select * from finish();
rollback;
