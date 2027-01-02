-- Private accounts: strangers see none of the content (posts, comments, hashtags, portfolio, tours, follower lists,
-- search, feed) but still the counts; approved followers and the owner see it all; following sends a
-- request, approval makes a follower, going public approves everyone waiting; notifications for each step.
begin;
create extension if not exists pgtap with schema extensions;
select plan(33);

insert into auth.users (id, phone, aud, role)
select ('fc000000-0000-0000-0000-00000000000' || n)::uuid, '946500000' || n, 'authenticated', 'authenticated'
from generate_series(1, 6) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('fc000000-0000-0000-0000-000000000001', 'Private owner', 'jaipur', true),
  ('fc000000-0000-0000-0000-000000000002', 'Old follower', 'jaipur', true),
  ('fc000000-0000-0000-0000-000000000003', 'Stranger', 'jaipur', true),
  ('fc000000-0000-0000-0000-000000000004', 'Friend', 'jaipur', true),
  ('fc000000-0000-0000-0000-000000000005', 'Waiting', 'jaipur', true),
  ('fc000000-0000-0000-0000-000000000006', 'Public person', 'jaipur', true);
insert into public.consents (user_id, kind, granted, notice_version) values
  ('fc000000-0000-0000-0000-000000000003', 'personalised_feed', true, '2026-11-14');
insert into public.follows (follower_id, followee_id) values
  ('fc000000-0000-0000-0000-000000000002', 'fc000000-0000-0000-0000-000000000001');
insert into public.follows (follower_id, followee_id) values
  ('fc000000-0000-0000-0000-000000000004', 'fc000000-0000-0000-0000-000000000001'),
  ('fc000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000004');
insert into public.posts (id, author_id, body) values
  ('fd000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000001', 'Private plot deal #secretdeal');
insert into public.post_comments (post_id, author_id, body) values
  ('fd000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000002', 'Nice');
insert into public.portfolio_items (user_id, kind, title) values
  ('fc000000-0000-0000-0000-000000000001', 'project', 'Tower A');
insert into public.tours (author_id, caption, video_path) values
  ('fc000000-0000-0000-0000-000000000001', 'Private tour', 'a/1.mp4');
update public.profiles set private_account = true where id = 'fc000000-0000-0000-0000-000000000001';
delete from public.notifications;

create function pg_temp.as_person(n integer) returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub": "fc000000-0000-0000-0000-00000000000' || n || '", "role": "authenticated"}', true)
$$;
create function pg_temp.sees() returns integer language sql as $$
  select (select count(*) from public.posts where author_id = 'fc000000-0000-0000-0000-000000000001')::integer
$$;

-- A stranger.
set local role authenticated;
select pg_temp.as_person(3);
select is(pg_temp.sees(), 0, 'a stranger sees none of a private account''s posts');
select is(public.can_see_content('fc000000-0000-0000-0000-000000000001'), false, '... so the app shows the lock');
select is((select count(*)::integer from public.post_comments where post_id = 'fd000000-0000-0000-0000-000000000001'), 0, '... nor its comments');
select is((select count(*)::integer from public.post_hashtags where tag = 'secretdeal'), 0, '... nor its hashtags');
select is((select count(*)::integer from public.portfolio_items where user_id = 'fc000000-0000-0000-0000-000000000001'), 0, '... nor its portfolio');
select is((select count(*)::integer from public.tours where author_id = 'fc000000-0000-0000-0000-000000000001'), 0, '... nor its tours');
select is((select count(*)::integer from public.follow_list('fc000000-0000-0000-0000-000000000001', true)), 0, '... nor its followers list');
select is((select count(*)::integer from public.search_everything('plot deal') where kind = 'post'), 0, '... nor its posts in search');
select is((select count(*)::integer from public.ranked_feed(now()) where post_id = 'fd000000-0000-0000-0000-000000000001'), 0,
  '... nor its posts in the Home feed');
select is((select count(*)::integer from public.ranked_tours(now()) r join public.tours t on t.id = r.tour_id
           where t.author_id = 'fc000000-0000-0000-0000-000000000001'), 0, '... nor its tours in the Tours tab');
select is((select followers from public.follow_counts('fc000000-0000-0000-0000-000000000001')), 2::bigint,
  'the follower count stays public, as on Instagram');
select is((select full_name from public.profiles where id = 'fc000000-0000-0000-0000-000000000001'), 'Private owner',
  'the name still shows, so the person can be found and asked');
select throws_ok($$insert into public.follows (followee_id) values ('fc000000-0000-0000-0000-000000000001')$$, '42501', null,
  'nobody follows a private account directly');
select is(public.follow_person('fc000000-0000-0000-0000-000000000001'), 'requested', 'following a private account sends a request');
select is(public.follow_status('fc000000-0000-0000-0000-000000000001'), 'requested', '... and the button says Requested');

-- Who already sees it.
select pg_temp.as_person(2);
select is(pg_temp.sees(), 1, 'an approved follower sees the posts');
select pg_temp.as_person(4);
select is(pg_temp.sees(), 1, 'a friend sees the posts');
select is(public.can_see_content('fc000000-0000-0000-0000-000000000001'), true, '... and no lock');
select pg_temp.as_person(1);
select is(pg_temp.sees(), 1, 'the owner sees their own posts');

-- The owner approves.
select results_eq($$select full_name from public.my_follow_requests()$$, $$values ('Stranger')$$, 'the owner sees the waiting request');
reset role;
select is((select count(*)::integer from public.notifications where user_id = 'fc000000-0000-0000-0000-000000000001'
           and kind = 'follow_requested' and actor_id = 'fc000000-0000-0000-0000-000000000003'), 1, '"wants to follow you" reaches the owner');
set local role authenticated;
select lives_ok($$select public.approve_follow_request('fc000000-0000-0000-0000-000000000003')$$, 'the owner approves');
reset role;
select is((select array_agg(kind order by kind) from public.notifications where actor_id = 'fc000000-0000-0000-0000-000000000001'),
  array['follow_accepted'], '"accepted your follow request" reaches the requester, and the owner gets no "started following you" for it');
set local role authenticated;
select pg_temp.as_person(3);
select is(pg_temp.sees(), 1, 'once approved, they see the posts');
select is(public.can_see_content('fc000000-0000-0000-0000-000000000001'), true, '... and the lock goes');

-- Declining and going public.
select pg_temp.as_person(6);
select is(public.follow_person('fc000000-0000-0000-0000-000000000001'), 'requested', 'another request');
select pg_temp.as_person(1);
delete from public.follow_requests where requester_id = 'fc000000-0000-0000-0000-000000000006';
select is((select count(*)::integer from public.my_follow_requests()), 0, 'the owner declines it');
select pg_temp.as_person(5);
select public.follow_person('fc000000-0000-0000-0000-000000000001');
select pg_temp.as_person(1);
update public.profiles set private_account = false where id = 'fc000000-0000-0000-0000-000000000001';
select pg_temp.as_person(5);
select is(public.follow_status('fc000000-0000-0000-0000-000000000001'), 'following', 'going public approves everyone waiting');

-- Who can touch requests.
select pg_temp.as_person(1);
update public.profiles set private_account = true where id = 'fc000000-0000-0000-0000-000000000001';
select pg_temp.as_person(6);
select public.follow_person('fc000000-0000-0000-0000-000000000001');
select pg_temp.as_person(3);
select is((select count(*)::integer from public.follow_requests), 0, 'nobody else sees who asked to follow whom');
select throws_ok($$insert into public.follow_requests (target_id) values ('fc000000-0000-0000-0000-000000000006')$$, '42501', null,
  'requests are made only through follow_person');
set local role anon;
select throws_ok($$select public.follow_person('fc000000-0000-0000-0000-000000000001')$$, '42501', null, 'a signed-out visitor cannot follow');
set local role authenticated;

-- A public account.
select pg_temp.as_person(3);
select is(public.follow_person('fc000000-0000-0000-0000-000000000006'), 'following', 'following a public account is at once');
reset role;
select is((select count(*)::integer from public.notifications where user_id = 'fc000000-0000-0000-0000-000000000006'
           and kind = 'new_follower' and actor_id = 'fc000000-0000-0000-0000-000000000003'), 1, '"started following you" reaches them');

select * from finish();
rollback;
