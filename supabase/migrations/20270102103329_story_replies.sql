-- Replying to a story, like Instagram: an ordinary text message in the chat with its author that remembers the story,
-- so the chat can say what it answers. Stories expire, so the id is kept without a foreign key, like post_id.
alter table public.messages
  add column story_id uuid,
  add constraint messages_story_reply_is_text check (story_id is null or kind = 'text');

grant insert (story_id) on public.messages to authenticated;

-- As before, plus: a reply points at someone else's story that the sender can see (the subquery runs under the
-- sender's own stories policy), in a chat its author is in.
drop policy "Members with a live account send messages as themselves" on public.messages;
create policy "Members with a live account send messages as themselves"
  on public.messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and private.is_conversation_member(conversation_id)
    and exists (select 1 from public.profiles p where p.id = (select auth.uid()))
    and (post_id is null or exists (select 1 from public.posts p where p.id = post_id))
    and (story_id is null or exists (
      select 1 from public.stories s
      join public.conversation_members m on m.user_id = s.author_id
      where s.id = messages.story_id and m.conversation_id = messages.conversation_id and s.author_id <> (select auth.uid())))
  );

-- The live copy carries the story too.
create or replace function private.deliver_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.conversations
  set last_message_at = new.created_at, last_message_preview = left(coalesce(new.body, ''), 100),
      last_message_kind = new.kind, last_sender_id = new.sender_id
  where id = new.conversation_id;
  perform realtime.send(
    jsonb_build_object(
      'id', new.id, 'conversation_id', new.conversation_id, 'sender_id', new.sender_id, 'body', new.body,
      'created_at', new.created_at, 'kind', new.kind, 'media_path', new.media_path, 'media_width', new.media_width,
      'media_height', new.media_height, 'media_duration_ms', new.media_duration_ms, 'post_id', new.post_id,
      'story_id', new.story_id
    ),
    'message',
    'conversation:' || new.conversation_id,
    true
  );
  return null;
end;
$$;
