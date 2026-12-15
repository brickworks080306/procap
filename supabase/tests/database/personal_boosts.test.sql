-- Personal boosts: anyone boosts their own post, at any level (since 2026-12-11); nobody another person's or a
-- company's post. Only the owner sees and stops it, nobody approves their own, it runs only after approval, it is
-- skipped while the owner's account is private, and it takes no leads.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

-- 1 Gold owner, 2 Silver, 3 viewer, 4 moderator who is also Gold.
insert into auth.users (id, phone, aud, role)
select ('b0058000-0000-0000-0000-00000000000' || n)::uuid, '947000000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('b0058000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 4) n;
insert into public.point_events (user_id, source, source_key, points) values
  ('b0058000-0000-0000-0000-000000000001', 'streak_week', 'test: reach Gold', 1500),
  ('b0058000-0000-0000-0000-000000000002', 'streak_week', 'test: reach Silver', 600),
  ('b0058000-0000-0000-0000-000000000004', 'streak_week', 'test: reach Gold', 1500);
insert into public.staff_members (user_id, role) values ('b0058000-0000-0000-0000-000000000004', 'moderator');
insert into public.consents (user_id, kind, granted, notice_version)
  values ('b0058000-0000-0000-0000-000000000003', 'ad_targeting', true, '2026-11-13');
-- Other boosts running in the database would compete for the feed's one slot.
update public.boosts set status = 'stopped' where status = 'approved';
insert into public.companies (id, name, city) values ('b0058100-0000-0000-0000-000000000001', 'Test Homes', 'jaipur');
insert into public.company_members (company_id, user_id, role)
  values ('b0058100-0000-0000-0000-000000000001', 'b0058000-0000-0000-0000-000000000001', 'editor');
insert into public.posts (id, author_id, body, company_id) values
  ('b0058200-0000-0000-0000-000000000001', 'b0058000-0000-0000-0000-000000000001', 'Owner post', null),
  ('b0058200-0000-0000-0000-000000000002', 'b0058000-0000-0000-0000-000000000002', 'Silver post', null),
  ('b0058200-0000-0000-0000-000000000003', 'b0058000-0000-0000-0000-000000000001', 'Company post', 'b0058100-0000-0000-0000-000000000001'),
  ('b0058200-0000-0000-0000-000000000004', 'b0058000-0000-0000-0000-000000000004', 'Moderator post', null);

create temp table today as select (now() at time zone 'Asia/Kolkata')::date as day;
grant select on today to authenticated;

select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
set local role authenticated;
select lives_ok($t$insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000002', day, day + 6, 50000 from today$t$,
  'below Gold, anyone boosts their own post');

select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
select lives_ok($t$insert into public.boosts (post_id, cities, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000001', '{jaipur}', day, day + 6, 50000 from today$t$,
  'a Gold member boosts their own post');
select throws_ok($t$insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000002', day, day, 50000 from today$t$,
  '42501', null, 'nobody boosts another person''s post');
select throws_ok($t$insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000003', day, day, 50000 from today$t$,
  '42501', null, 'a company post is boosted only as the company');
reset role;
update public.boosts set id = 'b0058300-0000-0000-0000-000000000001' where post_id = 'b0058200-0000-0000-0000-000000000001';
set local role authenticated;
select is((select status from public.boosts where id = 'b0058300-0000-0000-0000-000000000001'), 'pending',
  'the owner sees their boost, waiting for review');

select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000003", "role": "authenticated"}', true);
select is((select count(*)::integer from public.boosts), 0, 'nobody else sees a person''s boost');
select is((select count(*)::integer from public.sponsored_post()), 0, 'a boost waiting for review is not shown');

-- The moderator boosts their own post and cannot approve it.
select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
  select 'b0058200-0000-0000-0000-000000000004', day, day, 50000 from today;
select throws_ok($t$select public.review_boost(b.id, true) from public.boosts b where b.post_id = 'b0058200-0000-0000-0000-000000000004'$t$,
  '42501', null, 'nobody approves their own boost');
select lives_ok($t$select public.review_boost('b0058300-0000-0000-0000-000000000001', true)$t$, 'a moderator approves another person''s boost');

select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000003", "role": "authenticated"}', true);
reset role;
update public.profiles set private_account = true where id = 'b0058000-0000-0000-0000-000000000001';
set local role authenticated;
select is((select count(*)::integer from public.sponsored_post()), 0, 'a boosted post is skipped while its owner''s account is private');
reset role;
update public.profiles set private_account = false where id = 'b0058000-0000-0000-0000-000000000001';
set local role authenticated;
select is((select post_id from public.sponsored_post()), 'b0058200-0000-0000-0000-000000000001'::uuid,
  'an approved personal boost is shown in the feed');
select throws_ok($t$select public.set_boost_interest('b0058300-0000-0000-0000-000000000001', true)$t$,
  null, 'boost_not_found', 'a personal boost takes no leads');

select set_config('request.jwt.claims', '{"sub": "b0058000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
select throws_ok($t$insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000001', day, day + 2, 10000 from today$t$,
  '23505', null, 'a post with a boost running gets no second one');
update public.boosts set status = 'stopped' where id = 'b0058300-0000-0000-0000-000000000001';
select is((select status from public.boosts where id = 'b0058300-0000-0000-0000-000000000001'), 'stopped', 'the owner stops their boost');
select lives_ok($t$insert into public.boosts (post_id, starts_on, ends_on, budget_paise)
    select 'b0058200-0000-0000-0000-000000000001', day, day + 2, 10000 from today$t$,
  'after Stop, the post can be boosted again');

select * from finish();
rollback;
