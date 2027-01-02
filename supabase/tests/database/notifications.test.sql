-- Notifications: likes, comments, replies and follows notify; never yourself; a kind turned off stops;
-- repeats within a day collapse; at most 20 a day; people read and clear only their own.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

insert into auth.users (id, phone, aud, role) values
  ('a0000000-0000-0000-0000-000000000001', '910000000001', 'authenticated', 'authenticated'),
  ('b0000000-0000-0000-0000-000000000002', '910000000002', 'authenticated', 'authenticated'),
  ('c0000000-0000-0000-0000-000000000003', '910000000003', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true),
  ('c0000000-0000-0000-0000-000000000003', 'Neha', 'jaipur', true);
insert into public.posts (id, author_id, body) values
  ('10000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Plots near Ajmer Road');

set local role authenticated;
-- Ravi likes, unlikes and likes again; comments; Asha likes her own post.
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
insert into public.post_likes (post_id) values ('10000000-0000-0000-0000-000000000001');
delete from public.post_likes;
insert into public.post_likes (post_id) values ('10000000-0000-0000-0000-000000000001');
insert into public.post_comments (post_id, body) values ('10000000-0000-0000-0000-000000000001', 'Price?');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
insert into public.post_likes (post_id) values ('10000000-0000-0000-0000-000000000001');
insert into public.post_comments (post_id, parent_id, body)
  select '10000000-0000-0000-0000-000000000001', id, '40 lakh' from public.post_comments where body = 'Price?';

select results_eq(
  $$select kind, actor_id::text from public.notifications order by id$$,
  $$values ('post_liked', 'b0000000-0000-0000-0000-000000000002'), ('post_commented', 'b0000000-0000-0000-0000-000000000002')$$,
  'Asha is told of Ravi''s like (once, though he liked twice) and comment; not of her own like or reply'
);
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select kind from public.notifications$$, $$values ('comment_replied')$$, 'Ravi is told Asha replied to him');
select throws_ok(
  $$insert into public.notifications (user_id, kind) values ('a0000000-0000-0000-0000-000000000001', 'fake')$$,
  '42501', null, 'nobody writes notifications directly'
);

-- Follows.
select public.follow_person('c0000000-0000-0000-0000-000000000003');
set local request.jwt.claims = '{"sub": "c0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select results_eq($$select kind, actor_id::text from public.notifications$$,
  $$values ('new_follower', 'b0000000-0000-0000-0000-000000000002')$$, 'a new follower notifies');

-- Settings: Neha turns off likes.
select lives_ok($$insert into public.notification_settings (kind, enabled) values ('post_liked', false)$$, 'people turn a kind off');
reset role;
insert into public.posts (id, author_id, body) values ('10000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000003', 'Flat for rent');
set local role authenticated;
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
insert into public.post_likes (post_id) values ('10000000-0000-0000-0000-000000000002');
insert into public.post_comments (post_id, body) values ('10000000-0000-0000-0000-000000000002', 'Rent?');
set local request.jwt.claims = '{"sub": "c0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select count(*) from public.notifications where kind = 'post_liked'), 0::bigint, 'a kind turned off is not notified');
select is((select count(*) from public.notifications where kind = 'post_commented'), 1::bigint, '... while other kinds still are');
select throws_ok(
  $$insert into public.notification_settings (user_id, kind, enabled) values ('a0000000-0000-0000-0000-000000000001', 'post_liked', false)$$,
  '42501', null, 'nobody changes someone else''s settings'
);

-- Reading and clearing.
select lives_ok($$update public.notifications set read_at = now()$$, 'people mark their notifications read');
select is((select count(*) from public.notifications where read_at is null), 0::bigint, '... all of them');
set local request.jwt.claims = '{"sub": "b0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.notifications where read_at is not null), 0::bigint, '... and nobody else''s');

-- Daily limit: 20 a day.
reset role;
select private.notify('a0000000-0000-0000-0000-000000000001', 'team_update', '{}', null, gen_random_uuid()) from generate_series(1, 30);
select is((select count(*) from public.notifications where user_id = 'a0000000-0000-0000-0000-000000000001'), 20::bigint,
  'no more than 20 notifications a day');
select is(private.notify('b0000000-0000-0000-0000-000000000002', 'team_update', '{"points": 200}'), true,
  'Rashika''s features notify through the same function');

select * from finish();
rollback;
