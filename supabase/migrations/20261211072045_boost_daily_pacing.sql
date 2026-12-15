-- Spread a boost's views evenly over its days, as Facebook's boost does: Rs 100 (1,000 views) over 14 days shows
-- about 72 times a day instead of all on the first afternoon. The counting job, every 5 minutes, works out today's
-- share (the views left divided by the days left, so a slow day is made up later) and pauses the boost for the rest
-- of the day once it is reached. It can run a few views over in those 5 minutes, as the budget can.

alter table public.boosts add column paused_on date;

create or replace function private.refresh_boost_counts()
returns void
language sql
security definer
set search_path = ''
as $$
  update public.boosts b
  set view_count = s.views, reach = s.reach, click_count = s.clicks, lead_count = s.leads, paused_on = s.paused_on
  from (
    select c.*,
           -- Today's share: the views the budget still buys, over the days left including today.
           case when c.today_views >= ceil((c.budget_views - (c.views - c.today_views))::numeric / greatest(c.ends_on - c.today + 1, 1))
                then c.today end as paused_on
    from (
      select v.boost_id, sum(v.views)::integer as views, count(*)::integer as reach,
             count(v.clicked_at)::integer as clicks, count(v.interested_at)::integer as leads,
             -- A person sees a boost at most once a day, so the people who saw it today are today's views.
             count(*) filter (where v.last_seen_on = today.day)::integer as today_views,
             recent.budget_paise / recent.view_price_paise as budget_views, recent.ends_on, today.day as today
      from public.boost_views v
      join public.boosts recent on recent.id = v.boost_id
      cross join (select (now() at time zone 'Asia/Kolkata')::date as day) today
      where recent.status in ('approved', 'stopped', 'finished')
        and recent.ends_on >= today.day - 7
      group by v.boost_id, recent.id, today.day
    ) c
  ) s
  where b.id = s.boost_id
    and (b.view_count, b.reach, b.click_count, b.lead_count, b.paused_on)
        is distinct from (s.views, s.reach, s.clicks, s.leads, s.paused_on);

  update public.boosts set status = 'finished'
  where status = 'approved'
    and (ends_on < (now() at time zone 'Asia/Kolkata')::date or view_count::bigint * view_price_paise >= budget_paise);
$$;

revoke execute on function private.refresh_boost_counts () from public;

-- Skips a boost whose share for today is used up. Otherwise unchanged.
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
    -- Its share of views for today is used up: it shows again tomorrow.
    and b.paused_on is distinct from today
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
