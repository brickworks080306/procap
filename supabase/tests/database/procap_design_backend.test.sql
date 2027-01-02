-- The Procap design's backend: profile headline and bio, saved posts, Bytes (one-time view), Q&A, nearby listings and
-- the unread chat count. Each block proves who can and cannot read and write.
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

-- Asha (1) and Ravi (2) in Jaipur; Neha (3) follows nobody.
insert into auth.users (id, phone, aud, role)
  select ('a0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9200000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a0000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('a0000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true),
  ('a0000000-0000-0000-0000-000000000003', 'Neha', 'jaipur', true);
-- Ravi follows Asha.
insert into public.follows (follower_id, followee_id) values
  ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001');
insert into public.posts (id, author_id, body) values
  ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Plot in Mansarovar');

set local role authenticated;

-------------------------------------------------------------------------------
-- Headline and bio
-------------------------------------------------------------------------------
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$update public.profiles set headline = 'Plots in Jaipur', bio = 'Ten years selling plots.'
    where id = 'a0000000-0000-0000-0000-000000000001'$$, 'a person sets their own headline and bio');
select throws_ok($$update public.profiles set headline = '   ' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  '23514', null, 'a blank headline is refused');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select headline from public.profiles where id = 'a0000000-0000-0000-0000-000000000001'), 'Plots in Jaipur',
  'others read the headline');
update public.profiles set bio = 'Hacked' where id = 'a0000000-0000-0000-0000-000000000001';
select is((select bio from public.profiles where id = 'a0000000-0000-0000-0000-000000000001'), 'Ten years selling plots.',
  'nobody else changes it');

-------------------------------------------------------------------------------
-- Saved posts
-------------------------------------------------------------------------------
select lives_ok($$insert into public.saved_posts (post_id) values ('b0000000-0000-0000-0000-000000000001')$$,
  'a person saves a post');
select throws_ok($$insert into public.saved_posts (user_id, post_id)
    values ('a0000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'not for someone else');
select is((select count(*) from public.saved_posts), 1::bigint, 'they see their saved post');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select count(*) from public.saved_posts), 0::bigint, 'saves are private');
reset role;
update public.posts set hidden_at = now(), hidden_reason = 'removed' where id = 'b0000000-0000-0000-0000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*) from public.saved_posts), 0::bigint, 'a hidden post drops out of Saved');
reset role;
update public.posts set hidden_at = null, hidden_reason = null;
set local role authenticated;

-------------------------------------------------------------------------------
-- Bytes
-------------------------------------------------------------------------------
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$insert into public.bytes (id, media_path, shape, caption) values ('c0000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg', 'star', 'Site visit today')$$,
  'a person drops a byte into their own folder');
select throws_ok($$insert into public.bytes (id, media_path) values ('c0000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-000000000002/c0000000-0000-0000-0000-000000000002.jpg')$$,
  '42501', null, 'not into someone else''s folder');
select is(public.open_byte('c0000000-0000-0000-0000-000000000001'),
  'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg', 'the author opens their own byte');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select results_eq($$select author_name, opened from public.bytes_row()$$, $$values ('Asha'::text, false)$$,
  'a follower sees the byte in their row, not yet opened');
select is(public.open_byte('c0000000-0000-0000-0000-000000000001'),
  'a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg', 'a follower opens it once');
select throws_ok($$select public.open_byte('c0000000-0000-0000-0000-000000000001')$$,
  'P0001', 'byte_already_opened', 'and never again');
select results_eq($$select opened from public.bytes_row()$$, $$values (true)$$, 'the row shows it as opened');
select ok(private.can_fetch_byte_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'the follower may fetch the photo right after opening');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select count(*) from public.bytes), 0::bigint, 'someone who does not follow sees no bytes');
select throws_ok($$select public.open_byte('c0000000-0000-0000-0000-000000000001')$$,
  'P0002', 'byte_not_found', 'and cannot open one');
select ok(not private.can_fetch_byte_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'nor fetch its photo');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*) from public.byte_opens), 1::bigint, 'the author sees who opened their byte');

reset role;
update public.byte_opens set opened_at = now() - interval '6 minutes';
update public.bytes set created_at = now() - interval '25 hours', expires_at = now() - interval '1 hour';
set local role authenticated;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select ok(not private.can_fetch_byte_file('a0000000-0000-0000-0000-000000000001/c0000000-0000-0000-0000-000000000001.jpg'),
  'the photo cannot be fetched again later');
select is((select count(*) from public.bytes_row()), 0::bigint, 'an expired byte leaves the row');

-------------------------------------------------------------------------------
-- Q&A
-------------------------------------------------------------------------------
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
-- Ids come from the server, as in the app (people cannot choose them), so later steps look them up.
select lives_ok($$insert into public.questions (topic, title) values ('rera_legal', 'Is RERA needed for a plot under 500 sq m?')$$,
  'a person asks a question');
select throws_ok($$insert into public.questions (topic, title) values ('crypto', 'Should I buy bitcoin instead?')$$,
  '23514', null, 'only the listed topics');
select throws_ok($$insert into public.question_votes (question_id) select id from public.questions$$,
  '42501', null, 'nobody upvotes their own question');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select lives_ok($$insert into public.answers (question_id, body)
    select id, 'Yes, if it is part of a project.' from public.questions$$,
  'another person answers');
insert into public.question_votes (question_id) select id from public.questions;
select results_eq($$select upvote_count, answer_count from public.questions$$, $$values (1, 1)$$,
  'the vote and the answer are counted');
select throws_ok($$select public.accept_answer((select id from public.answers))$$,
  '42501', 'not_your_question', 'only the asker accepts an answer');

set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$select public.accept_answer((select id from public.answers))$$, 'the asker accepts it');
select is((select accepted_answer_id from public.questions), (select id from public.answers),
  'the question is solved');
select is((select count(*) from public.question_votes), 0::bigint, 'votes are private');

reset role;
select is((select count(*) from public.notifications where kind in ('question_answered', 'answer_accepted')), 2::bigint,
  'the asker hears of the answer, the answerer of the accept');
set local role authenticated;

-------------------------------------------------------------------------------
-- Nearby listings
-------------------------------------------------------------------------------
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
insert into public.posts (body, listing_kind, price_paise, locality, lat, lng) values
  ('2 BHK for rent', 'rental', 1500000, 'Malviya Nagar', 26.85432, 75.81234),
  ('Farmhouse plot', 'listing', 500000000, 'Ajmer Road', 26.90000, 75.70000);
select is((select lat from public.posts where body = '2 BHK for rent'), 26.854::numeric,
  'the place is rounded to about 110 m');
select lives_ok($$insert into public.posts (body, lat, lng) values ('Just a thought', 26.901, 75.701)$$,
  'any post can have a place');
select throws_ok($$insert into public.posts (body, price_paise) values ('Just a thought', 100)$$,
  '23514', null, 'a price only on a listing-type post');
select results_eq($$select p.body from public.nearby_posts(26.901, 75.701, 1) n join public.posts p on p.id = n.post_id order by n.distance_m$$,
  array['Just a thought', 'Farmhouse plot'], 'a post without a listing kind is on the map too');
select results_eq($$select post_id from public.nearby_posts(26.855, 75.812, 3)$$,
  $$select id from public.posts where body = '2 BHK for rent'$$, 'within 3 km, only the close one');
select is((select count(*) from public.nearby_posts(26.855, 75.812, 3, 'listing')), 0::bigint, 'narrowed to one kind');

-------------------------------------------------------------------------------
-- Unread chats
-------------------------------------------------------------------------------
create temporary table chat on commit drop as
  select public.start_direct_conversation('a0000000-0000-0000-0000-000000000002') as id;
grant select on chat to authenticated;
reset role;
-- Within one test transaction now() never moves, so Ravi joins "earlier" for his unread message to be newer.
update public.conversation_members set joined_at = now() - interval '1 minute';
set local role authenticated;
insert into public.messages (conversation_id, body) select id, 'Is the plot still free?' from chat;
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is(public.unread_chat_count(), 1, 'a new message from someone else is unread');
select ok((select unread from public.my_chats() limit 1), 'the chat list marks that chat unread');
set local request.jwt.claims = '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select ok(not (select unread from public.my_chats() limit 1), 'the sender''s own message is not unread for them');

select * from finish();
rollback;
