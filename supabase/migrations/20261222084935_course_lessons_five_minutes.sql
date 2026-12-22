-- Course lessons may run up to 5 minutes (a minute is too short to teach), and weigh up to 50 MB, the largest file
-- the free Supabase plan takes. Tours and stories stay at 60 seconds. See ADR 0022.
alter table public.course_lessons drop constraint course_lessons_duration_ms_check;
alter table public.course_lessons add constraint course_lessons_duration_ms_check
  check (duration_ms between 1000 and 301000);

update storage.buckets set file_size_limit = 52428800 where id = 'course-files';
