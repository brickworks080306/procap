-- A suspended account disappears everywhere a deleted one does, including the functions that run with definer rights:
-- no suggestions, no new chats, no public web page, no notifications, no staff role; trending skips hidden posts.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9100000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult, share_code)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true, 'susp222' || chr(96 + n)
  from generate_series(1, 3) n;
-- Person 2 was an admin and Person 3 showed their profile on the web; both are then suspended.
insert into public.staff_members (user_id, role) values ('a0000000-0000-0000-0000-000000000002', 'admin');
insert into public.consents (user_id, kind, granted, notice_version)
  values ('a0000000-0000-0000-0000-000000000003', 'public_web_profile', true, '2026-11-15');
update public.profiles set suspended_at = now() where id in ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*) from public.people_you_may_know()), 0::bigint, 'suspended people are not suggested');
select throws_ok($$select public.start_direct_conversation('a0000000-0000-0000-0000-000000000003')$$, 'P0001', 'person_not_found',
  'nobody can start a chat with a suspended person');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is(public.my_staff_role(), null, 'a suspended staff member loses their staff role');
set local role anon;
select is((select count(*) from public.public_profile('susp222c')), 0::bigint, 'a suspended person''s public web page is gone');

reset role;
select private.notify('a0000000-0000-0000-0000-000000000003', 'new_follower', '{}', 'a0000000-0000-0000-0000-000000000001', null);
select private.notify('a0000000-0000-0000-0000-000000000001', 'new_follower', '{}', 'a0000000-0000-0000-0000-000000000003', null);
select is((select count(*) from public.notifications), 0::bigint, 'no notifications to or from a suspended person');

-- Trending counts only visible posts by live authors.
insert into public.posts (author_id, body, hidden_at, hidden_reason) values
  ('a0000000-0000-0000-0000-000000000001', 'Removed #scamplots', now(), 'removed');
insert into public.posts (author_id, body) values ('a0000000-0000-0000-0000-000000000003', 'Spam ring #spamring');
select private.refresh_trending_hashtags();
select is((select count(*) from public.trending_hashtags where tag = 'scamplots'), 0::bigint, 'hidden posts do not trend');
select is((select count(*) from public.trending_hashtags where tag = 'spamring'), 0::bigint, 'suspended authors do not trend');

select * from finish();
rollback;
