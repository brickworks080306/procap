-- Hired associates: the people who work for a company as its associates. A company invites a person and they accept,
-- or a person applies and the company approves. Everyone still sees a company's incentives and targets, but only its
-- active associates can opt in to them. Ending the link keeps the row (status 'ended'), so the history stays.
create table public.company_associates (
  company_id uuid not null references public.companies (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  status text not null check (status in ('invited', 'applied', 'active', 'ended')),
  created_at timestamptz not null default now(),
  joined_at timestamptz,
  ended_at timestamptz,
  primary key (company_id, user_id)
);
create index company_associates_user_idx on public.company_associates (user_id, created_at desc);
create index company_associates_company_idx on public.company_associates (company_id, status, created_at desc);

alter table public.company_associates enable row level security;
revoke all on public.company_associates from anon, authenticated;
grant select on public.company_associates to authenticated;
-- Every change goes through the functions below, which check who is asking.
create policy "People see their own links; company staff see their company's" on public.company_associates
  for select to authenticated
  using (user_id = (select auth.uid()) or private.company_role(company_id) is not null);

-- Whether the signed-in person is an active associate of [company].
create function private.is_company_associate(company uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.company_associates a
    where a.company_id = company and a.user_id = (select auth.uid()) and a.status = 'active');
$$;
revoke execute on function private.is_company_associate (uuid) from public, anon;
grant execute on function private.is_company_associate (uuid) to authenticated;

-- Whether the signed-in person may opt in to [offer]: it is running and they work for its company.
create function private.can_opt_in(offer uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.offer_is_running(offer)
    and private.is_company_associate((select o.company_id from public.company_offers o where o.id = offer));
$$;
revoke execute on function private.can_opt_in (uuid) from public, anon;
grant execute on function private.can_opt_in (uuid) to authenticated;

drop policy "People opt in to running offers as themselves" on public.offer_opt_ins;
create policy "Associates opt in to their company's running offers" on public.offer_opt_ins for insert to authenticated
  with check (user_id = (select auth.uid()) and private.can_opt_in(offer_id));

-- A person asks to work with [company], or accepts its invite. Returns the new status.
create function public.join_company(company uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  current_status text;
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if not exists (select 1 from public.companies c where c.id = company) then
    raise exception 'company_not_found';
  end if;
  select a.status into current_status from public.company_associates a
    where a.company_id = company and a.user_id = me for update;
  if current_status in ('active', 'applied') then
    return current_status;
  end if;
  if current_status = 'invited' then
    update public.company_associates set status = 'active', joined_at = now(), ended_at = null
      where company_id = company and user_id = me;
    return 'active';
  end if;
  if not private.try_counted('associate-apply:' || me, 20, interval '1 day') then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;
  insert into public.company_associates (company_id, user_id, status) values (company, me, 'applied')
    on conflict (company_id, user_id) do update set status = 'applied', created_at = now(), joined_at = null, ended_at = null;
  return 'applied';
end;
$$;

-- A person stops working with [company], takes back their application, or declines its invite.
create function public.leave_company(company uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.company_associates set status = 'ended', ended_at = now()
    where company_id = company and user_id = (select auth.uid()) and status <> 'ended';
$$;

-- Company staff invite [person], or approve the person's application. Returns the new status.
create function public.invite_associate(company uuid, person uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_status text;
begin
  if private.company_role(company) is null then
    raise exception 'not_company_staff' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profiles p where p.id = person and p.deleted_at is null and p.suspended_at is null) then
    raise exception 'person_not_found';
  end if;
  select a.status into current_status from public.company_associates a
    where a.company_id = company and a.user_id = person for update;
  if current_status in ('active', 'invited') then
    return current_status;
  end if;
  if current_status = 'applied' then
    update public.company_associates set status = 'active', joined_at = now()
      where company_id = company and user_id = person;
    perform private.audit('company.associate', 'company_associates', company::text, jsonb_build_object('person', person, 'status', 'active'));
    return 'active';
  end if;
  if not private.try_counted('associate-invite:' || company, 200, interval '1 day') then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;
  insert into public.company_associates (company_id, user_id, status) values (company, person, 'invited')
    on conflict (company_id, user_id) do update set status = 'invited', created_at = now(), joined_at = null, ended_at = null;
  perform private.notify(person, 'company_invite', jsonb_build_object('company_id', company), auth.uid(), company);
  perform private.audit('company.associate', 'company_associates', company::text, jsonb_build_object('person', person, 'status', 'invited'));
  return 'invited';
end;
$$;

-- Company staff end [person]'s link: remove an associate, decline an application or cancel an invite.
create function public.remove_associate(company uuid, person uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if private.company_role(company) is null then
    raise exception 'not_company_staff' using errcode = '42501';
  end if;
  update public.company_associates set status = 'ended', ended_at = now()
    where company_id = company and user_id = person and status <> 'ended';
  perform private.audit('company.associate', 'company_associates', company::text, jsonb_build_object('person', person, 'status', 'ended'));
end;
$$;

-- Who opted in to [offer], newest first, for its company's staff only.
create function public.offer_opt_in_people(offer uuid)
returns table (user_id uuid, full_name text, avatar_path text, opted_in_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if private.company_role((select o.company_id from public.company_offers o where o.id = offer)) is null then
    raise exception 'not_company_staff' using errcode = '42501';
  end if;
  return query
    select i.user_id, p.full_name, p.avatar_path, i.created_at
    from public.offer_opt_ins i join public.profiles p on p.id = i.user_id and p.deleted_at is null
    where i.offer_id = offer
    order by i.created_at desc
    limit 100;
end;
$$;

revoke execute on function public.join_company (uuid), public.leave_company (uuid), public.invite_associate (uuid, uuid),
  public.remove_associate (uuid, uuid), public.offer_opt_in_people (uuid) from public, anon;
grant execute on function public.join_company (uuid), public.leave_company (uuid), public.invite_associate (uuid, uuid),
  public.remove_associate (uuid, uuid), public.offer_opt_in_people (uuid) to authenticated;

-- A person's data export includes their links to companies.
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
