-- Follows: only as yourself. Two people who follow each other are friends, until either stops; nobody reads the old
-- connections table. Suggestions leave out anyone already followed or asked.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '910000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '910000000002', 'authenticated', 'authenticated'),
  ('c0000000-0000-0000-0000-000000000003', '910000000003', 'authenticated', 'authenticated'),
  ('d0000000-0000-0000-0000-000000000004', '910000000004', 'authenticated', 'authenticated'),
  ('e0000000-0000-0000-0000-000000000005', '910000000005', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, company_name, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', 'Shree Homes', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', null, true),
  ('c0000000-0000-0000-0000-000000000003', 'Neha', 'kota', 'shree homes', true),
  ('d0000000-0000-0000-0000-000000000004', 'Vikram', 'jaipur', null, true),
  ('e0000000-0000-0000-0000-000000000005', 'Pooja', 'delhi', null, true);

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select results_eq(
  $$select full_name from public.people_you_may_know()$$,
  $$values ('Neha'), ('Vikram'), ('Ravi')$$,
  'suggestions: same company first (any city), then same city, newest first; nobody from elsewhere'
);
select is(public.follow_person('b0000000-0000-0000-0000-000000000002'), 'following', 'Asha follows Ravi');
select is(public.follow_person('b0000000-0000-0000-0000-000000000002'), 'following', 'following again changes nothing');
select throws_ok($$select public.follow_person('a0000000-0000-0000-0000-000000000001')$$, 'P0001', 'person_not_found',
  'nobody follows themselves');
select throws_ok($$select public.follow_person('f0000000-0000-0000-0000-000000000006')$$, 'P0001', 'person_not_found',
  'a person who does not exist cannot be followed');
select results_eq($$select full_name from public.people_you_may_know()$$, $$values ('Neha'), ('Vikram')$$,
  'suggestions leave out people already followed');
select is((select count(*) from public.my_friends()), 0::bigint, 'following alone does not make friends');

set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.my_friends()), 0::bigint, '... for either side');
select public.follow_person('a0000000-0000-0000-0000-000000000001');
select results_eq($$select full_name from public.my_friends()$$, $$values ('Asha')$$, 'following back makes Ravi and Asha friends');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select results_eq($$select full_name from public.my_friends()$$, $$values ('Ravi')$$, '... on both sides');
select is((select count(*) from public.my_friends(
    (select followed_at from public.my_friends()), (select person_id from public.my_friends()))), 0::bigint, 'the next page starts after the last friend');
delete from public.follows where followee_id = 'b0000000-0000-0000-0000-000000000002';
select is((select count(*) from public.my_friends()), 0::bigint, 'unfollowing ends it');
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.my_friends()), 0::bigint, '... for both at once');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000005", "role": "authenticated"}';
select lives_ok($$insert into public.follows (followee_id) values ('a0000000-0000-0000-0000-000000000001')$$, 'Pooja follows Asha');
select throws_ok(
  $$insert into public.follows (follower_id, followee_id) values ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'nobody follows in someone else''s name'
);
select throws_ok($$select * from public.connections$$, '42501', null, 'the old connections table is closed to the app');
set local role anon;
select throws_ok($$select * from public.my_friends()$$, '42501', null, 'visitors who are not signed in have no friends list');

select * from finish();
rollback;
