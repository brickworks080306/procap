-- Push notifications (plan Tasks 4.2 and 7.1, ADR 0014): every in-app notification and every chat message also
-- reaches the person's phone or browser through Firebase Cloud Messaging while the app is closed.
--
-- The app registers its push token; new notifications and messages put a row in the push queue; the send-push server
-- function takes rows from the queue, writes the text in the person's language and sends it. Notification limits
-- and switches still apply (private.notify), and two new switches cover chat: 'chat_message' (push for messages at
-- all) and 'message_preview' (show the message text on the lock screen, or only "New message").

-------------------------------------------------------------------------------
-- Push tokens: one per app install, at most 10 per person.
-------------------------------------------------------------------------------
create table private.push_tokens (
  token text primary key check (char_length(token) between 20 and 4096 and token !~ '[[:space:]]'),
  user_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null check (platform in ('android', 'web', 'ios')),
  updated_at timestamptz not null default now()
);

create index push_tokens_user_idx on private.push_tokens (user_id, updated_at desc);
alter table private.push_tokens enable row level security;

-- Saves this install's token for the signed-in person. A token already saved for someone else moves to them: the
-- same phone now belongs to the new sign-in. Only the 10 newest tokens a person has are kept.
create function public.register_push_token(push_token text, device_platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  if me is null then
    raise exception 'not_signed_in';
  end if;
  if device_platform is null or device_platform not in ('android', 'web', 'ios') then
    raise exception 'invalid_platform';
  end if;
  if push_token is null or char_length(push_token) not between 20 and 4096 or push_token ~ '[[:space:]]' then
    raise exception 'invalid_token';
  end if;
  insert into private.push_tokens (token, user_id, platform)
    values (push_token, me, device_platform)
    on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
  delete from private.push_tokens t
  where t.user_id = me
    and t.token not in (select k.token from private.push_tokens k where k.user_id = me order by k.updated_at desc limit 10);
end;
$$;

-- Signing out needs nothing here: the app deletes its token with Firebase, and the next push to it finds it gone and
-- forgets it (forget_dead_push_tokens below).
revoke execute on function public.register_push_token (text, text) from public, anon;
grant execute on function public.register_push_token (text, text) to authenticated;

-------------------------------------------------------------------------------
-- The queue: what still has to be pushed. A row is taken off when send-push picks it up; the notification or the
-- message itself stays where it is.
-------------------------------------------------------------------------------
create table private.push_queue (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  -- A notification kind (for example 'post_liked'), or 'chat_message'.
  kind text not null,
  actor_id uuid references public.profiles (id) on delete cascade,
  subject_id uuid,
  conversation_id uuid references public.conversations (id) on delete cascade,
  message_kind text,
  -- The start of a text message, or null when the person turned previews off.
  preview text,
  created_at timestamptz not null default now()
);

alter table private.push_queue enable row level security;

create function private.queue_notification_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into private.push_queue (user_id, kind, actor_id, subject_id)
  select new.user_id, new.kind, new.actor_id, new.subject_id
  where exists (select 1 from private.push_tokens t where t.user_id = new.user_id);
  return null;
end;
$$;

create trigger notifications_push after insert on public.notifications
  for each row execute function private.queue_notification_push();

-- Every other member of the chat who has the app installed, is not deleted, and has not turned chat pushes off.
create function private.queue_message_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into private.push_queue (user_id, kind, actor_id, conversation_id, message_kind, preview)
  select m.user_id, 'chat_message', new.sender_id, new.conversation_id, new.kind,
    case when new.kind = 'text' and not exists (
      select 1 from public.notification_settings s
      where s.user_id = m.user_id and s.kind = 'message_preview' and not s.enabled
    ) then left(new.body, 120) end
  from public.conversation_members m
  join public.profiles p on p.id = m.user_id and p.deleted_at is null
  where m.conversation_id = new.conversation_id
    and m.user_id <> new.sender_id
    and exists (select 1 from private.push_tokens t where t.user_id = m.user_id)
    and not exists (
      select 1 from public.notification_settings s
      where s.user_id = m.user_id and s.kind = 'chat_message' and not s.enabled
    );
  return null;
end;
$$;

create trigger messages_push after insert on public.messages
  for each row execute function private.queue_message_push();

-- Wakes send-push once per statement that queued something. pg_net sends the call after the transaction commits, so
-- the function sees the new rows. Does nothing until the project_url and service_role_key vault secrets exist.
create function private.call_send_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.call_edge_function('send-push');
  return null;
end;
$$;

create trigger push_queue_send after insert on private.push_queue
  for each statement execute function private.call_send_push();

-- A safety net: anything a call missed is sent within a minute.
select cron.schedule('send-push', '* * * * *',
  $$select private.call_edge_function('send-push') where exists (select 1 from private.push_queue)$$);

revoke execute on function private.queue_notification_push (), private.queue_message_push (), private.call_send_push ()
  from public;

-------------------------------------------------------------------------------
-- For send-push only (service role).
-------------------------------------------------------------------------------
-- Takes up to [max_rows] rows off the queue, oldest first, with what the text needs: the person's language and
-- tokens, the actor's name and the group's title. Two calls at once never take the same row. A deleted person's
-- rows are dropped.
create function public.claim_pushes(max_rows integer)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  with claimed as (
    delete from private.push_queue q
    where q.id in (
      select id from private.push_queue order by id limit least(greatest(max_rows, 1), 500) for update skip locked
    )
    returning q.*
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'kind', c.kind,
    'actor_id', c.actor_id,
    'subject_id', c.subject_id,
    'conversation_id', c.conversation_id,
    'message_kind', c.message_kind,
    'preview', c.preview,
    'actor_name', case when a.deleted_at is null then a.full_name end,
    'group_title', conv.title,
    'language', p.preferred_language,
    'tokens', (select coalesce(jsonb_agg(t.token order by t.updated_at desc), '[]') from private.push_tokens t
               where t.user_id = c.user_id)
  ) order by c.id), '[]')
  from claimed c
  join public.profiles p on p.id = c.user_id and p.deleted_at is null
  left join public.profiles a on a.id = c.actor_id
  left join public.conversations conv on conv.id = c.conversation_id;
$$;

-- Firebase said these tokens no longer work (the app was removed or its data cleared).
create function public.forget_dead_push_tokens(dead_tokens text[])
returns void
language sql
security definer
set search_path = ''
as $$
  delete from private.push_tokens where token = any (dead_tokens);
$$;

revoke execute on function public.claim_pushes (integer), public.forget_dead_push_tokens (text[])
  from public, anon, authenticated;
grant execute on function public.claim_pushes (integer), public.forget_dead_push_tokens (text[]) to service_role;
