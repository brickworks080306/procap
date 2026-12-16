-- Tour video length (2026-12-16): tours posted from the app save how long their video plays, as the demo tours do, so
-- the Tours ranking can tell a tour watched to the end from one swiped past (dwell time over duration_ms). The phone
-- measures it; the server holds it to what the app can upload: 1 to 61 seconds.

grant insert (duration_ms) on public.tours to authenticated;

drop policy "People post tours as themselves, from their own folder" on public.tours;
create policy "People post tours as themselves, from their own folder" on public.tours for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and video_path = author_id::text || '/' || id::text || '.mp4'
    and (poster_path is null or poster_path = author_id::text || '/' || id::text || '.jpg')
    and (duration_ms is null or duration_ms between 1000 and 61000)
  );
