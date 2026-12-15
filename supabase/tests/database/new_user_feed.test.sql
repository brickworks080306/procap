-- Age range and gender for a new person's feed: optional, readable and changeable only by their owner, adults' ranges
-- only; nightly, each group of 5 or more consenting people gets its recent picks, which lift the feed of a member
-- with no similar people yet, never of someone who has them, and never from a group too small or without consent.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

-- 1 to 6 are women aged 25-34 with the consent; 7 is the same but gave no consent; 8 and 10 post; 9 is a new woman 25-34
-- with the consent; 10 is a man 45-54 with the consent (his group is too small).
insert into auth.users (id, phone, aud, role)
select ('fc000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9465000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 10) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('fc000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Person ' || n, 'jaipur', true
from generate_series(1, 10) n;
insert into public.consents (user_id, kind, granted, notice_version)
select ('fc000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'personalised_feed', true, '2026-11-14'
from generate_series(1, 10) n where n not in (7, 8);
insert into public.demographics (user_id, age_range, gender)
select ('fc000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '25_34', 'woman' from generate_series(1, 7) n;
insert into public.demographics (user_id, age_range, gender) values
  ('fc000000-0000-0000-0000-000000000009', '25_34', 'woman'),
  ('fc000000-0000-0000-0000-000000000010', '45_54', 'man');

insert into public.posts (id, author_id, body, created_at) values
  ('fd000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000008', 'Group favourite', now() - interval '1 hour'),
  ('fd000000-0000-0000-0000-000000000002', 'fc000000-0000-0000-0000-000000000008', 'Seen once', now() - interval '1 hour'),
  ('fd000000-0000-0000-0000-000000000003', 'fc000000-0000-0000-0000-000000000008', 'No-consent pick', now() - interval '1 hour'),
  ('fd000000-0000-0000-0000-000000000004', 'fc000000-0000-0000-0000-000000000010', 'Plain', now() - interval '1 hour');
insert into public.events (user_id, name, subject_type, subject_id, occurred_at)
select ('fc000000-0000-0000-0000-00000000000' || n)::uuid, 'like', 'post', 'fd000000-0000-0000-0000-000000000001',
       now() - interval '2 hours'
from generate_series(1, 6) n;
insert into public.events (user_id, name, subject_type, subject_id, occurred_at) values
  -- One person liking the favourite many times counts once.
  ('fc000000-0000-0000-0000-000000000001', 'like', 'post', 'fd000000-0000-0000-0000-000000000001', now() - interval '1 hour'),
  ('fc000000-0000-0000-0000-000000000002', 'view', 'post', 'fd000000-0000-0000-0000-000000000002', now() - interval '2 hours'),
  ('fc000000-0000-0000-0000-000000000007', 'share', 'post', 'fd000000-0000-0000-0000-000000000003', now() - interval '2 hours'),
  ('fc000000-0000-0000-0000-000000000010', 'share', 'post', 'fd000000-0000-0000-0000-000000000004', now() - interval '2 hours');

select private.refresh_group_picks();
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select false $$;

select results_eq(
  $$select group_key, subject_id::text, round(pull::numeric, 2) from public.group_picks order by group_key, pull desc$$,
  $$values ('*/woman', 'fd000000-0000-0000-0000-000000000001', 1.50), ('*/woman', 'fd000000-0000-0000-0000-000000000002', 0.08),
           ('25_34/*', 'fd000000-0000-0000-0000-000000000001', 1.50), ('25_34/*', 'fd000000-0000-0000-0000-000000000002', 0.08),
           ('25_34/woman', 'fd000000-0000-0000-0000-000000000001', 1.50), ('25_34/woman', 'fd000000-0000-0000-0000-000000000002', 0.08)$$,
  'six likes make the favourite +1.5 and one view 1/18 of it; no consent and a group of one count for nothing');

select results_eq(
  $$select subject_id::text, round(pull, 2) from private.peer_picks('fc000000-0000-0000-0000-000000000009', 'post', now()) order by pull desc$$,
  $$values ('fd000000-0000-0000-0000-000000000001', 1.50), ('fd000000-0000-0000-0000-000000000002', 0.08)$$,
  'a new person gets their group''s picks');
select is((select count(*)::integer from private.peer_picks('fc000000-0000-0000-0000-000000000010', 'post', now())), 0,
  'a group under 5 people gives nothing');
select is((select count(*)::integer from private.peer_picks('fc000000-0000-0000-0000-000000000008', 'post', now())), 0,
  'no answers, no group picks');

insert into public.similar_people (user_id, similar_id, similarity)
  values ('fc000000-0000-0000-0000-000000000009', 'fc000000-0000-0000-0000-000000000010', 0.5);
select results_eq(
  $$select subject_id::text, round(pull, 2) from private.peer_picks('fc000000-0000-0000-0000-000000000009', 'post', now())$$,
  $$values ('fd000000-0000-0000-0000-000000000004', 2.50)$$,
  'once someone has similar people of their own, those replace the group');
update public.similar_people set similar_id = 'fc000000-0000-0000-0000-000000000007'
  where user_id = 'fc000000-0000-0000-0000-000000000009';
select is((select count(*)::integer from private.peer_picks('fc000000-0000-0000-0000-000000000009', 'post', now())), 2,
  'similar people who withdrew the consent count as none, so the group picks come back');
delete from public.similar_people where user_id = 'fc000000-0000-0000-0000-000000000009';

-- Only her gender is known now: the narrower groups are skipped.
update public.demographics set age_range = null where user_id = 'fc000000-0000-0000-0000-000000000009';
select is((select count(*)::integer from private.peer_picks('fc000000-0000-0000-0000-000000000009', 'post', now())), 2,
  'with only one answer, the group of that answer is used');

set local role authenticated;
set local request.jwt.claims = '{"sub": "fc000000-0000-0000-0000-000000000009", "role": "authenticated"}';
create temporary table ranked on commit drop as
  select p.body, f.score from public.ranked_feed(now()) f join public.posts p on p.id = f.post_id;
select is((select score from ranked where body = 'Group favourite') - (select score from ranked where body = 'Plain'),
  1.500000000, 'in the Home feed the group favourite is lifted +1.5');

select is((select count(*)::integer from public.demographics), 1, 'people read only their own answers');
select throws_ok($$select * from public.group_picks$$, '42501', null, 'nobody reads the groups');
select throws_ok(
  $$insert into public.demographics (user_id, gender) values ('fc000000-0000-0000-0000-000000000008', 'man')$$,
  '42501', null, 'nobody answers for someone else');
select throws_ok($$update public.demographics set age_range = '17_under'$$, '23514', null, 'adults'' ranges only');
select throws_ok($$update public.demographics set gender = null$$, '23514', null,
  'skipping both answers removes the row instead');
select is((select public.export_my_data() -> 'demographics' ->> 'gender'), 'woman', 'my data download includes them');

delete from public.demographics;
reset role;
select is((select count(*)::integer from public.demographics where user_id = 'fc000000-0000-0000-0000-000000000009'), 0,
  'people can remove their answers');

select * from finish();
rollback;
