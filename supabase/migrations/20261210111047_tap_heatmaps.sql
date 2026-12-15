-- Tap heatmaps (ADR 0006): where on each screen people tap, so admins can see what people miss or try to tap.
-- The app records about 1 in 10 sessions, only for people who allow a personalised feed, and sends only the screen's
-- route pattern (never an id), where the tap landed as a fraction of the screen, and the time. No text, no images.
-- Raw taps live about an hour: an hourly roll-up moves them into per-day counts on a 20 × 40 grid, with no person in
-- them, kept 30 days.

-------------------------------------------------------------------------------
-- screen_taps: raw taps, waiting for the next roll-up. Nobody can read them back.
-------------------------------------------------------------------------------
-- No id column: nothing looks a tap up, and every index slows the inserts.
create table public.screen_taps (
  -- Kept only so the rate limit and consent check work and so a deleted account takes its taps with it.
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  -- A route pattern such as /home/people/:userId: the app sends the pattern, never the filled-in path.
  screen text not null check (screen ~ '^/[A-Za-z0-9/:_-]{0,99}$'),
  x real not null check (x between 0 and 1),
  y real not null check (y between 0 and 1),
  created_at timestamptz not null default now()
);

create index screen_taps_user_idx on public.screen_taps (user_id, created_at desc);

alter table public.screen_taps enable row level security;

revoke select, insert, update, delete on public.screen_taps from anon, authenticated;
grant insert (screen, x, y) on public.screen_taps to authenticated;

-- Only under the 2026-12-10 notice, the first that tells people about taps: someone who said yes to an earlier one
-- is not recorded until they choose again.
create policy "People who allow a personalised feed under the taps notice send their own taps"
  on public.screen_taps for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.my_consents
      where kind = 'personalised_feed' and granted and notice_version >= '2026-12-10'
    )
  );

-- A busy person taps maybe 20 times a minute; a script sending more is refused.
create trigger screen_taps_rate_limit before insert on public.screen_taps
  for each row execute function private.enforce_rate_limit('user_id', '600', '10 minutes');

-------------------------------------------------------------------------------
-- tap_heatmap: taps per screen, day (UTC) and grid cell. Admins read it through the two functions below.
-------------------------------------------------------------------------------
create table public.tap_heatmap (
  screen text not null,
  day date not null,
  cell_x smallint not null check (cell_x between 0 and 19),
  cell_y smallint not null check (cell_y between 0 and 39),
  taps integer not null check (taps > 0),
  primary key (screen, day, cell_x, cell_y)
);

alter table public.tap_heatmap enable row level security;

revoke select, insert, update, delete on public.tap_heatmap from anon, authenticated;
grant select on public.tap_heatmap to authenticated;

create policy "Admins read the tap heatmap"
  on public.tap_heatmap for select to authenticated
  using (private.staff_role() = 'admin');

-- Moves taps older than 10 minutes into the heatmap (the newest 10 minutes stay, because the rate limit counts
-- them), then forgets heatmap days older than 30. Deleting and counting in one statement means a tap is never
-- counted twice or lost, even if two runs overlap.
create function private.roll_up_screen_taps()
returns void
language sql
security definer
set search_path = ''
as $$
  with moved as (
    delete from public.screen_taps where created_at < now() - interval '10 minutes'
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

  delete from public.tap_heatmap where day < (now() at time zone 'utc')::date - 30;
$$;

revoke execute on function private.roll_up_screen_taps () from public;

select cron.schedule('roll-up-screen-taps', '7 * * * *', $$select private.roll_up_screen_taps()$$);

-- The screens with taps in the last 30 days, most tapped first. Runs as the caller, so row-level security leaves
-- anyone but an admin with nothing.
create function public.tap_heatmap_screens()
returns table (screen text, taps bigint)
language sql
stable
security invoker
set search_path = ''
as $$
  select h.screen, sum(h.taps)::bigint
  from public.tap_heatmap h
  group by h.screen
  order by 2 desc, 1
  limit 200;
$$;

-- One screen's taps per grid cell over the last 30 days: at most 800 rows. Runs as the caller, as above.
create function public.tap_heatmap_cells(target_screen text)
returns table (cell_x smallint, cell_y smallint, taps bigint)
language sql
stable
security invoker
set search_path = ''
as $$
  select h.cell_x, h.cell_y, sum(h.taps)::bigint
  from public.tap_heatmap h
  where h.screen = target_screen
  group by h.cell_x, h.cell_y;
$$;

revoke execute on function public.tap_heatmap_screens () from public, anon;
revoke execute on function public.tap_heatmap_cells (text) from public, anon;
grant execute on function public.tap_heatmap_screens () to authenticated;
grant execute on function public.tap_heatmap_cells (text) to authenticated;
