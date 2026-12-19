-- Admin data export: only admins ask for and see exports; phones and emails only when an admin ticks them in with a
-- reason, and only for People and Companies; a range is at most a year and never in the future; rows come in date
-- order, page by page; points, levels and daily totals are right; one builder at a time holds an export; every
-- request and download is logged; only admins read the files; nobody else can call the builder's functions.
begin;
create extension if not exists pgtap with schema extensions;
select plan(25);

-- 01 admin, 02 moderator; 03-05 people who joined in March 2020 (a range no real data falls in).
insert into auth.users (id, phone, email, aud, role) values
  ('e0e00000-0000-0000-0000-000000000001', '948100000001', null, 'authenticated', 'authenticated'),
  ('e0e00000-0000-0000-0000-000000000002', '948100000002', null, 'authenticated', 'authenticated'),
  ('e0e00000-0000-0000-0000-000000000003', null, 'e0e00000-0000-0000-0000-000000000003@accounts.procap.brickbytes.in', 'authenticated', 'authenticated'),
  ('e0e00000-0000-0000-0000-000000000004', null, 'neha.export@example.com', 'authenticated', 'authenticated'),
  ('e0e00000-0000-0000-0000-000000000005', '948100000005', null, 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult, created_at) values
  ('e0e00000-0000-0000-0000-000000000001', 'Export Admin', 'jaipur', true, now()),
  ('e0e00000-0000-0000-0000-000000000002', 'Export Moderator', 'jaipur', true, now()),
  ('e0e00000-0000-0000-0000-000000000003', 'Kiran Export', 'jaipur', true, '2020-03-10 10:00+05:30'),
  ('e0e00000-0000-0000-0000-000000000004', 'Neha Export', 'jaipur', true, '2020-03-10 11:00+05:30'),
  ('e0e00000-0000-0000-0000-000000000005', 'Ravi Export', 'kota', true, '2020-03-12 09:00+05:30');
insert into private.account_phones (user_id, phone) values ('e0e00000-0000-0000-0000-000000000003', '919811177003');
insert into public.staff_members (user_id, role) values
  ('e0e00000-0000-0000-0000-000000000001', 'admin'),
  ('e0e00000-0000-0000-0000-000000000002', 'moderator');
insert into public.point_events (user_id, source, points, source_key) values
  ('e0e00000-0000-0000-0000-000000000004', 'post', 400, 'export-test-1'),
  ('e0e00000-0000-0000-0000-000000000004', 'post', 300, 'export-test-2');

create function pg_temp.act_as(person int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', 'e0e00000-0000-0000-0000-00000000000' || person, 'role', 'authenticated')::text, true);
$$;
create temp table made (name text primary key, id uuid);
grant all on made to public;

-- Asking.
set local role authenticated;
select pg_temp.act_as(2);
select throws_ok($$select public.request_export('people', '2020-03-01', '2020-03-31')$$, '42501', null,
  'a moderator cannot ask for an export');
select pg_temp.act_as(1);
insert into made values ('plain', public.request_export('people', '2020-03-01', '2020-03-31'));
insert into made values ('contacts', public.request_export('people', '2020-03-01', '2020-03-31', true, 'Calling new members'));
insert into made values ('activity', public.request_export('activity', '2020-03-09', '2020-03-12'));
select is((select count(*)::int from made where id is not null), 3, 'an admin asks for exports');
select throws_ok($$select public.request_export('people', '2020-03-01', '2020-03-31', true)$$, 'reason_needed',
  'phones and emails need a reason');
select throws_ok($$select public.request_export('posts', '2020-03-01', '2020-03-31', true, 'why not')$$, 'reason_needed',
  '... and only People and Companies can include them');
select throws_ok($$select public.request_export('posts', '2019-01-01', '2020-03-31')$$, 'bad_range',
  'a range is at most a year');
select throws_ok($$select public.request_export('posts', current_date, current_date + 3)$$, 'bad_range',
  '... and never in the future');
select is((select count(*)::int from public.admin_exports where id in (select id from made)), 3, 'admins see the exports');
select pg_temp.act_as(2);
select is((select count(*)::int from public.admin_exports), 0, 'moderators see none');
reset role;
select ok((select count(*) = 2 from public.audit_log where action = 'export.requested'
  and target_id in (select id::text from made where name in ('plain', 'contacts'))), 'every request is logged');
select is((select details ->> 'reason' from public.audit_log where action = 'export.requested'
  and target_id = (select id::text from made where name = 'contacts')), 'Calling new members', '... with its reason');

-- Rows.
set local role service_role;
select results_eq(
  $$select row_data ->> 'name' from public.export_rows((select id from made where name = 'plain'), null, 10)$$,
  $$values ('Kiran Export'), ('Neha Export'), ('Ravi Export')$$, 'people come in the order they joined');
select is_empty(
  $$select 1 from public.export_rows((select id from made where name = 'plain'), null, 10)
    where row_data ->> 'phone' is not null or row_data ->> 'email' is not null$$,
  'without contacts there is no phone or email');
select results_eq(
  $$select row_data ->> 'phone', row_data ->> 'email' from public.export_rows((select id from made where name = 'contacts'), null, 10)$$,
  $$values ('919811177003', null), (null, 'neha.export@example.com'), ('948100000005', null)$$,
  'with contacts: phones, and real emails but never the internal login address');
select results_eq(
  $$select row_data ->> 'name' from public.export_rows((select id from made where name = 'plain'),
    (select next_after from public.export_rows((select id from made where name = 'plain'), null, 2) offset 1), 10)$$,
  $$values ('Ravi Export')$$, 'the next page carries on after the last row');
select results_eq(
  $$select (row_data ->> 'points')::int, (row_data ->> 'level')::int from public.export_rows((select id from made where name = 'plain'), null, 10)
    where row_data ->> 'name' = 'Neha Export'$$,
  $$values (700, 3)$$, 'points are added up and the level follows them');
select results_eq(
  $$select row_data ->> 'day', row_data ->> 'city', (row_data ->> 'sign_ups')::int
    from public.export_rows((select id from made where name = 'activity'), null, 100) where (row_data ->> 'sign_ups')::int > 0$$,
  $$values ('2020-03-10', 'jaipur', 2), ('2020-03-12', 'kota', 1)$$, 'activity adds up sign-ups per India day and city');
select is((select count(distinct row_data ->> 'day')::int from public.export_rows((select id from made where name = 'activity'), null, 100)),
  4, '... with a row for every day, even a quiet one');

-- Building.
select is((select id from public.claim_export()), (select id from made where name = 'plain'), 'the oldest waiting export is built first');
select isnt((select id from public.claim_export()), (select id from made where name = 'plain'), '... and a second run never takes the same one');
select public.save_export_part((select id from made where name = 'plain'), 1, 3, 'x', true);
select results_eq($$select status, parts, row_count::int from public.admin_exports where id = (select id from made where name = 'plain')$$,
  $$values ('ready', 1, 3)$$, 'a saved last part makes the export ready');
reset role;

-- Downloading.
insert into storage.objects (bucket_id, name) values ('exports', 'e0e-test/part-1.csv');
set local role authenticated;
select pg_temp.act_as(1);
select public.log_export_download((select id from made where name = 'plain'), 1);
select throws_ok($$select public.log_export_download((select id from made where name = 'plain'), 2)$$, 'not_found',
  'there is no part 2 to download');
select is((select count(*)::int from storage.objects where bucket_id = 'exports' and name = 'e0e-test/part-1.csv'), 1,
  'admins read export files');
select pg_temp.act_as(2);
select is((select count(*)::int from storage.objects where bucket_id = 'exports'), 0, '... moderators do not');
reset role;
select ok(exists (select 1 from public.audit_log where action = 'export.downloaded'
  and target_id = (select id::text from made where name = 'plain')), 'every download is logged');
select ok(not has_function_privilege('authenticated', 'public.export_rows(uuid, text, integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.claim_export()', 'execute'),
  'nobody but the server builds exports');

select * from finish();
rollback;
