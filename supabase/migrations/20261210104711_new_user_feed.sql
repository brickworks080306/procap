-- Age range and gender for a new person's feed (2026-12-10), step 4 of the feed plan, decided with the owner:
-- - Both are optional, asked at signup and changeable under Privacy choices, with the reason shown. ProCap is for
--   adults only (signup already asks people to confirm they are 18+), so the age ranges start at 18-24.
-- - Their only use: until someone has people with similar taste of their own (similar_people, nightly), their Home
--   feed and Tours lift what people of the same age range and gender engaged with in the last 7 days.
-- - Only with the personalised-feed consent (PRD consent table), on both sides: the person's feed, and the people
--   counted. A group with fewer than 5 such people is never used, and nobody reads the groups or anyone's answers
--   but their own.

create table public.demographics (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  age_range text check (age_range in ('18_24', '25_34', '35_44', '45_54', '55_plus')),
  gender text check (gender in ('woman', 'man', 'other')),
  updated_at timestamptz not null default now(),
  -- Skipping both questions keeps no row at all.
  check (age_range is not null or gender is not null)
);

alter table public.demographics enable row level security;
create policy "People read their own age range and gender" on public.demographics
  for select to authenticated using (user_id = (select auth.uid()));
create policy "People give their own age range and gender" on public.demographics
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "People change their own age range and gender" on public.demographics
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "People remove their own age range and gender" on public.demographics
  for delete to authenticated using (user_id = (select auth.uid()));
revoke all on public.demographics from anon, authenticated;
grant select, insert, update, delete on public.demographics to authenticated;
create trigger demographics_updated_at before update on public.demographics
  for each row execute function extensions.moddatetime (updated_at);

-- The groups a person's answers put them in, narrowest first: both answers, then age alone, then gender alone.
-- The nightly job and the feed both read groups through this, so they always agree on the names.
create function private.group_keys(age_range text, gender text)
returns table (narrowness integer, group_key text)
language sql
immutable
set search_path = ''
as $$
  select k.narrowness, k.group_key
  from (values (1, age_range || '/' || gender), (2, age_range || '/*'), (3, '*/' || gender)) k(narrowness, group_key)
  where k.group_key is not null
$$;
revoke execute on function private.group_keys (text, text) from public;

-- Nightly jobs read days of events by time; a BRIN index finds those blocks for almost no space.
create index events_occurred_at_brin on public.events using brin (occurred_at);

-- What each group engaged with lately, worked out nightly (group names from private.group_keys).
create table public.group_picks (
  group_key text not null,
  subject_type text not null check (subject_type in ('post', 'tour')),
  subject_id uuid not null,
  pull real not null check (pull > 0 and pull <= 1.5),
  primary key (group_key, subject_type, subject_id)
);

alter table public.group_picks enable row level security;
revoke all on public.group_picks from anon, authenticated;

create function private.refresh_group_picks()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.group_picks;
  with people as (
    select d.user_id, k.group_key
    from (
      select d.* from public.demographics d
      join public.profiles p on p.id = d.user_id and p.deleted_at is null and p.suspended_at is null
      where private.has_consent(d.user_id, 'personalised_feed')
    ) d
    cross join lateral private.group_keys(d.age_range, d.gender) k
  ),
  -- Fewer than 5 people would let a feed hint at what one person watched.
  big_enough as (
    select group_key from people group by group_key having count(*) >= 5
  ),
  -- Each person counts once per item, at their strongest action, so one busy person cannot fill a group's picks.
  engaged as (
    select e.user_id, e.subject_type, e.subject_id,
           max(case e.name when 'view' then 1 when 'like' then 3 else 5 end) as weight
    from public.events e
    where e.occurred_at > now() - interval '7 days' and e.subject_type in ('post', 'tour')
      and e.name in ('view', 'like', 'share') and e.subject_id is not null
      and e.user_id in (select user_id from people)
    group by 1, 2, 3
  ),
  summed as (
    select pe.group_key, x.subject_type, x.subject_id, sum(x.weight) as weight
    from engaged x
    join people pe using (user_id)
    join big_enough using (group_key)
    group by 1, 2, 3
  ),
  ranked as (
    select s.*, max(s.weight) over (partition by s.group_key, s.subject_type) as top,
           row_number() over (partition by s.group_key, s.subject_type order by s.weight desc, s.subject_id) as nth
    from summed s
  )
  -- The group's favourite pulls +1.5, below a strong interest of the person's own; the rest in proportion.
  insert into public.group_picks (group_key, subject_type, subject_id, pull)
  select group_key, subject_type, subject_id, 1.5 * weight / top
  from ranked
  where nth <= case subject_type when 'post' then 200 else 100 end;
end;
$$;
revoke execute on function private.refresh_group_picks () from public;

-- After refresh-similar-people (02:50 UTC).
select cron.schedule('refresh-group-picks', '55 2 * * *', $$select private.refresh_group_picks()$$);

-- As in 20261210092628_people_like_you, plus: someone with no similar people who still allow a personalised feed
-- gets their group's picks instead, from the narrowest group that has any.
create or replace function private.peer_picks(person uuid, kind text, as_of timestamptz)
returns table (subject_id uuid, pull numeric)
language sql
stable
set search_path = ''
as $$
  with peers as (
    select s.similar_id, s.similarity from public.similar_people s
    where s.user_id = person and private.has_consent(s.similar_id, 'personalised_feed')
    order by s.similarity desc limit 20
  )
  select e.subject_id, sum(peer.similarity * case e.name when 'view' then 1 when 'like' then 3 else 5 end)::numeric
  from peers peer
  cross join lateral (
    select e.subject_id, e.name from public.events e
    where e.user_id = peer.similar_id and e.subject_type = kind and e.name in ('view', 'like', 'share')
      and e.subject_id is not null and e.occurred_at <= as_of and e.occurred_at > as_of - interval '7 days'
    order by e.occurred_at desc limit 100
  ) e
  group by e.subject_id
  union all
  select g.subject_id, g.pull::numeric
  from public.group_picks g
  where g.subject_type = kind
    and not exists (select 1 from peers)
    and g.group_key = (
      select k.group_key
      from public.demographics d
      cross join lateral private.group_keys(d.age_range, d.gender) k
      where d.user_id = person
        and exists (select 1 from public.group_picks x where x.group_key = k.group_key and x.subject_type = kind)
      order by k.narrowness
      limit 1)
$$;
revoke execute on function private.peer_picks (uuid, text, timestamptz) from public;

-------------------------------------------------------------------------------
-- Download my data: their age range and gender too.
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
    'connections', (select coalesce(jsonb_agg(jsonb_build_object(
        'with', case when c.requester_id = me.id then c.addressee_id else c.requester_id end,
        'connected_at', c.connected_at) order by c.connected_at), '[]')
      from public.connections c, me where me.id in (c.requester_id, c.addressee_id) and c.status = 'accepted'),
    'follows', (select coalesce(jsonb_agg(to_jsonb(f) order by f.created_at), '[]') from public.follows f, me where f.follower_id = me.id),
    'follow_requests', (select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at), '[]') from public.follow_requests r, me where r.requester_id = me.id),
    'offer_views', (select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at), '[]') from public.offer_views v, me where v.user_id = me.id),
    'offer_opt_ins', (select coalesce(jsonb_agg(to_jsonb(o) order by o.created_at), '[]') from public.offer_opt_ins o, me where o.user_id = me.id),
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
$function$

;
