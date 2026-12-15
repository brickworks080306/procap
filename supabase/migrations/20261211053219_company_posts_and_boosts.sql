-- Company posts and boosts (plan Task 9.6), with the BrickBytes approval step for ads (plan Task 8.4).
--
-- A company post is an ordinary post written by a company's staff member as the company (posts.company_id): it gets
-- likes, comments and sharing like any post. Staff boost one of their company's posts for some days with a budget and
-- an audience (cities, a lowest rank, interests). A boost runs only once a BrickBytes moderator approves it.
--
-- The Home feed asks for one boosted post per page of 10 (sponsored_post()). A view counts when it is handed out,
-- at most once a day per person and boost, and costs the boost's price per view; the boost stops when its views have
-- used up the budget or its last day ends. Targeting needs the person's ad_targeting consent: without it they only get
-- boosts aimed at everyone. Nothing is paid yet (free at launch); the budget is still enforced.

-- Company posts ----------------------------------------------------------------------------------------------------

alter table public.posts add column company_id uuid references public.companies (id) on delete cascade;

-- A company's own posts, newest first (the dashboard's list).
create index posts_company_idx on public.posts (company_id, created_at desc, id desc) where company_id is not null;

grant insert (company_id) on public.posts to authenticated;

drop policy "People post as themselves" on public.posts;
create policy "People post as themselves, or for a company they work for" on public.posts for insert to authenticated
  with check (author_id = (select auth.uid()) and (company_id is null or private.company_role(company_id) is not null));

-- A company's post is for everyone, even when the staff member who wrote it has a private account.
drop policy "Signed-in people see posts that are not hidden, by people whose" on public.posts;
create policy "Signed-in people see posts that are not hidden, by people whose profile they can see" on public.posts
  for select to authenticated
  using (hidden_at is null and exists (
    select 1 from public.profiles p
    where p.id = posts.author_id and (not p.private_account or posts.company_id is not null or private.can_see_content(p.id))
  ));

-- Points are for a person's own posts; writing for an employer earns none.
drop trigger posts_award_points on public.posts;
create trigger posts_award_points after insert on public.posts
  for each row when (new.company_id is null) execute function private.points_for_post();

-- Boosts -----------------------------------------------------------------------------------------------------------

-- Interests a boost can aim at: 'locality:<name>', 'property_type:<type>' or 'hashtag:<tag>', in lower case (the
-- kinds and spelling of feed_interests).
create function private.boost_interests_are_valid(interests text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select cardinality(interests) <= 20
    and coalesce(bool_and(i = lower(i)
      and i ~ '^(locality:[^:,]{1,60}|property_type:(plot|villa|commercial|flat|house)|hashtag:[^:,# ]{1,50})$'), true)
  from unnest(interests) i;
$$;

create function private.boost_cities_are_valid(cities text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select cardinality(cities) <= 20 and coalesce(bool_and(c ~ '^[a-z][a-z_]{1,39}$'), true) from unnest(cities) c;
$$;

create table public.boosts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  post_id uuid not null references public.posts (id) on delete cascade,
  -- Who sees it. Empty lists mean everyone; level 1 is everyone.
  cities text[] not null default '{}' check (private.boost_cities_are_valid(cities)),
  min_level smallint not null default 1 check (min_level between 1 and 6),
  interests text[] not null default '{}' check (private.boost_interests_are_valid(interests)),
  -- Days in India time; it runs on both.
  starts_on date not null,
  ends_on date not null,
  budget_paise bigint not null check (budget_paise between 10000 and 100000000),
  -- Set by the server when the boost is made, so a later price change does not alter a boost already bought.
  view_price_paise integer not null default 10 check (view_price_paise > 0),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'stopped', 'finished')),
  review_note text check (char_length(review_note) <= 500),
  reviewed_by uuid references public.profiles (id) on delete set null,
  reviewed_at timestamptz,
  -- Kept by refresh_boost_counts() every few minutes, so neither the feed nor the dashboard counts rows live.
  view_count integer not null default 0,
  reach integer not null default 0,
  click_count integer not null default 0,
  lead_count integer not null default 0,
  created_by uuid default auth.uid() references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  check (ends_on >= starts_on and ends_on - starts_on < 90)
);

create index boosts_company_idx on public.boosts (company_id, created_at desc, id desc);
-- What the feed picks from, and the approvals queue.
create index boosts_running_idx on public.boosts (ends_on) where status = 'approved';
-- What the counts job reads: boosts that ran, including those stopped or finished lately.
create index boosts_counted_idx on public.boosts (ends_on) where status in ('approved', 'stopped', 'finished');
create index boosts_pending_idx on public.boosts (created_at, id) where status = 'pending';
-- For the daily limit, which counts a person's boosts by time.
create index boosts_created_by_idx on public.boosts (created_by, created_at desc);

-- One row per person a boost reached: views, and whether they tapped it or said they are interested (a lead).
create table public.boost_views (
  boost_id uuid not null references public.boosts (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  views integer not null default 1,
  last_seen_on date not null,
  clicked_at timestamptz,
  interested_at timestamptz,
  primary key (boost_id, user_id)
);

create index boost_views_leads_idx on public.boost_views (boost_id, interested_at desc, user_id desc) where interested_at is not null;
create index boost_views_user_idx on public.boost_views (user_id);

alter table public.boosts enable row level security;
alter table public.boost_views enable row level security;
revoke all on public.boosts, public.boost_views from anon, authenticated;
grant select on public.boosts, public.boost_views to authenticated;
grant insert (company_id, post_id, cities, min_level, interests, starts_on, ends_on, budget_paise) on public.boosts to authenticated;
grant update (status) on public.boosts to authenticated;

create policy "Company staff see their boosts; moderators see all" on public.boosts for select to authenticated
  using (private.company_role(company_id) is not null or (select private.staff_role()) in ('moderator', 'admin'));
create policy "Company staff boost their company's posts" on public.boosts for insert to authenticated
  with check (
    private.company_role(company_id) is not null
    and starts_on >= (now() at time zone 'Asia/Kolkata')::date
    and exists (select 1 from public.posts p where p.id = boosts.post_id and p.company_id = boosts.company_id and p.hidden_at is null)
  );
-- Staff can only stop a boost; approving is review_boost()'s job.
create policy "Company staff stop their boosts" on public.boosts for update to authenticated
  using (private.company_role(company_id) is not null and status in ('pending', 'approved'))
  with check (status = 'stopped');

create policy "People see their own ad views" on public.boost_views for select to authenticated
  using (user_id = (select auth.uid()));

create trigger boosts_rate_limit before insert on public.boosts
  for each row execute function private.enforce_rate_limit('created_by', '20', '1 day');

-- Approve or reject a waiting boost. Rejecting needs a note, which the company sees. Nobody reviews their own
-- company's boost.
create function public.review_boost(boost uuid, approve boolean, note text default null)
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
  if private.company_role((select b.company_id from public.boosts b where b.id = boost)) is not null then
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

-- The boosted post for the signed-in person's next Home feed page, if any, counted as one view.
create function public.sponsored_post()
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

-- The person tapped the boosted post's company. Counts once, and only for a boost they were shown.
create function public.record_boost_click(boost uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.boost_views set clicked_at = now()
  where boost_id = boost and user_id = (select auth.uid()) and clicked_at is null;
$$;

-- "I'm interested": the person agrees that the company sees their name and city and may send them a contact request.
-- Taking it back (Undo) removes them from the company's list.
create function public.set_boost_interest(boost uuid, interested boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.boost_views
  set interested_at = case when interested then coalesce(interested_at, now()) end,
      clicked_at = coalesce(clicked_at, now())
  where boost_id = boost and user_id = auth.uid();
  if not found then
    raise exception 'boost_not_found';
  end if;
end;
$$;

-- The people who said they are interested in one of the company's boosts, newest first, 20 at a time. Only for the
-- company's staff, and only people whose account is live.
create function public.boost_leads(boost uuid, before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, city text, interested_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if private.company_role((select b.company_id from public.boosts b where b.id = boost)) is null then
    raise exception 'not_company_staff' using errcode = '42501';
  end if;
  return query
    select p.id, p.full_name, p.city, v.interested_at
    from public.boost_views v
    join public.profiles p on p.id = v.user_id and p.deleted_at is null and p.suspended_at is null
    where v.boost_id = boost and v.interested_at is not null
      and (before_at is null or (v.interested_at, v.user_id) < (before_at, before_id))
    order by v.interested_at desc, v.user_id desc
    limit 20;
end;
$$;

-- Every few minutes: the counts each boost shows, then boosts whose budget or days ran out are finished. A boost can
-- go a few views over its budget in between; it is charged at most its budget.
-- ponytail: recounts each recent boost's rows; keep per-day counts instead once boosts reach millions of views.
create function private.refresh_boost_counts()
returns void
language sql
security definer
set search_path = ''
as $$
  update public.boosts b
  set view_count = s.views, reach = s.reach, click_count = s.clicks, lead_count = s.leads
  from (
    select v.boost_id, sum(v.views)::integer as views, count(*)::integer as reach,
           count(v.clicked_at)::integer as clicks, count(v.interested_at)::integer as leads
    from public.boost_views v
    join public.boosts recent on recent.id = v.boost_id
    where recent.status in ('approved', 'stopped', 'finished')
      and recent.ends_on >= (now() at time zone 'Asia/Kolkata')::date - 7
    group by v.boost_id
  ) s
  where b.id = s.boost_id
    and (b.view_count, b.reach, b.click_count, b.lead_count) is distinct from (s.views, s.reach, s.clicks, s.leads);

  update public.boosts set status = 'finished'
  where status = 'approved'
    and (ends_on < (now() at time zone 'Asia/Kolkata')::date or view_count::bigint * view_price_paise >= budget_paise);
$$;

select cron.schedule('refresh-boost-counts', '*/5 * * * *', $$select private.refresh_boost_counts()$$);

revoke execute on function public.review_boost (uuid, boolean, text), public.sponsored_post (),
  public.record_boost_click (uuid), public.set_boost_interest (uuid, boolean),
  public.boost_leads (uuid, timestamptz, uuid) from public, anon;
grant execute on function public.review_boost (uuid, boolean, text), public.sponsored_post (),
  public.record_boost_click (uuid), public.set_boost_interest (uuid, boolean),
  public.boost_leads (uuid, timestamptz, uuid) to authenticated;
revoke execute on function private.refresh_boost_counts () from public;

-- Contact requests: a company may also write to someone who said they are interested in one of its boosts, even if
-- they did not let companies find them. Unchanged apart from that.
create or replace function public.send_contact_request(company uuid, person uuid, message text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  request uuid;
  month_start timestamptz := date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
begin
  if private.company_role(company) is null then
    raise exception 'not_company_staff' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profiles p where p.id = person and p.deleted_at is null and p.suspended_at is null)
    or not (private.has_consent(person, 'recruiter_visibility') or exists (
      select 1 from public.boost_views v join public.boosts b on b.id = v.boost_id
      where b.company_id = company and v.user_id = person and v.interested_at is not null)) then
    raise exception 'person_not_found';
  end if;
  -- One company's requests are counted one at a time, so parallel sends cannot pass the cap together.
  perform pg_advisory_xact_lock(hashtext('contact-requests:' || company::text));
  if (select count(*) from public.contact_requests r where r.company_id = company and r.created_at >= month_start) >= 30 then
    raise exception 'monthly_limit';
  end if;
  if exists (select 1 from public.contact_requests r
             where r.company_id = company and r.person_id = person and r.status in ('pending', 'declined')) then
    raise exception 'request_open';
  end if;
  insert into public.contact_requests (company_id, person_id, sent_by, message)
    values (company, person, me, btrim(message)) returning id into request;
  perform private.notify(person, 'contact_request', jsonb_build_object('company_id', company), me, request);
  return request;
end;
$$;

-- The data export adds the ads a person was shown and their team links. Unchanged apart from those two lists.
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
