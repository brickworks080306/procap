-- A/B experiments and the nightly feed metrics: a person keeps one arm, arms split people about evenly, the
-- more_explore arm explores more, ended experiments put everyone back on the control, the roll-up counts each day
-- right, and only admins read any of it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, phone, aud, role)
select ('fe000000-0000-0000-0000-00000000000' || n)::uuid, '947500000' || n, 'authenticated', 'authenticated'
from generate_series(1, 4) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('fe000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 4) n;
-- Twenty more people who each look at one post ten days ago, and five of them again yesterday: enough for every
-- group to reach the 5 people a stored number needs.
insert into auth.users (id, phone, aud, role)
select ('fe000000-0000-0000-0000-0000000010' || lpad(n::text, 2, '0'))::uuid, '94760000' || lpad(n::text, 2, '0'), 'authenticated', 'authenticated'
from generate_series(1, 20) n;
insert into public.staff_members (user_id, role) values ('fe000000-0000-0000-0000-000000000004', 'admin');
insert into public.posts (id, author_id, body) values ('fd100000-0000-0000-0000-000000000001', 'fe000000-0000-0000-0000-000000000003', 'Plot');

-- Noon, India time, [n] days after the first counted day (ten days ago).
create function pg_temp.at_day(n integer) returns timestamptz language sql as $$
  select (((now() at time zone 'Asia/Kolkata')::date - 10 + n) + time '12:00') at time zone 'Asia/Kolkata'
$$;

-- Arms.
select is(private.experiment_arm('fe000000-0000-0000-0000-000000000001', 'explore_rate'),
          private.experiment_arm('fe000000-0000-0000-0000-000000000001', 'explore_rate'), 'a person keeps one arm');
select ok((select count(*) filter (where arm = 'more_explore') between 400 and 600
           from (select private.experiment_arm(gen_random_uuid(), 'explore_rate') as arm from generate_series(1, 1000)) a),
  'arms split people about evenly');
select is(private.experiment_arm('fe000000-0000-0000-0000-000000000001', 'no_such_test'), null, 'no arm for an experiment that does not exist');

create temp table arm_people as
select distinct on (arm) person, arm
from (select p as person, private.experiment_arm(p, 'explore_rate') as arm
      from (select gen_random_uuid() as p from generate_series(1, 50)) people) a;
create function pg_temp.explore_share(arm text) returns integer language sql as $$
  select count(*) filter (where private.explore_pick((select person from arm_people a where a.arm = $1), gen_random_uuid(), current_date))::integer
  from generate_series(1, 4000)
$$;
select ok(pg_temp.explore_share('control') between 480 and 720, 'the control arm explores about 15% of items');
select ok(pg_temp.explore_share('more_explore') between 880 and 1120, 'the more_explore arm explores about 25%');
update public.experiments set ended_at = now() - interval '1 second' where key = 'explore_rate';
select is(private.experiment_arm((select person from arm_people where arm = 'more_explore'), 'explore_rate'), null,
  'an ended experiment has no arms');
select ok(pg_temp.explore_share('more_explore') between 480 and 720, '... so everyone is back on the control');
update public.experiments set ended_at = null where key = 'explore_rate';

-- The roll-up, ten days back: 23 people. Person 1: two views (1 min and 30 s), a share, "Not interested" and a like, then back the next day.
-- Person 2: one view, back five days later. Person 3: one view, never back.
insert into public.events (user_id, name, subject_type, subject_id, properties, occurred_at) values
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{"dwell_ms": 60000}', pg_temp.at_day(0)),
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{"dwell_ms": 30000}', pg_temp.at_day(0)),
  ('fe000000-0000-0000-0000-000000000001', 'share', 'post', 'fd100000-0000-0000-0000-000000000001', '{}', pg_temp.at_day(0)),
  ('fe000000-0000-0000-0000-000000000001', 'hide', 'post', 'fd100000-0000-0000-0000-000000000001', '{}', pg_temp.at_day(0)),
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{"dwell_ms": "junk"}', pg_temp.at_day(1)),
  ('fe000000-0000-0000-0000-000000000002', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{}', pg_temp.at_day(0)),
  ('fe000000-0000-0000-0000-000000000002', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{}', pg_temp.at_day(5)),
  ('fe000000-0000-0000-0000-000000000003', 'view', 'post', 'fd100000-0000-0000-0000-000000000001', '{}', pg_temp.at_day(0));
insert into public.events (user_id, name, subject_type, subject_id, occurred_at)
select ('fe000000-0000-0000-0000-0000000010' || lpad(n::text, 2, '0'))::uuid, 'view', 'post', 'fd100000-0000-0000-0000-000000000001'::uuid,
  pg_temp.at_day(case when n <= 5 then 9 else 0 end)
from generate_series(1, 20) n
union all
select ('fe000000-0000-0000-0000-0000000010' || lpad(n::text, 2, '0'))::uuid, 'view', 'post', 'fd100000-0000-0000-0000-000000000001'::uuid, pg_temp.at_day(0)
from generate_series(1, 5) n;
insert into public.post_likes (post_id, user_id, created_at) values
  ('fd100000-0000-0000-0000-000000000001', 'fe000000-0000-0000-0000-000000000001', pg_temp.at_day(0));
select private.refresh_feed_metrics((now() at time zone 'Asia/Kolkata')::date - 10);

select results_eq(
  $$select people, views, engagements, hides, minutes, back_next_day, back_within_7_days from public.feed_metrics_daily
    where day = (now() at time zone 'Asia/Kolkata')::date - 10 and experiment = 'all'$$,
  $$values (23, 24, 2, 1, 1.5::numeric, 1, 2)$$,
  'a day''s numbers: people, views, engagements, "Not interested", minutes, back the next day, back within 7 days');
select is((select sum(people)::integer from public.feed_metrics_daily
           where day = (now() at time zone 'Asia/Kolkata')::date - 10 and experiment = 'explore_rate'), 23,
  'every person is counted in one arm of the experiment');
select is((select count(*)::integer from public.feed_metrics_daily where day = (now() at time zone 'Asia/Kolkata')::date), 0,
  'today is not counted until it is over');
select is((select count(*)::integer from public.feed_metrics_daily where day = (now() at time zone 'Asia/Kolkata')::date - 5), 0,
  'a day with fewer than 5 people is not stored');
select results_eq(
  $$select back_next_day, back_within_7_days from public.feed_metrics_daily
    where day = (now() at time zone 'Asia/Kolkata')::date - 1 and experiment = 'all'$$,
  $$values (null::integer, null::integer)$$,
  'yesterday''s "came back" counts stay empty until that time is over');
select throws_ok($$insert into public.experiments (key, description, arms) values ('all', 'x', '{a,b}')$$, '23514', null,
  '''all'' is kept for everyone''s row');

-- Who reads it.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "fe000000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
select is((select count(*)::integer from public.feed_metrics_daily) + (select count(*)::integer from public.experiments), 0,
  'other people read neither the metrics nor the experiments');
select set_config('request.jwt.claims', '{"sub": "fe000000-0000-0000-0000-000000000004", "role": "authenticated"}', true);
select ok((select count(*) from public.feed_metrics_daily) > 0 and (select count(*) from public.experiments) > 0,
  'admins read both');
select throws_ok($$insert into public.experiments (key, description, arms) values ('sneaky', 'x', '{a,b}')$$, '42501', null,
  'nobody starts an experiment from the app');
set local role anon;
select throws_ok($$select 1 from public.feed_metrics_daily$$, '42501', null, 'signed-out visitors read nothing');

select * from finish();
rollback;
