-- my_business_account(): owning a company counts as an approved business account (named after the company), ahead of
-- any application; otherwise the latest application; nothing for anyone else. Each person sees only their own.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

-- 1 owner of a company the ProCap team added (no application), 2 applicant waiting, 3 nobody,
-- 4 editor of that company (not an owner), 5 owner who was turned down once before.
insert into auth.users (id, phone, aud, role)
select ('b2250000-0000-0000-0000-00000000000' || n)::uuid, '942500000' || n, 'authenticated', 'authenticated'
from generate_series(1, 5) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('b2250000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 5) n;
insert into public.companies (id, name, city) values
  ('c2250000-0000-0000-0000-000000000001', 'Aravali Homes', 'jaipur'),
  ('c2250000-0000-0000-0000-000000000002', 'Gulmohar Hills', 'jaipur');
insert into public.company_members (company_id, user_id, role) values
  ('c2250000-0000-0000-0000-000000000001', 'b2250000-0000-0000-0000-000000000001', 'owner'),
  ('c2250000-0000-0000-0000-000000000001', 'b2250000-0000-0000-0000-000000000004', 'editor'),
  ('c2250000-0000-0000-0000-000000000002', 'b2250000-0000-0000-0000-000000000005', 'owner');
insert into public.business_applications
  (user_id, legal_name, city, gst_number, rera_number, rera_document_path, registered_address, status, rejection_reason)
values
  ('b2250000-0000-0000-0000-000000000002', 'Pink City Infra', 'jaipur', '08ABCDE1234F1Z5', 'RAJ/P/2019/1234',
   'b2250000-0000-0000-0000-000000000002/rera.jpg', 'Plot 12, Tonk Road, Jaipur', 'pending', null),
  ('b2250000-0000-0000-0000-000000000005', 'Gulmohar Old Name', 'jaipur', '08ABCDE1234F1Z6', 'RAJ/P/2019/1235',
   'b2250000-0000-0000-0000-000000000005/rera.jpg', 'Plot 14, Tonk Road, Jaipur', 'rejected', 'Blurry photo');

create function pg_temp.account_of(person int) returns text language plpgsql as $$
declare
  answer text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', 'b2250000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
  select a.status || ': ' || a.legal_name into answer from public.my_business_account() a;
  return answer;
end;
$$;

set local role authenticated;

select is(pg_temp.account_of(1), 'approved: Aravali Homes',
  'an owner the ProCap team added, with no application, has an approved business account named after the company');
select is(pg_temp.account_of(2), 'pending: Pink City Infra', 'someone waiting for review sees their application');
select is(pg_temp.account_of(3), null, 'someone with no company and no application has no business account');
select is(pg_temp.account_of(4), null, 'an editor is not the owner, so the company is not their business account');
select is(pg_temp.account_of(5), 'approved: Gulmohar Hills', 'owning a company counts ahead of an older turned-down application');
select is((select count(*)::int from public.my_business_account()), 1, 'each person gets at most their own one account back');

reset role;
set local role anon;
select throws_ok($$select * from public.my_business_account()$$, '42501', null, 'someone not signed in cannot ask');

select * from finish();
rollback;
