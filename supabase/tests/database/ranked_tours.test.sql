-- Tours ranking: my city and tours I engage with first, no boost for a verified tick, how much of a tour I watched
-- counts, a tour I scrolled past sinks, deleted accounts' tours never show, pages continue without repeats,
-- personalisation off gives newest first, and visitors cannot call it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, phone, aud, role)
select ('f2000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9461000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 9) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('f2000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Person ' || n,
       case when n in (4, 8) then 'kota' else 'jaipur' end, true
from generate_series(1, 9) n;
update public.profiles set verified = true where id = 'f2000000-0000-0000-0000-000000000002';
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f2000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-11-14');

insert into public.tours (id, author_id, caption, video_path, created_at, duration_ms) values
  ('f3000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000002', 'Verified Jaipur', 'a/1.mp4', now() - interval '1 hour', null),
  ('f3000000-0000-0000-0000-000000000002', 'f2000000-0000-0000-0000-000000000003', 'Jaipur', 'a/2.mp4', now() - interval '1 hour', null),
  ('f3000000-0000-0000-0000-000000000003', 'f2000000-0000-0000-0000-000000000004', 'Kota', 'a/3.mp4', now() - interval '1 hour', null),
  ('f3000000-0000-0000-0000-000000000004', 'f2000000-0000-0000-0000-000000000005', 'Skipped', 'a/4.mp4', now() - interval '2 hours', null),
  ('f3000000-0000-0000-0000-000000000005', 'f2000000-0000-0000-0000-000000000006', 'Unseen', 'a/5.mp4', now() - interval '2 hours', null),
  ('f3000000-0000-0000-0000-000000000006', 'f2000000-0000-0000-0000-000000000007', 'Deleted author', 'a/6.mp4', now() - interval '1 hour', null),
  ('f3000000-0000-0000-0000-000000000007', 'f2000000-0000-0000-0000-000000000008', 'Old Kota', 'a/7.mp4', now() - interval '3 days', null),
  ('f3000000-0000-0000-0000-000000000008', 'f2000000-0000-0000-0000-000000000009', 'Watched twice', 'a/8.mp4', now() - interval '10 days', 10000);
update public.profiles set deleted_at = now() where id = 'f2000000-0000-0000-0000-000000000007';
insert into public.events (user_id, name, subject_type, subject_id, occurred_at, properties) values
  ('f2000000-0000-0000-0000-000000000001', 'skip', 'tour', 'f3000000-0000-0000-0000-000000000004', now() - interval '10 minutes', '{}'),
  -- A 10-second tour watched for 25 seconds, then two views whose dwell time a client sent wrong.
  ('f2000000-0000-0000-0000-000000000001', 'view', 'tour', 'f3000000-0000-0000-0000-000000000008', now(), '{"dwell_ms": 25000}'),
  ('f2000000-0000-0000-0000-000000000001', 'view', 'tour', 'f3000000-0000-0000-0000-000000000008', now(), '{"dwell_ms": -50000}'),
  ('f2000000-0000-0000-0000-000000000001', 'view', 'tour', 'f3000000-0000-0000-0000-000000000008', now(), '{"dwell_ms": true}');
select lives_ok($$select private.refresh_feed_signals()$$, 'dwell times sent wrong never stop the hourly refresh');
select is((select score from public.feed_interests where user_id = 'f2000000-0000-0000-0000-000000000001'
  and kind = 'author' and subject = 'f2000000-0000-0000-0000-000000000009'), 5::real,
  'a tour watched two and a half times counts 3 (1, +2 at most for watching again); a wrong dwell time counts a plain view');
-- The order checks run without exploration, which would otherwise lift a random few.
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select false $$;

set local role authenticated;
set local request.jwt.claims = '{"sub": "f2000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temporary table first_page on commit drop as
  select f.n, f.tour_id, f.score, t.caption
  from public.ranked_tours(now()) with ordinality f(tour_id, score, scored_as_of, n)
  join public.tours t on t.id = f.tour_id;

select results_eq($$select caption from first_page order by n$$,
  $$values ('Jaipur'), ('Verified Jaipur'), ('Unseen'), ('Kota'), ('Old Kota')$$,
  'my city first, newer before older, five to a page; a verified tick alone gives no boost (same-score ties by id)');
select results_eq(
  $$select t.caption from public.ranked_tours(now(), (select score from first_page where n = 5), (select tour_id from first_page where n = 5)) f
    join public.tours t on t.id = f.tour_id order by f.score desc, f.tour_id desc$$,
  $$values ('Skipped'), ('Watched twice')$$,
  'the next page continues after the cursor: the tour I scrolled past, then one ten days old I already watched');
select is((select count(*)::integer from public.ranked_tours(now()) where tour_id = 'f3000000-0000-0000-0000-000000000006'), 0,
  'a deleted account''s tour never shows');

reset role;
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f2000000-0000-0000-0000-000000000001', 'personalised_feed', false, '2026-11-14');
set local role authenticated;
select results_eq(
  $$select t.caption from public.ranked_tours(now()) f join public.tours t on t.id = f.tour_id order by f.score desc, f.tour_id desc$$,
  $$values ('Kota'), ('Jaipur'), ('Verified Jaipur'), ('Unseen'), ('Skipped')$$,
  'with personalisation off, tours are plain newest first (same-age ties by id)');
select is((select count(*)::integer from public.ranked_tours(now())), 5, 'still five to a page');
reset role;

set local role anon;
select throws_ok($$select * from public.ranked_tours()$$, '42501', null, 'visitors who are not signed in cannot list tours');

select * from finish();
rollback;
