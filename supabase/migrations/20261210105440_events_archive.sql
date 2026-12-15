-- Raw events archive (2026-12-10), step 4 of the feed plan: events stay in the database while the feed and the
-- metrics read them (60 days at most). Once a whole month is over 90 days old, its partition is detached from
-- events, moved compressed to the private storage bucket event-archive, and dropped.
--
-- The archive is anonymous: each person's id becomes a code made with a secret key of that month alone, and the key
-- is destroyed once the month is archived, so the files cannot be traced back to anyone, link no two months, and
-- need nothing done when someone deletes their account (DPDP). They keep what was seen, when, and for how long.
--
-- Detaching first freezes the month: nothing can change it while it is archived, so the pieces always add up to the
-- whole month. The work is cut into pieces of at most 10,000 events, so no step runs long or holds much memory: the
-- Edge Function archive-events asks for the next piece (event_archive_next_piece), compresses and uploads it, and
-- reports it saved (event_archive_piece_saved). A retried piece is the same piece with the same name and content, so
-- it overwrites itself.

insert into storage.buckets (id, name, public) values ('event-archive', 'event-archive', false)
on conflict (id) do nothing;
-- No policies on storage.objects for this bucket: only the service role reaches it.

create table private.event_archive_months (
  month date primary key check (month = date_trunc('month', month)),
  -- The month's secret key, destroyed (null) when the month is done.
  secret bytea default extensions.gen_random_bytes(32),
  last_id bigint not null default 0,
  pieces integer not null default 0,
  finished_at timestamptz
);

-- The events partitions whose whole month ended over 90 days ago, oldest first.
create function private.event_months_to_archive()
returns table (month date, partition_name text)
language sql
stable
set search_path = ''
as $$
  select due.month, c.relname::text
  from pg_catalog.pg_inherits i
  join pg_catalog.pg_class c on c.oid = i.inhrelid
  join pg_catalog.pg_namespace n on n.oid = c.relnamespace and n.nspname = 'private'
  cross join lateral (select to_date(substr(c.relname, 8), 'YYYY_MM') as month) due
  where i.inhparent = 'public.events'::regclass and c.relname ~ '^events_\d{4}_\d{2}$'
    and due.month + interval '1 month' < now() - interval '90 days'
  order by 1
$$;
revoke execute on function private.event_months_to_archive () from public;

-- The next piece to archive: up to 10,000 events of the oldest unfinished month, one JSON object per line. Due
-- months are detached first; a month with nothing left is dropped and finished. No rows means nothing is left to do.
create function public.event_archive_next_piece()
returns table (month date, piece integer, path text, last_id bigint, row_count integer, lines text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  due record;
  progress private.event_archive_months;
  month_table text;
begin
  -- Detaching locks events for a moment: rather than queue the app behind a long query, give up and retry next run.
  perform pg_catalog.set_config('lock_timeout', '2s', true);
  for due in select * from private.event_months_to_archive() loop
    execute format('alter table public.events detach partition private.%I', due.partition_name);
    insert into private.event_archive_months (month) values (due.month);
  end loop;

  for progress in
    select * from private.event_archive_months m where m.finished_at is null order by m.month for update
  loop
    month_table := 'events_' || to_char(progress.month, 'YYYY_MM');
    return query execute format($q$
      select $1, $2, $3, max(e.id), count(*)::integer,
             string_agg(jsonb_build_object(
               'person', encode(extensions.hmac(e.user_id::text::bytea, $4, 'sha256'), 'hex'),
               'name', e.name, 'subject_type', e.subject_type, 'subject_id', e.subject_id,
               'properties', e.properties, 'occurred_at', e.occurred_at)::text, E'\n' order by e.id)
      from (select * from private.%I where id > $5 order by id limit 10000) e
      having count(*) > 0$q$, month_table)
      using progress.month, progress.pieces + 1,
        'events/' || to_char(progress.month, 'YYYY-MM') || '/part-' || lpad((progress.pieces + 1)::text, 5, '0') || '.ndjson.gz',
        progress.secret, progress.last_id;
    if found then
      return;
    end if;
    execute format('drop table private.%I', month_table);
    update private.event_archive_months m set secret = null, finished_at = now() where m.month = progress.month;
  end loop;
end;
$$;

-- Records that a piece is safely stored. Reporting a piece twice, or an older one, changes nothing.
create function public.event_archive_piece_saved(month date, piece integer, last_id bigint)
returns void
language sql
security definer
set search_path = ''
as $$
  update private.event_archive_months m
  set pieces = piece, last_id = event_archive_piece_saved.last_id
  where m.month = event_archive_piece_saved.month and m.pieces = piece - 1 and m.finished_at is null
$$;

revoke execute on function public.event_archive_next_piece (), public.event_archive_piece_saved (date, integer, bigint)
  from public, anon, authenticated;
grant execute on function public.event_archive_next_piece (), public.event_archive_piece_saved (date, integer, bigint)
  to service_role;

-- Every 5 minutes while a month is due or unfinished, when the URL and key are in the vault (see docs/production-settings.md).
create function private.call_archive_events()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  project_url text;
  service_key text;
begin
  if not exists (select 1 from private.event_months_to_archive())
     and not exists (select 1 from private.event_archive_months where finished_at is null) then
    return;
  end if;
  project_url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url');
  service_key := (select decrypted_secret from vault.decrypted_secrets where name = 'service_role_key');
  if project_url is null or service_key is null then
    return;
  end if;
  perform net.http_post(
    url := project_url || '/functions/v1/archive-events',
    headers := jsonb_build_object('Authorization', 'Bearer ' || service_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb
  );
end;
$$;
revoke execute on function private.call_archive_events () from public;

select cron.schedule('archive-events', '*/5 * * * *', $$select private.call_archive_events()$$);
