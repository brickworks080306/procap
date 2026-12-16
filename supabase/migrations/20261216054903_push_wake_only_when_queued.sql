-- The push queue's statement trigger fired after every notification and message, even when nobody had push on and
-- nothing was queued, so each one called send-push for nothing. It now wakes send-push only when the statement
-- added rows.
drop trigger push_queue_send on private.push_queue;

create or replace function private.call_send_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from added) then
    perform private.call_edge_function('send-push');
  end if;
  return null;
end;
$$;

create trigger push_queue_send after insert on private.push_queue
  referencing new table as added
  for each statement execute function private.call_send_push();
