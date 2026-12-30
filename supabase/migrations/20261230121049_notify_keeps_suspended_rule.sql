-- 20261230115303_comment_likes.sql rebuilt notify() from an older copy and lost the rule from
-- 20261115061722_suspended_accounts_everywhere.sql: nobody notifies or is notified while suspended. Back in, with
-- comment_id kept.
create or replace function private.notify(target_user uuid, kind text, payload jsonb default '{}', actor_id uuid default null,
  subject_id uuid default null, comment_id uuid default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if target_user is null or target_user = actor_id
     or not exists (select 1 from public.profiles p where p.id = target_user and p.deleted_at is null and p.suspended_at is null)
     or (actor_id is not null and not exists (select 1 from public.profiles p
         where p.id = notify.actor_id and p.deleted_at is null and p.suspended_at is null))
     or exists (select 1 from public.notification_settings s where s.user_id = target_user and s.kind = notify.kind and not s.enabled)
     or exists (
       select 1 from public.notifications n
       where n.user_id = target_user and n.kind = notify.kind and n.created_at > now() - interval '1 day'
         and n.actor_id is not distinct from notify.actor_id and n.subject_id is not distinct from notify.subject_id
         and n.comment_id is not distinct from notify.comment_id
     )
     or (select count(*) from (select 1 from public.notifications n
         where n.user_id = target_user and n.created_at > now() - interval '1 day' limit 20) recent) >= 20
  then
    return false;
  end if;
  insert into public.notifications (user_id, kind, payload, actor_id, subject_id, comment_id)
    values (target_user, kind, payload, actor_id, subject_id, comment_id);
  return true;
end;
$$;
