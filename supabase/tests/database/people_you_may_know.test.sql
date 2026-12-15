-- People you may know: mutual connections count most, then the same company, the same city, a verified tick and a
-- follow either way; people whose posts I engage with rise only with the personalised-feed consent; a suspended
-- connection is no mutual link; people from elsewhere with no link stay out.
begin;
create extension if not exists pgtap with schema extensions;
select plan(4);

insert into auth.users (id, phone, aud, role)
select ('f4000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9462000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 11) n;
insert into public.profiles (id, full_name, city, company_name, confirmed_adult) values
  ('f4000000-0000-0000-0000-000000000001', 'Me', 'jaipur', 'Shree Homes', true),
  ('f4000000-0000-0000-0000-000000000002', 'Friend A', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000003', 'Friend B', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000004', 'Two mutuals in Kota', 'kota', null, true),
  ('f4000000-0000-0000-0000-000000000005', 'Verified neighbour', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000006', 'Plain neighbour', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000007', 'Follows me from Delhi', 'delhi', null, true),
  ('f4000000-0000-0000-0000-000000000008', 'Stranger in Delhi', 'delhi', null, true),
  ('f4000000-0000-0000-0000-000000000009', 'Neighbour I like', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000010', 'Suspended friend', 'jaipur', null, true),
  ('f4000000-0000-0000-0000-000000000011', 'Colleague in Udaipur', 'udaipur', 'shree homes', true);
update public.profiles set verified = true where id = 'f4000000-0000-0000-0000-000000000005';
insert into public.connections (requester_id, addressee_id, status, connected_at) values
  ('f4000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000002', 'accepted', now()),
  ('f4000000-0000-0000-0000-000000000003', 'f4000000-0000-0000-0000-000000000001', 'accepted', now()),
  ('f4000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000010', 'accepted', now()),
  ('f4000000-0000-0000-0000-000000000002', 'f4000000-0000-0000-0000-000000000004', 'accepted', now()),
  ('f4000000-0000-0000-0000-000000000004', 'f4000000-0000-0000-0000-000000000003', 'accepted', now()),
  ('f4000000-0000-0000-0000-000000000010', 'f4000000-0000-0000-0000-000000000006', 'accepted', now());
update public.profiles set suspended_at = now() where id = 'f4000000-0000-0000-0000-000000000010';
insert into public.follows (follower_id, followee_id) values
  ('f4000000-0000-0000-0000-000000000007', 'f4000000-0000-0000-0000-000000000001');
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f4000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-11-14');
insert into public.posts (id, author_id, body) values
  ('f5000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000009', 'One'),
  ('f5000000-0000-0000-0000-000000000002', 'f4000000-0000-0000-0000-000000000009', 'Two');
insert into public.post_likes (user_id, post_id) values
  ('f4000000-0000-0000-0000-000000000001', 'f5000000-0000-0000-0000-000000000001'),
  ('f4000000-0000-0000-0000-000000000001', 'f5000000-0000-0000-0000-000000000002');
select private.refresh_feed_signals();

set local role authenticated;
set local request.jwt.claims = '{"sub": "f4000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select results_eq($$select full_name from public.connection_suggestions()$$,
  $$values ('Colleague in Udaipur'), ('Neighbour I like'), ('Two mutuals in Kota'), ('Verified neighbour'),
           ('Follows me from Delhi'), ('Plain neighbour')$$,
  'a colleague, a person I engage with, mutual connections (any city), a verified neighbour, a follower, a plain neighbour');
select is((select count(*)::integer from public.connection_suggestions()
           where full_name in ('Friend A', 'Friend B', 'Suspended friend', 'Stranger in Delhi')), 0,
  'never my connections, suspended people, or strangers from elsewhere with no link');
reset role;

insert into public.consents (user_id, kind, granted, notice_version) values
  ('f4000000-0000-0000-0000-000000000001', 'personalised_feed', false, '2026-11-14');
set local role authenticated;
select results_eq($$select full_name from public.connection_suggestions()$$,
  $$values ('Colleague in Udaipur'), ('Two mutuals in Kota'), ('Verified neighbour'), ('Follows me from Delhi'),
           ('Neighbour I like'), ('Plain neighbour')$$,
  'with personalisation off, what I engaged with no longer counts (same-score ties newest first, then by id)');
reset role;

set local role anon;
select throws_ok($$select * from public.connection_suggestions()$$, '42501', null, 'visitors who are not signed in get no suggestions');

select * from finish();
rollback;
