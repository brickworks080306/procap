-- The bell's number updates live: each new notification sends a bare "something new" signal on the person's own
-- private channel, and the app then asks for the count again. The signal carries nothing else, so no notification
-- text travels over the channel.

create function private.signal_new_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform realtime.send('{}'::jsonb, 'notification', 'user:' || new.user_id, true);
  return null;
end;
$$;

revoke execute on function private.signal_new_notification () from public;

create trigger notifications_signal after insert on public.notifications
  for each row execute function private.signal_new_notification();

-- Each person may join only their own channel; nobody may send on it (no insert policy).
create policy "People receive signals on their own channel"
  on realtime.messages for select to authenticated
  using (
    realtime.messages.extension = 'broadcast'
    and (select realtime.topic()) = 'user:' || (select auth.uid())
  );
