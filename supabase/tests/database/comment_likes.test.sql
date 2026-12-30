-- Comment likes, like Instagram's: people like comments they can see, only as themselves and once; the count is kept
-- by the server; the comment's author is told, and comment notifications name the comment they are about.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, phone, aud, role) values
  ('a1000000-0000-0000-0000-000000000001', '910000001001', 'authenticated', 'authenticated'),
  ('b1000000-0000-0000-0000-000000000002', '910000001002', 'authenticated', 'authenticated'),
  ('c1000000-0000-0000-0000-000000000003', '910000001003', 'authenticated', 'authenticated');
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('a1000000-0000-0000-0000-000000000001', 'Asha', 'jaipur', true),
  ('b1000000-0000-0000-0000-000000000002', 'Ravi', 'jaipur', true),
  ('c1000000-0000-0000-0000-000000000003', 'Neha', 'jaipur', true);
insert into public.posts (id, author_id, body) values
  ('11000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'Asha''s post');
-- Ravi's comments on Asha's post; the third was taken down by moderators.
insert into public.post_comments (id, post_id, author_id, body) values
  ('12000000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000002', 'Great plot'),
  ('12000000-0000-0000-0000-000000000002', '11000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000002', 'Price?');
insert into public.post_comments (id, post_id, author_id, body, hidden_at, hidden_reason) values
  ('12000000-0000-0000-0000-000000000003', '11000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000002', 'Spam', now(), 'removed');

select is((select comment_id from public.notifications
           where user_id = 'a1000000-0000-0000-0000-000000000001' and kind = 'post_commented' order by id limit 1),
  '12000000-0000-0000-0000-000000000001'::uuid, 'a comment notification names the comment it is about');
select is((select count(*)::integer from public.notifications
           where user_id = 'a1000000-0000-0000-0000-000000000001' and kind = 'post_commented'), 3,
  'each new comment notifies, even from the same person on the same post');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000001')$$,
  'a person likes a comment they can see');
select throws_ok($$insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000001')$$,
  '23505', null, 'and only once');
select throws_ok($$insert into public.comment_likes (comment_id, user_id) values ('12000000-0000-0000-0000-000000000002', 'c1000000-0000-0000-0000-000000000003')$$,
  '42501', null, 'never on someone else''s behalf');
select throws_ok($$insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000003')$$,
  '42501', null, 'a hidden comment cannot be liked');
select lives_ok($$insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000002')$$,
  'a second comment of the same post');

set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select lives_ok($$insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000001')$$,
  'someone else likes it too');
select is((select like_count from public.post_comments where id = '12000000-0000-0000-0000-000000000001'), 2,
  'the comment counts both likes');
select is((select count(*)::integer from public.comment_likes), 1, 'people see only their own likes');
select lives_ok($$delete from public.comment_likes where comment_id = '12000000-0000-0000-0000-000000000001'$$,
  'a person takes back their like');
set local request.jwt.claims = '{"sub": "a1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$delete from public.comment_likes where user_id = 'c1000000-0000-0000-0000-000000000003'$$,
  'trying to remove someone else''s like ...');
reset role;
select is((select like_count from public.post_comments where id = '12000000-0000-0000-0000-000000000001'), 1,
  '... removes nothing: only the taken-back like is gone from the count');

select results_eq($$select comment_id from public.notifications
                    where user_id = 'b1000000-0000-0000-0000-000000000002' and kind = 'comment_liked'
                      and actor_id = 'a1000000-0000-0000-0000-000000000001' order by comment_id$$,
  $$values ('12000000-0000-0000-0000-000000000001'::uuid), ('12000000-0000-0000-0000-000000000002'::uuid)$$,
  'the comment''s author is told about each comment liked, with the comment named');
select is((select subject_id from public.notifications where kind = 'comment_liked' limit 1),
  '11000000-0000-0000-0000-000000000001'::uuid, 'tapping it opens the post''s comments');

-- Ravi turns these off; Neha's like again tells him nothing.
insert into public.notification_settings (user_id, kind, enabled) values ('b1000000-0000-0000-0000-000000000002', 'comment_liked', false);
set local role authenticated;
set local request.jwt.claims = '{"sub": "c1000000-0000-0000-0000-000000000003", "role": "authenticated"}';
insert into public.comment_likes (comment_id) values ('12000000-0000-0000-0000-000000000002');
reset role;
select is((select count(*)::integer from public.notifications
           where user_id = 'b1000000-0000-0000-0000-000000000002' and actor_id = 'c1000000-0000-0000-0000-000000000003' and kind = 'comment_liked'
             and comment_id = '12000000-0000-0000-0000-000000000002'), 0,
  'no notice once the switch is off');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(jsonb_array_length(public.export_my_data() -> 'comment_likes'), 2, 'the data export includes the person''s comment likes');

select * from finish();
rollback;
