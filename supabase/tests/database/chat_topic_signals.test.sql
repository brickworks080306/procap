-- Chat topic signals: only the chat-analysis consent lets the job read a person's own messages; only known tags
-- (localities, property types, price bands) are kept; they reach only that person's feed, with the personalised-feed
-- consent too; turning the consent off deletes them; nobody can read them.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, phone, aud, role)
select ('f8000000-0000-0000-0000-00000000000' || n)::uuid, '9468000000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('f8000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 4) n;
-- 1: both consents. 2: no chat-analysis consent. 3: chat analysis but no personalised feed. 4: chats with 1.
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f8000000-0000-0000-0000-000000000001', 'chat_analysis', true, '2026-11-14'),
  ('f8000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-11-14'),
  ('f8000000-0000-0000-0000-000000000002', 'personalised_feed', true, '2026-11-14'),
  ('f8000000-0000-0000-0000-000000000003', 'chat_analysis', true, '2026-11-14');

-- A post names the locality, so the job knows it.
insert into public.posts (author_id, body, locality)
values ('f8000000-0000-0000-0000-000000000004', 'New launch', 'Mansarovar');

insert into public.conversations (id, created_by)
values ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000001');
insert into public.conversation_members (conversation_id, user_id)
select 'f9000000-0000-0000-0000-000000000001', ('f8000000-0000-0000-0000-00000000000' || n)::uuid from generate_series(1, 4) n;

update private.chat_topics_read_until set read_until = now() - interval '1 hour';
insert into public.messages (conversation_id, sender_id, body, created_at) values
  ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000001', 'Plot in Mansarovar under 40 lakh?', now() - interval '10 minutes'),
  ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000001', 'Mansarovarx is not a place', now() - interval '9 minutes'),
  ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000002', 'Villa in Mansarovar, 2 cr', now() - interval '8 minutes'),
  ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000003', 'Shop in Mansarovar', now() - interval '7 minutes'),
  ('f9000000-0000-0000-0000-000000000001', 'f8000000-0000-0000-0000-000000000004', 'Flat 1.5 cr Mansarovar', now() - interval '6 minutes');

select is(private.text_price_band('around 45 लाख'), '25l_50l', 'a price in Hindi lakh is read');
select is(private.text_price_band('budget 1.2 Cr'), '1cr_2cr', 'a price in crore is read');
select is(private.text_price_band('2 litres of water'), null, 'other words after a number are not a price');

select private.tag_chat_topics();

select set_eq(
  $$select kind, subject, mentions from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000001'$$,
  $$values ('locality', 'mansarovar', 1), ('property_type', 'plot', 1), ('price_band', '25l_50l', 1)$$,
  'a consenting person''s own message gives its locality (whole words only), property type and price band'
);
select is((select count(*)::integer from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000002'), 0,
  'nothing is read from someone without the chat-analysis consent');
select is((select count(*)::integer from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000004'), 0,
  'messages sent to a consenting person are not read for anyone');

select private.tag_chat_topics();
select is((select sum(mentions)::integer from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000001'), 3,
  'running again does not count the same messages twice');

select private.refresh_feed_signals();
select is((select score from public.feed_interests where user_id = 'f8000000-0000-0000-0000-000000000001'
  and kind = 'locality' and subject = 'mansarovar'), 2::real, 'a chat mention today counts +2 in the person''s own feed');
select is((select count(*)::integer from public.feed_interests where user_id = 'f8000000-0000-0000-0000-000000000003'), 0,
  'without the personalised-feed consent, chat topics do not reach the feed');

insert into private.chat_topics (user_id, day, kind, subject, mentions)
values ('f8000000-0000-0000-0000-000000000003', current_date - 61, 'property_type', 'plot', 1);
select private.tag_chat_topics();
select is((select count(*)::integer from private.chat_topics where day < current_date - 60), 0, 'topics older than 60 days are deleted');

set local role authenticated;
set local request.jwt.claims = '{"sub": "f8000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$select * from private.chat_topics$$, '42501', null, 'nobody in the app can read chat topics, even their own');
select throws_ok($$select private.tag_chat_topics()$$, '42501', null, 'nobody in the app can run the job');
select is(jsonb_array_length(public.export_my_data() -> 'chat_topics'), 3, 'the data export includes the person''s chat topics');

reset role;
insert into public.consents (user_id, kind, granted, notice_version)
values ('f8000000-0000-0000-0000-000000000001', 'chat_analysis', false, '2026-11-14');
select is((select count(*)::integer from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000001'), 0,
  'turning the consent off deletes the person''s topics at once');
select is((select count(*)::integer from private.chat_topics where user_id = 'f8000000-0000-0000-0000-000000000003'), 2,
  'other people''s topics stay');

select * from finish();
rollback;
