-- Video upload (2026-12-16, plan Task 3.1): people post their own property tours in the Tours tab and video stories
-- in the Stories row. The phone shrinks each video to 480p and at most 60 seconds before uploading it; the buckets'
-- 25 MB limit is what the server enforces. Videos stay in Supabase Storage for now, Bunny Stream later (ADR 0015).

-------------------------------------------------------------------------------
-- Tours: authors add and remove their own. Nobody changes one after posting, as with stories.
-------------------------------------------------------------------------------
alter table public.tours alter column author_id set default auth.uid();

grant insert (id, caption, locality, video_path, poster_path), delete on public.tours to authenticated;

-- The video and its cover sit in the author's own folder, named after the tour, so a tour can only point at files
-- its author uploaded for it.
create policy "People post tours as themselves, from their own folder" on public.tours for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and video_path = author_id::text || '/' || id::text || '.mp4'
    and (poster_path is null or poster_path = author_id::text || '/' || id::text || '.jpg')
  );
create policy "People remove their own tours" on public.tours for delete to authenticated
  using (author_id = (select auth.uid()));

create trigger tours_rate_limit before insert on public.tours
  for each row execute function private.enforce_rate_limit('author_id', '10', '1 day');

-- Uploads go only into the uploader's own folder; the bucket stays public to read, with unguessable names.
create policy "People upload tour videos into their own folder"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'tours' and (storage.foldername(name))[1] = (select auth.uid())::text);

-------------------------------------------------------------------------------
-- Stories: a story is a photo (.jpg) or a video (.mp4); the app tells them apart by the ending.
-------------------------------------------------------------------------------
drop policy "People post stories as themselves, into their own folder" on public.stories;
create policy "People post stories as themselves, into their own folder" on public.stories for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and media_path in (author_id::text || '/' || id::text || '.jpg', author_id::text || '/' || id::text || '.mp4')
  );

-- Storage limits are per bucket, so a story photo may now be as large as a video; the app still sends photos of
-- about 200 KB.
update storage.buckets set file_size_limit = 26214400, allowed_mime_types = array['image/jpeg', 'video/mp4']
where id = 'stories';
