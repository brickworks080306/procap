-- ProCap admins open any company's dashboard and can do what its owner does; moderators, verifiers and associates
-- who are not on its staff still cannot.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, phone, aud, role)
  select ('a1900000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9119000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a1900000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 4) n;
-- Person 1 is a ProCap admin, 2 a moderator, 3 a verifier, 4 an associate; none is on the company's staff.
insert into public.staff_members (user_id, role) values
  ('a1900000-0000-0000-0000-000000000001', 'admin'),
  ('a1900000-0000-0000-0000-000000000002', 'moderator'),
  ('a1900000-0000-0000-0000-000000000003', 'verifier');
insert into public.companies (id, name, city) values ('c1900000-0000-0000-0000-000000000001', 'Test Homes', 'jaipur');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1900000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(private.company_role('c1900000-0000-0000-0000-000000000001'), 'owner', 'an admin counts as an owner');
update public.companies set about = 'Set by an admin' where id = 'c1900000-0000-0000-0000-000000000001';
insert into public.company_projects (company_id, name) values ('c1900000-0000-0000-0000-000000000001', 'Admin Greens');
select is((select count(*) from public.company_projects where name = 'Admin Greens'), 1::bigint,
  'an admin adds a project');

set local request.jwt.claims = '{"sub": "a1900000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is(private.company_role('c1900000-0000-0000-0000-000000000001'), null, 'a moderator does not');
set local request.jwt.claims = '{"sub": "a1900000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is(private.company_role('c1900000-0000-0000-0000-000000000001'), null, 'a verifier does not');
set local request.jwt.claims = '{"sub": "a1900000-0000-0000-0000-000000000004", "role": "authenticated"}';
select is(private.company_role('c1900000-0000-0000-0000-000000000001'), null, 'an associate does not');
update public.companies set about = 'Set by an associate' where id = 'c1900000-0000-0000-0000-000000000001';
delete from public.company_projects where name = 'Admin Greens';

reset role;
select is((select about from public.companies where id = 'c1900000-0000-0000-0000-000000000001'), 'Set by an admin',
  'the admin changed the page and the associate could not');
select is((select count(*) from public.company_projects where name = 'Admin Greens'), 1::bigint,
  'an associate cannot remove the project');

select * from finish();
rollback;
