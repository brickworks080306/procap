-- A boost's views are spread over its days: once today's share (views left over days left) is used up, the feed
-- stops showing it until tomorrow; a slow day is made up on later days.
begin;
create extension if not exists pgtap with schema extensions;
select plan(5);

insert into auth.users (id, phone, aud, role)
select ('b0059000-0000-0000-0000-00000000000' || n)::uuid, '947100000' || n, 'authenticated', 'authenticated'
from generate_series(1, 5) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('b0059000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 5) n;
insert into public.posts (id, author_id, body) values ('b0059200-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000001', 'Boosted');
-- Other boosts running in the database would compete for the feed's one slot.
update public.boosts set status = 'stopped' where status = 'approved';
-- Rs 100 at Rs 10 a view buys 10 views; over 5 days that is 2 a day.
insert into public.boosts (id, post_id, starts_on, ends_on, budget_paise, view_price_paise, status, created_by)
select 'b0059300-0000-0000-0000-000000000001', 'b0059200-0000-0000-0000-000000000001', day, day + 4, 10000, 1000,
  'approved', 'b0059000-0000-0000-0000-000000000001'
from (select (now() at time zone 'Asia/Kolkata')::date as day) t;

create temp table today as select (now() at time zone 'Asia/Kolkata')::date as day;
insert into public.boost_views (boost_id, user_id, last_seen_on)
select 'b0059300-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000002', day from today;
select private.refresh_boost_counts();
select is((select paused_on from public.boosts where id = 'b0059300-0000-0000-0000-000000000001'), null,
  'below today''s share, the boost keeps running');

insert into public.boost_views (boost_id, user_id, last_seen_on)
select 'b0059300-0000-0000-0000-000000000001', 'b0059000-0000-0000-0000-000000000003', day from today;
select private.refresh_boost_counts();
select is((select paused_on from public.boosts where id = 'b0059300-0000-0000-0000-000000000001'), (select day from today),
  'once today''s share is used, the boost pauses for the day');

select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
set local role authenticated;
select is((select count(*)::integer from public.sponsored_post()), 0, 'a paused boost is not shown');
reset role;

-- The same two views made yesterday leave 8 for 4 days left: 2 more today, so it runs again.
update public.boost_views set last_seen_on = (select day - 1 from today) where boost_id = 'b0059300-0000-0000-0000-000000000001';
select private.refresh_boost_counts();
select is((select paused_on from public.boosts where id = 'b0059300-0000-0000-0000-000000000001'), null,
  'the next day, it shows again');
select set_config('request.jwt.claims', '{"sub": "b0059000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
set local role authenticated;
select is((select post_id from public.sponsored_post()), 'b0059200-0000-0000-0000-000000000001'::uuid,
  'a running boost with views left today is shown');

select * from finish();
rollback;
