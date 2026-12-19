-- Offers and targets: company staff post them with dates; associates see only current ones; each person's view and
-- opt-in counts once; the company sees the counts, never who; people see only their own views and opt-ins.
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 3) n;
-- Person 1 edits Shree Homes; 2 and 3 are associates.
insert into public.companies (id, name, city) values ('c0000000-0000-0000-0000-000000000001', 'Shree Homes', 'jaipur');
insert into public.company_members (company_id, user_id, role) values ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'editor');
insert into public.company_associates (company_id, user_id, status) values
  ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 'active'),
  ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003', 'active');

-- One offer running now and one starting next month.
insert into public.company_offers (id, company_id, kind, title, details, starts_on, ends_on) values
  ('f0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'incentive', 'Diwali bonus',
   '1% extra on every plot sold', current_date - 1, current_date + 30),
  ('f0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'target', 'Next month',
   'Sell 5 plots', current_date + 31, current_date + 60);

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$insert into public.company_offers (company_id, kind, title, details, starts_on, ends_on) values
    ('c0000000-0000-0000-0000-000000000001', 'target', 'Weekend push', 'Two site visits', current_date + 40, current_date + 41)$$,
  'company staff post an offer');
select throws_ok($$insert into public.company_offers (company_id, kind, title, starts_on, ends_on) values
    ('c0000000-0000-0000-0000-000000000001', 'target', 'Backwards', current_date, current_date - 1)$$,
  '23514', null, 'an offer cannot end before it starts');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select title from public.company_offers$$, $$values ('Diwali bonus')$$,
  'associates see only offers running today');
select throws_ok($$insert into public.company_offers (company_id, kind, title, starts_on, ends_on) values
    ('c0000000-0000-0000-0000-000000000001', 'target', 'Fake', current_date, current_date)$$,
  '42501', null, 'associates cannot post offers');
insert into public.offer_views (offer_id) values ('f0000000-0000-0000-0000-000000000001');
select throws_ok($$insert into public.offer_views (offer_id) values ('f0000000-0000-0000-0000-000000000001')$$,
  '23505', null, 'a person''s view counts once');
insert into public.offer_opt_ins (offer_id) values ('f0000000-0000-0000-0000-000000000001');
select throws_ok($$insert into public.offer_opt_ins (offer_id) values ('f0000000-0000-0000-0000-000000000002')$$,
  '42501', null, 'nobody opts in to an offer that is not running');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
insert into public.offer_views (offer_id) values ('f0000000-0000-0000-0000-000000000001');
select is((select count(*) from public.offer_opt_ins), 0::bigint, 'people see only their own opt-ins');
select is(jsonb_array_length(public.export_my_data() -> 'offer_views'), 1, 'a person''s export lists the offers they viewed');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select results_eq($$select view_count, opt_in_count from public.company_offer_counts('c0000000-0000-0000-0000-000000000001')
    where offer_id = 'f0000000-0000-0000-0000-000000000001'$$,
  $$values (2, 1)$$, 'the company sees two views and one opt-in');
select is((select count(*) from public.offer_opt_ins), 0::bigint, '... but not who opted in');
select is((select count(*) from public.company_offers), 3::bigint, 'company staff see their future offers too');

select * from finish();
rollback;
