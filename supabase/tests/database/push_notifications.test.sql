-- Push notifications: people save push tokens only for themselves, at most 10 each; new notifications and
-- chat messages queue a push for people with the app installed, following the chat and preview switches; only the
-- server takes pushes off the queue, with the person's language, tokens and the actor's name.
begin;
create extension if not exists pgtap with schema extensions;
select plan(23);

-- 1 and 2 chat and like each other's posts, 3 has no app installed, 4 is deleted.
insert into auth.users (id, phone, aud, role)
select ('a2000000-0000-0000-0000-00000000000' || n)::uuid, '946800000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult, preferred_language)
select ('a2000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true, case when n = 2 then 'hi' else 'en' end
from generate_series(1, 4) n;
insert into public.posts (id, author_id, body) values
  ('a2000100-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001', 'Plots on Ajmer Road'),
  ('a2000100-0000-0000-0000-000000000003', 'a2000000-0000-0000-0000-000000000003', 'Flats in Vaishali Nagar');
insert into public.conversations (id, kind, direct_key, created_by) values
  ('a2000200-0000-0000-0000-000000000001', 'direct', 'push-test-1-2', 'a2000000-0000-0000-0000-000000000001');
insert into public.conversations (id, kind, title, created_by) values
  ('a2000200-0000-0000-0000-000000000002', 'group', 'Ajmer Road team', 'a2000000-0000-0000-0000-000000000001');
insert into public.conversation_members (conversation_id, user_id) values
  ('a2000200-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001'),
  ('a2000200-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002'),
  ('a2000200-0000-0000-0000-000000000002', 'a2000000-0000-0000-0000-000000000001'),
  ('a2000200-0000-0000-0000-000000000002', 'a2000000-0000-0000-0000-000000000002'),
  ('a2000200-0000-0000-0000-000000000002', 'a2000000-0000-0000-0000-000000000003');

create function pg_temp.as_person(n integer) returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub": "a2000000-0000-0000-0000-00000000000' || n || '", "role": "authenticated"}', true)
$$;
create function pg_temp.tokens_of(n integer) returns text language sql security definer as $$
  select coalesce(string_agg(token, ',' order by token), 'none') from private.push_tokens
  where user_id = ('a2000000-0000-0000-0000-00000000000' || n)::uuid
$$;
create function pg_temp.queued() returns text language sql security definer as $$
  select coalesce(string_agg(right(user_id::text, 1) || ':' || kind || ':' || coalesce(preview, '-'), ' ' order by id), 'none')
  from private.push_queue
$$;
create function pg_temp.empty_queue() returns void language sql security definer as $$
  delete from private.push_queue
$$;
grant execute on function pg_temp.tokens_of (integer), pg_temp.queued () to authenticated;

-- Saving tokens
set local role authenticated;
select pg_temp.as_person(1);
select lives_ok($$select public.register_push_token('token-one-aaaaaaaaaaaaaaaa', 'android')$$,
  'a person saves their phone''s push token');
select is(pg_temp.tokens_of(1), 'token-one-aaaaaaaaaaaaaaaa', 'it is saved for them');
select throws_ok($$select public.register_push_token('token-one-bbbbbbbbbbbbbbbb', 'windows')$$, 'P0001',
  'invalid_platform', 'an unknown platform is refused');
select throws_ok($$select public.register_push_token('short', 'web')$$, 'P0001', 'invalid_token',
  'a token too short to be real is refused');
select throws_ok($$select token from private.push_tokens$$, '42501', null, 'nobody reads the tokens table');
select throws_ok($$select public.claim_pushes(10)$$, '42501', null, 'people cannot take pushes off the queue');

select pg_temp.as_person(2);
select public.register_push_token('token-two-aaaaaaaaaaaaaaaa', 'web');
select public.register_push_token('token-one-aaaaaaaaaaaaaaaa', 'android');
select is(pg_temp.tokens_of(1) || ' / ' || pg_temp.tokens_of(2), 'none / token-one-aaaaaaaaaaaaaaaa,token-two-aaaaaaaaaaaaaaaa',
  'a phone signed in to a new account pushes to the new account');
select public.register_push_token('token-two-' || n || '-bbbbbbbbbbbbbbbbbb', 'web') from generate_series(1, 10) n;
select is((select count(*)::integer from unnest(string_to_array(pg_temp.tokens_of(2), ','))), 10,
  'only the 10 newest tokens a person has are kept');

select pg_temp.as_person(1);
select public.register_push_token('token-one-cccccccccccccccc', 'android');
reset role;
select pg_temp.empty_queue();

-- Queueing. Calls to server functions are recorded instead of sent.
create temporary table wakes (function_name text);
create or replace function private.call_edge_function(function_name text) returns void language sql as $$
  insert into wakes values (function_name)
$$;
insert into public.post_likes (post_id, user_id) values
  ('a2000100-0000-0000-0000-000000000003', 'a2000000-0000-0000-0000-000000000002');
select is((select count(*)::integer from wakes), 0, 'a like for someone without the app wakes nobody');
insert into public.post_likes (post_id, user_id) values
  ('a2000100-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002');
select is(pg_temp.queued(), '1:post_liked:-', 'a like queues a push for the author, only when they have the app');
select is((select string_agg(function_name, ',') from wakes), 'send-push', 'and wakes send-push once');
select pg_temp.empty_queue();

insert into public.messages (conversation_id, sender_id, body) values
  ('a2000200-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002', 'Plot visit at 5?');
select is(pg_temp.queued(), '1:chat_message:Plot visit at 5?', 'a message pushes its text to the other member, not the sender');
select pg_temp.empty_queue();

insert into public.notification_settings (user_id, kind, enabled) values
  ('a2000000-0000-0000-0000-000000000001', 'message_preview', false);
insert into public.messages (conversation_id, sender_id, body) values
  ('a2000200-0000-0000-0000-000000000002', 'a2000000-0000-0000-0000-000000000002', 'Meeting moved to 6');
select is(pg_temp.queued(), '1:chat_message:-', 'with previews off the push carries no text; members without the app get none');
select pg_temp.empty_queue();

insert into public.notification_settings (user_id, kind, enabled) values
  ('a2000000-0000-0000-0000-000000000001', 'chat_message', false);
insert into public.messages (conversation_id, sender_id, body) values
  ('a2000200-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000002', 'Are you coming?');
select is(pg_temp.queued(), 'none', 'with chat pushes off a message queues nothing');
update public.notification_settings set enabled = true where user_id = 'a2000000-0000-0000-0000-000000000001';

insert into public.messages (conversation_id, sender_id, body) values
  ('a2000200-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001', 'Yes, on the way');

-- Sending (the service role)
set local role service_role;
create temporary table claimed on commit drop as select public.claim_pushes(10) as rows;
reset role;
select is(jsonb_array_length((select rows from claimed)), 1, 'the server takes the waiting push');
select is((select rows -> 0 ->> 'kind' from claimed), 'chat_message', 'it knows what it is about');
select is((select rows -> 0 ->> 'preview' from claimed), 'Yes, on the way', 'with the message text');
select is((select rows -> 0 ->> 'actor_name' from claimed), 'Person 1', 'and who sent it');
select is((select rows -> 0 ->> 'language' from claimed), 'hi', 'in the reader''s language');
select is((select jsonb_array_length(rows -> 0 -> 'tokens') from claimed), 10, 'to every install they have');
select is(pg_temp.queued(), 'none', 'a taken push leaves the queue, so it is sent once');

update public.profiles set deleted_at = now() where id = 'a2000000-0000-0000-0000-000000000001';
insert into private.push_queue (user_id, kind) values ('a2000000-0000-0000-0000-000000000001', 'post_liked');
set local role service_role;
select public.forget_dead_push_tokens(array[split_part(pg_temp.tokens_of(2), ',', 1)]);
select is(public.claim_pushes(10), '[]'::jsonb, 'a deleted person gets no pushes');
reset role;
select is((select count(*)::integer from unnest(string_to_array(pg_temp.tokens_of(2), ','))), 9,
  'tokens Firebase no longer knows are forgotten');

select * from finish();
rollback;
