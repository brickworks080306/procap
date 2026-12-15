-- Property tours (2026-12-09): short vertical videos of properties in the Tours tab, swiped like reels. A first,
-- basic version for the demo: the videos sit in a public bucket and only server-side tools with the secret key add
-- them (the demo loader now, staff later). Recording and uploading from the app comes with the video service
-- (plan Task 3.1), with its own insert rules then.

create table public.tours (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  caption text check (char_length(caption) between 1 and 500 and caption ~ '[^[:space:]]'),
  locality text check (char_length(locality) between 1 and 80 and locality ~ '[^[:space:]]'),
  -- In the public tours bucket: <author id>/<file>.mp4.
  video_path text not null check (char_length(video_path) between 1 and 300 and video_path !~ '\.\.'),
  created_at timestamptz not null default now()
);

-- The Tours tab, newest first, by a (created_at, id) cursor.
create index tours_newest_idx on public.tours (created_at desc, id desc);
-- Removing a person's tours when their account goes (the cascade) without scanning the table.
create index tours_author_idx on public.tours (author_id);

alter table public.tours enable row level security;
revoke all on public.tours from anon, authenticated;
grant select on public.tours to authenticated;

-- Like posts: a tour shows while its author's profile does, so deleted and suspended accounts' tours disappear.
create policy "Signed-in people see tours by people they can see"
  on public.tours for select to authenticated
  using (exists (select 1 from public.profiles p where p.id = tours.author_id));

-- A removed tour's video is deleted from storage too (by the remove-stored-files job), including when an account
-- is purged.
create function private.queue_tour_video_removal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.storage_cleanup_queue (bucket_id, object_name) values ('tours', old.video_path)
  on conflict do nothing;
  return null;
end;
$$;
revoke execute on function private.queue_tour_video_removal () from public;

create trigger tours_remove_video after delete on public.tours
  for each row execute function private.queue_tour_video_removal();

-- Public videos with unguessable names, like post photos; no upload rule, so the API cannot add any. 25 MB covers a
-- 60-second 540p clip.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('tours', 'tours', true, 26214400, array['video/mp4']);
