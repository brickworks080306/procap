-- Gives the admin Experiments page numbers to show on the demo project. The rollup stores only days with 5 or more
-- active people per arm, and the demo has fewer real visitors than that, so the made-up associates "use" the feed:
-- each day about two thirds of them view posts (with dwell time), skip some, now and then hide or share one, and save
-- a few. Both arms get the same random behaviour, so the page shows no real winner: these numbers prove the page
-- works, not that either arm is better.
-- Likes and comments are left out: they award points and send notifications.
-- Aarav (the demo login) is left out, so his own activity stays real.
-- Demo project only, after demo_data.sql: psql "$DEMO_DB_URL" -v ON_ERROR_STOP=1 -f supabase/demo/demo_feed_metrics.sql
-- It backfills the last 9 days, then adds each new day at 07:50 IST, before the 08:10 IST rollup.
-- Stop it with: select cron.unschedule('demo-feed-day');

create schema if not exists demo;
revoke all on schema demo from public, anon, authenticated;

-- One made-up day of feed use (an IST date). Running it twice for a day adds a second helping, so only the job and the
-- backfill below call it, each for days nobody has filled yet.
create or replace function demo.feed_day(day date)
returns void
language plpgsql
set search_path = ''
as $$
declare
  aarav constant uuid := 'd0000000-0000-4000-8000-000000000001';
  day_start timestamptz := day::timestamp at time zone 'Asia/Kolkata';
  person uuid;
  post_ids uuid[];
begin
  for person in
    select id from public.profiles where id::text like 'd0000000-%' and id <> aarav and random() < 0.65
  loop
    post_ids := array(
      select p.id from public.posts p where p.author_id <> person order by random() limit 10 + floor(random() * 30)::int);
    -- Views, between 09:00 and 22:00, 1 to 12 seconds each.
    insert into public.events (user_id, name, subject_type, subject_id, properties, occurred_at)
    select person, 'view', 'post', pid, jsonb_build_object('dwell_ms', 1000 + floor(random() * 11000)::int),
      day_start + interval '9 hours' + random() * interval '13 hours'
    from unnest(post_ids) pid;
    -- About one in four seen posts is scrolled past quickly.
    insert into public.events (user_id, name, subject_type, subject_id, properties, occurred_at)
    select person, 'skip', 'post', pid, jsonb_build_object('dwell_ms', 150 + floor(random() * 500)::int),
      day_start + interval '9 hours' + random() * interval '13 hours'
    from unnest(post_ids) pid where random() < 0.25;
    insert into public.events (user_id, name, subject_type, subject_id, occurred_at)
    select person, case when random() < 0.5 then 'hide' else 'share' end, 'post', pid,
      day_start + interval '9 hours' + random() * interval '13 hours'
    from unnest(post_ids) pid where random() < 0.04;
    insert into public.saved_posts (user_id, post_id, created_at)
    select person, pid, day_start + interval '9 hours' + random() * interval '13 hours'
    from unnest(post_ids) pid where random() < 0.08
    on conflict do nothing;
  end loop;
end;
$$;

-- Backfill: the 9 days before today, skipping any day the made-up associates already have feed events for.
do $$
declare
  today date := (now() at time zone 'Asia/Kolkata')::date;
  d date;
begin
  for d in select generate_series(today - 9, today - 1, interval '1 day')::date loop
    if not exists (
      select 1 from public.events e
      where e.user_id::text like 'd0000000-%' and e.user_id <> 'd0000000-0000-4000-8000-000000000001'
        and e.name = 'view' and (e.occurred_at at time zone 'Asia/Kolkata')::date = d
    ) then
      perform demo.feed_day(d);
    end if;
  end loop;
end;
$$;

select private.refresh_feed_metrics((now() at time zone 'Asia/Kolkata')::date - 9);

-- 02:20 UTC is 07:50 IST: yesterday is over, and the rollup at 02:40 UTC picks it up.
select cron.unschedule('demo-feed-day') where exists (select 1 from cron.job where jobname = 'demo-feed-day');
select cron.schedule('demo-feed-day', '20 2 * * *',
  $$select demo.feed_day(((now() at time zone 'Asia/Kolkata')::date - 1))$$);
