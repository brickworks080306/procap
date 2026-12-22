-- Courses (2026-12-22, ADR 0022): Platinum members (level 5) submit a course (title, description, price, cover photo
-- and up to 20 short video lessons). Every course waits for a moderator's approval; only approved courses show in
-- the app, under Explore > Courses. Buying a course and its test come with Rashika's course engine, which builds on
-- these tables: until then paid courses show their lessons' titles but only free courses play their videos.

create table public.courses (
  id uuid primary key,
  creator_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  title text not null check (char_length(title) between 3 and 120 and title ~ '[^[:space:]]'),
  description text not null check (char_length(description) between 1 and 2000 and description ~ '[^[:space:]]'),
  -- Up to ₹50,000; 0 is a free course.
  price_paise integer not null check (price_paise between 0 and 5000000),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  review_note text check (char_length(review_note) between 1 and 500),
  reviewed_by uuid references auth.users (id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

-- Explore > Courses: approved courses, newest approval first, by a (reviewed_at, id) cursor.
create index courses_approved_idx on public.courses (reviewed_at desc, id desc) where status = 'approved';
-- A creator's own courses, and the admin queue (oldest first).
create index courses_creator_idx on public.courses (creator_id, created_at desc);
create index courses_pending_idx on public.courses (created_at) where status = 'pending';

create table public.course_lessons (
  course_id uuid not null references public.courses (id) on delete cascade,
  position smallint not null check (position between 1 and 20),
  title text not null check (char_length(title) between 1 and 120 and title ~ '[^[:space:]]'),
  -- What the phone can upload: 1 to 61 seconds (lib/core/video_picker.dart).
  duration_ms integer not null check (duration_ms between 1000 and 61000),
  primary key (course_id, position)
);

alter table public.courses enable row level security;
alter table public.course_lessons enable row level security;
revoke all on public.courses, public.course_lessons from anon, authenticated;
-- Who reviewed a course stays with staff, as with verification requests.
grant select (id, creator_id, title, description, price_paise, status, review_note, reviewed_at, created_at)
  on public.courses to authenticated;
grant delete on public.courses to authenticated;
grant select on public.course_lessons to authenticated;

-- Approved courses by people whose profile shows; your own courses whatever their state; everything for moderators.
create function private.can_see_course(creator uuid, status text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select creator = auth.uid()
    or (status = 'approved' and private.is_active_account(creator))
    or private.staff_role() in ('moderator', 'admin');
$$;
revoke execute on function private.can_see_course (uuid, text) from public;
grant execute on function private.can_see_course (uuid, text) to authenticated;

create policy "People see approved courses, their own, and moderators all" on public.courses for select to authenticated
  using (private.can_see_course(creator_id, status));
-- The course rule above applies inside this check too, so lessons show exactly when their course does.
create policy "Lessons show with their course" on public.course_lessons for select to authenticated
  using (exists (select 1 from public.courses c where c.id = course_lessons.course_id));
-- A creator takes a course down (or clears a rejected one to send again); its files go with it.
create policy "Creators remove their own courses" on public.courses for delete to authenticated
  using (creator_id = (select auth.uid()));

-------------------------------------------------------------------------------
-- Files: <creator>/<course>/cover.jpg (a JPEG, PNG or WebP photo) and <creator>/<course>/lesson-<n>.mp4 in the private
-- course-files bucket.
-------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('course-files', 'course-files', false, 26214400, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4']);

-- Only the names submit_course checks, so no file reaches readers without being part of the reviewed course.
create policy "Creators upload course files into their own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'course-files'
    and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(cover\.jpg|lesson-([1-9]|1[0-9]|20)\.mp4)$'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Before approval only the creator and moderators open the files. After it everyone sees the cover, and a free
-- course's lessons; a paid course's lessons wait for buying. The courses rule applies inside the check, so a course
-- whose creator's account is gone shows no files.
create policy "Course files follow the course's approval"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'course-files'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or (select private.staff_role()) in ('moderator', 'admin')
      or exists (
        select 1 from public.courses c
        where c.id::text = (storage.foldername(name))[2] and c.creator_id::text = (storage.foldername(name))[1]
          and c.status = 'approved' and (storage.filename(name) = 'cover.jpg' or c.price_paise = 0)
      )
    )
  );

-- A removed course's files are deleted from storage too (by the remove-stored-files job), also when an account goes.
-- Lessons are never removed on their own, so the course's row queues its cover and every lesson video.
create function private.queue_course_file_removal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  folder text := old.creator_id::text || '/' || old.id::text || '/';
begin
  insert into public.storage_cleanup_queue (bucket_id, object_name)
  select 'course-files', folder || 'cover.jpg'
  union all
  select 'course-files', folder || 'lesson-' || l.position || '.mp4' from public.course_lessons l where l.course_id = old.id
  on conflict do nothing;
  return old;
end;
$$;
revoke execute on function private.queue_course_file_removal () from public;

create trigger courses_remove_files before delete on public.courses
  for each row execute function private.queue_course_file_removal();

-------------------------------------------------------------------------------
-- Submitting: the app uploads the cover and lesson videos, then sends the course here. It always starts pending.
-------------------------------------------------------------------------------
create function public.submit_course(course uuid, title text, description text, price_paise integer, lessons jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  folder text := me::text || '/' || course::text || '/';
  lesson_count integer;
begin
  if me is null or not private.is_active_account(me) then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if private.current_level(me) < 5 then
    raise exception 'level_too_low' using errcode = '42501', hint = 'Reach level 5 (Platinum) first';
  end if;
  if (select count(*) from public.courses c where c.creator_id = me and c.created_at > now() - interval '1 day') >= 3 then
    raise exception 'rate_limited' using hint = 'At most 3 per 1 day.';
  end if;
  if jsonb_typeof(lessons) is distinct from 'array' then
    raise exception 'lessons_needed' using errcode = '22023';
  end if;
  lesson_count := jsonb_array_length(lessons);
  if lesson_count not between 1 and 20 then
    raise exception 'lessons_needed' using errcode = '22023';
  end if;
  -- Every file must already be uploaded, so a moderator never reviews a course with a missing video.
  if (select count(*) from storage.objects o
      where o.bucket_id = 'course-files'
        and (o.name = folder || 'cover.jpg'
             or o.name in (select folder || 'lesson-' || n || '.mp4' from generate_series(1, lesson_count) n)))
     <> lesson_count + 1 then
    raise exception 'files_missing' using errcode = '22023';
  end if;
  insert into public.courses (id, creator_id, title, description, price_paise)
  values (course, me, btrim(submit_course.title), btrim(submit_course.description), submit_course.price_paise);
  insert into public.course_lessons (course_id, position, title, duration_ms)
  select course, l.ordinality::smallint, btrim(l.value ->> 'title'), (l.value ->> 'duration_ms')::integer
  from jsonb_array_elements(lessons) with ordinality l;
end;
$$;
revoke execute on function public.submit_course (uuid, text, text, integer, jsonb) from public, anon;
grant execute on function public.submit_course (uuid, text, text, integer, jsonb) to authenticated;

-------------------------------------------------------------------------------
-- Review: moderators approve or reject (with a reason); never their own course. The creator is told either way.
-------------------------------------------------------------------------------
create function public.review_course(course uuid, approve boolean, note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  creator uuid;
begin
  perform private.require_staff(array['moderator', 'admin']);
  if not approve and coalesce(btrim(note), '') = '' then
    raise exception 'note_needed';
  end if;
  if exists (select 1 from public.courses c where c.id = course and c.creator_id = auth.uid()) then
    raise exception 'own_course' using errcode = '42501';
  end if;
  update public.courses
  set status = case when approve then 'approved' else 'rejected' end,
      review_note = nullif(btrim(note), ''), reviewed_by = auth.uid(), reviewed_at = now()
  where id = course and status = 'pending'
  returning creator_id into creator;
  if not found then
    raise exception 'course_not_found';
  end if;
  perform private.audit(case when approve then 'approve_course' else 'reject_course' end, 'courses', course::text);
  perform private.notify(creator, case when approve then 'course_approved' else 'course_rejected' end, '{}', null, course);
end;
$$;
revoke execute on function public.review_course (uuid, boolean, text) from public, anon;
grant execute on function public.review_course (uuid, boolean, text) to authenticated;
