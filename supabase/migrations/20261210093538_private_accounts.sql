-- Private accounts and follow requests (2026-12-10), as on Instagram (decision recorded in docs/adr/0003).
--
-- Anyone can make their account private. Then only they, the people they approved as followers and their accepted
-- connections see their posts (with photos, comments and hashtags), tours, portfolio and follower lists; everyone
-- still sees their name, photo, city, company and verified tick, so they can be found and asked. Stories and Bytes
-- were already for followers only. Accounts are public by default; going private keeps current followers; going
-- public again approves every waiting request.
--
-- Following a private account sends a follow request instead; the person approves or declines it. Notifications:
-- "started following you" (a public account, or a connection following directly), "wants to follow you" (a
-- request) and "accepted your follow request".

alter table public.profiles add column private_account boolean not null default false;
grant select (private_account), update (private_account) on public.profiles to authenticated;

-- Whether the signed-in person may see this author's content: their own, a public account's, or a private one they
-- follow (approved) or are connected to.
create function private.can_see_content(author uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select author = (select auth.uid())
    or not coalesce((select p.private_account from public.profiles p where p.id = author), false)
    or exists (select 1 from public.follows f where f.follower_id = (select auth.uid()) and f.followee_id = author)
    or private.are_connected((select auth.uid()), author)
$$;
revoke execute on function private.can_see_content (uuid) from public;
grant execute on function private.can_see_content (uuid) to authenticated;

-------------------------------------------------------------------------------
-- Follow requests
-------------------------------------------------------------------------------

create table public.follow_requests (
  requester_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  target_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (requester_id, target_id),
  check (requester_id <> target_id)
);
-- The person's waiting requests, newest first.
create index follow_requests_target_idx on public.follow_requests (target_id, created_at desc);

alter table public.follow_requests enable row level security;
revoke all on public.follow_requests from anon, authenticated;
grant select, delete on public.follow_requests to authenticated;
create policy "People see the follow requests they sent and the ones sent to them"
  on public.follow_requests for select to authenticated
  using ((select auth.uid()) in (requester_id, target_id));
create policy "People withdraw their requests and decline the ones sent to them"
  on public.follow_requests for delete to authenticated
  using ((select auth.uid()) in (requester_id, target_id));
create trigger follow_requests_rate_limit before insert on public.follow_requests
  for each row execute function private.enforce_rate_limit('requester_id', '200', '1 day');

-- Following a private account goes through follow_person(), never a direct insert (connections excepted).
drop policy "People follow others they can see, as themselves" on public.follows;
create policy "People follow public accounts they can see, and connections, as themselves"
  on public.follows for insert to authenticated
  with check (follower_id = (select auth.uid()) and exists (
    select 1 from public.profiles p
    where p.id = followee_id and (not p.private_account or private.are_connected((select auth.uid()), p.id))));

-- Follows the person, or asks to when their account is private: 'following' or 'requested'. Repeats change nothing.
create function public.follow_person(person uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  target public.profiles;
begin
  select * into target from public.profiles p where p.id = person and p.deleted_at is null and p.suspended_at is null;
  if target.id is null or person = me then
    raise exception 'person_not_found';
  end if;
  if exists (select 1 from public.follows f where f.follower_id = me and f.followee_id = person) then
    return 'following';
  end if;
  if target.private_account and not private.are_connected(me, person) then
    insert into public.follow_requests (requester_id, target_id) values (me, person) on conflict do nothing;
    return 'requested';
  end if;
  insert into public.follows (follower_id, followee_id) values (me, person) on conflict do nothing;
  return 'following';
end;
$$;

-- Approves a waiting request: the requester now follows me.
create function public.approve_follow_request(requester uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if not exists (select 1 from public.follow_requests r where r.requester_id = requester and r.target_id = me) then
    raise exception 'request_not_found';
  end if;
  -- The request is still there while the follow is saved, so the follow trigger says "accepted", not "followed".
  insert into public.follows (follower_id, followee_id) values (requester, me) on conflict do nothing;
  delete from public.follow_requests r where r.requester_id = requester and r.target_id = me;
end;
$$;

-- My waiting requests, newest first, 20 at a time.
create function public.my_follow_requests(before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, avatar_path text, city text, requested_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.full_name, p.avatar_path, p.city, r.created_at
  from public.follow_requests r
  join public.profiles p on p.id = r.requester_id and p.deleted_at is null and p.suspended_at is null
  where r.target_id = (select auth.uid())
    and (before_at is null or (r.created_at, p.id) < (before_at, before_id))
  order by r.created_at desc, p.id desc
  limit 20;
$$;

-- What the reader's Follow button shows for a person: 'following', 'requested' or 'none'.
create function public.follow_status(person uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (select 1 from public.follows f where f.follower_id = (select auth.uid()) and f.followee_id = person) then 'following'
    when exists (select 1 from public.follow_requests r where r.requester_id = (select auth.uid()) and r.target_id = person) then 'requested'
    else 'none' end
$$;

-- Whether the reader sees this person's posts, portfolio, tours and follower lists: the app's lock shows when not.
create function public.can_see_content(person uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_see_content(person)
$$;

revoke execute on function public.follow_person (uuid), public.approve_follow_request (uuid),
  public.my_follow_requests (timestamptz, uuid), public.follow_status (uuid), public.can_see_content (uuid) from public, anon;
grant execute on function public.follow_person (uuid), public.approve_follow_request (uuid),
  public.my_follow_requests (timestamptz, uuid), public.follow_status (uuid), public.can_see_content (uuid) to authenticated;

-- Going public approves everyone waiting.
create function private.approve_requests_on_going_public()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.follows (follower_id, followee_id)
  select r.requester_id, r.target_id from public.follow_requests r where r.target_id = new.id
  on conflict do nothing;
  delete from public.follow_requests r where r.target_id = new.id;
  return new;
end;
$$;
create trigger profiles_going_public after update of private_account on public.profiles
  for each row when (old.private_account and not new.private_account)
  execute function private.approve_requests_on_going_public();

-------------------------------------------------------------------------------
-- Notifications
-------------------------------------------------------------------------------

create function private.notify_followed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.follow_requests r where r.requester_id = new.follower_id and r.target_id = new.followee_id) then
    perform private.notify(new.follower_id, 'follow_accepted', actor_id => new.followee_id);
  else
    perform private.notify(new.followee_id, 'new_follower', actor_id => new.follower_id);
  end if;
  return new;
end;
$$;
create trigger follows_notify after insert on public.follows
  for each row execute function private.notify_followed();

create function private.notify_follow_requested()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify(new.target_id, 'follow_requested', actor_id => new.requester_id);
  return new;
end;
$$;
create trigger follow_requests_notify after insert on public.follow_requests
  for each row execute function private.notify_follow_requested();

-------------------------------------------------------------------------------
-- Who sees what: tables
-------------------------------------------------------------------------------

drop policy "Signed-in people see posts that are not hidden, by people whose profile they can see" on public.posts;
create policy "Signed-in people see posts that are not hidden, by people whose content they can see"
  on public.posts for select to authenticated
  using (hidden_at is null and exists (select 1 from public.profiles p where p.id = posts.author_id
                                       and (not p.private_account or private.can_see_content(p.id))));
-- Public authors, nearly everyone, are settled by the profile row already read, without the function call.
-- Comments, hashtags and saves read posts through the rule above, so they follow it.

drop policy "Signed-in people see portfolios of profiles they can see" on public.portfolio_items;
create policy "Signed-in people see portfolios of people whose content they can see"
  on public.portfolio_items for select to authenticated
  using (exists (select 1 from public.profiles p where p.id = portfolio_items.user_id
                 and (not p.private_account or private.can_see_content(p.id))));

drop policy "Signed-in people see tours by people they can see" on public.tours;
create policy "Signed-in people see tours by people whose content they can see"
  on public.tours for select to authenticated
  using (exists (select 1 from public.profiles p where p.id = tours.author_id
                 and (not p.private_account or private.can_see_content(p.id))));

-------------------------------------------------------------------------------
-- Who sees what: server functions that skip the table rules
-------------------------------------------------------------------------------

create or replace function public.follow_list(person uuid, followers boolean, before_at timestamptz default null, before_id uuid default null)
returns table (person_id uuid, full_name text, avatar_path text, city text, company_name text, followed_at timestamptz,
  followed_by_me boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- A private account's lists only for its approved followers and connections, as on Instagram; counts stay public.
  if not exists (select 1 from public.profiles t where t.id = person and t.deleted_at is null and t.suspended_at is null)
     or not private.can_see_content(person) then
    return;
  end if;
  if followers then
    return query
      select p.id, p.full_name, p.avatar_path, p.city, p.company_name, f.created_at,
        exists (select 1 from public.follows m where m.follower_id = (select auth.uid()) and m.followee_id = p.id)
      from public.follows f
      join public.profiles p on p.id = f.follower_id and p.deleted_at is null and p.suspended_at is null
      where f.followee_id = person
        and (before_at is null or (f.created_at, p.id) < (before_at, before_id))
      order by f.created_at desc, p.id desc
      limit 20;
  else
    return query
      select p.id, p.full_name, p.avatar_path, p.city, p.company_name, f.created_at,
        exists (select 1 from public.follows m where m.follower_id = (select auth.uid()) and m.followee_id = p.id)
      from public.follows f
      join public.profiles p on p.id = f.followee_id and p.deleted_at is null and p.suspended_at is null
      where f.follower_id = person
        and (before_at is null or (f.created_at, p.id) < (before_at, before_id))
      order by f.created_at desc, p.id desc
      limit 20;
  end if;
end;
$$;

create or replace function public.search_everything(query text)
returns table (kind text, id text, title text, detail text, city text, amount integer, photo_path text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  needle text := lower(btrim(query));
  typed_tag text := ltrim(lower(btrim(query)), '#');
  pattern text;
  starts text;
  tag_pattern text;
begin
  if (select auth.uid()) is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if needle is null or char_length(needle) < 3 or char_length(needle) > 60 or char_length(typed_tag) < 1 then
    return;
  end if;
  -- What was typed is matched as plain text: %, _ and \ are not wildcards.
  pattern := '%' || replace(replace(replace(needle, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  starts := substr(pattern, 2);
  tag_pattern := '%' || replace(replace(replace(typed_tag, '\', '\\'), '%', '\%'), '_', '\_') || '%';

  return query
    (select 'person', p.id::text, p.full_name, coalesce(p.headline, p.company_name), p.city, null::integer, p.avatar_path
     from public.profiles p
     where lower(p.full_name) like pattern and p.deleted_at is null and p.suspended_at is null
     order by lower(p.full_name) like starts desc, p.full_name, p.id
     limit 5)
    union all
    (select 'company', c.id::text, c.name, null, c.city, c.follower_count, c.logo_path
     from public.companies c
     where lower(c.name) like pattern
     order by lower(c.name) like starts desc, c.follower_count desc, c.id
     limit 5)
    union all
    (select 'community', g.id::text, g.name, null, g.city, g.member_count, null
     from public.community_groups g
     where lower(g.name) like pattern
     order by lower(g.name) like starts desc, g.member_count desc, g.id
     limit 5)
    union all
    -- The tag exactly as typed, if a post others can see uses it, then trending tags that contain it.
    (select distinct on (t.tag) 'hashtag', t.tag, t.tag, null::text, null::text, null::integer, null::text
     from (
       (select h.tag
        from public.post_hashtags h
        join public.posts hp on hp.id = h.post_id
        where h.tag = typed_tag and hp.hidden_at is null and private.is_active_account(hp.author_id) and private.can_see_content(hp.author_id)
        limit 1)
       union all
       select tr.tag from public.trending_hashtags tr where tr.tag like tag_pattern
     ) as t
     order by t.tag
     limit 5)
    union all
    (select 'question', q.id::text, q.title, q.topic, null, q.answer_count, null
     from public.questions q
     where lower(q.title) like pattern and q.hidden_at is null and private.is_active_account(q.author_id)
     order by q.upvote_count desc, q.created_at desc, q.id
     limit 5)
    union all
    (select 'post', po.id::text, po.body, null, po.city, po.like_count, null
     from public.posts po
     where lower(po.body) like pattern and po.hidden_at is null and po.body is not null and private.is_active_account(po.author_id)
       and private.can_see_content(po.author_id)
     order by po.created_at desc, po.id
     limit 5);
end;
$$;


create or replace function public.ranked_feed(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
returns table (post_id uuid, score numeric, scored_as_of timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  my_city text;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return; -- not signed in, or no live profile
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    return query
      select p.id, floor(extract(epoch from p.created_at) * 1000), as_of
      from public.posts p
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      where p.created_at <= as_of and p.hidden_at is null and (not author.private_account or private.can_see_content(author.id))
        -- The extra bound lets the index scan start at the cursor's millisecond.
        and (after_score is null or p.created_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
        and (after_score is null or (floor(extract(epoch from p.created_at) * 1000), p.id) < (after_score, after_id))
      order by floor(extract(epoch from p.created_at) * 1000) desc, p.id desc
      limit 10;
    return;
  end if;

  return query
    with network as (
      select case when c.requester_id = me then c.addressee_id else c.requester_id end as person, 1.5 as boost
      from public.connections c
      where me in (c.requester_id, c.addressee_id) and c.status = 'accepted'
      union all
      select f.followee_id, 1.0 from public.follows f where f.follower_id = me
    ),
    boosts as (
      select person, sum(boost) as boost from network group by person
    ),
    mine as (
      select i.kind, i.subject, i.score from public.feed_interests i where i.user_id = me
    ),
    peers as (
      select pp.subject_id, pp.pull from private.peer_picks(me, 'post', as_of) pp
    ),
    candidates as (
      (select p.id from public.posts p join boosts b on b.person = p.author_id
       where p.created_at <= as_of and p.created_at > as_of - interval '7 days'
       order by p.created_at desc limit 500)
      union
      (select p.id from public.posts p
       join (select m.subject::uuid as author_id from mine m where m.kind = 'author' and m.score > 0
             order by m.score desc limit 50) a using (author_id)
       where p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by p.created_at desc limit 300)
      union
      (select h.post_id from public.post_hashtags h
       join (select m.subject as tag from mine m where m.kind = 'hashtag' and m.score > 0
             order by m.score desc limit 20) t using (tag)
       where h.post_created_at <= as_of and h.post_created_at > as_of - interval '7 days'
       order by h.post_created_at desc limit 300)
      union
      (select p.id from peers pk join public.posts p on p.id = pk.subject_id
       where p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by pk.pull desc limit 200)
      union
      (select p.id from public.posts p
       where p.city = my_city and p.created_at <= as_of and p.created_at > as_of - interval '3 days'
       order by p.created_at desc limit 300)
      union
      (select p.id from public.posts p where p.created_at <= as_of order by p.created_at desc, p.id desc limit 200)
    ),
    seen as (
      select recent.subject_id as id, case when bool_or(recent.name = 'view') then 2 else 3 end as penalty
      from (
        select e.subject_id, e.name from public.events e
        where e.user_id = me and e.occurred_at <= as_of and e.occurred_at > as_of - interval '3 days'
          and e.subject_type = 'post' and e.name in ('view', 'skip')
        order by e.occurred_at desc limit 1000
      ) recent
      group by recent.subject_id
    ),
    not_interested as (
      select e.subject_id as id from public.events e
      where e.user_id = me and e.name = 'hide' and e.subject_type = 'post' and e.occurred_at > now() - interval '60 days'
      order by e.occurred_at desc limit 500
    ),
    -- Per post: its interest points (a kind with several tags, like hashtags, counts their average) and whether
    -- any tag beyond format and language, which nearly every post shares, is one I have met.
    interest as (
      select per_kind.id, sum(private.tag_weight(per_kind.kind) * per_kind.points) as points,
             bool_or(per_kind.kind not in ('format', 'language')) as known
      from (
        select c.id, tag.kind, avg(private.interest_points(m.score)) as points
        from candidates c
        join public.posts p on p.id = c.id
        cross join lateral private.post_tags(p) tag
        join mine m on m.kind = tag.kind and m.subject = tag.subject
        group by c.id, tag.kind
      ) per_kind
      group by per_kind.id
    ),
    base as (
      select p.id, p.author_id,
        coalesce(i.points, 0)
          + case when p.city = my_city then 0.5 else 0 end
          + coalesce(b.boost, 0)
          + least(2, 4.0 * (p.like_count + 2 * p.comment_count) / (coalesce(vc.views, 0) + 20))
          + least(2, coalesce(pk.pull, 0))
          + case when not coalesce(i.known, false) and private.explore_pick(me, p.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join interest i on i.id = p.id
      left join peers pk on pk.subject_id = p.id
      left join public.view_counts vc on vc.subject_type = 'post' and vc.subject_id = p.id
      left join seen s on s.id = p.id
      where not exists (select 1 from not_interested n where n.id = p.id)
        -- A private account's posts only for me, its followers and connections: exactly the people in boosts.
        and (not author.private_account or author.id = me or b.person is not null)
    ),
    scored as (
      select b.id,
        (b.score - 3 * greatest(0, row_number() over (partition by b.author_id order by b.score desc, b.id desc) - 2))::numeric(20, 9) as score
      from base b
    )
    select s.id, s.score, as_of from scored s
    where after_score is null or (s.score, s.id) < (after_score, after_id)
    order by s.score desc, s.id desc
    limit 10;
end;
$$;


create or replace function public.ranked_tours(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
returns table (tour_id uuid, score numeric, scored_as_of timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  my_city text;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return;
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    return query
      select t.id, floor(extract(epoch from t.created_at) * 1000), as_of
      from public.tours t
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      where t.created_at <= as_of and (not author.private_account or private.can_see_content(author.id))
        and (after_score is null or (floor(extract(epoch from t.created_at) * 1000), t.id) < (after_score, after_id))
      order by floor(extract(epoch from t.created_at) * 1000) desc, t.id desc
      limit 5;
    return;
  end if;

  return query
    with network as (
      select case when c.requester_id = me then c.addressee_id else c.requester_id end as person, 1.5 as boost
      from public.connections c
      where me in (c.requester_id, c.addressee_id) and c.status = 'accepted'
      union all
      select f.followee_id, 1.0 from public.follows f where f.follower_id = me
    ),
    boosts as (
      select person, sum(boost) as boost from network group by person
    ),
    peers as (
      select pp.subject_id, pp.pull from private.peer_picks(me, 'tour', as_of) pp
    ),
    candidates as (
      (select t.id from public.tours t where t.created_at <= as_of order by t.created_at desc, t.id desc limit 300)
      union
      (select t.id from peers pk join public.tours t on t.id = pk.subject_id where t.created_at <= as_of
       order by pk.pull desc limit 100)
    ),
    seen as (
      select recent.subject_id as id, case when bool_or(recent.name = 'view') then 2 else 3 end as penalty
      from (
        select e.subject_id, e.name from public.events e
        where e.user_id = me and e.occurred_at <= as_of and e.occurred_at > as_of - interval '3 days'
          and e.subject_type = 'tour' and e.name in ('view', 'skip')
        order by e.occurred_at desc limit 1000
      ) recent
      group by recent.subject_id
    ),
    interest as (
      select per_kind.id, sum(private.tag_weight(per_kind.kind) * per_kind.points) as points,
             bool_or(per_kind.kind <> 'language') as known
      from (
        select c.id, tag.kind, avg(private.interest_points(i.score)) as points
        from candidates c
        join public.tours t on t.id = c.id
        cross join lateral private.tour_tags(t) tag
        join public.feed_interests i on i.user_id = me and i.kind = tag.kind and i.subject = tag.subject
        group by c.id, tag.kind
      ) per_kind
      group by per_kind.id
    ),
    base as (
      select t.id, t.author_id,
        coalesce(i.points, 0)
          + case when author.city = my_city then 0.5 else 0 end
          + coalesce(b.boost, 0)
          + 2.0 * coalesce(vc.views, 0) / (coalesce(vc.views, 0) + coalesce(vc.skips, 0) + 5)
          + least(2, coalesce(pk.pull, 0))
          + case when not coalesce(i.known, false) and private.explore_pick(me, t.id, as_of::date) then 2 else 0 end
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join interest i on i.id = t.id
      left join peers pk on pk.subject_id = t.id
      left join public.view_counts vc on vc.subject_type = 'tour' and vc.subject_id = t.id
      left join seen s on s.id = t.id
      where not author.private_account or author.id = me or b.person is not null
    ),
    scored as (
      select b.id,
        (b.score - 3 * greatest(0, row_number() over (partition by b.author_id order by b.score desc, b.id desc) - 2))::numeric(20, 9) as score
      from base b
    )
    select s.id, s.score, as_of from scored s
    where after_score is null or (s.score, s.id) < (after_score, after_id)
    order by s.score desc, s.id desc
    limit 5;
end;
$$;

-------------------------------------------------------------------------------
-- Download my data: the follow requests a person sent are their data too.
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
