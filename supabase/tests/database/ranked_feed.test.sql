-- Feed ranking: a fresh post from a friend in my city ranks above an old one from a stranger; follows and
-- popularity count; turning off personalisation gives plain newest first; pages continue without repeats.
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '910000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '910000000002', 'authenticated', 'authenticated'),
  ('c0000000-0000-0000-0000-000000000003', '910000000003', 'authenticated', 'authenticated'),
  ('d0000000-0000-0000-0000-000000000004', '910000000004', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi (friend, Jaipur)', 'jaipur', true),
  ('c0000000-0000-0000-0000-000000000003', 'Neha (stranger, Kota)', 'kota', true),
  ('d0000000-0000-0000-0000-000000000004', 'Vikram (followed, Kota)', 'kota', true);
insert into public.consents (user_id, kind, granted, notice_version) values
  ('a0000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-11-14');
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000002'),
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001');
insert into public.follows (follower_id, followee_id)
  values ('a0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000004');

insert into public.posts (id, author_id, body, created_at) values
  ('10000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000003', 'Old stranger post', now() - interval '2 days'),
  ('10000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', 'Fresh friend post', now() - interval '1 hour'),
  ('10000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000003', 'Newest stranger post', now() - interval '10 minutes'),
  ('10000000-0000-0000-0000-000000000004', 'd0000000-0000-0000-0000-000000000004', 'Followed post', now() - interval '2 hours'),
  ('10000000-0000-0000-0000-000000000005', 'c0000000-0000-0000-0000-000000000003', 'Popular stranger post', now() - interval '3 hours');
update public.posts set like_count = 10, comment_count = 2 where id = '10000000-0000-0000-0000-000000000005';
-- The order checks run without exploration, which would otherwise lift a different few each day.
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select false $$;

select is((select city from public.posts where id = '10000000-0000-0000-0000-000000000002'), 'jaipur',
  'a post carries its author''s city, set by the server');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temporary table ranked on commit drop as
  select f.position, f.post_id, f.score from public.ranked_feed(now()) with ordinality f(post_id, score, scored_as_of, position);
grant select on ranked to authenticated;

select results_eq(
  $$select p.body from ranked r join public.posts p on p.id = r.post_id order by r.position$$,
  $$values ('Fresh friend post'), ('Popular stranger post'), ('Followed post'), ('Newest stranger post'), ('Old stranger post')$$,
  'friends in my city first, then popular, then followed, newest strangers, and old strangers last'
);
select ok(
  (select position from ranked where post_id = '10000000-0000-0000-0000-000000000002')
    < (select position from ranked where post_id = '10000000-0000-0000-0000-000000000001'),
  'a fresh post from a friend in my city ranks above an old one from a stranger'
);
select is((select count(distinct scored_as_of) from public.ranked_feed()), 1::bigint, 'a page says which time it was scored as of');
select results_eq(
  $$select post_id from public.ranked_feed(now(), (select score from ranked where position = 2), (select post_id from ranked where position = 2))$$,
  $$select post_id from ranked where position > 2 order by position$$,
  'the next page continues after the cursor, without repeats'
);

-- Turning personalisation off: plain newest first.
insert into public.consents (kind, granted, notice_version) values ('personalised_feed', false, '2026-11-14');
select results_eq(
  $$select p.body from public.ranked_feed(now()) with ordinality f(post_id, score, scored_as_of, n) join public.posts p on p.id = f.post_id order by f.n$$,
  $$values ('Newest stranger post'), ('Fresh friend post'), ('Followed post'), ('Popular stranger post'), ('Old stranger post')$$,
  'without the personalised-feed consent the feed is plain newest first'
);
select results_eq(
  $$select p.body from public.ranked_feed(now(), (select floor(extract(epoch from created_at) * 1000) from public.posts where body = 'Followed post'),
      '10000000-0000-0000-0000-000000000004') with ordinality f(post_id, score, scored_as_of, n) join public.posts p on p.id = f.post_id order by f.n$$,
  $$values ('Popular stranger post'), ('Old stranger post')$$,
  '... and pages continue by time'
);

-- Deleted accounts' posts never appear; people who are not signed in get nothing.
reset role;
update public.profiles set deleted_at = now() where id = 'c0000000-0000-0000-0000-000000000003';
set local role authenticated;
select is((select count(*) from public.ranked_feed(now())), 2::bigint, 'posts of deleted accounts are left out');
set local role anon;
select throws_ok($$select * from public.ranked_feed(now())$$, '42501', null, 'people who are not signed in cannot read the feed');

select * from finish();
rollback;
