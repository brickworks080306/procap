-- Security pass (2026-12-17): fixes from the full review of the database, website and app.

-------------------------------------------------------------------------------
-- 1. Profile photo paths are exactly "<person id>/<file name>". The website signs this path with the service key;
--    "<id>/../../<other store>/<file>" used to pass the old first-folder check and reached private stores.
-------------------------------------------------------------------------------
alter table public.profiles drop constraint profiles_avatar_path_own_folder;
alter table public.profiles add constraint profiles_avatar_path_own_folder
  check (avatar_path is null or avatar_path ~ ('^' || id::text || '/[A-Za-z0-9_-][A-Za-z0-9._-]{0,200}$'));

-------------------------------------------------------------------------------
-- 2. Staff never approve their own company: a verifier's own application needs an admin, as with RERA checks.
--    Two approvals of one GST number at the same moment are refused by the index, not only by the check.
-------------------------------------------------------------------------------
create unique index business_applications_one_approved_gst on public.business_applications (gst_number)
  where status = 'approved';

create or replace function public.review_business_application(application bigint, approve boolean, reason text default null)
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
  if app.user_id = me and private.staff_role() <> 'admin' then
    raise exception 'admin_needed' using errcode = '42501';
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

-------------------------------------------------------------------------------
-- 3. Chat photos and voice notes follow the same rule as messages: in a group, only those sent since you joined.
-------------------------------------------------------------------------------
create or replace function private.can_open_chat_file(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_member_of_chat_folder(object_name)
    and split_part(storage.filename(object_name), '.', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and exists (
      select 1 from public.messages m
      where m.id = split_part(storage.filename(object_name), '.', 1)::uuid
        and m.conversation_id = ((storage.foldername(object_name))[1])::uuid
        and m.hidden_at is null
        and private.can_read_message(m.conversation_id, m.created_at)
    );
$$;

-------------------------------------------------------------------------------
-- 4. Visitors who are not signed in cannot call these: they revoked execute only from public, and Supabase grants it
--    to anon directly, so people_levels told anyone whether an id is a live account. New functions start closed to
--    anon too; one meant for visitors (like public_profile) grants it by name.
-------------------------------------------------------------------------------
revoke execute on function public.people_levels (uuid[]), public.set_team_visibility (text),
  public.invite_to_team (uuid), public.accept_team_invite (uuid), public.team_leaders (uuid),
  public.team_members (uuid, timestamptz, uuid), public.my_team_invites (timestamptz, uuid) from anon;
alter default privileges in schema public revoke execute on functions from anon;

-------------------------------------------------------------------------------
-- 5. Uploads into the media stores are capped per person per day, so nobody can use ProCap as free file hosting.
--    The caps sit well above real use: a tour is a video and a cover (10 tours a day); a post has up to 10 photos,
--    each with a preview.
-------------------------------------------------------------------------------
create function private.upload_allowed(bucket text, daily_limit int)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select count(*) from storage.objects o
          where o.bucket_id = bucket and (storage.foldername(o.name))[1] = (select auth.uid())::text
            and o.created_at > now() - interval '1 day') < daily_limit;
$$;
revoke execute on function private.upload_allowed (text, int) from public, anon;
grant execute on function private.upload_allowed (text, int) to authenticated;

drop policy "People upload tour videos into their own folder" on storage.objects;
create policy "People upload tour videos into their own folder, up to 25 files a day"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'tours' and (storage.foldername(name))[1] = (select auth.uid())::text
    and private.upload_allowed('tours', 25));

drop policy "People upload stories into their own folder" on storage.objects;
create policy "People upload stories into their own folder, up to 50 files a day"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'stories' and (storage.foldername(name))[1] = (select auth.uid())::text
    and private.upload_allowed('stories', 50));

drop policy "People upload bytes into their own folder" on storage.objects;
create policy "People upload bytes into their own folder, up to 50 files a day"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'bytes' and (storage.foldername(name))[1] = (select auth.uid())::text
    and private.upload_allowed('bytes', 50));

drop policy "People upload post photos into their own folder" on storage.objects;
create policy "People upload post photos into their own folder, up to 200 files a day"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'post-photos' and (storage.foldername(name))[1] = (select auth.uid())::text
    and private.upload_allowed('post-photos', 200));
