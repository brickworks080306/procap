-- Friends map: people with the location consent share an approximate area (rounded on the server, so the exact point
-- is never stored); their friends (people they follow who follow back) see it unless hidden from; turning the consent off takes them off every map.
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 4) n;
-- Person 1 is friends with 2 and 3; 4 follows 1, who does not follow back. 1 and 4 allow location; 2 does not.
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002'),
  ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003'),
  ('a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001');
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001');
insert into public.consents (user_id, kind, granted, notice_version, created_at) values
  ('a0000000-0000-0000-0000-000000000001', 'location', true, '2026-11-13', now() - interval '1 minute'),
  ('a0000000-0000-0000-0000-000000000004', 'location', true, '2026-11-13', now() - interval '1 minute');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$select public.set_my_area(26.912434, 75.787270)$$, 'a person who allows it shares where they are');
select results_eq($$select lat, lng from public.my_area()$$, $$values (26.91::numeric, 75.79::numeric)$$,
  'only an area about a kilometre wide is stored, never the exact point');
select throws_ok($$select * from public.location_areas$$, '42501', null, 'nobody reads the areas table directly');
select throws_ok($$select * from public.map_hidden_from$$, '42501', null,
  'nobody reads who is hidden from whom directly');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$select public.set_my_area(26.9, 75.8)$$, 'P0001', 'consent_needed', 'without the location consent nothing is stored');
select results_eq($$select full_name, lat, lng from public.friends_on_map()$$, $$values ('Person 1', 26.91::numeric, 75.79::numeric)$$,
  'a friend sees the area');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select public.set_my_area(26.8, 75.8);
select is((select count(*) from public.friends_on_map()), 0::bigint, 'following someone is not enough: they must follow back');

-- Person 1 hides from person 3.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$select public.hide_on_map_from('a0000000-0000-0000-0000-000000000003', true)$$, 'a person hides from one friend');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select count(*) from public.friends_on_map()), 0::bigint, 'the hidden-from friend never sees them');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.friends_on_map()), 1::bigint, 'other friends still do');

-- Person 1 turns location off: gone from every map at once.
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
insert into public.consents (kind, granted, notice_version) values ('location', false, '2026-11-13');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.friends_on_map()), 0::bigint, 'turning the consent off removes the person from all maps');

select * from finish();
rollback;
