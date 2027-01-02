-- Friends map rules from the security review: turning the consent off deletes the area itself; areas are kept (the map
-- shows only the last 7 days) but never without consent; suspended, deleted, not-following-back and stale people are not shown; a suspended
-- caller sees nobody.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 6) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 6) n;
-- Person 1 looks at the map. 2: friend, fine. 3: friend, suspended. 4: follows 1, not followed back. 5: friend, area
-- 8 days old. 6: friend, deleted. Everyone allows location.
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002'),
  ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003'),
  ('a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000005'),
  ('a0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000006'),
  ('a0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000001');
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001');
insert into public.consents (user_id, kind, granted, notice_version, created_at)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'location', true, '2026-11-13', now() - interval '1 minute'
  from generate_series(1, 6) n;
insert into public.location_areas (user_id, lat, lng, updated_at)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 26.91, 75.79,
    case when n = 5 then now() - interval '8 days' else now() end
  from generate_series(2, 6) n;
update public.profiles set suspended_at = now() where id = 'a0000000-0000-0000-0000-000000000003';
update public.profiles set deleted_at = now() where id = 'a0000000-0000-0000-0000-000000000006';

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select results_eq($$select full_name from public.friends_on_map()$$, $$values ('Person 2')$$,
  'only live friends with a fresh area: not suspended, deleted, one-way or 8 days old');

-- Person 2 turns location off: the area row itself is gone, not just hidden.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
insert into public.consents (kind, granted, notice_version) values ('location', false, '2026-11-13');
select is((select count(*) from public.my_area()), 0::bigint, 'turning the consent off deletes the stored area');
select is(public.export_my_data() -> 'location_area', 'null'::jsonb, '... and the export no longer holds it');

-- The hourly job keeps old areas (nothing is deleted on a timer) and forgets any area left without consent.
reset role;
insert into public.location_areas (user_id, lat, lng) values ('a0000000-0000-0000-0000-000000000002', 26.91, 75.79);
select private.forget_old_areas();
select is((select count(*) from public.location_areas where user_id = 'a0000000-0000-0000-0000-000000000005'), 1::bigint,
  'an area older than 7 days is kept');
select is((select count(*) from public.location_areas where user_id = 'a0000000-0000-0000-0000-000000000002'), 0::bigint,
  'an area somehow stored without consent is deleted');
select is((select count(*) from public.location_areas where user_id = 'a0000000-0000-0000-0000-000000000003'), 1::bigint,
  'a fresh area with consent stays');
select is((select count(*) from cron.job where jobname = 'forget-old-areas'), 1::bigint, 'the job runs on a schedule');

-- A suspended person sees nobody, even while their last access token still works.
update public.profiles set suspended_at = null where id = 'a0000000-0000-0000-0000-000000000003';
update public.profiles set suspended_at = now() where id = 'a0000000-0000-0000-0000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*) from public.friends_on_map()), 0::bigint, 'a suspended caller sees nobody on the map');

select * from finish();
rollback;
