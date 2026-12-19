-- Hired associates: a company invites and the person accepts, or the person applies and the company approves. Everyone
-- sees a company's offers, but only its active associates opt in. Staff see who opted in; outsiders never do.
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

insert into auth.users (id, phone, aud, role)
  select ('a2000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9120000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a2000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 4) n;
-- Person 1 edits Shree Homes; 2 is invited, 3 applies, 4 is an outsider.
insert into public.companies (id, name, city) values ('c2000000-0000-0000-0000-000000000001', 'Shree Homes', 'jaipur');
insert into public.company_members (company_id, user_id, role)
  values ('c2000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001', 'editor');
insert into public.company_offers (id, company_id, kind, title, starts_on, ends_on) values
  ('f2000000-0000-0000-0000-000000000001', 'c2000000-0000-0000-0000-000000000001', 'target', 'Book 3 flats',
   current_date - 1, current_date + 30);

set local role authenticated;
-- Staff invite person 2.
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(public.invite_associate('c2000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002'),
  'invited', 'staff invite a person');

-- Person 4 is not hired: sees the offer, cannot opt in, cannot invite, cannot see who opted in.
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select is((select count(*) from public.company_offers where company_id = 'c2000000-0000-0000-0000-000000000001'), 1::bigint,
  'everyone sees a running offer');
select throws_ok($$insert into public.offer_opt_ins (offer_id) values ('f2000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'someone who is not hired cannot opt in');
select throws_ok($$select public.invite_associate('c2000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000004')$$,
  '42501', null, 'only company staff invite');
select throws_ok($$select * from public.offer_opt_in_people('f2000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'outsiders do not see who opted in');
select is((select count(*) from public.company_associates), 0::bigint, 'outsiders see no one''s links');

-- Person 2 cannot opt in while only invited; accepting makes them an associate who can.
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$insert into public.offer_opt_ins (offer_id) values ('f2000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'an invited person cannot opt in yet');
select is(public.join_company('c2000000-0000-0000-0000-000000000001'), 'active', 'accepting the invite makes them an associate');
select lives_ok($$insert into public.offer_opt_ins (offer_id) values ('f2000000-0000-0000-0000-000000000001')$$,
  'an associate opts in');
select is(jsonb_array_length(public.export_my_data() -> 'company_associates'), 1, 'the link is in their data export');

-- Person 3 applies; staff approve.
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is(public.join_company('c2000000-0000-0000-0000-000000000001'), 'applied', 'a person applies');
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(public.invite_associate('c2000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000003'),
  'active', 'staff approve the application');
select results_eq($$select full_name from public.offer_opt_in_people('f2000000-0000-0000-0000-000000000001')$$,
  $$values ('Person 2')$$, 'staff see who opted in');

-- Staff remove person 2: the row stays, ended, and they can no longer opt in.
select lives_ok($$select public.remove_associate('c2000000-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002')$$,
  'staff end an associate');
set local request.jwt.claims = '{"sub": "a2000000-0000-0000-0000-000000000002", "role": "authenticated"}';
delete from public.offer_opt_ins where user_id = 'a2000000-0000-0000-0000-000000000002';
select throws_ok($$insert into public.offer_opt_ins (offer_id) values ('f2000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'a former associate cannot opt in');

reset role;
select results_eq($$select status from public.company_associates
    where company_id = 'c2000000-0000-0000-0000-000000000001' order by user_id$$,
  $$values ('ended'), ('active')$$, 'ended links are kept, not deleted');

select * from finish();
rollback;
