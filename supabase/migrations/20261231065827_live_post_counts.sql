-- Like and comment counts update live on posts people are looking at, like Facebook. When a post's counts change,
-- the new counts go out on the post's own private channel; the app listens only to the posts on screen.

create function private.signal_post_counts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform realtime.send(
    jsonb_build_object('like_count', new.like_count, 'comment_count', new.comment_count),
    'counts', 'post:' || new.id, true);
  return null;
end;
$$;

revoke execute on function private.signal_post_counts () from public;

create trigger posts_signal_counts after update of like_count, comment_count on public.posts
  for each row
  when (old.like_count is distinct from new.like_count or old.comment_count is distinct from new.comment_count)
  execute function private.signal_post_counts();

-- Only people who may see the post may join its channel: the lookup runs under the posts table's own rules.
-- Nobody may send on it (no insert policy).
create policy "People see live counts of posts they can see"
  on realtime.messages for select to authenticated
  using (
    realtime.messages.extension = 'broadcast'
    and exists (
      select 1 from public.posts p
      where p.id = case when (select realtime.topic()) ~ '^post:[0-9a-f-]{36}$'
                        then substr((select realtime.topic()), 6)::uuid end
    )
  );
