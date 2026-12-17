-- Business verification (2026-12-17): a developer company registers itself from the app (Settings → Business account)
-- instead of calling the team. It sends its legal name, GST and RERA numbers, a photo of its RERA registration, its
-- registered office address, and the owner's name, mobile number and email. A verifier or admin reviews it in the
-- admin panel; approving creates the company with the applicant as its owner, and an email tells them the company
-- dashboard is open to them. An AI first check is planned once an AI key exists; until then people decide every one.

-------------------------------------------------------------------------------
-- 1. Applications. Readable by the applicant; written only through submit_business_application().
-------------------------------------------------------------------------------
create table public.business_applications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  legal_name text not null check (char_length(legal_name) between 2 and 120),
  city text not null check (city ~ '^[a-z][a-z_]{1,39}$'),
  -- 15 characters: state code, PAN, entity number, 'Z', check character.
  gst_number text not null check (gst_number ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$'),
  -- Formats differ by state (for example RAJ/P/2019/1234), so only the characters and length are checked.
  rera_number text not null check (rera_number ~ '^[A-Z0-9][A-Z0-9/ -]{3,38}[A-Z0-9]$'),
  -- In the private business-documents bucket: <user id>/<file>.
  rera_document_path text not null check (char_length(rera_document_path) <= 300),
  registered_address text not null check (char_length(registered_address) between 10 and 500),
  operating_address text check (char_length(operating_address) between 10 and 500),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  rejection_reason text check (char_length(rejection_reason) <= 500),
  reviewed_by uuid references public.profiles (id) on delete set null,
  reviewed_at timestamptz,
  company_id uuid references public.companies (id) on delete set null,
  created_at timestamptz not null default now(),
  check (status <> 'rejected' or rejection_reason is not null)
);

create index business_applications_user_idx on public.business_applications (user_id, created_at desc);
create unique index business_applications_one_pending_idx on public.business_applications (user_id) where status = 'pending';
create index business_applications_queue_idx on public.business_applications (id) where status = 'pending';
create index business_applications_gst_idx on public.business_applications (gst_number) where status = 'approved';

alter table public.business_applications enable row level security;
revoke insert, update, delete on public.business_applications from anon, authenticated;
grant select on public.business_applications to authenticated;

create policy "People see their own business applications"
  on public.business_applications for select to authenticated
  using (user_id = (select auth.uid()));

-- The owner's mobile number and email: never readable by the app (phone numbers live only where the app cannot read
-- them). Verifiers see them through business_queue(); the applicant gets them back in their data export.
create table private.business_application_contacts (
  application_id bigint primary key references public.business_applications (id) on delete cascade,
  owner_name text not null check (char_length(owner_name) between 2 and 80),
  owner_phone text not null check (owner_phone ~ '^[6-9][0-9]{9}$'),
  email text not null check (char_length(email) <= 254 and email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$')
);

revoke all on private.business_application_contacts from public, anon, authenticated;

-------------------------------------------------------------------------------
-- 2. Documents: private. Applicants upload into their own folder (at most 10 files); verifiers read them.
-------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('business-documents', 'business-documents', false, 5242880, array['image/jpeg', 'image/png', 'image/webp']);

create function private.business_document_upload_allowed(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (storage.foldername(object_name))[1] = (select auth.uid())::text
    and (select count(*) from storage.objects o
         where o.bucket_id = 'business-documents' and (storage.foldername(o.name))[1] = (select auth.uid())::text) < 10;
$$;

revoke execute on function private.business_document_upload_allowed (text) from public;
grant execute on function private.business_document_upload_allowed (text) to authenticated;

create policy "People upload their own business documents"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'business-documents' and private.business_document_upload_allowed(name));

create policy "People see their own business documents"
  on storage.objects for select to authenticated
  using (bucket_id = 'business-documents' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Verifiers see business documents"
  on storage.objects for select to authenticated
  using (bucket_id = 'business-documents' and private.staff_role() in ('verifier', 'admin'));

-------------------------------------------------------------------------------
-- 3. Applying. One waiting application at a time, at most 5 a day, a document from the applicant's own folder, and a
--    GST number no approved company already uses.
-------------------------------------------------------------------------------
create function public.submit_business_application(
  legal_name text, city text, gst_number text, rera_number text, rera_document_path text,
  registered_address text, operating_address text, owner_name text, owner_phone text, email text)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  gst text := upper(btrim(gst_number));
  application bigint;
begin
  if me is null or not exists (select 1 from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if (storage.foldername(rera_document_path))[1] is distinct from me::text
     or not exists (select 1 from storage.objects o where o.bucket_id = 'business-documents' and o.name = rera_document_path) then
    raise exception 'document_missing';
  end if;
  if exists (select 1 from public.business_applications a where a.user_id = me and a.status = 'pending') then
    raise exception 'already_waiting';
  end if;
  if (select count(*) from public.business_applications a where a.user_id = me and a.created_at > now() - interval '1 day') >= 5 then
    raise exception 'too_many' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.business_applications a where a.gst_number = gst and a.status = 'approved') then
    raise exception 'gst_already_registered';
  end if;
  insert into public.business_applications (user_id, legal_name, city, gst_number, rera_number, rera_document_path,
      registered_address, operating_address)
    values (me, btrim(legal_name), city, gst, upper(btrim(rera_number)), rera_document_path, btrim(registered_address),
      nullif(btrim(coalesce(operating_address, '')), ''))
    returning id into application;
  insert into private.business_application_contacts (application_id, owner_name, owner_phone, email)
    values (application, btrim(owner_name), btrim(owner_phone), lower(btrim(email)));
  return application;
end;
$$;

-------------------------------------------------------------------------------
-- 4. Reviewing, in the admin panel. Oldest first, 50 at a time after the last one seen.
-------------------------------------------------------------------------------
create function public.business_queue(after_id bigint default null)
returns table (application_id bigint, applicant_name text, legal_name text, city text, gst_number text,
  rera_number text, rera_document_path text, registered_address text, operating_address text, owner_name text,
  owner_phone text, email text, requested_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_staff(array['verifier', 'admin']);
  return query
    select a.id, p.full_name, a.legal_name, a.city, a.gst_number, a.rera_number, a.rera_document_path,
      a.registered_address, a.operating_address, c.owner_name, c.owner_phone, c.email, a.created_at
    from public.business_applications a
    join private.business_application_contacts c on c.application_id = a.id
    join public.profiles p on p.id = a.user_id and p.deleted_at is null
    where a.status = 'pending' and (after_id is null or a.id > after_id)
    order by a.id
    limit 50;
end;
$$;

-- Approving creates the company with the applicant as owner. Returns who to email and the company's name; the admin
-- panel sends the email, so the database never holds an email key.
create function public.review_business_application(application bigint, approve boolean, reason text default null)
returns table (email text, owner_name text, legal_name text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_staff(array['verifier', 'admin']);
  app public.business_applications;
  company uuid;
begin
  if not approve and coalesce(btrim(reason), '') = '' then
    raise exception 'reason_needed';
  end if;
  select * into app from public.business_applications a where a.id = application and a.status = 'pending' for update;
  if app.id is null then
    raise exception 'request_not_found';
  end if;
  if approve then
    if exists (select 1 from public.business_applications a where a.gst_number = app.gst_number and a.status = 'approved') then
      raise exception 'gst_already_registered';
    end if;
    insert into public.companies (name, city, created_by) values (app.legal_name, app.city, me) returning id into company;
    insert into public.company_members (company_id, user_id, role, added_by) values (company, app.user_id, 'owner', me);
  end if;
  update public.business_applications a
  set status = case when approve then 'approved' else 'rejected' end,
      rejection_reason = case when approve then null else btrim(reason) end,
      reviewed_by = me, reviewed_at = now(), company_id = company
  where a.id = application;
  perform private.notify(app.user_id, case when approve then 'business_approved' else 'business_rejected' end, '{}', null, company);
  perform private.audit(case when approve then 'business.approve' else 'business.reject' end,
    'business_applications', application::text, jsonb_build_object('person', app.user_id, 'company', company));
  return query
    select c.email, c.owner_name, app.legal_name from private.business_application_contacts c where c.application_id = application;
end;
$$;

revoke execute on function public.submit_business_application (text, text, text, text, text, text, text, text, text, text),
  public.business_queue (bigint), public.review_business_application (bigint, boolean, text) from public, anon;
grant execute on function public.submit_business_application (text, text, text, text, text, text, text, text, text, text),
  public.business_queue (bigint), public.review_business_application (bigint, boolean, text) to authenticated;

-------------------------------------------------------------------------------
-- 5. Account removal also removes business documents; the data export includes applications. Unchanged otherwise.
-------------------------------------------------------------------------------
create or replace function private.queue_files_of(people uuid[])
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.storage_cleanup_queue (bucket_id, object_name)
  select o.bucket_id, o.name from storage.objects o
  where o.bucket_id in ('avatars', 'post-photos', 'rera-certificates', 'business-documents')
    and (storage.foldername(o.name))[1] = any (select p::text from unnest(people) p)
  union
  select 'chat-media', m.media_path from public.messages m
  where m.sender_id = any (people) and m.media_path is not null
  on conflict do nothing;
$$;

CREATE OR REPLACE FUNCTION public.export_my_data()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with me as (select (select auth.uid()) as id)
  select jsonb_build_object(
    'exported_at', now(),
    'profile', (select to_jsonb(p) - 'deleted_at' from public.profiles p, me where p.id = me.id),
    'consents', (select coalesce(jsonb_agg(to_jsonb(c) order by c.created_at), '[]') from public.consents c, me where c.user_id = me.id),
    'posts', (select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at), '[]') from public.posts p, me where p.author_id = me.id),
    'comments', (select coalesce(jsonb_agg(to_jsonb(c) order by c.created_at), '[]') from public.post_comments c, me where c.author_id = me.id),
    'likes', (select coalesce(jsonb_agg(to_jsonb(l) order by l.created_at), '[]') from public.post_likes l, me where l.user_id = me.id),
    'connections', (select coalesce(jsonb_agg(jsonb_build_object(
        'with', case when c.requester_id = me.id then c.addressee_id else c.requester_id end,
        'connected_at', c.connected_at) order by c.connected_at), '[]')
      from public.connections c, me where me.id in (c.requester_id, c.addressee_id) and c.status = 'accepted'),
    'follows', (select coalesce(jsonb_agg(to_jsonb(f) order by f.created_at), '[]') from public.follows f, me where f.follower_id = me.id),
    'follow_requests', (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.follow_requests r, me where r.requester_id = me.id),
    'team_links', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at), '[]') from public.team_links t, me where me.id in (t.leader_id, t.member_id)),
    'offer_views', (select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at), '[]') from public.offer_views v, me where v.user_id = me.id),
    'offer_opt_ins', (select coalesce(jsonb_agg(to_jsonb(o) order by o.created_at), '[]') from public.offer_opt_ins o, me where o.user_id = me.id),
    'my_boosts', (select coalesce(jsonb_agg(to_jsonb(b) - 'reviewed_by' order by b.created_at), '[]') from public.boosts b, me where b.company_id is null and b.created_by = me.id),
    'ad_views', (select coalesce(jsonb_agg(to_jsonb(v) - 'user_id' order by v.last_seen_on), '[]') from public.boost_views v, me where v.user_id = me.id),
    'contact_requests', (select coalesce(jsonb_agg(jsonb_build_object('company_id', r.company_id, 'message', r.message,
        'status', r.status, 'created_at', r.created_at, 'decided_at', r.decided_at) order by r.created_at), '[]')
      from public.contact_requests r, me where r.person_id = me.id),
    'portfolio', (select coalesce(jsonb_agg(to_jsonb(i) order by i.created_at), '[]') from public.portfolio_items i, me where i.user_id = me.id),
    'location_area', (select to_jsonb(a) - 'user_id' from public.location_areas a, me where a.user_id = me.id),
    'map_hidden_from', (select coalesce(jsonb_agg(h.hidden_from order by h.created_at), '[]') from public.map_hidden_from h, me where h.user_id = me.id),
    'demographics', (select to_jsonb(d) - 'user_id' from public.demographics d, me where d.user_id = me.id),
    'saved_posts', (select coalesce(jsonb_agg(to_jsonb(s) order by s.created_at), '[]') from public.saved_posts s, me where s.user_id = me.id),
    'bytes', (select coalesce(jsonb_agg(to_jsonb(b) order by b.created_at), '[]') from public.bytes b, me where b.author_id = me.id),
    'bytes_opened', (select coalesce(jsonb_agg(to_jsonb(o) order by o.opened_at), '[]') from public.byte_opens o, me where o.viewer_id = me.id),
    'questions', (select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at), '[]') from public.questions q, me where q.author_id = me.id),
    'answers', (select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at), '[]') from public.answers a, me where a.author_id = me.id),
    'company_follows', (select coalesce(jsonb_agg(to_jsonb(f) order by f.created_at), '[]') from public.company_follows f, me where f.user_id = me.id),
    'messages_sent', (select coalesce(jsonb_agg(to_jsonb(m) order by m.created_at), '[]') from (
        select m.* from public.messages m, me where m.sender_id = me.id order by m.created_at desc limit 10000) m),
    'groups', (select coalesce(jsonb_agg(jsonb_build_object('group_id', g.group_id, 'role', g.role, 'joined_at', g.joined_at)), '[]')
      from public.community_group_members g, me where g.user_id = me.id),
    'group_threads', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at), '[]') from public.group_threads t, me where t.author_id = me.id),
    'group_replies', (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.group_thread_replies r, me where r.author_id = me.id),
    'reports_made', (select coalesce(jsonb_agg(to_jsonb(r) - 'resolved_by' order by r.created_at), '[]') from public.reports r, me where r.reporter_id = me.id),
    'notifications', (select coalesce(jsonb_agg(to_jsonb(n) order by n.created_at), '[]') from public.notifications n, me where n.user_id = me.id),
    'business_applications', (select coalesce(jsonb_agg(to_jsonb(a) - 'reviewed_by' || jsonb_build_object(
        'owner_name', c.owner_name, 'owner_phone', c.owner_phone, 'email', c.email) order by a.created_at), '[]')
      from public.business_applications a join private.business_application_contacts c on c.application_id = a.id, me
      where a.user_id = me.id),
    'verification_requests', (select coalesce(jsonb_agg(to_jsonb(v) - 'reviewed_by' order by v.created_at), '[]') from public.verification_requests v, me where v.user_id = me.id),
    'invited_by', (select i.inviter_id from public.invites i, me where i.invitee_id = me.id),
    'events', (select coalesce(jsonb_agg(to_jsonb(e) order by e.occurred_at), '[]') from (
        select e.* from public.events e, me where e.user_id = me.id order by e.occurred_at desc limit 10000) e)
  );
$function$;
