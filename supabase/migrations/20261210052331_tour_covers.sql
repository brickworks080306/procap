-- Tour covers (2026-12-10): each tour's first frame as a small JPEG, shown the moment the tour comes on screen while
-- its video loads, as Instagram does for reels, instead of a black screen.

-- In the public tours bucket next to the video: <author id>/<file>.jpg. Optional: a tour without one shows black.
alter table public.tours
  add column poster_path text check (char_length(poster_path) between 1 and 300 and poster_path !~ '\.\.');

update storage.buckets set allowed_mime_types = array['video/mp4', 'image/jpeg'] where id = 'tours';

-- A removed tour's cover is deleted from storage along with its video.
create or replace function private.queue_tour_video_removal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.storage_cleanup_queue (bucket_id, object_name)
  select 'tours', path from unnest(array[old.video_path, old.poster_path]) path where path is not null
  on conflict do nothing;
  return null;
end;
$$;
