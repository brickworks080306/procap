-- Group invites (decided 2026-12-30): a new group, or an admin adding members, can pick anyone found by name.
-- The inviter's connections and followers join at once; anyone else gets a request to join, answered with Join or
-- Decline from a notification or the Group invites card at the top of Chats. Nobody lands in a stranger's group
-- without saying yes.

create table public.group_invites (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  invitee_id uuid not null references public.profiles (id) on delete cascade,
  inviter_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- One open invite per person per group.
  primary key (conversation_id, invitee_id)
);

create index group_invites_invitee_idx on public.group_invites (invitee_id, created_at desc, conversation_id desc);
create index group_invites_inviter_idx on public.group_invites (inviter_id);

alter table public.group_invites enable row level security;

-- Written only by the functions below.
revoke all on public.group_invites from anon, authenticated;
grant select on public.group_invites to authenticated;

create policy "People see the group invites they sent or received"
  on public.group_invites for select to authenticated
  using (invitee_id = (select auth.uid()) or inviter_id = (select auth.uid()));

-- A stranger can be invited, so invites are rate-limited like follows and connection requests.
create trigger group_invites_rate_limit before insert on public.group_invites
  for each row execute function private.enforce_action_limit('inviter_id', 'group_invite', '100', '1 day');

create function private.notify_group_invite()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify(new.invitee_id, 'group_invite', actor_id => new.inviter_id, subject_id => new.conversation_id);
  return null;
end;
$$;

create trigger group_invites_notify after insert on public.group_invites
  for each row execute function private.notify_group_invite();

revoke execute on function private.notify_group_invite () from public;

-------------------------------------------------------------------------------
-- Adding people: connections and followers join, everyone else is invited.
-------------------------------------------------------------------------------
-- Whether [person] may be put into the signed-in person's group without asking: connected, or following them.
create function private.joins_without_asking(person uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.are_connected((select auth.uid()), person)
    or exists (select 1 from public.follows f where f.follower_id = person and f.followee_id = (select auth.uid()));
$$;

revoke execute on function private.joins_without_asking (uuid) from public;

-- Puts [people] into [conversation] or invites them. Deleted and suspended accounts are skipped, members are not
-- invited again, and the inviter cannot add themselves.
create function private.add_or_invite(conversation uuid, people uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me = any (people) then
    raise exception 'invalid_group';
  end if;
  insert into public.conversation_members (conversation_id, user_id)
    select conversation, chosen.person from (select distinct unnest(people) as person) chosen
    join public.profiles p on p.id = chosen.person and p.deleted_at is null and p.suspended_at is null
    where private.joins_without_asking(chosen.person)
    on conflict do nothing;
  insert into public.group_invites (conversation_id, invitee_id, inviter_id)
    select conversation, chosen.person, me from (select distinct unnest(people) as person) chosen
    join public.profiles p on p.id = chosen.person and p.deleted_at is null and p.suspended_at is null
    where not private.joins_without_asking(chosen.person)
      and not exists (select 1 from public.conversation_members m where m.conversation_id = conversation and m.user_id = chosen.person)
    on conflict do nothing;
  perform private.check_group_size(conversation);
end;
$$;

revoke execute on function private.add_or_invite (uuid, uuid[]) from public;

-- Creates a group with the signed-in person as admin; [people] join or are invited. As in
-- 20261115061722_suspended_accounts_everywhere.sql, except that people who are not connections are invited instead
-- of refused.
create or replace function public.create_group(title text, people uuid[])
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  conversation uuid;
begin
  if me is null or coalesce(cardinality(people), 0) = 0 then
    raise exception 'invalid_group';
  end if;
  insert into public.conversations (kind, title, created_by) values ('group', title, me) returning id into conversation;
  insert into public.conversation_members (conversation_id, user_id, role) values (conversation, me, 'admin');
  perform private.add_or_invite(conversation, people);
  return conversation;
end;
$$;

-- An admin adds people to the group; they join or are invited, as above.
create or replace function public.add_group_members(conversation uuid, people uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_group_admin(conversation) then
    raise exception 'not_admin';
  end if;
  perform private.add_or_invite(conversation, people);
end;
$$;

-------------------------------------------------------------------------------
-- Answering an invite
-------------------------------------------------------------------------------
-- The signed-in person joins [conversation], which invited them.
create function public.accept_group_invite(conversation uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.group_invites where conversation_id = conversation and invitee_id = (select auth.uid());
  if not found then
    raise exception 'invite_not_found';
  end if;
  insert into public.conversation_members (conversation_id, user_id) values (conversation, (select auth.uid()))
    on conflict do nothing;
  perform private.check_group_size(conversation);
end;
$$;

-- The signed-in person says no to [conversation]'s invite. Saying no twice is not an error.
create function public.decline_group_invite(conversation uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.group_invites where conversation_id = conversation and invitee_id = (select auth.uid());
$$;

-- The signed-in person's open invites, newest first, 20 at a time by a (created_at, conversation_id) cursor. The
-- group's name is shown here because people cannot read a group they are not in. Invites from deleted or suspended
-- accounts are left out.
create function public.my_group_invites(before_at timestamptz default null, before_id uuid default null)
returns table (conversation_id uuid, title text, inviter_id uuid, inviter_name text, inviter_avatar_path text, created_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select i.conversation_id, c.title, i.inviter_id, p.full_name, p.avatar_path, i.created_at
  from public.group_invites i
  join public.conversations c on c.id = i.conversation_id
  join public.profiles p on p.id = i.inviter_id and p.deleted_at is null and p.suspended_at is null
  where i.invitee_id = (select auth.uid())
    and (before_at is null or (i.created_at, i.conversation_id) < (before_at, before_id))
  order by i.created_at desc, i.conversation_id desc
  limit 20;
$$;

revoke execute on function public.accept_group_invite (uuid), public.decline_group_invite (uuid),
  public.my_group_invites (timestamptz, uuid) from public, anon;
grant execute on function public.accept_group_invite (uuid), public.decline_group_invite (uuid),
  public.my_group_invites (timestamptz, uuid) to authenticated;

-------------------------------------------------------------------------------
-- The data export includes group invites sent and received. Otherwise as in 20261230115303_comment_likes.sql.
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
    'group_invites', (select coalesce(jsonb_agg(to_jsonb(i) order by i.created_at), '[]') from public.group_invites i, me where me.id in (i.invitee_id, i.inviter_id)),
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

