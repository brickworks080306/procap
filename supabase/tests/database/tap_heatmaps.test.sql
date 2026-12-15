-- Tap heatmaps: only people who allow a personalised feed under the notice that mentions taps send them, nobody reads raw taps back, bad taps and floods
-- are refused, the hourly roll-up counts each tap once into its grid cell and deletes nothing, the heatmap shows the
-- last 30 days, and only admins read it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

insert into auth.users (id, phone, aud, role)
select ('fa000000-0000-0000-0000-00000000000' || n)::uuid, '947700000' || n, 'authenticated', 'authenticated'
from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('fa000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 3) n;
insert into public.staff_members (user_id, role) values ('fa000000-0000-0000-0000-000000000003', 'admin');
insert into public.consents (user_id, kind, granted, notice_version) values
  ('fa000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-12-10'),
  ('fa000000-0000-0000-0000-000000000002', 'personalised_feed', true, '2026-11-14');

-- Sending taps.
set local role authenticated;
set local request.jwt.claims = '{"sub": "fa000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$insert into public.screen_taps (screen, x, y) values ('/home', 0.5, 0.5)$$, '42501', null,
  'no taps are recorded from someone who agreed only to the notice before taps were mentioned');

set local request.jwt.claims = '{"sub": "fa000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok($$insert into public.screen_taps (screen, x, y) values ('/home', 0.5, 0.5)$$, '42501', null,
  'no taps are recorded without consent to a personalised feed');

set local request.jwt.claims = '{"sub": "fa000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$insert into public.screen_taps (screen, x, y) values ('/home', 0.01, 0.01), ('/home/people/:userId', 1, 1)$$,
  'a person who allows a personalised feed sends taps');
select throws_ok($$select * from public.screen_taps$$, '42501', null, 'nobody reads raw taps back, not even their own');
select throws_ok($$insert into public.screen_taps (screen, x, y) values ('/home/people/fa000000-0000-0000-0000-000000000002?tab=1', 0.5, 0.5)$$,
  '23514', null, 'a screen must be a route pattern, not a filled-in address');
select throws_ok($$insert into public.screen_taps (screen, x, y) values ('/home', 1.5, 0.5)$$, '23514', null,
  'a tap must land on the screen');
select throws_ok(
  $$insert into public.screen_taps (user_id, screen, x, y) values ('fa000000-0000-0000-0000-000000000002', '/home', 0.5, 0.5)$$,
  '42501', null, 'nobody sends taps as someone else');
select throws_ok($$insert into public.screen_taps (screen, x, y) select '/home', 0.5, 0.5 from generate_series(1, 599)$$,
  'P0001', 'rate_limited', 'a flood of taps is refused');

-- The roll-up.
reset role;
update public.screen_taps set created_at = now() - interval '1 hour';
insert into public.screen_taps (user_id, screen, x, y) values ('fa000000-0000-0000-0000-000000000001', '/home', 0.01, 0.01);
insert into public.tap_heatmap (screen, day, cell_x, cell_y, taps)
values ('/home', (now() at time zone 'utc')::date - 31, 5, 5, 9), ('/home', (now() at time zone 'utc')::date - 30, 5, 5, 4);
select private.roll_up_screen_taps();

select is((select count(*)::integer from public.screen_taps where rolled_up_at is null), 1, 'the newest 10 minutes of taps wait for the next roll-up');
select is((select count(*)::integer from public.screen_taps), 3, 'counted taps are kept, only marked');
select is((select taps from public.tap_heatmap where screen = '/home' and day = (now() at time zone 'utc')::date and cell_x = 0 and cell_y = 0),
  1, 'a tap is counted in its grid cell');
select is((select cell_x || ',' || cell_y from public.tap_heatmap where screen = '/home/people/:userId'), '19,39',
  'a tap on the far edge lands in the last cell');
select is((select count(*)::integer from public.tap_heatmap where day < (now() at time zone 'utc')::date - 30), 1,
  'heatmap days older than 30 are kept');
select is((select taps from public.tap_heatmap where day = (now() at time zone 'utc')::date - 30), 4, 'the 30th day back is kept');

update public.screen_taps set created_at = now() - interval '1 hour';
select private.roll_up_screen_taps();
select private.roll_up_screen_taps();
select is((select taps from public.tap_heatmap where screen = '/home' and day = (now() at time zone 'utc')::date and cell_x = 0 and cell_y = 0),
  2, 'later taps add to the cell, and each tap is counted once however often the roll-up runs');

-- Reading the heatmap.
set local role authenticated;
set local request.jwt.claims = '{"sub": "fa000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*)::integer from public.tap_heatmap_screens()), 0, 'someone who is not staff sees no heatmap');
select is((select count(*)::integer from public.tap_heatmap_cells('/home')), 0, 'nor any screen''s cells');

set local request.jwt.claims = '{"sub": "fa000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select results_eq($$select screen, taps from public.tap_heatmap_screens()$$,
  $$values ('/home'::text, 6::bigint), ('/home/people/:userId', 1)$$, 'an admin sees each screen, most tapped first');
select results_eq($$select cell_x, cell_y, taps from public.tap_heatmap_cells('/home') order by 1$$,
  $$values (0::smallint, 0::smallint, 2::bigint), (5::smallint, 5::smallint, 4::bigint)$$, 'an admin sees one screen''s taps per cell');

select * from finish();
rollback;
