-- Archive and delete your own posts, like Instagram (decided 2027-01-02).
-- Both reuse the post's hidden state, so every feed, grid, search and count that already skips hidden posts skips
-- these too, and their rows stay in the database (nothing is erased for now):
-- - 'archived': only the author sees it, in Settings → Archive, and can put it back on their profile.
-- - 'deleted': nobody sees it; the author can bring it back only with the Undo right after deleting.

alter table public.posts drop constraint posts_hidden_reason_check;
alter table public.posts add constraint posts_hidden_reason_check
  check (hidden_reason in ('held', 'removed', 'archived', 'deleted'));

-- Each returns false when the post is not the caller's or not in a state that allows it: a post held or removed by
-- moderators cannot be archived, deleted or brought back by its author.
create function public.archive_my_post(post uuid)
returns boolean
language sql
security definer
set search_path = ''
as $$
  with changed as (
    update public.posts set hidden_at = now(), hidden_reason = 'archived'
    where id = post and author_id = (select auth.uid()) and hidden_at is null
    returning 1)
  select exists (select 1 from changed);
$$;

create function public.delete_my_post(post uuid)
returns boolean
language sql
security definer
set search_path = ''
as $$
  with changed as (
    update public.posts set hidden_at = now(), hidden_reason = 'deleted'
    where id = post and author_id = (select auth.uid()) and (hidden_at is null or hidden_reason = 'archived')
    returning 1)
  select exists (select 1 from changed);
$$;

create function public.restore_my_post(post uuid)
returns boolean
language sql
security definer
set search_path = ''
as $$
  with changed as (
    update public.posts set hidden_at = null, hidden_reason = null
    where id = post and author_id = (select auth.uid()) and hidden_reason in ('archived', 'deleted')
    returning 1)
  select exists (select 1 from changed);
$$;

-- The caller's archived posts. The app pages it like any post list (filters, order and limit on top, using
-- posts_author_idx) and reads the same columns through it.
create function public.my_archived_posts()
returns setof public.posts
language sql
stable
security definer
set search_path = ''
as $$
  select * from public.posts where author_id = (select auth.uid()) and hidden_reason = 'archived';
$$;

revoke execute on function public.archive_my_post (uuid), public.delete_my_post (uuid), public.restore_my_post (uuid),
  public.my_archived_posts () from public, anon;
grant execute on function public.archive_my_post (uuid), public.delete_my_post (uuid), public.restore_my_post (uuid),
  public.my_archived_posts () to authenticated;

-- A moderator releasing a reported post (reason null) must not put back a post its author archived or deleted.
-- Otherwise as in 20261115062124_moderation_hardening.sql.
create or replace function private.set_item_hidden(subject_type text, subject_id uuid, reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  hidden_since timestamptz := case when reason is null then null else now() end;
begin
  case subject_type
    when 'post' then
      update public.posts set hidden_at = hidden_since, hidden_reason = reason
      where id = subject_id and (reason is distinct from 'held' or hidden_at is null)
        and (reason is not null or hidden_reason in ('held', 'removed'));
    when 'comment' then
      update public.post_comments set hidden_at = hidden_since, hidden_reason = reason
      where id = subject_id and (reason is distinct from 'held' or hidden_at is null);
    when 'message' then
      update public.messages set hidden_at = hidden_since, hidden_reason = reason
      where id = subject_id and (reason is distinct from 'held' or hidden_at is null);
      -- The chat list shows the last message's text: blank while it is hidden, back if it is released.
      update public.conversations c
      set last_message_preview = case when reason is null then left(m.body, 100) else '' end
      from public.messages m
      where m.id = subject_id and c.id = m.conversation_id and c.last_message_at = m.created_at;
  end case;
end;
$$;
