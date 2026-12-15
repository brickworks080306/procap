-- Gives the admin Heatmaps page something to show on the demo project, which has too few real visitors for a
-- heatmap. Writes straight into tap_heatmap, the hourly roll-up's output: made-up taps on the floating bottom menu,
-- the top bar (chat, profile) and the middle of the screen, plus a scatter of random taps. Like the demo feed
-- activity, it proves the page works; it says nothing about where real people tap.
-- Demo project only: psql "$DEMO_DB_URL" -v ON_ERROR_STOP=1 -f supabase/demo/demo_tap_heatmap.sql
-- It backfills the last 30 days, then adds each new day at 07:55 IST. Stop it with:
-- select cron.unschedule('demo-tap-day');

create schema if not exists demo;
revoke all on schema demo from public, anon, authenticated;

-- One made-up day of taps (a UTC date, as the roll-up stores days). Running it twice for a day adds to the counts.
create or replace function demo.tap_day(target_day date)
returns void
language sql
set search_path = ''
as $$
  with screens (screen, busy) as (
    values ('/home', 1.0), ('/explore', 0.5), ('/tours', 0.6), ('/play', 0.3), ('/home/people/:userId', 0.2)
  ),
  -- Grid cells (20 across, 40 down) and how many taps each gets on a busy day.
  hot_spots (cell_x, cell_y, taps) as (
    values (3, 38, 60), (7, 38, 35), (10, 38, 25), (13, 38, 40), (16, 38, 20), -- the bottom menu
           (17, 1, 30), (19, 1, 25),                                           -- chat and profile in the top bar
           (2, 24, 45), (5, 24, 20), (9, 14, 50), (10, 15, 40), (9, 30, 30)    -- like and share, posts
  ),
  taps as (
    select s.screen, h.cell_x, h.cell_y, round(h.taps * s.busy * (0.6 + random() * 0.8))::integer as taps
    from screens s cross join hot_spots h
    union all
    select s.screen, floor(random() * 20)::integer, floor(random() * 40)::integer, 1 + floor(random() * 4)::integer
    from screens s cross join generate_series(1, 40)
  )
  insert into public.tap_heatmap (screen, day, cell_x, cell_y, taps)
  select screen, target_day, cell_x, cell_y, sum(taps)
  from taps
  where taps > 0
  group by screen, cell_x, cell_y
  on conflict (screen, day, cell_x, cell_y) do update set taps = public.tap_heatmap.taps + excluded.taps;
$$;

select demo.tap_day(d::date)
from generate_series((now() at time zone 'utc')::date - 29, (now() at time zone 'utc')::date - 1, interval '1 day') d
where not exists (select 1 from public.tap_heatmap h where h.day = d::date);

select cron.schedule('demo-tap-day', '25 2 * * *', $$select demo.tap_day((now() at time zone 'utc')::date)$$);
