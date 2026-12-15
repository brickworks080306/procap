-- Gold members (level 4) boost their own posts, as the PRD's rank table says. A personal boost is a boost with no
-- company: it belongs to the person who made it, goes through the same review, budget and counting as a company's,
-- and shows in the Home feed with the person's name. It has no "I'm interested": that is a lead for a company.

alter table public.boosts alter column company_id drop not null;
-- The insert rule below reads the person's level. The private schema is not served over the API, so this lets only
-- rules and functions call it.
grant execute on function private.current_level (uuid) to authenticated;

create policy "People see their own boosts" on public.boosts for select to authenticated
  using (company_id is null and created_by = (select auth.uid()));
create policy "Gold members boost their own posts" on public.boosts for insert to authenticated
  with check (
    company_id is null
    and starts_on >= (now() at time zone 'Asia/Kolkata')::date
    and exists (select 1 from public.posts p where p.id = boosts.post_id and p.author_id = (select auth.uid())
                and p.company_id is null and p.hidden_at is null)
    and private.current_level((select auth.uid())) >= 4
  );
create policy "People stop their own boosts" on public.boosts for update to authenticated
  using (company_id is null and created_by = (select auth.uid()) and status in ('pending', 'approved'))
  with check (status = 'stopped');

-- Nobody approves their own boost.
create or replace function public.review_boost(boost uuid, approve boolean, note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_staff(array['moderator', 'admin']);
  if not approve and coalesce(btrim(note), '') = '' then
    raise exception 'note_needed';
  end if;
  if exists (select 1 from public.boosts b where b.id = boost
             and (private.company_role(b.company_id) is not null or (b.company_id is null and b.created_by = auth.uid()))) then
    raise exception 'own_company' using errcode = '42501';
  end if;
  update public.boosts
  set status = case when approve then 'approved' else 'rejected' end,
      review_note = nullif(btrim(note), ''), reviewed_by = auth.uid(), reviewed_at = now()
  where id = boost and status = 'pending';
  if not found then
    raise exception 'boost_not_found';
  end if;
  perform private.audit(case when approve then 'approve_boost' else 'reject_boost' end, 'boosts', boost::text);
end;
$$;

-- Skips a person's boosted post while their account is private. Otherwise unchanged.
create or replace function public.sponsored_post()
returns table (boost_id uuid, post_id uuid)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  today date := (now() at time zone 'Asia/Kolkata')::date;
  my_city text;
  targeted boolean;
  my_level smallint := 1;
  my_interests text[] := '{}';
  hidden_posts uuid[];
  picked_boost uuid;
  picked_post uuid;
begin
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return;
  end if;
  targeted := private.has_consent(me, 'ad_targeting');
  -- Read once here rather than once per boost below. The level sums the person's points, so only when a running
  -- boost asks for a rank.
  if targeted then
    select coalesce(array_agg(i.kind || ':' || i.subject), '{}') into my_interests
    from public.feed_interests i where i.user_id = me and i.score > 0 and i.kind <> 'author';
    if exists (select 1 from public.boosts b where b.status = 'approved' and b.min_level > 1 and b.ends_on >= today) then
      my_level := private.current_level(me);
    end if;
  end if;
  select coalesce(array_agg(e.subject_id), '{}') into hidden_posts from (
    select e.subject_id from public.events e
    where e.user_id = me and e.name = 'hide' and e.subject_type = 'post' and e.occurred_at > now() - interval '60 days'
    order by e.occurred_at desc limit 500) e;

  select b.id, b.post_id into picked_boost, picked_post
  from public.boosts b
  join public.posts p on p.id = b.post_id and p.hidden_at is null
  where b.status = 'approved' and today between b.starts_on and b.ends_on
    and b.view_count::bigint * b.view_price_paise < b.budget_paise
    and case when targeted then
          (b.cities = '{}' or my_city = any (b.cities))
          and b.min_level <= my_level
          and (b.interests = '{}' or b.interests && my_interests)
        else b.cities = '{}' and b.min_level = 1 and b.interests = '{}' end
    and not exists (select 1 from public.boost_views v where v.boost_id = b.id and v.user_id = me and v.last_seen_on = today)
    and b.post_id <> all (hidden_posts)
    -- A person's own post shows only while their account is public: the feed could not open it otherwise.
    and (b.company_id is not null
         or not exists (select 1 from public.profiles a where a.id = p.author_id and a.private_account))
  order by random()
  limit 1;
  if picked_boost is null then
    return;
  end if;

  insert into public.boost_views as v (boost_id, user_id, last_seen_on) values (picked_boost, me, today)
  on conflict on constraint boost_views_pkey do update set views = v.views + 1, last_seen_on = today;
  return query select picked_boost, picked_post;
end;
$$;

-- Only a company's boost takes leads.
create or replace function public.set_boost_interest(boost uuid, interested boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.boost_views
  set interested_at = case when interested then coalesce(interested_at, now()) end,
      clicked_at = coalesce(clicked_at, now())
  where boost_id = boost and user_id = auth.uid()
    and exists (select 1 from public.boosts b where b.id = boost and b.company_id is not null);
  if not found then
    raise exception 'boost_not_found';
  end if;
end;
$$;

-- The data export adds the person's own boosts. Otherwise unchanged.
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
    'verification_requests', (select coalesce(jsonb_agg(to_jsonb(v) - 'reviewed_by' order by v.created_at), '[]') from public.verification_requests v, me where v.user_id = me.id),
    'invited_by', (select i.inviter_id from public.invites i, me where i.invitee_id = me.id),
    'events', (select coalesce(jsonb_agg(to_jsonb(e) order by e.occurred_at), '[]') from (
        select e.* from public.events e, me where e.user_id = me.id order by e.occurred_at desc limit 10000) e)
  );
$function$;
