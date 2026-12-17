-- Business verification: people apply only as themselves with a document from their own folder; nobody but
-- verifiers and admins sees the owner's contact details or reviews; approving makes the applicant the owner of a new
-- company, and a GST number can belong to only one approved company.
begin;
create extension if not exists pgtap with schema extensions;
select plan(22);

-- 1 applicant, 2 other person, 3 verifier, 4 moderator.
insert into auth.users (id, phone, aud, role)
select ('b1170000-0000-0000-0000-00000000000' || n)::uuid, '947100000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('b1170000-0000-0000-0000-000000000001', 'Applicant', 'jaipur', true),
  ('b1170000-0000-0000-0000-000000000002', 'Other', 'jaipur', true),
  ('b1170000-0000-0000-0000-000000000003', 'Verifier', 'jaipur', true),
  ('b1170000-0000-0000-0000-000000000004', 'Moderator', 'jaipur', true);
insert into public.staff_members (user_id, role) values
  ('b1170000-0000-0000-0000-000000000003', 'verifier'),
  ('b1170000-0000-0000-0000-000000000004', 'moderator');

create function pg_temp.act_as(person int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', 'b1170000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.apply(document text, gst text default '08ABCDE1234F1Z5', phone text default '9876543210')
returns bigint language sql as $$
  select public.submit_business_application('Aravali Homes Pvt Ltd', 'jaipur', gst, 'RAJ/P/2019/1234', document,
    'Plot 12, Tonk Road, Jaipur 302018', null, 'Ravi Sharma', phone, 'Owner@Example.com');
$$;

set local role authenticated;

select pg_temp.act_as(2);
insert into storage.objects (bucket_id, name) values ('business-documents', 'b1170000-0000-0000-0000-000000000002/rera.jpg');

select pg_temp.act_as(1);
select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('business-documents', 'b1170000-0000-0000-0000-000000000001/rera.jpg')$$,
  'an applicant uploads their RERA document into their own folder');
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('business-documents', 'b1170000-0000-0000-0000-000000000002/mine.jpg')$$,
  '42501', null, 'nobody uploads into someone else''s folder');
select throws_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000002/rera.jpg')$$,
  'P0001', 'document_missing', 'an application cannot point at someone else''s document');
select throws_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000001/rera.jpg', '08abcde')$$,
  '23514', null, 'the GST number must be a real 15-character GST number');
select throws_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000001/rera.jpg', '08ABCDE1234F1Z5', '12345')$$,
  '23514', null, 'the owner''s mobile number must be a 10-digit Indian number');
select lives_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000001/rera.jpg')$$,
  'an applicant sends their business details');
select is((select status from public.business_applications), 'pending', 'the application waits for review, and the applicant sees it');
select throws_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000001/rera.jpg')$$,
  'P0001', 'already_waiting', 'only one application waits at a time');
select throws_ok($$select * from private.business_application_contacts$$,
  '42501', null, 'the app can never read the owner''s mobile number or email');
select throws_ok($$update public.business_applications set status = 'approved'$$,
  '42501', null, 'an applicant cannot approve their own application');
select throws_ok($$select * from public.business_queue()$$,
  '42501', null, 'an applicant cannot open the review queue');

select pg_temp.act_as(2);
select is((select count(*)::int from public.business_applications), 0, 'other people do not see someone''s application');
select is((select count(*)::int from storage.objects where bucket_id = 'business-documents' and name like 'b1170000-0000-0000-0000-000000000001/%'),
  0, 'other people cannot open someone''s documents');

select pg_temp.act_as(4);
select throws_ok($$select * from public.business_queue()$$, '42501', null, 'a moderator cannot review businesses');

select pg_temp.act_as(3);
select is((select email from public.business_queue()), 'owner@example.com', 'a verifier sees the application with its owner''s email');
select is((select count(*)::int from storage.objects where bucket_id = 'business-documents' and name like 'b1170000-0000-0000-0000-000000000001/%'),
  1, 'a verifier opens the RERA document');
select throws_ok(
  $$select * from public.review_business_application((select application_id from public.business_queue()), false, ' ')$$,
  'P0001', 'reason_needed', 'a rejection needs a reason the applicant will see');
select is(
  (select legal_name from public.review_business_application((select application_id from public.business_queue()), true)),
  'Aravali Homes Pvt Ltd', 'approving returns the company name and email for the welcome email');

reset role;
select is(
  (select m.role from public.company_members m join public.companies c on c.id = m.company_id
   where c.name = 'Aravali Homes Pvt Ltd' and m.user_id = 'b1170000-0000-0000-0000-000000000001'),
  'owner', 'approving creates the company with the applicant as its owner');
select is(
  (select count(*)::int from public.notifications where user_id = 'b1170000-0000-0000-0000-000000000001' and kind = 'business_approved'),
  1, 'the applicant is told in the app');

set local role authenticated;
select pg_temp.act_as(2);
select throws_ok($$select pg_temp.apply('b1170000-0000-0000-0000-000000000002/rera.jpg')$$,
  'P0001', 'gst_already_registered', 'a GST number belongs to only one approved company');
select throws_ok(
  $$insert into public.business_applications (user_id, legal_name, city, gst_number, rera_number, rera_document_path, registered_address)
    values ('b1170000-0000-0000-0000-000000000002', 'X Ltd', 'jaipur', '08ABCDE1234F1Z6', 'RAJ/P/1', 'x', 'Somewhere long enough')$$,
  '42501', null, 'applications are sent only through the checks, never written directly');

select * from finish();
rollback;
