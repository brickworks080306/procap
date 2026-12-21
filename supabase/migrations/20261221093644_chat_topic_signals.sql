-- Chat topic signals (ADR 0021). For people who turned on the chat-analysis consent, an hourly job reads the messages
-- they send and counts the topics in them, per day: the localities people post about, the property type and the
-- price band (the same word rules that read posts, so no AI and nothing leaves the database). Only these known tags
-- are kept, never chat text. A person's topics count toward their own Home feed (with the personalised-feed consent
-- too), like a view would; nobody else, staff and companies included, can read them. Messages sent to the person are
-- never read for them: only their own words count. Turning the consent off deletes their topics at once; topics older
-- than 60 days are deleted.

create table private.chat_topics (
  user_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  kind text not null check (kind in ('locality', 'property_type', 'price_band')),
  subject text not null check (char_length(subject) between 1 and 80),
  mentions integer not null check (mentions > 0),
  primary key (user_id, day, kind, subject)
);
alter table private.chat_topics enable row level security;
revoke all on private.chat_topics from public, anon, authenticated;

-- How far the job has read; it starts at this migration, so earlier chats are never analysed.
create table private.chat_topics_read_until (
  only_row boolean primary key default true check (only_row),
  read_until timestamptz not null
);
alter table private.chat_topics_read_until enable row level security;
revoke all on private.chat_topics_read_until from public, anon, authenticated;
insert into private.chat_topics_read_until (read_until) values (now());

-- The price band a text names, in lakh or crore, English or Hindi ("45 lakh", "1.2 cr", "45 लाख"); the first wins.
create function private.text_price_band(body text)
returns text
language sql
immutable
set search_path = ''
as $$
  select private.price_band((m[1]::numeric * case when m[2] ~* '^(cr|करोड़)' then 10000000 else 100000 end * 100)::bigint)
  from regexp_match(body, '(?:^|[^0-9.])([0-9]{1,5}(?:\.[0-9]{1,2})?) ?(lakhs?|lacs?|lac|l|crores?|cr|लाख|करोड़)(?![[:alpha:]])', 'i') m
$$;
revoke execute on function private.text_price_band (text) from public;

-- Hourly: tags the messages sent since the last run (up to a minute ago, so slow sends are not missed) by people with
-- the chat-analysis consent. Localities are those posts and tours named in the last 90 days.
create function private.tag_chat_topics()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  read_from timestamptz;
  read_to timestamptz := now() - interval '1 minute';
begin
  delete from private.chat_topics where day < current_date - 60;
  select r.read_until into read_from from private.chat_topics_read_until r for update;
  if read_from >= read_to then return; end if;

  with places as (
    select distinct lower(btrim(l.locality)) as name
    from (select p.locality from public.posts p where p.locality is not null and p.created_at > now() - interval '90 days'
          union all
          select t.locality from public.tours t where t.locality is not null and t.created_at > now() - interval '90 days') l
    where char_length(btrim(l.locality)) >= 3
  ),
  window_messages as (
    select m.sender_id, (m.created_at at time zone 'UTC')::date as day, lower(m.body) as body
    from public.messages m
    where m.created_at >= read_from and m.created_at < read_to
  ),
  consenting as (
    select s.sender_id from (select distinct w.sender_id from window_messages w) s
    where private.has_consent(s.sender_id, 'chat_analysis')
  ),
  sent as (select w.* from window_messages w join consenting using (sender_id)),
  found as (
    select s.sender_id, s.day, 'property_type' as kind, private.property_type(s.body) as subject from sent s
    union all
    select s.sender_id, s.day, 'price_band', private.text_price_band(s.body) from sent s
    union all
    -- A whole-word match, the place name's own punctuation taken literally.
    select s.sender_id, s.day, 'locality', p.name
    from sent s join places p
      on s.body ~ ('(^|[^[:alnum:]])' || regexp_replace(p.name, '([^[:alnum:][:space:]])', '\\\1', 'g') || '($|[^[:alnum:]])')
  )
  insert into private.chat_topics (user_id, day, kind, subject, mentions)
  select f.sender_id, f.day, f.kind, left(f.subject, 80), count(*)
  from found f where f.subject is not null
  group by f.sender_id, f.day, f.kind, left(f.subject, 80)
  on conflict (user_id, day, kind, subject) do update set mentions = private.chat_topics.mentions + excluded.mentions;

  update private.chat_topics_read_until set read_until = read_to;
end;
$$;
revoke execute on function private.tag_chat_topics () from public;
select cron.schedule('tag-chat-topics', '20 * * * *', $$select private.tag_chat_topics()$$);

-- Turning the chat-analysis consent off deletes the person's topics at once.
create function private.forget_chat_topics_without_consent()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.kind = 'chat_analysis' and not new.granted then
    delete from private.chat_topics where user_id = new.user_id;
  end if;
  return null;
end;
$$;
revoke execute on function private.forget_chat_topics_without_consent () from public;
create trigger consents_forget_chat_topics after insert on public.consents
  for each row execute function private.forget_chat_topics_without_consent();

-- The feed signals as in 20261210064501_interest_first_ranking.sql, plus chat topics: a mention counts +2 (at most 3
-- a day per topic, so repeating a word does not flood the feed), fading by half every 14 days, only for people with
-- both the chat-analysis and the personalised-feed consent.
create or replace function private.refresh_feed_signals()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.view_counts;
  insert into public.view_counts (subject_type, subject_id, views, skips)
  select e.subject_type, e.subject_id,
         count(distinct e.user_id) filter (where e.name = 'view'),
         count(distinct e.user_id) filter (where e.name = 'skip')
  from public.events e
  where e.occurred_at > now() - interval '30 days'
    and e.subject_type in ('post', 'tour') and e.name in ('view', 'skip') and e.subject_id is not null
  group by e.subject_type, e.subject_id;

  delete from public.feed_interests;
  with signals as (
    select e.user_id, e.subject_type, e.subject_id, e.occurred_at, e.name,
           -- Clients write properties, so only a number is read, and never below zero.
           case when jsonb_typeof(e.properties -> 'dwell_ms') = 'number'
                then greatest(0, (e.properties ->> 'dwell_ms')::numeric) end as dwell_ms,
           case e.name when 'view' then 1.0 when 'skip' then -1.0 when 'share' then 5.0 else -8.0 end as weight
    from public.events e
    where e.occurred_at > now() - interval '60 days'
      and e.subject_type in ('post', 'tour') and e.name in ('view', 'skip', 'share', 'hide') and e.subject_id is not null
    union all
    select l.user_id, 'post', l.post_id, l.created_at, 'like', null, 3.0
    from public.post_likes l where l.created_at > now() - interval '60 days'
    union all
    select s.user_id, 'post', s.post_id, s.created_at, 'save', null, 3.0
    from public.saved_posts s where s.created_at > now() - interval '60 days'
    union all
    select c.author_id, 'post', c.post_id, c.created_at, 'comment', null, 4.0
    from public.post_comments c where c.created_at > now() - interval '60 days'
  ),
  consenting as (
    select person.user_id from (select distinct user_id from signals) person
    where private.has_consent(person.user_id, 'personalised_feed')
  ),
  -- Halved for every 14 days of age.
  faded as (
    select s.*, s.weight * power(0.5, extract(epoch from now() - s.occurred_at) / 1209600.0) as points
    from signals s join consenting using (user_id)
  ),
  chat_people as (
    select c.user_id from (select distinct t.user_id from private.chat_topics t) c
    where private.has_consent(c.user_id, 'chat_analysis') and private.has_consent(c.user_id, 'personalised_feed')
  ),
  tagged as (
    select c.user_id, c.kind, c.subject,
           2.0 * least(c.mentions, 3) * power(0.5, (current_date - c.day) / 14.0) as points
    from private.chat_topics c join chat_people using (user_id)
    where c.day > current_date - 60
    union all
    select f.user_id, tag.kind, tag.subject, f.points
    from faded f
    join public.posts p on f.subject_type = 'post' and p.id = f.subject_id
    cross join lateral private.post_tags(p) tag
    union all
    select f.user_id, tag.kind, tag.subject,
           -- A tour watched to the end counts once more, watched again up to twice more.
           f.points * case when f.name = 'view' and t.duration_ms is not null
                           then 1 + least(2, coalesce(f.dwell_ms, 0) / t.duration_ms) else 1 end
    from faded f
    join public.tours t on f.subject_type = 'tour' and t.id = f.subject_id
    cross join lateral private.tour_tags(t) tag
  )
  insert into public.feed_interests (user_id, kind, subject, score)
  select user_id, kind, subject, sum(points)
  from tagged
  where not (kind = 'author' and subject = user_id::text)
  group by user_id, kind, subject;
end;
$$;

-- The data export includes the person's chat topics. Otherwise as in 20261219062550_company_associates.sql.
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

