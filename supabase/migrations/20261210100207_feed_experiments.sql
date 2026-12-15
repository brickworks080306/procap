-- A/B experiments and feed metrics (2026-12-10): every change to the ranking is tried on a slice of people first and
-- judged on numbers, not guesses.
--
-- An experiment splits people into arms by a hash of the experiment key and their id, so each person stays in one arm
-- for its whole run and no table of assignments grows. The ranking reads the arm through private.experiment_arm().
-- A nightly job rolls the events up into feed_metrics_daily, per arm and for everyone: how many people used the feed,
-- views, engagements (likes, saves, comments, shares), "Not interested", minutes spent, and how many came back the
-- next day and within 7 days. Events are logged only for people who allowed the personalised feed, so the numbers
-- cover them alone. Admins read the numbers on the web panel's Experiments page.

create table public.experiments (
  -- 'all' is taken: it marks everyone's row in feed_metrics_daily.
  key text primary key check (key ~ '^[a-z][a-z_]{1,39}$' and key <> 'all'),
  description text not null check (char_length(description) between 1 and 300),
  -- The first arm is the control: what everyone gets when the experiment is over.
  arms text[] not null check (cardinality(arms) between 2 and 5),
  started_at timestamptz not null default now(),
  ended_at timestamptz
);

alter table public.experiments enable row level security;
revoke all on public.experiments from anon, authenticated;
grant select on public.experiments to authenticated;
create policy "Admins read the experiments"
  on public.experiments for select to authenticated
  using (private.staff_role() = 'admin');

-- The person's arm of a running experiment, or null when it is not running. Plain SQL, with no security definer or
-- search_path setting, so explore_pick, which calls it for each candidate post, is inlined into the ranking: 2,000
-- calls cost about 12 ms more than the plain hash did, against 200 ms as a security definer function. Only the ranking
-- and roll-up functions, which run as the owner, call it.
create function private.experiment_arm(person uuid, experiment text)
returns text
language sql
stable
as $$
  select x.arms[1 + abs(pg_catalog.hashtextextended(x.key || ':' || person::text, 0)) % cardinality(x.arms)]
  from public.experiments x
  where x.key = experiment and x.started_at <= now() and (x.ended_at is null or x.ended_at > now())
$$;
revoke execute on function private.experiment_arm (uuid, text) from public;

-- The first experiment: does showing more posts on topics new to a person (25% instead of 15%) keep them coming back?
insert into public.experiments (key, description, arms) values
  ('explore_rate', 'Posts and tours on topics new to the person get a lift: 15% of them (control) or 25%.', '{control,more_explore}');

-- Picks about 15% of items (25% in the more_explore arm) for the exploration lift, the same ones all day for a
-- person, different ones each day. Inlined into the ranking, like experiment_arm.
create or replace function private.explore_pick(person uuid, item uuid, day date)
returns boolean
language sql
stable
as $$
  select abs(pg_catalog.hashtextextended(person::text || item::text || day::text, 0)) % 100
    < case private.experiment_arm(person, 'explore_rate') when 'more_explore' then 25 else 15 end
$$;

-------------------------------------------------------------------------------
-- Daily metrics
-------------------------------------------------------------------------------

create table public.feed_metrics_daily (
  -- The day, India time.
  day date not null,
  -- 'all' and arm 'all' for everyone; otherwise an experiment's key and arm.
  experiment text not null,
  arm text not null,
  -- People with any feed activity that day; groups under 5 people are not stored, so no number points at one person.
  people integer not null check (people >= 5),
  views integer not null,
  -- Likes, saves, comments and shares.
  engagements integer not null,
  hides integer not null,
  minutes numeric not null,
  -- Of those people, how many were active the next day, and on any of the 7 days after; null until that time is over.
  back_next_day integer,
  back_within_7_days integer,
  primary key (day, experiment, arm)
);

alter table public.feed_metrics_daily enable row level security;
revoke all on public.feed_metrics_daily from anon, authenticated;
grant select on public.feed_metrics_daily to authenticated;
create policy "Admins read the feed metrics"
  on public.feed_metrics_daily for select to authenticated
  using (private.staff_role() = 'admin');

-- Let the roll-up read a few days of likes, saves and comments without reading the whole tables. BRIN: tiny, and these
-- rows arrive in time order.
create index post_likes_created_brin on public.post_likes using brin (created_at);
create index saved_posts_created_brin on public.saved_posts using brin (created_at);
create index post_comments_created_brin on public.post_comments using brin (created_at);

-- Recounts every day from [from_day] up to yesterday. A person's arm is the one they have now: arms never change while
-- an experiment runs.
create function private.refresh_feed_metrics(from_day date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  since timestamptz := from_day::timestamp at time zone 'Asia/Kolkata';
  today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  delete from public.feed_metrics_daily where day >= from_day;
  with active as (
    select e.user_id, (e.occurred_at at time zone 'Asia/Kolkata')::date as day,
      count(*) filter (where e.name = 'view') as views,
      count(*) filter (where e.name = 'share') as shares,
      count(*) filter (where e.name = 'hide') as hides,
      coalesce(sum(greatest(0, (e.properties ->> 'dwell_ms')::numeric))
        filter (where e.name = 'view' and jsonb_typeof(e.properties -> 'dwell_ms') = 'number'), 0) / 60000.0 as minutes
    from public.events e
    where e.occurred_at >= since
    group by 1, 2
  ),
  -- Likes, saves and comments live in their own tables.
  actions as (
    select user_id, (created_at at time zone 'Asia/Kolkata')::date as day, count(*) as n
    from (
      select user_id, created_at from public.post_likes where created_at >= since
      union all
      select user_id, created_at from public.saved_posts where created_at >= since
      union all
      select author_id, created_at from public.post_comments where created_at >= since
    ) all_actions
    group by 1, 2
  ),
  per_person as (
    select a.user_id, a.day, a.views, a.hides, a.minutes, a.shares + coalesce(x.n, 0) as engagements,
      -- The next day they were active decides both "came back" counts.
      lead(a.day) over (partition by a.user_id order by a.day) as next_day
    from active a
    left join actions x on x.user_id = a.user_id and x.day = a.day
  ),
  -- Everyone, plus each running experiment's arm (experiment_arm is null for one that is not running).
  grouped as (
    select p.*, 'all'::text as experiment, 'all'::text as arm from per_person p
    union all
    select p.*, x.key, private.experiment_arm(p.user_id, x.key)
    from per_person p
    cross join public.experiments x
  )
  insert into public.feed_metrics_daily
    (day, experiment, arm, people, views, engagements, hides, minutes, back_next_day, back_within_7_days)
  select day, experiment, arm, count(*), sum(views), sum(engagements), sum(hides), round(sum(minutes), 1),
    case when day + 1 < today then count(*) filter (where next_day = day + 1) end,
    case when day + 7 < today then count(*) filter (where next_day <= day + 7) end
  from grouped
  where arm is not null and day < today
  group by day, experiment, arm
  having count(*) >= 5;
end;
$$;
revoke execute on function private.refresh_feed_metrics (date) from public;

-- Nightly, the last 9 days: a day's "back within 7 days" is final only 7 days later.
select cron.schedule('refresh-feed-metrics', '40 2 * * *',
  $$select private.refresh_feed_metrics(((now() at time zone 'Asia/Kolkata')::date - 9))$$);
