-- The Messages number and the chat list update live: each new message sends a bare "new message" signal on every
-- other member's own private channel (see 20261231044136_live_notification_badge.sql for the channel and who may
-- read it). The signal carries nothing else; the app then asks the server for the count and the list.

create function private.signal_new_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform realtime.send('{}'::jsonb, 'chat', 'user:' || m.user_id, true)
  from public.conversation_members m
  where m.conversation_id = new.conversation_id and m.user_id is distinct from new.sender_id;
  return null;
end;
$$;

revoke execute on function private.signal_new_message () from public;

create trigger messages_signal after insert on public.messages
  for each row execute function private.signal_new_message();
