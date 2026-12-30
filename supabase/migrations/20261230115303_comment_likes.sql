-- Comment likes, like Instagram's: a heart on every comment and on comment notifications, a count kept on the comment
-- row by a trigger (as for post likes), and a "liked your comment" notification with its own switch. Comment
-- notifications now name the comment they are about, so the list can show it.

alter table public.post_comments
  add column like_count integer not null default 0 check (like_count >= 0);

-------------------------------------------------------------------------------
-- comment_likes: one row per person who likes a comment.
-------------------------------------------------------------------------------
create table public.comment_likes (
  comment_id uuid not null references public.post_comments (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- One like per person per comment; also the index for "did I like this comment?".
  primary key (comment_id, user_id)
);

create index comment_likes_user_idx on public.comment_likes (user_id, created_at desc);

alter table public.comment_likes enable row level security;

revoke all on public.comment_likes from anon, authenticated;
grant select, delete on public.comment_likes to authenticated;
grant insert (comment_id) on public.comment_likes to authenticated;

-- Who liked a comment is not shown, so people read only their own likes (the heart's "liked by me").
create policy "People see their own comment likes"
  on public.comment_likes for select to authenticated
  using (user_id = (select auth.uid()));

-- The comment must be one the person can see: not hidden, on a post they can see (post_comments' own policy).
create policy "People like comments they can see, as themselves"
  on public.comment_likes for insert to authenticated
  with check (user_id = (select auth.uid()) and exists (select 1 from public.post_comments c where c.id = comment_likes.comment_id));

create policy "People take back their own comment likes"
  on public.comment_likes for delete to authenticated
  using (user_id = (select auth.uid()));

create function private.count_comment_like()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.post_comments set like_count = like_count + 1 where id = new.comment_id;
  else
    update public.post_comments set like_count = like_count - 1 where id = old.comment_id;
  end if;
  return null;
end;
$$;

create trigger comment_likes_count after insert or delete on public.comment_likes
  for each row execute function private.count_comment_like();

revoke execute on function private.count_comment_like () from public;

-------------------------------------------------------------------------------
-- Notifications name the comment they are about. Gone with the comment, like Instagram's.
-------------------------------------------------------------------------------
alter table public.notifications
  add column comment_id uuid references public.post_comments (id) on delete cascade;

create index notifications_comment_idx on public.notifications (comment_id) where comment_id is not null;

-- As in 20261114194957_deletion_review_fixes_and_hardening.sql, plus [comment_id]. The repeat check counts a
-- different comment as a different thing, so each new comment (or each comment liked) notifies; the daily limit of
-- 20 still applies. Dropped first: a new parameter would otherwise make a second, ambiguous notify().
drop function private.notify (uuid, text, jsonb, uuid, uuid);

create function private.notify(target_user uuid, kind text, payload jsonb default '{}', actor_id uuid default null,
  subject_id uuid default null, comment_id uuid default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if target_user is null or target_user = actor_id
     or not exists (select 1 from public.profiles p where p.id = target_user and p.deleted_at is null)
     or (actor_id is not null and not exists (select 1 from public.profiles p where p.id = notify.actor_id and p.deleted_at is null))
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

revoke execute on function private.notify (uuid, text, jsonb, uuid, uuid, uuid) from public;

-- As in 20261114183103_notifications.sql, with the comment named.
create or replace function private.notify_post_commented()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.parent_id is null then
    perform private.notify((select author_id from public.posts where id = new.post_id), 'post_commented',
      actor_id => new.author_id, subject_id => new.post_id, comment_id => new.id);
  else
    perform private.notify((select author_id from public.post_comments where id = new.parent_id), 'comment_replied',
      actor_id => new.author_id, subject_id => new.post_id, comment_id => new.id);
  end if;
  return null;
end;
$$;

create function private.notify_comment_liked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  liked public.post_comments;
begin
  select * into liked from public.post_comments where id = new.comment_id;
  perform private.notify(liked.author_id, 'comment_liked', actor_id => new.user_id, subject_id => liked.post_id,
    comment_id => liked.id);
  return null;
end;
$$;

create trigger comment_likes_notify after insert on public.comment_likes
  for each row execute function private.notify_comment_liked();

revoke execute on function private.notify_comment_liked () from public;

-------------------------------------------------------------------------------
-- The data export includes the person's comment likes. Otherwise as in 20261221093644_chat_topic_signals.sql.
-------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.export_my_data()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with me as (select (select auth.uid()) as id)
  select jsonb_build_object(
    'exported_at', now(),
    'profile', (select to_jsonb(p) - 'deleted_at' from public.profiles p, me where p.id = me.id),
    'consents', (select coalesce(jsonb_agg(to_jsonb(c) order by c.created_at), '[]') from public.consents c, me where c.user_id = me.id),
    'posts', (select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at), '[]') from public.posts p, me where p.author_id = me.id),
    'comments', (select coalesce(jsonb_agg(to_jsonb(c) order by c.created_at), '[]') from public.post_comments c, me where c.author_id = me.id),
    'likes', (select coalesce(jsonb_agg(to_jsonb(l) order by l.created_at), '[]') from public.post_likes l, me where l.user_id = me.id),
    'comment_likes', (select coalesce(jsonb_agg(to_jsonb(l) order by l.created_at), '[]') from public.comment_likes l, me where l.user_id = me.id),
    'connections', (select coalesce(jsonb_agg(jsonb_build_object(
        'with', case when c.requester_id = me.id then c.addressee_id else c.requester_id end,
        'connected_at', c.connected_at) order by c.connected_at), '[]')
      from public.connections c, me where me.id in (c.requester_id, c.addressee_id) and c.status = 'accepted'),
    'follows', (select coalesce(jsonb_agg(to_jsonb(f) order by f.created_at), '[]') from public.follows f, me where f.follower_id = me.id),
    'follow_requests', (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.follow_requests r, me where r.requester_id = me.id),
    'team_links', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at), '[]') from public.team_links t, me where me.id in (t.leader_id, t.member_id)),
    'offer_views', (select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at), '[]') from public.offer_views v, me where v.user_id = me.id),
    'offer_opt_ins', (select coalesce(jsonb_agg(to_jsonb(o) order by o.created_at), '[]') from public.offer_opt_ins o, me where o.user_id = me.id),
    'company_associates', (select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at), '[]') from public.company_associates a, me where a.user_id = me.id),
    'my_boosts', (select coalesce(jsonb_agg(to_jsonb(b) - 'reviewed_by' order by b.created_at), '[]') from public.boosts b, me where b.company_id is null and b.created_by = me.id),
    'ad_views', (select coalesce(jsonb_agg(to_jsonb(v) - 'user_id' order by v.last_seen_on), '[]') from public.boost_views v, me where v.user_id = me.id),
    'contact_requests', (select coalesce(jsonb_agg(jsonb_build_object('company_id', r.company_id, 'message', r.message,
        'status', r.status, 'created_at', r.created_at, 'decided_at', r.decided_at) order by r.created_at), '[]')
      from public.contact_requests r, me where r.person_id = me.id),
    'portfolio', (select coalesce(jsonb_agg(to_jsonb(i) order by i.created_at), '[]') from public.portfolio_items i, me where i.user_id = me.id),
    'chat_topics', (select coalesce(jsonb_agg(to_jsonb(c) - 'user_id' order by c.day, c.kind, c.subject), '[]') from private.chat_topics c, me where c.user_id = me.id),
    'location_area', (select to_jsonb(a) - 'user_id' from public.location_areas a, me where a.user_id = me.id),
    'map_hidden_from', (select coalesce(jsonb_agg(h.hidden_from order by h.created_at), '[]') from public.map_hidden_from h, me where h.user_id = me.id),
    'demographics', (select to_jsonb(d) - 'user_id' from public.demographics d, me where d.user_id = me.id),
    'saved_posts', (select coalesce(jsonb_agg(to_jsonb(s) order by s.created_at), '[]') from public.saved_posts s, me where s.user_id = me.id),
    'bytes', (select coalesce(jsonb_agg(to_jsonb(b) order by b.created_at), '[]') from public.bytes b, me where b.author_id = me.id),
    'bytes_opened', (select coalesce(jsonb_agg(to_jsonb(o) order by o.opened_at), '[]') from public.byte_opens o, me where o.viewer_id = me.id),
    'questions', (select coalesce(jsonb_agg(to_jsonb(q) order by q.created_at), '[]') from public.questions q, me where q.author_id = me.id),
    'answers', (select coalesce(jsonb_agg(to_jsonb(a) order by a.created_at), '[]') from public.answers a, me where a.author_id = me.id),
    'company_follows', (select coalesce(jsonb_agg(to_jsonb(f) order by f.created_at), '[]') from public.company_follows f, me where f.user_id = me.id),
    'messages_sent', (select coalesce(jsonb_agg(to_jsonb(m) order by m.created_at), '[]') from (
        select m.* from public.messages m, me where m.sender_id = me.id order by m.created_at desc limit 10000) m),
    'groups', (select coalesce(jsonb_agg(jsonb_build_object('group_id', g.group_id, 'role', g.role, 'joined_at', g.joined_at)), '[]')
      from public.community_group_members g, me where g.user_id = me.id),
    'group_threads', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at), '[]') from public.group_threads t, me where t.author_id = me.id),
    'group_replies', (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.group_thread_replies r, me where r.author_id = me.id),
    'reports_made', (select coalesce(jsonb_agg(to_jsonb(r) - 'resolved_by' order by r.created_at), '[]') from public.reports r, me where r.reporter_id = me.id),
    'notifications', (select coalesce(jsonb_agg(to_jsonb(n) order by n.created_at), '[]') from public.notifications n, me where n.user_id = me.id),
    'business_applications', (select coalesce(jsonb_agg(to_jsonb(a) - 'reviewed_by' || jsonb_build_object(
        'owner_name', c.owner_name, 'owner_phone', c.owner_phone, 'email', c.email) order by a.created_at), '[]')
      from public.business_applications a join private.business_application_contacts c on c.application_id = a.id, me
      where a.user_id = me.id),
    'verification_requests', (select coalesce(jsonb_agg(to_jsonb(v) - 'reviewed_by' order by v.created_at), '[]') from public.verification_requests v, me where v.user_id = me.id),
    'invited_by', (select i.inviter_id from public.invites i, me where i.invitee_id = me.id),
    'events', (select coalesce(jsonb_agg(to_jsonb(e) order by e.occurred_at), '[]') from (
        select e.* from public.events e, me where e.user_id = me.id order by e.occurred_at desc limit 10000) e)
  );
$function$;

