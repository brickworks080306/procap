-- Demo project only, after the other demo files: 5,200 more associates with points, badges and follows, about 300
-- posts, and likes and comments. Everyone here is made up. demo_bulk.py runs this, then adds photos and videos.
-- Their ids start with d5000000, not d0000000, so the nightly demo job (demo.feed_day) doesn't write events for them:
-- it would fill the free database within weeks. Running this again changes nothing.

begin;

create function pg_temp.person(n integer) returns uuid language sql immutable
  as $$ select ('d5000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- A stable "random" number from 0 up to 1, so the demo looks the same every time it is loaded.
create function pg_temp.chance(seed text) returns double precision language sql immutable
  as $$ select (hashtextextended(seed, 7) & 1048575) / 1048576.0 $$;
create function pg_temp.pick(choices text[], seed text) returns text language sql immutable
  as $$ select choices[1 + floor(pg_temp.chance(seed) * array_length(choices, 1))::integer] $$;

-- Old rows are written as they would have been left: no notifications, daily limits or founding member numbers.
set local session_replication_role = replica;

-------------------------------------------------------------------------------
-- People
-------------------------------------------------------------------------------
create temp table places (city text, locality text, lat numeric, lng numeric) on commit drop;
insert into places values
  ('jaipur', 'Mansarovar', 26.85, 75.76), ('jaipur', 'Vaishali Nagar', 26.91, 75.74), ('jaipur', 'Jagatpura', 26.82, 75.86),
  ('jaipur', 'Malviya Nagar', 26.85, 75.81), ('jaipur', 'Raja Park', 26.90, 75.83), ('jaipur', 'C-Scheme', 26.91, 75.80),
  ('jaipur', 'Ajmer Road', 26.88, 75.69), ('jaipur', 'Tonk Road', 26.81, 75.80), ('jaipur', 'Sanganer', 26.82, 75.79),
  ('jaipur', 'Pratap Nagar', 26.80, 75.82), ('jaipur', 'Sikar Road', 26.97, 75.77), ('jaipur', 'Kalwar Road', 26.95, 75.71),
  ('udaipur', 'Fatehpura', 24.60, 73.69), ('udaipur', 'Hiran Magri', 24.56, 73.71), ('udaipur', 'Badi', 24.61, 73.63),
  ('jodhpur', 'Sardarpura', 26.28, 73.01), ('jodhpur', 'Shastri Nagar', 26.27, 72.99), ('jodhpur', 'Pal Road', 26.25, 72.96),
  ('kota', 'Talwandi', 25.15, 75.84), ('kota', 'Kunhadi', 25.20, 75.83), ('kota', 'Mahaveer Nagar', 25.13, 75.84),
  ('ajmer', 'Vaishali Nagar', 26.48, 74.62), ('ajmer', 'Panchsheel Nagar', 26.50, 74.65), ('ajmer', 'Makarwali Road', 26.51, 74.63),
  ('bhiwadi', 'Alwar Bypass', 28.20, 76.84), ('bhiwadi', 'Tapukara', 28.13, 76.87), ('bhiwadi', 'Sector 4', 28.21, 76.86);

create temp table people on commit drop as
select n, pg_temp.person(n) as id,
  (array['Aakash','Aditi','Ajay','Alka','Aman','Anjali','Ankit','Archana','Ashok','Asha','Bharat','Bhumika','Chetan','Chitra',
    'Deepak','Deepika','Devendra','Garima','Dinesh','Gayatri','Girish','Hema','Harish','Jaya','Hitesh','Kajal','Jitendra','Kavya',
    'Kailash','Khushbu','Kamlesh','Komal','Kunal','Lalita','Mahesh','Mamta','Manish','Megha','Manoj','Monika','Mohit','Neelam',
    'Mukesh','Neha','Narendra','Nidhi','Nitin','Payal','Pankaj','Pooja','Pradeep','Priyanka','Prakash','Rachna','Rajendra','Rashmi',
    'Rajesh','Renu','Rakesh','Ruchi','Ravi','Sangeeta','Rohit','Sapna','Sachin','Sarita','Sanjay','Seema','Saurabh','Shalini',
    'Shubham','Shweta','Sumit','Sonal','Sunil','Sunita','Suresh','Swati','Tarun','Usha','Umesh','Vandana','Vijay','Varsha',
    'Vikas','Vidya','Vinod','Yamini','Vishal','Zoya'])[1 + n % 90]
  || ' ' ||
  (array['Agarwal','Bairwa','Bansal','Bhati','Bohra','Chauhan','Choudhary','Dangi','Gehlot','Godara','Goyal','Gupta','Gurjar',
    'Jain','Jangid','Jat','Joshi','Kanwar','Khandelwal','Khatri','Kumawat','Lodha','Maheshwari','Mathur','Meena','Mehta','Mittal',
    'Nagar','Ojha','Pareek','Parihar','Prajapat','Purohit','Rajawat','Ranka','Rathore','Saini','Sankhla','Sen','Sharma',
    'Shekhawat','Singh','Singhal','Sisodia','Solanki','Soni','Sukhwal','Swami','Tanwar','Tiwari','Trivedi','Vaishnav','Verma',
    'Vijay','Vyas','Yadav','Bhandari','Dadhich','Kothari'])[1 + (n / 90 * 7 + n) % 59] as full_name,
  case when c < 0.56 then 'jaipur' when c < 0.68 then 'udaipur' when c < 0.80 then 'jodhpur' when c < 0.89 then 'kota'
    when c < 0.95 then 'ajmer' else 'bhiwadi' end as city,
  pg_temp.pick(array['Flats','Plots','Rentals','Villas','Commercial shops','Farmland','New launches','Home loans','Resale flats',
    'Affordable housing'], 'skill' || n) as skill,
  1 + floor(power(pg_temp.chance('years' || n), 2) * 18)::smallint as years,
  now() - interval '2 days' - pg_temp.chance('joined' || n) * interval '88 days' as joined
from (select n, pg_temp.chance('city' || n) as c from generate_series(1, 5200) n) numbered
where not exists (select 1 from auth.users u where u.id = pg_temp.person(n));

alter table people add column locality text;
update people p set locality = pg_temp.pick((select array_agg(locality order by locality) from places where city = p.city), 'area' || n);

-- Phones 9100002nnnnn are not real mobile numbers (Indian mobiles start with 6 to 9).
insert into auth.users (instance_id, id, phone, aud, role, phone_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token, created_at, updated_at)
select '00000000-0000-0000-0000-000000000000', id, '9100002' || lpad(n::text, 5, '0'), 'authenticated', 'authenticated', joined,
  '{"provider": "phone", "providers": ["phone"]}', '{}', '', '', '', '', '', '', '', '', joined, joined
from people;
insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select p.id::text, p.id, jsonb_build_object('sub', p.id::text, 'phone', u.phone, 'phone_verified', true), 'phone', joined, joined
from people p join auth.users u using (id);

insert into public.profiles (id, full_name, city, company_name, confirmed_adult, skills, experience_years, verified, headline,
  bio, created_at)
select id, full_name, city,
  case when pg_temp.chance('company' || n) < 0.45 then pg_temp.pick(array['Aangan Realty','Dharohar Estates','Griha Point',
    'Hawa Mahal Homes','Maru Properties','Nivaas Realty','Rajwada Estates','Saffron Homes','Thar Realty','Vastu Square'], 'firm' || n) end,
  true, array[skill], years, pg_temp.chance('verified' || n) < 0.2,
  skill || ' · ' || locality,
  pg_temp.pick(array[
    skill || ' in and around ' || locality || '. Call or message for a site visit.',
    years || ' years helping families in ' || initcap(city) || '. Clear papers, honest advice.',
    'I work mostly around ' || locality || '. Happy to share leads with other associates.',
    'Real estate associate in ' || initcap(city) || '. Learning something new on ProCap every day.'], 'bio' || n),
  joined
from people;

-- Only what the app needs: these people are not on web pages, and the nightly recommendations skip them.
insert into public.consents (user_id, kind, granted, notice_version, created_at)
select id, kind, kind in ('core', 'recruiter_visibility'), '2026-11-14', joined
from people cross join unnest(array['core', 'personalised_feed', 'recruiter_visibility', 'public_web_profile']) kind;

-------------------------------------------------------------------------------
-- Points as rows, never a total: game levels (10) and 7-day bonuses (50), most people on the first three levels
-------------------------------------------------------------------------------
insert into public.point_events (user_id, source, points, source_key, created_at)
select p.id, e.source, e.points, 'demo-bulk-' || e.i, now() - pg_temp.chance(p.n || e.source || e.i) * (now() - p.joined)
from people p, lateral (
  select 'game_level' as source, 10 as points, i from generate_series(1, 2 + floor(pg_temp.chance('games' || p.n) * 10)::integer) i
  union all
  select 'streak_week', 50, i from generate_series(1, floor(power(pg_temp.chance('weeks' || p.n), 4) * 34)::integer) i
) e;

insert into public.user_badges (user_id, badge_id, earned_at, seen_at)
select p.id, 'level_' || l.level, now() - interval '1 day', now()
from (select p.id, sum(e.points) as total from people p join public.point_events e on e.user_id = p.id group by p.id) p
join public.levels l on l.level >= 2 and l.min_points <= p.total
on conflict do nothing;
insert into public.user_badges (user_id, badge_id, earned_at, seen_at)
select p.id, 'games_10', now() - interval '1 day', now()
from people p join public.point_events e on e.user_id = p.id and e.source = 'game_level' group by p.id having count(*) >= 10
on conflict do nothing;

-------------------------------------------------------------------------------
-- Follows: about eight each, a third followed back, and some for the earlier demo people. Nobody real is followed.
-------------------------------------------------------------------------------
create temp table new_follows on commit drop as
select p.n, 1 + floor(power(pg_temp.chance(p.n || 'follows' || i), 2) * 5200)::integer as other,
  now() - pg_temp.chance(p.n || 'when' || i) * interval '60 days' as at
from people p, generate_series(1, 6) i;
insert into public.follows (follower_id, followee_id, created_at)
select pg_temp.person(n), pg_temp.person(other), at from new_follows where n <> other
union all
select pg_temp.person(other), pg_temp.person(n), at from new_follows where n <> other and pg_temp.chance(n || 'back' || other) < 0.33
on conflict do nothing;
insert into public.follows (follower_id, followee_id, created_at)
select p.id, earlier.id, now() - pg_temp.chance(p.id::text || earlier.id) * interval '30 days'
from people p join public.profiles earlier on earlier.id::text like 'd0000000-%'
where pg_temp.chance(p.id::text || earlier.id || 'follow') < 0.03
on conflict do nothing;

-------------------------------------------------------------------------------
-- Posts, written as the app writes them: points, hashtags and badges come from the usual triggers
-------------------------------------------------------------------------------
set local session_replication_role = origin;

create temp table bulk_posts on commit drop as
select i, ('d5100000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid as id, p.id as author_id, p.city, pl.locality, pl.lat, pl.lng,
  i % 20 as template, 20 + floor(pg_temp.chance('price' || i) * 130)::integer as lakh,
  100 + 25 * floor(pg_temp.chance('yards' || i) * 13)::integer as yards
from generate_series(1, 300) i
join people p on p.n = i * 17
join places pl on pl.city = p.city and pl.locality = p.locality;

insert into public.posts (id, author_id, kind, body, listing_kind, price_paise, locality, lat, lng, created_at)
select id, author_id, 'post',
  regexp_replace(case template
    when 0 then '2 BHK flat for sale in ' || locality || '. Covered parking, lift and 24-hour water. ₹' || lakh || ' lakh. #flats'
    when 1 then yards || ' sq yd plot in ' || locality || ', on a 40 ft road. Papers ready to check. ₹' || lakh || ' lakh. #plots'
    when 2 then '3 BHK builder floor in ' || locality || ', corner house with a terrace. ₹' || lakh || ' lakh. #flats'
    when 3 then 'Shop on the main road in ' || locality || '. Good footfall all day. ₹' || lakh || ' lakh. #commercial'
    when 4 then 'Resale house in ' || locality || ', ' || yards || ' sq yd, well kept by one family. ₹' || lakh || ' lakh. #resale'
    when 5 then 'Site visit in ' || locality || ' this Sunday at 11. Buyers and associates both welcome.'
    when 6 then 'Closed a deal in ' || locality || ' today. The family gets the keys next week!'
    when 7 then 'What is the going rate for plots in ' || locality || ' these days? My buyer is asking.'
    when 8 then 'Tip: check the approved layout plan before you show a plot. It saves everyone a wasted visit. #tips'
    when 9 then 'Buyer wants a ' || yards || ' sq yd plot near ' || locality || '. Budget ₹' || lakh || ' lakh. Message me if you have one. #wanted'
    when 10 then 'Shaadi season is slow for site visits, so I am using the time to finish my courses.'
    when 11 then 'First-time buyers: keep money aside for stamp duty and registry, not only the down payment. #tips'
    when 12 then 'Who works on rentals in ' || locality || '? I have two families looking from next month. #rentals'
    when 13 then 'Seven days in a row on ProCap. Chai on me for anyone who beats my streak!'
    when 14 then 'Took better photos of a flat in ' || locality || ' in the morning light. Three calls in one day. #tips'
    when 15 then 'Looking for an associate to work with around ' || locality || '. We split the commission fairly.'
    when 16 then 'Always visit a property once in the evening too. Parking and noise look very different. #tips'
    when 17 then 'Need a home loan contact in ' || initcap(city) || ' who replies fast. Who do you trust?'
    when 18 then 'New road work has started near ' || locality || '. Buyers are already asking about it.'
    else 'Showed five flats in ' || locality || ' today. Long day, but one buyer is almost ready.'
  end, ' in (\w+ Road)', ' on \1'),
  case when template < 5 then 'listing' end,
  case when template < 5 then lakh * 10000000::bigint end,
  locality,
  case when template < 5 then lat + round((pg_temp.chance('lat' || i) * 0.02 - 0.01)::numeric, 3) end,
  case when template < 5 then lng + round((pg_temp.chance('lng' || i) * 0.02 - 0.01)::numeric, 3) end,
  now() - pg_temp.chance('posted' || i) * interval '12 days'
from bulk_posts
on conflict (id) do nothing;

commit;
