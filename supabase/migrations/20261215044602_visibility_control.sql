-- Visibility control (docs/plans/visibility-control-plan.md): admins and moderators give a person, company, team or
-- community group a level from 1 to 5 (default 3). Each level moves the posts and tours it covers a day up or down
-- in the Home feed and Tours, and doubles or halves a group's weight on the Groups page. Levels sit in private
-- tables: nobody in the app can read them.

-------------------------------------------------------------------------------
-- Levels and their log
-------------------------------------------------------------------------------
-- Only levels other than 3: going back to 3 deletes the row.
create table private.visibility_levels (
  kind text not null check (kind in ('person', 'company', 'team', 'group')),
  subject_id uuid not null,
  level smallint not null check (level between 1 and 5 and level <> 3),
  set_by uuid references public.profiles (id) on delete set null,
  set_at timestamptz not null default now(),
  primary key (kind, subject_id)
);
-- The admin list, latest change first.
create index visibility_levels_page_idx on private.visibility_levels (kind, set_at desc, subject_id desc);

-- Every change, kept for good (data is never deleted on a timer).
create table private.visibility_log (
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('person', 'company', 'team', 'group')),
  subject_id uuid not null,
  old_level smallint not null check (old_level between 1 and 5),
  new_level smallint not null check (new_level between 1 and 5),
  reason text not null check (char_length(reason) between 3 and 300),
  changed_by uuid references public.profiles (id) on delete set null,
  changed_at timestamptz not null default now()
);
create index visibility_log_subject_idx on private.visibility_log (kind, subject_id, id desc);

-- The level of each person's own posts and tours: their own level, else the nearest team leader's above them.
-- Worked out by refresh_visibility() so the feeds never walk the team tree.
create table private.author_levels (
  person_id uuid primary key references public.profiles (id) on delete cascade,
  level smallint not null check (level between 1 and 5 and level <> 3)
);

-- Posts and tours not at Level 3, with the time they rank at in the newest-first feeds: a day per level.
create table private.post_levels (
  post_id uuid primary key references public.posts (id) on delete cascade,
  level smallint not null check (level between 1 and 5 and level <> 3),
  ranked_at timestamptz not null
);
create index post_levels_ranked_idx on private.post_levels (ranked_at desc, post_id desc);

create table private.tour_levels (
  tour_id uuid primary key references public.tours (id) on delete cascade,
  level smallint not null check (level between 1 and 5 and level <> 3),
  ranked_at timestamptz not null
);
create index tour_levels_ranked_idx on private.tour_levels (ranked_at desc, tour_id desc);

alter table private.visibility_levels enable row level security;
alter table private.visibility_log enable row level security;
alter table private.author_levels enable row level security;
alter table private.post_levels enable row level security;
alter table private.tour_levels enable row level security;
revoke all on private.visibility_levels, private.visibility_log, private.author_levels, private.post_levels,
  private.tour_levels from public, anon, authenticated;

-------------------------------------------------------------------------------
-- Working out levels
-------------------------------------------------------------------------------
-- A person's own level, else the level of the nearest leader above them with a team level.
create view private.wanted_author_levels as
with recursive below as (
  select l.member_id as person, v.level, 1 as depth
  from private.visibility_levels v
  join public.team_links l on l.leader_id = v.subject_id and l.accepted_at is not null
  where v.kind = 'team'
  union all
  select l.member_id, b.level, b.depth + 1
  from below b
  join public.team_links l on l.leader_id = b.person and l.accepted_at is not null
  where b.depth < 100
),
nearest as (
  select distinct on (b.person) b.person, b.level from below b order by b.person, b.depth
)
select v.subject_id as person_id, v.level
from private.visibility_levels v
join public.profiles p on p.id = v.subject_id
where v.kind = 'person'
union all
select n.person, n.level
from nearest n
where not exists (select 1 from private.visibility_levels v where v.kind = 'person' and v.subject_id = n.person);

-- A company post takes its company's level; any other post, and every tour, its author's.
create view private.wanted_post_levels as
select p.id as post_id, v.level, p.created_at + (v.level - 3) * interval '1 day' as ranked_at
from private.visibility_levels v
join public.posts p on p.company_id = v.subject_id
where v.kind = 'company'
union all
select p.id, a.level, p.created_at + (a.level - 3) * interval '1 day'
from private.author_levels a
join public.posts p on p.author_id = a.person_id and p.company_id is null;

create view private.wanted_tour_levels as
select t.id as tour_id, a.level, t.created_at + (a.level - 3) * interval '1 day' as ranked_at
from private.author_levels a
join public.tours t on t.author_id = a.person_id;

revoke all on private.wanted_author_levels, private.wanted_post_levels, private.wanted_tour_levels
  from public, anon, authenticated;

-- Brings the worked-out levels up to date after a level or a team changes. Runs every 5 minutes.
create function private.refresh_visibility()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from private.author_levels a
  where not exists (select 1 from private.wanted_author_levels w where w.person_id = a.person_id and w.level = a.level);
  insert into private.author_levels (person_id, level)
  select w.person_id, w.level from private.wanted_author_levels w
  on conflict (person_id) do nothing;

  delete from private.post_levels l
  where not exists (select 1 from private.wanted_post_levels w where w.post_id = l.post_id and w.level = l.level);
  insert into private.post_levels (post_id, level, ranked_at)
  select w.post_id, w.level, w.ranked_at from private.wanted_post_levels w
  on conflict (post_id) do nothing;

  delete from private.tour_levels l
  where not exists (select 1 from private.wanted_tour_levels w where w.tour_id = l.tour_id and w.level = l.level);
  insert into private.tour_levels (tour_id, level, ranked_at)
  select w.tour_id, w.level, w.ranked_at from private.wanted_tour_levels w
  on conflict (tour_id) do nothing;
end;
$$;

revoke execute on function private.refresh_visibility () from public, anon, authenticated;
select cron.schedule('refresh-visibility', '*/5 * * * *', $$select private.refresh_visibility()$$);

-- A new post or tour takes its level at once, without waiting for the job.
create function private.level_new_post()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  post_level smallint;
begin
  if new.company_id is not null then
    select v.level into post_level from private.visibility_levels v where v.kind = 'company' and v.subject_id = new.company_id;
  else
    select a.level into post_level from private.author_levels a where a.person_id = new.author_id;
  end if;
  if post_level is not null then
    insert into private.post_levels (post_id, level, ranked_at)
    values (new.id, post_level, new.created_at + (post_level - 3) * interval '1 day');
  end if;
  return null;
end;
$$;

create function private.level_new_tour()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  tour_level smallint;
begin
  select a.level into tour_level from private.author_levels a where a.person_id = new.author_id;
  if tour_level is not null then
    insert into private.tour_levels (tour_id, level, ranked_at)
    values (new.id, tour_level, new.created_at + (tour_level - 3) * interval '1 day');
  end if;
  return null;
end;
$$;

revoke execute on function private.level_new_post (), private.level_new_tour () from public, anon, authenticated;
create trigger level_new_post after insert on public.posts for each row execute function private.level_new_post();
create trigger level_new_tour after insert on public.tours for each row execute function private.level_new_tour();

-------------------------------------------------------------------------------
-- Staff functions: admins and moderators only
-------------------------------------------------------------------------------
create function private.require_visibility_staff()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if coalesce(private.staff_role(), '') not in ('admin', 'moderator') then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
end;
$$;

create function private.visibility_subject_exists(subject_kind text, subject uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case subject_kind
    when 'company' then exists (select 1 from public.companies c where c.id = subject)
    when 'group' then exists (select 1 from public.community_groups g where g.id = subject)
    else exists (select 1 from public.profiles p where p.id = subject and p.deleted_at is null)
  end;
$$;

create function private.visibility_subject_name(subject_kind text, subject uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case subject_kind
    when 'company' then (select c.name from public.companies c where c.id = subject)
    when 'group' then (select g.name from public.community_groups g where g.id = subject)
    else (select p.full_name from public.profiles p where p.id = subject)
  end;
$$;

revoke execute on function private.require_visibility_staff (), private.visibility_subject_exists (text, uuid),
  private.visibility_subject_name (text, uuid) from public, anon, authenticated;

-- Gives up to 100 people, companies, teams or groups one level, and logs each change. Returns the ones that changed
-- with their old level, so the admin page can undo. Feeds follow within 5 minutes (refresh_visibility).
create function public.set_visibility_level(subject_kind text, subject_ids uuid[], level_to_set smallint, reason text)
returns table (subject_id uuid, old_level smallint)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  why text := btrim(reason);
begin
  perform private.require_visibility_staff();
  if subject_kind is null or subject_kind not in ('person', 'company', 'team', 'group') then
    raise exception 'bad_kind' using errcode = '22023';
  end if;
  if level_to_set is null or level_to_set not between 1 and 5 then
    raise exception 'bad_level' using errcode = '22023';
  end if;
  if subject_ids is null or cardinality(subject_ids) not between 1 and 100 then
    raise exception 'bad_ids' using errcode = '22023';
  end if;
  if why is null or char_length(why) not between 3 and 300 then
    raise exception 'bad_reason' using errcode = '22023';
  end if;
  if exists (select 1 from unnest(subject_ids) s (id) where s.id is null or not private.visibility_subject_exists(subject_kind, s.id)) then
    raise exception 'not_found' using errcode = 'P0002';
  end if;

  return query
    with changed as (
      select s.id, coalesce(v.level, 3)::smallint as was
      from (select distinct u.id from unnest(subject_ids) u (id)) s
      left join private.visibility_levels v on v.kind = subject_kind and v.subject_id = s.id
      where coalesce(v.level, 3) <> level_to_set
    ),
    logged as (
      insert into private.visibility_log (kind, subject_id, old_level, new_level, reason, changed_by)
      select subject_kind, c.id, c.was, level_to_set, why, auth.uid() from changed c
    ),
    cleared as (
      delete from private.visibility_levels v using changed c
      where level_to_set = 3 and v.kind = subject_kind and v.subject_id = c.id
    ),
    saved as (
      insert into private.visibility_levels (kind, subject_id, level, set_by)
      select subject_kind, c.id, level_to_set, auth.uid() from changed c where level_to_set <> 3
      on conflict (kind, subject_id) do update set level = excluded.level, set_by = excluded.set_by, set_at = now()
    )
    select c.id, c.was from changed c order by c.id;
end;
$$;

-- Everything of one kind not at Level 3, latest change first, 25 at a time.
create function public.visibility_list(subject_kind text, after_set_at timestamptz default null, after_id uuid default null)
returns table (subject_id uuid, name text, level smallint, set_at timestamptz, set_by_name text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_visibility_staff();
  return query
    select v.subject_id, private.visibility_subject_name(v.kind, v.subject_id), v.level, v.set_at, setter.full_name
    from private.visibility_levels v
    left join public.profiles setter on setter.id = v.set_by
    where v.kind = subject_kind
      and (after_set_at is null or (v.set_at, v.subject_id) < (after_set_at, after_id))
    order by v.set_at desc, v.subject_id desc
    limit 25;
end;
$$;

-- One profile's changes, newest first, 25 at a time.
create function public.visibility_history(subject_kind text, subject uuid, before_id bigint default null)
returns table (id bigint, old_level smallint, new_level smallint, reason text, changed_by_name text, changed_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_visibility_staff();
  return query
    select l.id, l.old_level, l.new_level, l.reason, changer.full_name, l.changed_at
    from private.visibility_log l
    left join public.profiles changer on changer.id = l.changed_by
    where l.kind = subject_kind and l.subject_id = subject and (before_id is null or l.id < before_id)
    order by l.id desc
    limit 25;
end;
$$;

-- Finds people (also as team leaders), companies or groups by name, or a person by profile code, with their level.
create function public.visibility_search(subject_kind text, query text)
returns table (subject_id uuid, name text, detail text, level smallint)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  needle text := lower(btrim(query));
begin
  perform private.require_visibility_staff();
  if subject_kind is null or subject_kind not in ('person', 'company', 'team', 'group') then
    raise exception 'bad_kind' using errcode = '22023';
  end if;
  if needle is null or char_length(needle) not between 2 and 60 then
    return;
  end if;
  return query
    select found.id, found.name, found.detail, coalesce(v.level, 3)::smallint
    from (
      (select p.id, p.full_name as name, p.city as detail from public.profiles p
       where subject_kind in ('person', 'team') and p.deleted_at is null
         and (lower(p.full_name) like '%' || needle || '%' or lower(p.share_code) = needle)
       order by p.full_name, p.id limit 20)
      union all
      (select c.id, c.name, c.city from public.companies c
       where subject_kind = 'company' and lower(c.name) like '%' || needle || '%'
       order by c.name, c.id limit 20)
      union all
      (select g.id, g.name, g.city from public.community_groups g
       where subject_kind = 'group' and lower(g.name) like '%' || needle || '%'
       order by g.name, g.id limit 20)
    ) found
    left join private.visibility_levels v on v.kind = subject_kind and v.subject_id = found.id
    order by found.name, found.id;
end;
$$;

revoke execute on function public.set_visibility_level (text, uuid[], smallint, text),
  public.visibility_list (text, timestamptz, uuid), public.visibility_history (text, uuid, bigint),
  public.visibility_search (text, text) from public, anon;
grant execute on function public.set_visibility_level (text, uuid[], smallint, text),
  public.visibility_list (text, timestamptz, uuid), public.visibility_history (text, uuid, bigint),
  public.visibility_search (text, text) to authenticated;

-------------------------------------------------------------------------------
-- The Groups page: a city's groups by weight, members × 2 per level above 3 and ÷ 2 per level below
-------------------------------------------------------------------------------
create function public.city_groups(city text, after_group uuid default null)
returns table (id uuid, parent_id uuid, name text, description text, member_count integer, cover_path text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  after_weight numeric;
begin
  if (select auth.uid()) is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if after_group is not null then
    select g.member_count * power(2::numeric, coalesce(v.level, 3) - 3) into after_weight
    from public.community_groups g
    left join private.visibility_levels v on v.kind = 'group' and v.subject_id = g.id
    where g.id = after_group;
  end if;
  return query
    select w.id, w.parent_id, w.name, w.description, w.member_count, w.cover_path
    from (
      select g.id, g.parent_id, g.name, g.description, g.member_count, g.cover_path,
        g.member_count * power(2::numeric, coalesce(v.level, 3) - 3) as weight
      from public.community_groups g
      left join private.visibility_levels v on v.kind = 'group' and v.subject_id = g.id
      where g.city = city_groups.city and g.parent_id is null
    ) w
    where after_group is null or (w.weight, w.id) < (after_weight, after_group)
    order by w.weight desc, w.id desc
    limit 20;
end;
$$;

revoke execute on function public.city_groups (text, uuid) from public, anon;
grant execute on function public.city_groups (text, uuid) to authenticated;

-- Using a vector loads pgvector, which the feeds' hnsw.iterative_scan setting needs; the hosted database refuses
-- that setting from a session where pgvector is not loaded yet.
select '[1]'::extensions.vector;

-------------------------------------------------------------------------------
-- The feeds: ranked_feed and ranked_tours as in 20261210113422_similar_content.sql, plus visibility levels
-------------------------------------------------------------------------------
create or replace function public.ranked_feed(as_of timestamptz default null, after_score numeric default null, after_id uuid default null)
returns table (post_id uuid, score numeric, scored_as_of timestamptz)
language plpgsql
stable
security definer
set search_path = ''
set hnsw.iterative_scan = 'relaxed_order'
as $$
declare
  me uuid := auth.uid();
  my_city text;
  my_vector extensions.vector;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return; -- not signed in, or no live profile
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    -- Newest first, each post moved a day per visibility level: the next 10 posts at Level 3 and the next 10 at
    -- other levels, merged. Both walk an index from the cursor.
    return query
      select merged.id, merged.key, as_of from (
        (select p.id, floor(extract(epoch from p.created_at) * 1000) as key
         from public.posts p
         join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
         where p.created_at <= as_of and p.hidden_at is null and (not author.private_account or private.can_see_content(author.id))
           and not exists (select 1 from private.post_levels l where l.post_id = p.id)
           -- The extra bound lets the index scan start at the cursor's millisecond.
           and (after_score is null or p.created_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
           and (after_score is null or (floor(extract(epoch from p.created_at) * 1000), p.id) < (after_score, after_id))
         order by 2 desc, p.id desc
         limit 10)
        union all
        (select p.id, floor(extract(epoch from l.ranked_at) * 1000)
         from private.post_levels l
         join public.posts p on p.id = l.post_id
         join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
         where p.created_at <= as_of and p.hidden_at is null and (not author.private_account or private.can_see_content(author.id))
           and (after_score is null or l.ranked_at < 'epoch'::timestamptz + (after_score + 1) * interval '1 millisecond')
           and (after_score is null or (floor(extract(epoch from l.ranked_at) * 1000), p.id) < (after_score, after_id))
         order by 2 desc, p.id desc
         limit 10)
      ) merged
      order by merged.key desc, merged.id desc
      limit 10;
    return;
  end if;

  -- The person's vector, only in the similar_content experiment's vectors arm: null leaves the ranking as before.
  select v.embedding into my_vector from public.person_vectors v
  where v.user_id = me and private.experiment_arm(me, 'similar_content') = 'vectors';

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
      -- 40 is what the index returns by default (hnsw.ef_search); iterative scanning keeps the date filter from
      -- leaving fewer.
      (select e.post_id from public.post_embeddings e join public.posts p on p.id = e.post_id
       where my_vector is not null and p.created_at <= as_of and p.created_at > as_of - interval '14 days'
       order by e.embedding operator(extensions.<#>) my_vector limit 40)
      union
      -- Raised posts also reach people who don't follow their author.
      (select l.post_id from private.post_levels l join public.posts p on p.id = l.post_id
       where l.level > 3 and p.created_at <= as_of and l.ranked_at > as_of - interval '7 days'
       order by l.ranked_at desc limit 200)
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
    -- How close each candidate is to the person's vector, as a rank among the candidates from 0 (furthest) to 1
    -- (closest): the model's similarities sit in a narrow band, so a rank is steadier than a threshold.
    closeness as (
      select e.post_id as id, percent_rank() over (order by e.embedding operator(extensions.<#>) my_vector desc) as rank
      from candidates c join public.post_embeddings e on e.post_id = c.id
      where my_vector is not null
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
          -- Posts with no vector (photos only, Hindi script) sit in the middle.
          + case when my_vector is null then 0 else 2 * coalesce(cl.rank, 0.5) end
          + case when not coalesce(i.known, false) and private.explore_pick(me, p.id, as_of::date) then 2 else 0 end
          -- Visibility level: a day (2 points) per level away from 3.
          + 2 * (coalesce(lv.level, 3) - 3)
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - p.created_at)) / 43200.0 as score
      from candidates c
      join public.posts p on p.id = c.id and p.hidden_at is null
      join public.profiles author on author.id = p.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = p.author_id
      left join interest i on i.id = p.id
      left join peers pk on pk.subject_id = p.id
      left join closeness cl on cl.id = p.id
      left join public.view_counts vc on vc.subject_type = 'post' and vc.subject_id = p.id
      left join private.post_levels lv on lv.post_id = p.id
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
  my_vector extensions.vector;
begin
  as_of := coalesce(as_of, now());
  select p.city into my_city from public.profiles p where p.id = me and p.deleted_at is null and p.suspended_at is null;
  if my_city is null then
    return;
  end if;

  if not private.has_consent(me, 'personalised_feed') then
    -- Newest first, each tour moved a day per visibility level, merged as in ranked_feed.
    return query
      select merged.id, merged.key, as_of from (
        (select t.id, floor(extract(epoch from t.created_at) * 1000) as key
         from public.tours t
         join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
         where t.created_at <= as_of and (not author.private_account or private.can_see_content(author.id))
           and not exists (select 1 from private.tour_levels l where l.tour_id = t.id)
           and (after_score is null or (floor(extract(epoch from t.created_at) * 1000), t.id) < (after_score, after_id))
         order by 2 desc, t.id desc
         limit 5)
        union all
        (select t.id, floor(extract(epoch from l.ranked_at) * 1000)
         from private.tour_levels l
         join public.tours t on t.id = l.tour_id
         join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
         where t.created_at <= as_of and (not author.private_account or private.can_see_content(author.id))
           and (after_score is null or (floor(extract(epoch from l.ranked_at) * 1000), t.id) < (after_score, after_id))
         order by 2 desc, t.id desc
         limit 5)
      ) merged
      order by merged.key desc, merged.id desc
      limit 5;
    return;
  end if;

  -- The person's vector, only in the similar_content experiment's vectors arm: null leaves the ranking as before.
  select v.embedding into my_vector from public.person_vectors v
  where v.user_id = me and private.experiment_arm(me, 'similar_content') = 'vectors';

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
      union
      -- Raised tours also reach people who don't follow their author.
      (select l.tour_id from private.tour_levels l join public.tours t on t.id = l.tour_id
       where l.level > 3 and t.created_at <= as_of and l.ranked_at > as_of - interval '7 days'
       order by l.ranked_at desc limit 100)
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
    -- How close each candidate is to the person's vector, as a rank among the candidates from 0 (furthest) to 1
    -- (closest): the model's similarities sit in a narrow band, so a rank is steadier than a threshold.
    closeness as (
      select e.tour_id as id, percent_rank() over (order by e.embedding operator(extensions.<#>) my_vector desc) as rank
      from candidates c join public.tour_embeddings e on e.tour_id = c.id
      where my_vector is not null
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
          + case when my_vector is null then 0 else 2 * coalesce(cl.rank, 0.5) end
          + case when not coalesce(i.known, false) and private.explore_pick(me, t.id, as_of::date) then 2 else 0 end
          -- Visibility level: a day (half a point) per level away from 3.
          + 0.5 * (coalesce(lv.level, 3) - 3)
          - coalesce(s.penalty, 0)
          - extract(epoch from (as_of - t.created_at)) / 172800.0 as score
      from candidates c
      join public.tours t on t.id = c.id
      join public.profiles author on author.id = t.author_id and author.deleted_at is null and author.suspended_at is null
      left join boosts b on b.person = t.author_id
      left join interest i on i.id = t.id
      left join peers pk on pk.subject_id = t.id
      left join closeness cl on cl.id = t.id
      left join public.view_counts vc on vc.subject_type = 'tour' and vc.subject_id = t.id
      left join private.tour_levels lv on lv.tour_id = t.id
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
