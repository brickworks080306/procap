-- Similar content (step 6, ADR 0007): posts, tours and people become vectors, so the feed can find posts close to
-- what a person engages with, not only posts sharing a tag.
--
-- - Content vectors: the embed-content Edge Function turns the text of new posts and tours into 384 numbers with
--   Supabase's built-in gte-small model (free, no outside service). The model knows English only, so text in Hindi
--   script is left without a vector, as are posts with no text.
-- - Person vectors: every night, each person who allows the personalised feed gets the weighted average of the vectors
--   of what they viewed (1), liked (3) or shared (5) in the last 30 days, the same weights as the group picks. Nobody
--   reads them; the ranking uses them only after its own consent check.
-- - Ranking: in the similar_content experiment's vectors arm, the 40 recent posts nearest the person join the candidates,
--   and every candidate gets up to +2 by how close it is (a rank among the candidates; no vector counts as the
--   middle). The control arm ranks exactly as before, so the Experiments page shows whether it helps.

create extension if not exists vector with schema extensions;

create table public.post_embeddings (
  post_id uuid primary key references public.posts (id) on delete cascade,
  embedding extensions.vector(384) not null,
  created_at timestamptz not null default now()
);

create table public.tour_embeddings (
  tour_id uuid primary key references public.tours (id) on delete cascade,
  embedding extensions.vector(384) not null,
  created_at timestamptz not null default now()
);

create table public.person_vectors (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  embedding extensions.vector(384) not null,
  updated_at timestamptz not null default now()
);

-- Server only: the ranking and the jobs below run as the owner.
alter table public.post_embeddings enable row level security;
alter table public.tour_embeddings enable row level security;
alter table public.person_vectors enable row level security;
revoke all on public.post_embeddings, public.tour_embeddings, public.person_vectors from anon, authenticated;

-- Finds the posts nearest a person. gte-small's vectors have length 1, so the inner product ranks like cosine and is
-- cheaper. Tours are few enough to compare all of them.
create index post_embeddings_nearest on public.post_embeddings using hnsw (embedding extensions.vector_ip_ops);
-- For the nightly forgetting of old vectors; BRIN because rows arrive in time order.
create index post_embeddings_created_brin on public.post_embeddings using brin (created_at);
create index tour_embeddings_created_brin on public.tour_embeddings using brin (created_at);

-------------------------------------------------------------------------------
-- Making content vectors (embed-content Edge Function, service role only)
-------------------------------------------------------------------------------

-- Up to [max_rows] posts and tours from the last 3 days still without a vector, newest first, with the text to
-- embed. Text in Hindi script and photo-only posts are skipped for good, so they never block the queue.
create function public.content_to_embed(max_rows integer)
returns table (subject_type text, subject_id uuid, content text)
language sql
stable
security definer
set search_path = ''
as $$
  select w.subject_type, w.subject_id, w.content
  from (
    select 'post' as subject_type, p.id as subject_id, p.body as content, p.created_at
    from public.posts p
    where p.created_at > now() - interval '3 days' and p.hidden_at is null
      and not exists (select 1 from public.post_embeddings e where e.post_id = p.id)
    union all
    select 'tour', t.id, nullif(concat_ws('. ', t.caption, t.locality), ''), t.created_at
    from public.tours t
    where t.created_at > now() - interval '3 days'
      and not exists (select 1 from public.tour_embeddings e where e.tour_id = t.id)
  ) w
  where private.text_language(w.content) = 'en'
  order by w.created_at desc
  limit max_rows;
$$;

-- Stores vectors made by embed-content: [{subject_type, subject_id, embedding}], embedding as '[0.1,...]'. A vector
-- already stored is kept, so a retried batch is harmless; an item deleted meanwhile is skipped.
create function public.save_content_embeddings(rows jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.post_embeddings (post_id, embedding)
  select r.subject_id, r.embedding::extensions.vector(384)
  from jsonb_to_recordset(rows) as r (subject_type text, subject_id uuid, embedding text)
  where r.subject_type = 'post' and exists (select 1 from public.posts p where p.id = r.subject_id)
  on conflict do nothing;

  insert into public.tour_embeddings (tour_id, embedding)
  select r.subject_id, r.embedding::extensions.vector(384)
  from jsonb_to_recordset(rows) as r (subject_type text, subject_id uuid, embedding text)
  where r.subject_type = 'tour' and exists (select 1 from public.tours t where t.id = r.subject_id)
  on conflict do nothing;
$$;

revoke execute on function public.content_to_embed (integer) from public, anon, authenticated;
revoke execute on function public.save_content_embeddings (jsonb) from public, anon, authenticated;
grant execute on function public.content_to_embed (integer) to service_role;
grant execute on function public.save_content_embeddings (jsonb) to service_role;

-- Calls an Edge Function with the service role key from the vault (set per project, see
-- docs/production-settings.md); until both secrets are there it does nothing. Shared by every job that runs one.
create function private.call_edge_function(function_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  project_url text := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url');
  service_key text := (select decrypted_secret from vault.decrypted_secrets where name = 'service_role_key');
begin
  if project_url is null or service_key is null then
    return;
  end if;
  perform net.http_post(
    url := project_url || '/functions/v1/' || function_name,
    headers := jsonb_build_object('Authorization', 'Bearer ' || service_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb
  );
end;
$$;

revoke execute on function private.call_edge_function (text) from public;

-- The two jobs that already called their function the long way now use it.
create or replace function private.call_remove_stored_files()
returns void
language sql
security definer
set search_path = ''
as $$
  select private.call_edge_function('remove-stored-files') where exists (select 1 from public.storage_cleanup_queue);
$$;

create or replace function private.call_archive_events()
returns void
language sql
security definer
set search_path = ''
as $$
  select private.call_edge_function('archive-events')
  where exists (select 1 from private.event_months_to_archive())
     or exists (select 1 from private.event_archive_months where finished_at is null);
$$;

-- Every minute while something waits for a vector.
create function private.call_embed_content()
returns void
language sql
security definer
set search_path = ''
as $$
  select private.call_edge_function('embed-content') where exists (select 1 from public.content_to_embed(1));
$$;

revoke execute on function private.call_embed_content () from public;

select cron.schedule('embed-content', '* * * * *', $$select private.call_embed_content()$$);

-------------------------------------------------------------------------------
-- Person vectors, nightly
-------------------------------------------------------------------------------

-- Rebuilds every person vector from the last 30 days, for consenting people only, so a withdrawn consent or a
-- deleted account leaves nothing behind the next night. Readers see the old vectors until it commits.
create function private.refresh_person_vectors()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.person_vectors;

  with weights as (
    -- Each person's strongest action per item: views 1, likes 3, shares 5.
    select e.user_id, e.subject_type, e.subject_id,
           max(case e.name when 'view' then 1 when 'like' then 3 else 5 end) as weight
    from public.events e
    where e.occurred_at > now() - interval '30 days' and e.subject_type in ('post', 'tour')
      and e.name in ('view', 'like', 'share') and e.subject_id is not null
    group by e.user_id, e.subject_type, e.subject_id
  ),
  -- Only people active in the window are checked, not every profile.
  people as (
    select p.id as user_id
    from (select distinct w.user_id from weights w) active
    join public.profiles p on p.id = active.user_id
    where p.deleted_at is null and p.suspended_at is null and private.has_consent(p.id, 'personalised_feed')
  ),
  -- Vectors added up per person and weight first, so each person needs at most three multiplications.
  sums as (
    select w.user_id, w.weight, extensions.sum(coalesce(pe.embedding, te.embedding)) as total
    from weights w
    join people using (user_id)
    left join public.post_embeddings pe on w.subject_type = 'post' and pe.post_id = w.subject_id
    left join public.tour_embeddings te on w.subject_type = 'tour' and te.tour_id = w.subject_id
    where coalesce(pe.embedding, te.embedding) is not null
    group by w.user_id, w.weight
  )
  -- pgvector multiplies vectors element by element, so each weight becomes a vector of that number.
  insert into public.person_vectors (user_id, embedding)
  select s.user_id, extensions.l2_normalize(extensions.sum(
           s.total operator(extensions.*) array_fill(s.weight::real, array[384])::extensions.vector(384)))
  from sums s
  group by s.user_id;
$$;

revoke execute on function private.refresh_person_vectors () from public;

select cron.schedule('refresh-person-vectors', '5 3 * * *', $$select private.refresh_person_vectors()$$);

-- Content vectors over 60 days old are forgotten nightly, which keeps the nearest-post index to what the feed can
-- still show.
select cron.schedule('forget-old-content-vectors', '0 3 * * *', $$
  delete from public.post_embeddings where created_at < now() - interval '60 days';
  delete from public.tour_embeddings where created_at < now() - interval '60 days';
$$);

-------------------------------------------------------------------------------
-- The experiment and the ranking
-------------------------------------------------------------------------------

insert into public.experiments (key, description, arms) values
  ('similar_content', 'Posts and tours close to what the person engaged with get up to +2, and the nearest posts join the candidates (vectors), or nothing changes (control).', '{control,vectors}');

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
