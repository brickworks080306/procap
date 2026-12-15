-- Sample profile insights for the demo login (+91 99999 00001), so every part of the Insights screen has numbers:
-- 60 days of daily counts (the last 30 and the 30 before, for the comparisons), views on each of their posts from
-- the other demo people (three of the posts are from this week), profile visits, and the hourly roll-up for reach and audience. Re-running it adds nothing new.
-- Turns on "Show my name when I visit profiles" for the demo login and six visitors, so some visitors show by name.
do $$
declare
  me uuid := (select id from auth.users where phone = '919999900001');
  today date := private.india_today();
begin
  if me is null then
    raise exception 'Demo login not found';
  end if;

  -- Daily counts, smooth with a weekly rhythm and a gentle rise towards today.
  insert into private.insights_daily (person_id, day, profile_visits, post_views, likes, comments, shares,
    followers_gained, followers_lost)
  select me, today - n,
         3 + (59 - n) / 12 + (n % 7 = 0)::int * 3,
         40 + (59 - n) * 2 + (n % 5) * 7,
         6 + (59 - n) / 6 + n % 3,
         1 + n % 4,
         n % 3,
         (n % 4 = 0)::int + (n < 30 and n % 3 = 0)::int,
         (n % 11 = 0)::int
  from generate_series(0, 59) n
  on conflict (person_id, day) do update set
    profile_visits = excluded.profile_visits, post_views = excluded.post_views, likes = excluded.likes,
    comments = excluded.comments, shares = excluded.shares,
    followers_gained = excluded.followers_gained, followers_lost = excluded.followers_lost;

  -- Three posts from this week, so Best posts has something on the 7-day view too, with a few likes each.
  insert into public.posts (id, author_id, body, created_at) values
    ('d1000000-0000-4000-8000-0000000001a1', me, 'Two corner plots left in Shri Ram Nagar extension, JDA approved, 200 sq yd each. Site visit any day this week. #jaipur #plots', now() - interval '1 day'),
    ('d1000000-0000-4000-8000-0000000001a2', me, 'Closed a 3 BHK in Vaishali Nagar today. Buyer''s loan came through in 8 days. #sold #vaishalinagar', now() - interval '3 days'),
    ('d1000000-0000-4000-8000-0000000001a3', me, 'Tip: ask for the society NOC before you list a resale flat. It saves a week at registry. #registrytips', now() - interval '5 days')
  on conflict (id) do nothing;

  insert into public.post_likes (post_id, user_id, created_at)
  select p.id, v.id, p.created_at + interval '2 hours'
  from public.posts p
  cross join lateral (select id from public.profiles
                      where id <> me and deleted_at is null and suspended_at is null
                      order by hashtext(id::text || p.id::text) limit 6 + (abs(hashtext(p.id::text)) % 9)) v
  where p.id in ('d1000000-0000-4000-8000-0000000001a1', 'd1000000-0000-4000-8000-0000000001a2',
                 'd1000000-0000-4000-8000-0000000001a3')
  on conflict (post_id, user_id) do nothing;

  -- Every other demo person has seen the posts, recently enough to count in the 7-day reach.
  insert into private.post_views (post_id, viewer_id, views, last_seen_on, last_shared_on)
  select p.id, v.id, 1 + (abs(hashtext(p.id::text || v.id::text)) % 4),
         today - (abs(hashtext(v.id::text || p.id::text)) % 6),
         case when abs(hashtext(p.id::text || v.id::text)) % 9 = 0 then today - 1 end
  from public.posts p
  cross join public.profiles v
  where p.author_id = me and p.hidden_at is null
    and v.id <> me and v.deleted_at is null and v.suspended_at is null
  on conflict (post_id, viewer_id) do nothing;

  insert into private.post_totals (post_id, views, reached, shares, saves)
  select v.post_id, sum(v.views), count(*), count(v.last_shared_on), count(*) / 6
  from private.post_views v join public.posts p on p.id = v.post_id
  where p.author_id = me
  group by v.post_id
  on conflict (post_id) do update set
    views = excluded.views, reached = excluded.reached, shares = excluded.shares, saves = excluded.saves;

  -- Twelve people visited the profile over the last two weeks.
  insert into private.profile_visits (profile_id, visitor_id, visits, last_visited_at)
  select me, v.id, 1 + row_number() over () % 3, now() - (row_number() over () * interval '27 hours')
  from (select id from public.profiles
        where id <> me and deleted_at is null and suspended_at is null order by id limit 12) v
  on conflict (profile_id, visitor_id) do nothing;

  -- Names show only between people who both turned the switch on.
  insert into public.consents (user_id, kind, granted, notice_version)
  select who, 'visit_names', true, '2026-12-10'
  from (select me as who
        union all
        (select visitor_id from private.profile_visits where profile_id = me order by last_visited_at desc limit 6)) w
  where not private.has_consent(who, 'visit_names');

  perform private.refresh_insights_rollup();
end
$$;

select json_build_object(
  'days', (select count(*) from private.insights_daily d join auth.users u on u.id = d.person_id where u.phone = '919999900001'),
  'reach', (select json_object_agg(days, reached) from private.insights_reach r join auth.users u on u.id = r.person_id where u.phone = '919999900001'),
  'audience', (select count(*) from private.insights_audience a join auth.users u on u.id = a.person_id where u.phone = '919999900001'),
  'visits', (select count(*) from private.profile_visits v join auth.users u on u.id = v.profile_id where u.phone = '919999900001')
) as demo_insights;
