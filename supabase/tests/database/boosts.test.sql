-- Company posts and boosts: only a company's staff post for it and boost its posts; a boost runs only after a
-- moderator approves it; the feed hands it only to the audience chosen (and, without the ad_targeting consent, only
-- boosts aimed at everyone), once a day per person, within its budget; leads are seen only by the company.
begin;
create extension if not exists pgtap with schema extensions;
select plan(29);

-- 1 staff, 2 targeted associate, 3 other city, 4 no ad consent, 5 moderator, 6 outsider, 7 below the rank.
insert into auth.users (id, phone, aud, role)
select ('b0057000-0000-0000-0000-00000000000' || n)::uuid, '946900000' || n, 'authenticated', 'authenticated'
from generate_series(1, 7) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('b0057000-0000-0000-0000-000000000001', 'Staff', 'jaipur', true),
  ('b0057000-0000-0000-0000-000000000002', 'Asha', 'jaipur', true),
  ('b0057000-0000-0000-0000-000000000003', 'Other city', 'jodhpur', true),
  ('b0057000-0000-0000-0000-000000000004', 'No consent', 'jaipur', true),
  ('b0057000-0000-0000-0000-000000000005', 'Moderator', 'jaipur', true),
  ('b0057000-0000-0000-0000-000000000006', 'Outsider', 'jaipur', true),
  ('b0057000-0000-0000-0000-000000000007', 'Newcomer', 'jaipur', true);
insert into public.consents (user_id, kind, granted, notice_version)
select ('b0057000-0000-0000-0000-00000000000' || n)::uuid, 'ad_targeting', true, '2026-11-13' from unnest(array[2, 3, 7]) n;
insert into public.point_events (user_id, source, source_key, points)
select ('b0057000-0000-0000-0000-00000000000' || n)::uuid, 'streak_week', 'test: reach Bronze', 200 from unnest(array[2, 3, 4]) n;
insert into public.feed_interests (user_id, kind, subject, score)
select ('b0057000-0000-0000-0000-00000000000' || n)::uuid, 'locality', 'vaishali nagar', 3 from unnest(array[2, 3, 7]) n;
insert into public.staff_members (user_id, role) values ('b0057000-0000-0000-0000-000000000005', 'moderator');
insert into public.companies (id, name, city) values ('b0057100-0000-0000-0000-000000000001', 'Test Homes', 'jaipur');
insert into public.company_members (company_id, user_id, role)
  values ('b0057100-0000-0000-0000-000000000001', 'b0057000-0000-0000-0000-000000000001', 'editor');
insert into public.posts (id, author_id, body) values ('b0057200-0000-0000-0000-000000000009', 'b0057000-0000-0000-0000-000000000006', 'My own post');
update public.profiles set private_account = true where id = 'b0057000-0000-0000-0000-000000000001';
-- Other boosts running in the database would compete for the feed's one slot.
update public.boosts set status = 'stopped' where status = 'approved';

create temp table today as select (now() at time zone 'Asia/Kolkata')::date as day;
grant select on today to authenticated;

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
set local role authenticated;

select lives_ok($t$insert into public.posts (body, company_id) values
    ('1 New launch in Vaishali Nagar', 'b0057100-0000-0000-0000-000000000001'),
    ('2 Plots for everyone', 'b0057100-0000-0000-0000-000000000001'),
    ('3 Small budget', 'b0057100-0000-0000-0000-000000000001')$t$,
  'company staff post for their company');
-- Fixed ids for the steps below (people cannot choose a post's id).
reset role;
update public.posts set id = ('b0057200-0000-0000-0000-00000000000' || left(body, 1))::uuid
where company_id = 'b0057100-0000-0000-0000-000000000001';
set local role authenticated;
select is((select count(*)::integer from public.point_events where user_id = 'b0057000-0000-0000-0000-000000000001'), 0,
  'posting for a company earns the staff member no points');
select lives_ok($t$insert into public.boosts (company_id, post_id, cities, min_level, interests, starts_on, ends_on, budget_paise)
    select 'b0057100-0000-0000-0000-000000000001', 'b0057200-0000-0000-0000-000000000001',
      '{jaipur}', 2, '{locality:vaishali nagar}', day, day + 6, 100000 from today$t$,
  'company staff boost their company''s post');
reset role;
update public.boosts set id = 'b0057300-0000-0000-0000-000000000001' where post_id = 'b0057200-0000-0000-0000-000000000001';
set local role authenticated;
select throws_ok($t$insert into public.boosts (company_id, post_id, starts_on, ends_on, budget_paise, status)
    select 'b0057100-0000-0000-0000-000000000001', 'b0057200-0000-0000-0000-000000000001', day, day, 100000, 'approved' from today$t$,
  '42501', null, 'staff cannot make a boost that is already approved');
select throws_ok($t$insert into public.boosts (company_id, post_id, starts_on, ends_on, budget_paise)
    select 'b0057100-0000-0000-0000-000000000001', 'b0057200-0000-0000-0000-000000000009', day, day, 100000 from today$t$,
  '42501', null, 'staff cannot boost a post that is not their company''s');
select throws_ok($t$insert into public.boosts (company_id, post_id, interests, starts_on, ends_on, budget_paise)
    select 'b0057100-0000-0000-0000-000000000001', 'b0057200-0000-0000-0000-000000000001', '{"phone:999"}', day, day, 100000 from today$t$,
  '23514', null, 'a boost aims only at known kinds of interest');
select throws_ok($t$update public.boosts set status = 'approved' where id = 'b0057300-0000-0000-0000-000000000001'$t$,
  '42501', null, 'staff cannot approve their own boost');
select throws_ok($t$select public.review_boost('b0057300-0000-0000-0000-000000000001', true)$t$,
  '42501', null, 'only moderators review boosts');
-- Even a moderator cannot approve a boost of a company they work for.
reset role;
insert into public.staff_members (user_id, role) values ('b0057000-0000-0000-0000-000000000001', 'moderator');
set local role authenticated;
select throws_ok($t$select public.review_boost('b0057300-0000-0000-0000-000000000001', true)$t$,
  '42501', null, 'nobody approves their own company''s boost');
reset role;
delete from public.staff_members where user_id = 'b0057000-0000-0000-0000-000000000001';
set local role authenticated;

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000006", "role": "authenticated"}', true);
select throws_ok($t$insert into public.posts (body, company_id) values ('Fake', 'b0057100-0000-0000-0000-000000000001')$t$,
  '42501', null, 'someone not on the staff cannot post for the company');
select throws_ok($t$insert into public.boosts (company_id, post_id, starts_on, ends_on, budget_paise)
    select 'b0057100-0000-0000-0000-000000000001', 'b0057200-0000-0000-0000-000000000001', day, day, 100000 from today$t$,
  '42501', null, 'someone not on the staff cannot boost the company''s post');
select is((select count(*)::integer from public.posts where id = 'b0057200-0000-0000-0000-000000000001'), 1,
  'a company post is for everyone even when its writer''s account is private');
select is((select count(*)::integer from public.boosts), 0, 'other people cannot read boosts');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
select is((select count(*)::integer from public.sponsored_post()), 0, 'a boost waiting for review is not shown');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000005", "role": "authenticated"}', true);
select throws_ok($t$select public.review_boost('b0057300-0000-0000-0000-000000000001', false)$t$,
  'note_needed', 'rejecting needs a note for the company');
select lives_ok($t$select public.review_boost('b0057300-0000-0000-0000-000000000001', true)$t$, 'a moderator approves the boost');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
select is((select post_id from public.sponsored_post()), 'b0057200-0000-0000-0000-000000000001'::uuid,
  'the approved boost reaches someone in its city, rank and interest who allows targeting');
select is((select count(*)::integer from public.sponsored_post()), 0, 'the same person gets it at most once a day');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000003", "role": "authenticated"}', true);
select is((select count(*)::integer from public.sponsored_post()), 0, 'not shown in another city');
select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000007", "role": "authenticated"}', true);
select is((select count(*)::integer from public.sponsored_post()), 0, 'not shown below the chosen rank');
select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
select is((select count(*)::integer from public.sponsored_post()), 0, 'not targeted at someone who turned ad targeting off');

-- An untargeted boost, and one whose budget is used up.
reset role;
insert into public.boosts (id, company_id, post_id, starts_on, ends_on, budget_paise, status, view_count)
select ('b0057300-0000-0000-0000-00000000000' || n)::uuid, 'b0057100-0000-0000-0000-000000000001', ('b0057200-0000-0000-0000-00000000000' || n)::uuid,
  day, day, 10000, 'approved', case when n = 3 then 1000 else 0 end
from today, unnest(array[2, 3]) n;
set local role authenticated;
select is((select post_id from public.sponsored_post()), 'b0057200-0000-0000-0000-000000000002'::uuid,
  'without the consent only a boost aimed at everyone is shown, and never one past its budget');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000006", "role": "authenticated"}', true);
select throws_ok($t$select public.set_boost_interest('b0057300-0000-0000-0000-000000000003', true)$t$,
  'boost_not_found', 'only someone who was shown a boost can answer it');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000002", "role": "authenticated"}', true);
select public.record_boost_click('b0057300-0000-0000-0000-000000000001');
select public.set_boost_interest('b0057300-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from public.boost_views), 1, 'people read only their own ad views');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000006", "role": "authenticated"}', true);
select throws_ok($t$select * from public.boost_leads('b0057300-0000-0000-0000-000000000001')$t$,
  '42501', null, 'only the company sees who is interested');

select set_config('request.jwt.claims', '{"sub": "b0057000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
select is((select array_agg(full_name) from public.boost_leads('b0057300-0000-0000-0000-000000000001')), array['Asha'],
  'the company sees the people who said they are interested');
select lives_ok($t$select public.send_contact_request('b0057100-0000-0000-0000-000000000001',
    'b0057000-0000-0000-0000-000000000002', 'Shall we talk about Vaishali Nagar?')$t$,
  'the company can write to an interested person who did not let companies find them');

reset role;
select private.refresh_boost_counts();
select is((select array[view_count, reach, click_count, lead_count] from public.boosts where id = 'b0057300-0000-0000-0000-000000000001'),
  array[1, 1, 1, 1], 'the counts the company sees are kept up to date');
select is((select status from public.boosts where id = 'b0057300-0000-0000-0000-000000000003'), 'finished',
  'a boost that used up its budget is finished');

select * from finish();
rollback;
