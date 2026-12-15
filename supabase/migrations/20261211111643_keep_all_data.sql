-- Nothing is deleted on a timer any more, decided by the owner on 2026-12-11: BrickBytes keeps its data and will add
-- a way for staff to export it; anything to remove later is removed by hand. Deletions a person asks for still
-- happen: deleting a post, withdrawing a consent, or deleting their account (purged after the 30 days the app
-- promises, as the law on personal data requires).

-- Raw events were archived (anonymously) and dropped once a month was over 90 days old.
select cron.unschedule('archive-events');
-- Content vectors were forgotten after 60 days.
select cron.unschedule('forget-old-content-vectors');
-- Stories were deleted a day after they expired; they stay, hidden once expired, as Instagram keeps your archive.
select cron.unschedule('remove-expired-stories');
-- Photos uploaded but never posted were deleted after a day.
select cron.unschedule('queue-orphan-files');
-- The logs behind the action limits and staff sign-in limits were cleared daily; they now serve as a record too.
select cron.unschedule('prune-action-log');
select cron.unschedule('forget-staff-sign-in-attempts');

-- Friends map: an area older than 7 days was deleted; now only a withdrawn location consent deletes it. The map
-- still shows only areas from the last 7 days.
create or replace function private.forget_old_areas()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.location_areas a where not private.has_consent(a.user_id, 'location');
$$;

-- Taps: raw taps were deleted once counted into the heatmap, and heatmap days after 30. Now a counted tap is only
-- marked, so it is never counted twice, and nothing is deleted.
alter table public.screen_taps add column rolled_up_at timestamptz;
create index screen_taps_waiting_idx on public.screen_taps (created_at) where rolled_up_at is null;

create or replace function private.roll_up_screen_taps()
returns void
language sql
security definer
set search_path = ''
as $$
  with moved as (
    update public.screen_taps set rolled_up_at = now()
    where rolled_up_at is null and created_at < now() - interval '10 minutes'
    returning screen, x, y, created_at
  )
  insert into public.tap_heatmap (screen, day, cell_x, cell_y, taps)
  select
    screen,
    (created_at at time zone 'utc')::date,
    least(floor(x * 20), 19)::smallint,
    least(floor(y * 40), 39)::smallint,
    count(*)
  from moved
  group by 1, 2, 3, 4
  on conflict (screen, day, cell_x, cell_y) do update set taps = public.tap_heatmap.taps + excluded.taps;
$$;

-- The admin heatmap still shows the last 30 days, now by reading only those days.
create or replace function public.tap_heatmap_screens()
returns table (screen text, taps bigint)
language sql
stable
security invoker
set search_path = ''
as $$
  select h.screen, sum(h.taps)::bigint
  from public.tap_heatmap h
  where h.day >= (now() at time zone 'utc')::date - 30
  group by h.screen
  order by 2 desc, 1
  limit 200;
$$;

create or replace function public.tap_heatmap_cells(target_screen text)
returns table (cell_x smallint, cell_y smallint, taps bigint)
language sql
stable
security invoker
set search_path = ''
as $$
  select h.cell_x, h.cell_y, sum(h.taps)::bigint
  from public.tap_heatmap h
  where h.screen = target_screen and h.day >= (now() at time zone 'utc')::date - 30
  group by h.cell_x, h.cell_y;
$$;
