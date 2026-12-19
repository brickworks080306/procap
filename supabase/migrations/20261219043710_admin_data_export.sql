-- Admin data export (decided 2026-12-19): admins download People, Posts, Boosts, Companies and daily Activity as
-- spreadsheets (CSV) for a date range of up to a year. Exports are built in the background by the build-export
-- server function, in parts of up to 50,000 rows kept in the private `exports` store, so a big export never holds up
-- the database or the admin panel. Phone numbers and emails are left out unless an admin ticks them in and gives a
-- reason (People and Companies only). Every request and every download is written to audit_log. Nothing is deleted
-- (owner, 2026-12-11).

-------------------------------------------------------------------------------
-- Exports
-------------------------------------------------------------------------------
create table public.admin_exports (
  id uuid primary key default gen_random_uuid(),
  requested_by uuid references public.profiles (id) on delete set null,
  dataset text not null check (dataset in ('people', 'posts', 'boosts', 'companies', 'activity')),
  -- India days, both included.
  from_date date not null,
  to_date date not null,
  include_contacts boolean not null default false,
  reason text check (reason is null or char_length(reason) between 3 and 300),
  status text not null default 'queued' check (status in ('queued', 'building', 'ready', 'failed')),
  -- Where the builder carries on from, and until when its current run holds the export.
  next_after text,
  lease_until timestamptz,
  parts integer not null default 0,
  row_count bigint not null default 0,
  created_at timestamptz not null default now(),
  finished_at timestamptz,
  check (to_date >= from_date and to_date - from_date <= 366),
  check (not include_contacts or (dataset in ('people', 'companies') and reason is not null))
);

create index admin_exports_recent_idx on public.admin_exports (created_at desc, id desc);
create index admin_exports_waiting_idx on public.admin_exports (created_at) where status in ('queued', 'building');

alter table public.admin_exports enable row level security;
revoke all on public.admin_exports from anon, authenticated;
grant select on public.admin_exports to authenticated, service_role;

create policy "Admins see exports"
  on public.admin_exports for select to authenticated
  using ((select private.staff_role()) = 'admin');

-- The finished files. Only admins read them (through short-lived download links); only the server writes them.
insert into storage.buckets (id, name, public) values ('exports', 'exports', false);

create policy "Admins read export files"
  on storage.objects for select to authenticated
  using (bucket_id = 'exports' and (select private.staff_role()) = 'admin');

-- Each export reads its rows in date order; these keep that an index walk.
create index profiles_created_idx on public.profiles (created_at, id);
create index boosts_created_idx on public.boosts (created_at, id);
create index companies_created_idx on public.companies (created_at, id);
create index messages_created_idx on public.messages (created_at);

-------------------------------------------------------------------------------
-- Asking for an export (admins). 20 a day per admin.
-------------------------------------------------------------------------------
create function public.request_export(
  dataset text, from_date date, to_date date, include_contacts boolean default false, reason text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  why text := nullif(btrim(coalesce(reason, '')), '');
  made uuid;
begin
  if private.staff_role() is distinct from 'admin' then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if dataset not in ('people', 'posts', 'boosts', 'companies', 'activity') or from_date is null or to_date is null
     or to_date < from_date or to_date - from_date > 366 or to_date > (now() at time zone 'Asia/Kolkata')::date then
    raise exception 'bad_range' using errcode = 'P0001';
  end if;
  if include_contacts and (dataset not in ('people', 'companies') or why is null or char_length(why) < 3) then
    raise exception 'reason_needed' using errcode = 'P0001';
  end if;
  if (select count(*) from public.admin_exports e
      where e.requested_by = me and e.created_at > now() - interval '1 day') >= 20 then
    raise exception 'too_many' using errcode = 'P0001';
  end if;

  insert into public.admin_exports (requested_by, dataset, from_date, to_date, include_contacts, reason)
  values (me, dataset, from_date, to_date, coalesce(include_contacts, false), left(why, 300))
  returning id into made;
  insert into public.audit_log (actor_id, action, target_table, target_id, details)
  values (me, 'export.requested', 'admin_exports', made::text, jsonb_build_object(
    'dataset', dataset, 'from', from_date, 'to', to_date, 'include_contacts', coalesce(include_contacts, false),
    'reason', why));
  perform private.call_edge_function('build-export');
  return made;
end;
$$;

-- Written to the log before a download link is made, so every download of a file is on record.
create function public.log_export_download(export_id uuid, part integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if private.staff_role() is distinct from 'admin' then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if not exists (select 1 from public.admin_exports e where e.id = export_id and e.status = 'ready' and part between 1 and e.parts) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  insert into public.audit_log (actor_id, action, target_table, target_id, details)
  values ((select auth.uid()), 'export.downloaded', 'admin_exports', export_id::text, jsonb_build_object('part', part));
end;
$$;

-------------------------------------------------------------------------------
-- Building (build-export server function, service role)
-------------------------------------------------------------------------------

-- The next export to work on, held for 3 minutes so two runs never build the same one.
create function public.claim_export()
returns setof public.admin_exports
language sql
security definer
set search_path = ''
as $$
  update public.admin_exports e set status = 'building', lease_until = now() + interval '3 minutes'
  where e.id = (
    select w.id from public.admin_exports w
    where w.status = 'queued' or (w.status = 'building' and w.lease_until < now())
    order by w.created_at
    limit 1
    for update skip locked)
  returning e.*;
$$;

-- Records a written part; `done` marks the export ready.
create function public.save_export_part(export_id uuid, part integer, part_rows integer, next_after text, done boolean)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.admin_exports e set
    parts = part, row_count = e.row_count + part_rows, next_after = save_export_part.next_after,
    lease_until = now() + interval '3 minutes',
    status = case when done then 'ready' else e.status end,
    finished_at = case when done then now() end
  -- part_rows 0 with the same part number only finishes the export (its rows all fitted in the parts before).
  where e.id = export_id and e.status = 'building' and (e.parts = part - 1 or (part_rows = 0 and e.parts = part));
$$;

create function public.fail_export(export_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.admin_exports e set status = 'failed', finished_at = now(), lease_until = null where e.id = export_id;
$$;

-- Up to max_rows rows of an export after the `after` cursor, each with the cursor to carry on from. Columns come out
-- in spreadsheet order (json keeps it). Phone and email are null unless the export includes contacts.
create function public.export_rows(export_id uuid, after text, max_rows integer)
returns table (next_after text, row_data json)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  x public.admin_exports;
  from_at timestamptz;
  to_at timestamptz;
  after_at timestamptz;
  after_id uuid;
  first_day date;
  last_day date;
begin
  select * into x from public.admin_exports e where e.id = export_id;
  if x.id is null then
    return;
  end if;
  from_at := x.from_date::timestamp at time zone 'Asia/Kolkata';
  to_at := (x.to_date + 1)::timestamp at time zone 'Asia/Kolkata';
  after_at := coalesce(nullif(split_part(after, '|', 1), '')::timestamptz, '-infinity');
  after_id := coalesce(nullif(split_part(after, '|', 2), '')::uuid, '00000000-0000-0000-0000-000000000000');
  max_rows := least(greatest(coalesce(max_rows, 1000), 1), 5000);

  if x.dataset = 'people' then
    return query
    select p.created_at::text || '|' || p.id, json_build_object(
      'id', p.id, 'name', p.full_name, 'username', n.username, 'city', p.city, 'company', p.company_name,
      'points', pts.points,
      'level', (select coalesce(max(l.level), 1) from public.levels l where l.min_points <= pts.points),
      'joined', p.created_at,
      'last_active', (select max(e.occurred_at) from public.events e where e.user_id = p.id),
      'verified', p.verified, 'private_account', p.private_account,
      'suspended', p.suspended_at is not null, 'deleted', p.deleted_at is not null,
      'phone', case when x.include_contacts then coalesce(a.phone, u.phone::text) end,
      'email', case when x.include_contacts and u.email not like '%@accounts.procap.brickbytes.in' then u.email::text end)
    from public.profiles p
    left join public.usernames n on n.user_id = p.id
    left join private.account_phones a on a.user_id = p.id
    left join auth.users u on u.id = p.id
    cross join lateral (select coalesce(sum(pe.points), 0)::int as points from public.point_events pe where pe.user_id = p.id) pts
    where p.created_at >= from_at and p.created_at < to_at and (p.created_at, p.id) > (after_at, after_id)
    order by p.created_at, p.id
    limit max_rows;

  elsif x.dataset = 'posts' then
    return query
    select p.created_at::text || '|' || p.id, json_build_object(
      'id', p.id, 'author', pr.full_name, 'author_username', n.username, 'company', c.name, 'kind', p.kind,
      'city', p.city, 'text', p.body, 'photos', jsonb_array_length(p.photos),
      'likes', p.like_count, 'comments', p.comment_count, 'views', coalesce(v.views, 0),
      'hidden', p.hidden_at is not null, 'posted', p.created_at)
    from public.posts p
    left join public.profiles pr on pr.id = p.author_id
    left join public.usernames n on n.user_id = p.author_id
    left join public.companies c on c.id = p.company_id
    left join public.view_counts v on v.subject_type = 'post' and v.subject_id = p.id
    where p.created_at >= from_at and p.created_at < to_at and (p.created_at, p.id) > (after_at, after_id)
    order by p.created_at, p.id
    limit max_rows;

  elsif x.dataset = 'boosts' then
    return query
    select b.created_at::text || '|' || b.id, json_build_object(
      'id', b.id, 'post_id', b.post_id, 'company', c.name, 'person', case when b.company_id is null then pr.full_name end,
      'cities', array_to_string(b.cities, '; '), 'min_level', b.min_level,
      'interests', array_to_string(b.interests, '; '), 'starts', b.starts_on, 'ends', b.ends_on,
      'budget_rupees', round(b.budget_paise / 100.0, 2), 'status', b.status,
      'views', b.view_count, 'reach', b.reach, 'clicks', b.click_count, 'leads', b.lead_count, 'created', b.created_at)
    from public.boosts b
    left join public.companies c on c.id = b.company_id
    left join public.profiles pr on pr.id = b.created_by
    where b.created_at >= from_at and b.created_at < to_at and (b.created_at, b.id) > (after_at, after_id)
    order by b.created_at, b.id
    limit max_rows;

  elsif x.dataset = 'companies' then
    return query
    select c.created_at::text || '|' || c.id, json_build_object(
      'id', c.id, 'name', c.name, 'city', c.city, 'followers', c.follower_count,
      'verified', app.id is not null, 'legal_name', app.legal_name, 'gst', app.gst_number, 'rera', app.rera_number,
      'staff', (select count(*) from public.company_members m where m.company_id = c.id),
      'projects', (select count(*) from public.company_projects cp where cp.company_id = c.id),
      'offers', (select count(*) from public.company_offers o where o.company_id = c.id),
      'contact_requests_sent', (select count(*) from public.contact_requests r where r.company_id = c.id),
      'created', c.created_at,
      'owner_name', case when x.include_contacts then bc.owner_name end,
      'owner_phone', case when x.include_contacts then bc.owner_phone end,
      'owner_email', case when x.include_contacts then bc.email end)
    from public.companies c
    left join lateral (
      select ba.id, ba.legal_name, ba.gst_number, ba.rera_number from public.business_applications ba
      where ba.company_id = c.id and ba.status = 'approved' order by ba.reviewed_at desc nulls last limit 1) app on true
    left join private.business_application_contacts bc on bc.application_id = app.id
    where c.created_at >= from_at and c.created_at < to_at and (c.created_at, c.id) > (after_at, after_id)
    order by c.created_at, c.id
    limit max_rows;

  else
    -- Activity: one row per India day and city, a week of days per call. Totals only, never one person's rows.
    first_day := coalesce(nullif(after, '')::date + 1, x.from_date);
    last_day := least(x.to_date, first_day + 6);
    if first_day > x.to_date then
      return;
    end if;
    return query
    with days as (
      select d::date as day from generate_series(first_day, last_day, interval '1 day') d
    ), counted as (
      select (p.created_at at time zone 'Asia/Kolkata')::date as day, coalesce(p.city, '') as city,
        count(*) as sign_ups, 0::bigint as active_people, 0::bigint as posts, 0::bigint as messages, 0::bigint as boosts
      from public.profiles p
      where p.created_at >= first_day::timestamp at time zone 'Asia/Kolkata'
        and p.created_at < (last_day + 1)::timestamp at time zone 'Asia/Kolkata'
      group by 1, 2
      union all
      select (e.occurred_at at time zone 'Asia/Kolkata')::date, coalesce(pr.city, ''), 0, count(distinct e.user_id), 0, 0, 0
      from public.events e left join public.profiles pr on pr.id = e.user_id
      where e.occurred_at >= first_day::timestamp at time zone 'Asia/Kolkata'
        and e.occurred_at < (last_day + 1)::timestamp at time zone 'Asia/Kolkata'
      group by 1, 2
      union all
      select (p.created_at at time zone 'Asia/Kolkata')::date, coalesce(p.city, ''), 0, 0, count(*), 0, 0
      from public.posts p
      where p.created_at >= first_day::timestamp at time zone 'Asia/Kolkata'
        and p.created_at < (last_day + 1)::timestamp at time zone 'Asia/Kolkata'
      group by 1, 2
      union all
      select (m.created_at at time zone 'Asia/Kolkata')::date, coalesce(pr.city, ''), 0, 0, 0, count(*), 0
      from public.messages m left join public.profiles pr on pr.id = m.sender_id
      where m.created_at >= first_day::timestamp at time zone 'Asia/Kolkata'
        and m.created_at < (last_day + 1)::timestamp at time zone 'Asia/Kolkata'
      group by 1, 2
      union all
      select (b.created_at at time zone 'Asia/Kolkata')::date, coalesce(pr.city, ''), 0, 0, 0, 0, count(*)
      from public.boosts b left join public.profiles pr on pr.id = b.created_by
      where b.created_at >= first_day::timestamp at time zone 'Asia/Kolkata'
        and b.created_at < (last_day + 1)::timestamp at time zone 'Asia/Kolkata'
      group by 1, 2
    ), totals as (
      select c.day, c.city, sum(c.sign_ups) s, sum(c.active_people) a, sum(c.posts) po, sum(c.messages) me, sum(c.boosts) bo
      from counted c group by 1, 2
    )
    select last_day::text, json_build_object(
      'day', d.day, 'city', coalesce(nullif(t.city, ''), 'Unknown'),
      'sign_ups', coalesce(t.s, 0), 'active_people', coalesce(t.a, 0), 'posts', coalesce(t.po, 0),
      'messages', coalesce(t.me, 0), 'boosts', coalesce(t.bo, 0))
    from days d left join totals t on t.day = d.day
    order by d.day, t.city nulls first;
  end if;
end;
$$;

revoke execute on function public.request_export (text, date, date, boolean, text), public.log_export_download (uuid, integer),
  public.claim_export (), public.save_export_part (uuid, integer, integer, text, boolean), public.fail_export (uuid),
  public.export_rows (uuid, text, integer) from public, anon, authenticated;
grant execute on function public.request_export (text, date, date, boolean, text), public.log_export_download (uuid, integer)
  to authenticated;
grant execute on function public.claim_export (), public.save_export_part (uuid, integer, integer, text, boolean),
  public.fail_export (uuid), public.export_rows (uuid, text, integer) to service_role;

-- Carries on with any export still waiting, every minute (an export is also started the moment it is asked for).
select cron.schedule('build-exports', '* * * * *',
  $$select private.call_edge_function('build-export')
    where exists (select 1 from public.admin_exports where status in ('queued', 'building'))$$);
