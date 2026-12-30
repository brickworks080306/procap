-- Raw events archive: only months wholly over 90 days old are due, and they are detached from events at once;
-- each piece is anonymous (a code per person that changes every month), a retried piece is the same piece, a piece
-- reported twice moves on once, an archived month is dropped and its key destroyed, and only the service role runs it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

insert into auth.users (id, phone, aud, role)
select ('fe000000-0000-0000-0000-00000000000' || n)::uuid, '946600000' || n, 'authenticated', 'authenticated'
from generate_series(1, 2) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('fe000000-0000-0000-0000-00000000000' || n)::uuid, 'Person ' || n, 'jaipur', true from generate_series(1, 2) n;

-- June and July 2026 ended over 90 days ago; a month far in the future never is, so this test cannot go stale.
create table private.events_2026_06 partition of public.events for values from ('2026-06-01') to ('2026-07-01');
create table private.events_2026_07 partition of public.events for values from ('2026-07-01') to ('2026-08-01');
create table private.events_2099_09 partition of public.events for values from ('2099-09-01') to ('2099-10-01');
insert into public.events (user_id, name, subject_type, subject_id, properties, occurred_at) values
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', gen_random_uuid(), '{"dwell_ms": 1200}', '2026-06-03 10:00Z'),
  ('fe000000-0000-0000-0000-000000000001', 'skip', 'post', gen_random_uuid(), '{"dwell_ms": 300}', '2026-06-03 10:01Z'),
  ('fe000000-0000-0000-0000-000000000002', 'view', 'post', gen_random_uuid(), '{"dwell_ms": 900}', '2026-06-04 10:00Z'),
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', gen_random_uuid(), '{}', '2026-07-02 10:00Z'),
  ('fe000000-0000-0000-0000-000000000002', 'view', 'post', gen_random_uuid(), '{}', '2026-07-02 11:00Z'),
  ('fe000000-0000-0000-0000-000000000001', 'view', 'post', gen_random_uuid(), '{}', '2099-09-02 10:00Z');

select results_eq($$select month::text from private.event_months_to_archive() where month >= '2026-06-01'$$,
  $$values ('2026-06-01'), ('2026-07-01')$$, 'only months wholly over 90 days old are due, oldest first');

create temporary table june on commit drop as select * from public.event_archive_next_piece();
create temporary table june_lines on commit drop as
  select line::jsonb as line from june, regexp_split_to_table(june.lines, E'\n') line;
select results_eq($$select month::text, piece, path, row_count from june$$,
  $$values ('2026-06-01', 1, 'events/2026-06/part-00001.ndjson.gz', 3)$$, 'the first piece of the oldest month');
select is((select count(*)::integer from june_lines where line ->> 'person' ~ '^[0-9a-f]{64}$'
             and line::text not like '%fe000000-0000%' and line -> 'properties' is not null), 3,
  'every line keeps what was seen and for how long, but carries a code, never the person''s id');
select is((select count(distinct line ->> 'person')::integer from june_lines), 2,
  'within a month, each person keeps one code');
select is((select count(*)::integer from pg_inherits where inhrelid in
             (to_regclass('private.events_2026_06'), to_regclass('private.events_2026_07'))), 0,
  'due months are detached from events at once, so nothing can change them while they are archived');
select ok((select inhparent = 'public.events'::regclass from pg_inherits where inhrelid = 'private.events_2099_09'::regclass),
  'a month not yet due stays in events');
select is((select lines from public.event_archive_next_piece()), (select lines from june),
  'until it is reported saved, the same piece comes back unchanged');

select public.event_archive_piece_saved('2026-06-01', 1, (select last_id from june));
select public.event_archive_piece_saved('2026-06-01', 1, (select last_id from june));
select is((select pieces from private.event_archive_months where month = '2026-06-01'), 1,
  'a piece reported twice moves on once');

-- June has nothing left: it is dropped and finished, and July's first piece comes next.
create temporary table july on commit drop as select * from public.event_archive_next_piece();
select ok(to_regclass('private.events_2026_06') is null, 'a fully archived month leaves the database');
select is((select secret is null and finished_at is not null from private.event_archive_months where month = '2026-06-01'),
  true, 'and its key is destroyed, so its codes can no longer be traced to anyone');
select results_eq($$select month::text, piece, row_count from july$$, $$values ('2026-07-01', 1, 2)$$,
  'then the next month starts');
select isnt((select line::jsonb ->> 'person' from july, regexp_split_to_table(july.lines, E'\n') line
             where line::jsonb ->> 'occurred_at' like '2026-07-02T10%'),
  (select line ->> 'person' from june_lines where line ->> 'occurred_at' like '2026-06-03T10:00%'),
  'the same person has a different code in another month');

set local role authenticated;
select throws_ok($$select * from public.event_archive_next_piece()$$, '42501', null, 'people cannot read the archive pieces');
reset role;
select is((select public from storage.buckets where id = 'event-archive'), false, 'the archive bucket is private');

select * from finish();
rollback;
