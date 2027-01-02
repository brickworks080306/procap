-- Demo project only, after demo_data.sql and demo_extras.sql: a fuller demo. 28 more associates (40 in all) across
-- Jaipur and five other Rajasthan cities, with headlines, points and follows; about 60 more posts
-- (listings on the Nearby map among them) with likes and comments; eight more communities and six sub-groups with
-- threads; seven more developer companies with projects, offers and recruiting requests; eight more chats; ten more
-- Q&A questions. Every person, company and phone number is made up.
-- demo_online.py replaces the demo person's id (d…001) with the signed-in person's wherever it is written out in full,
-- which is why person(1) returns it as a literal.
--   python supabase/demo/demo_online.py more <project ref> <your user id> <photo folder>

begin;

create function pg_temp.person(n integer) returns uuid language sql immutable
  as $$ select case when n = 1 then 'd0000000-0000-4000-8000-000000000001'::uuid
                     else ('d0000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid end $$;
create function pg_temp.id(prefix text, n integer) returns uuid language sql immutable
  as $$ select (prefix || '000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- A stable "random" pick, so the demo looks the same every time it is loaded.
create function pg_temp.pick(a text, b text, every integer) returns boolean language sql immutable
  as $$ select abs(hashtext(a || b)) % every = 0 $$;

-------------------------------------------------------------------------------
-- People 13 to 40
-------------------------------------------------------------------------------
create temp table new_people (n integer, full_name text, city text, company_name text, skills text[], education text,
  experience_years smallint, verified boolean, headline text, bio text, points integer) on commit drop;
insert into new_people values
  (13, 'Rahul Khandelwal', 'jaipur', 'Khandelwal Realty', '{Resale flats,Flats}', 'B.Com', 6, true, 'Resale flats · Vaishali Nagar', 'Helping families buy their first flat in West Jaipur since 2020.', 2350),
  (14, 'Meera Rathore', 'udaipur', null, '{Lake view villas,Holiday homes}', 'MBA', 5, true, 'Villas and holiday homes · Udaipur', 'Lake view villas and second homes for buyers from Delhi, Mumbai and abroad.', 1900),
  (15, 'Arjun Choudhary', 'jodhpur', 'Marwar Estates', '{Plots,Commercial shops}', null, 10, true, 'Plots and shops · Jodhpur', 'Ten years in the Jodhpur market. Plots on Pal Road and shops in Sardarpura.', 4600),
  (16, 'Simran Kaur', 'jaipur', null, '{Rentals,Flats}', 'BBA', 2, false, 'Rentals · Malviya Nagar', 'Flats and rooms on rent for working people and students.', 320),
  (17, 'Imran Qureshi', 'jaipur', 'Qureshi Properties', '{Commercial shops,Godowns}', null, 14, true, 'Shops and godowns · Jaipur', 'Commercial space on Tonk Road, Sikar Road and in the old city markets.', 6100),
  (18, 'Ritu Sharma', 'jaipur', 'Shree Ram Realty', '{Plots,JDA approvals}', 'B.A.', 4, false, 'JDA plots · Jagatpura', 'JDA approved plots in Jagatpura and Sitapura. Site visits every Sunday.', 980),
  (19, 'Gaurav Joshi', 'kota', null, '{Student housing,Rentals}', 'B.Sc', 3, false, 'Student rooms · Kota', 'Hostels, PGs and flats near the coaching areas of Kota.', 610),
  (20, 'Nisha Agarwal', 'jaipur', 'Agarwal Homes', '{Luxury flats,NRI clients}', 'MBA', 9, true, 'Luxury homes · C-Scheme', 'Premium flats and villas for NRI and corporate buyers.', 5200),
  (21, 'Hemant Saini', 'ajmer', null, '{Plots,Farmland}', null, 6, false, 'Plots · Ajmer and Kishangarh', 'Plots and farmland between Ajmer and Kishangarh.', 450),
  (22, 'Tanvi Mathur', 'jaipur', null, '{New launches,Site visits}', 'BBA', 1, false, 'New launches · Jaipur', 'New to real estate and learning every day. Ask me about new launches.', 240),
  (23, 'Lokesh Gurjar', 'bhiwadi', 'NCR Gateway Realty', '{Industrial plots,Flats}', 'B.Tech', 7, true, 'Industrial plots · Bhiwadi', 'Industrial plots and flats for people working in Bhiwadi and Neemrana.', 2700),
  (24, 'Farah Khan', 'jaipur', null, '{Rentals,PG and hostels}', 'B.Com', 3, false, 'PG and rentals · Jaipur', 'Safe PG rooms for working women across Jaipur.', 380),
  (25, 'Mahendra Singh Shekhawat', 'jaipur', 'Shekhawat Land Co.', '{Farmhouses,Agricultural land}', null, 18, true, 'Farmhouses and land · Delhi Road', 'Farmhouse land on Delhi Road and Agra Road. Clear titles only.', 9800),
  (26, 'Ankita Vyas', 'jodhpur', null, '{Flats,Home loans}', 'M.Com', 4, false, 'Flats and home loans · Jodhpur', 'I help buyers get a flat and the loan for it, start to finish.', 700),
  (27, 'Karan Malhotra', 'jaipur', 'Skyline Developers', '{Commercial offices,Leasing}', 'MBA', 8, true, 'Office leasing · Tonk Road', 'Offices and showrooms on lease along Tonk Road and JLN Marg.', 3300),
  (28, 'Pushpa Devi Meena', 'jaipur', null, '{Affordable housing,PMAY}', null, 5, false, 'Affordable homes · Sanganer', 'Affordable flats and PMAY help for first-time buyers.', 520),
  (29, 'Yash Bhatnagar', 'udaipur', 'Lakecity Realtors', '{Hotels and resorts,Land}', 'BBA', 6, true, 'Resort land · Udaipur', 'Land for hotels, resorts and homestays around Udaipur.', 2100),
  (30, 'Sneha Purohit', 'jaipur', null, '{Flats,Society resale}', 'B.A.', 2, false, 'Society flats · Mansarovar', 'Resale flats in Mansarovar societies.', 290),
  (31, 'Ramesh Prajapat', 'jaipur', null, '{Plots,Registry help}', null, 11, false, 'Plots and registry · Sanganer', 'Plots and help with registry papers in South Jaipur.', 1600),
  (32, 'Divya Kothari', 'jaipur', 'Kothari Township', '{Villas,Township plots}', 'B.Arch', 7, true, 'Villas and townships · Jaipur', 'Architect turned associate. Villas and township plots across Jaipur.', 4200),
  (33, 'Sandeep Bishnoi', 'jodhpur', null, '{Farmland,Plots}', null, 9, false, 'Farmland · Jodhpur', 'Farmland and plots on the outskirts of Jodhpur.', 860),
  (34, 'Aisha Siddiqui', 'jaipur', null, '{Rentals,Commercial shops}', 'BBA', 2, false, 'Shops on rent · Old city', 'Shops on rent in Johari Bazaar and the old city.', 260),
  (35, 'Naveen Tak', 'jaipur', 'Pink City Realty', '{JDA plots,Villas}', 'B.Com', 3, false, 'JDA plots · Ajmer Road', 'Plots on Ajmer Road with Pink City Realty.', 410),
  (36, 'Bhavna Chauhan', 'kota', 'Chambal Homes', '{Flats,Plots}', 'MBA', 5, true, 'Flats and plots · Kota', 'Flats and plots along the Chambal riverfront.', 1750),
  (37, 'Abhishek Goyal', 'jaipur', null, '{Home loans,Resale flats}', 'CA Inter', 4, false, 'Home loan help · Jaipur', 'I compare banks for your buyers and get the loan done.', 1200),
  (38, 'Rekha Kumawat', 'jaipur', null, '{Plots,Site visits}', null, 6, false, 'Plots · Kalwar Road', 'Budget plots on Kalwar Road and Sikar Road.', 670),
  (39, 'Sahil Arora', 'jaipur', 'Arora Infra', '{New launches,Channel sales}', 'B.Tech', 3, true, 'Channel sales · Arora Infra', 'Channel partner programme for Arora Infra projects in Jaipur.', 1500),
  (40, 'Jyoti Dadhich', 'ajmer', null, '{Rentals,Flats}', 'B.A.', 2, false, 'Rentals · Ajmer', 'Flats on rent near Vaishali Nagar, Ajmer.', 230);

-- Phones 9100001000xx are not real mobile numbers (Indian mobiles start with 6 to 9).
insert into auth.users (instance_id, id, phone, aud, role, phone_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token, created_at, updated_at)
select '00000000-0000-0000-0000-000000000000', pg_temp.person(n), '9100001000' || lpad(n::text, 2, '0'), 'authenticated',
  'authenticated', now(), '{"provider": "phone", "providers": ["phone"]}', '{}', '', '', '', '', '', '', '', '', now(), now()
from new_people;
insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select u.id::text, u.id, jsonb_build_object('sub', u.id::text, 'phone', u.phone, 'phone_verified', true), 'phone', now(), now()
from auth.users u join new_people p on u.id = pg_temp.person(p.n);

insert into public.profiles (id, full_name, city, company_name, confirmed_adult, skills, education, experience_years,
  verified, headline, bio)
select pg_temp.person(n), full_name, city, company_name, true, skills, education, experience_years, verified, headline, bio
from new_people;

-- The first twelve get a headline and bio too (the demo person's own are set by the loader).
update public.profiles p set headline = v.headline, bio = v.bio
from (values
  (2, 'JDA plots and villas · Ajmer Road', 'Seven years with Pink City Realty. Site visits every Sunday at 10.'),
  (3, 'Shops on rent · Raja Park', 'Commercial shops and rentals around Raja Park and Adarsh Nagar.'),
  (4, 'Flats · Sirsi Road', 'Ready-to-move flats with Aravali Homes. Bank loans arranged.'),
  (5, 'Farmhouses and land · Jaipur', 'Twelve years in farm and agricultural land. Patta and 90-A checked before every deal.'),
  (6, 'New launches · Gulmohar Developers', 'Channel sales for Gulmohar Greens and Gulmohar Villas.'),
  (7, 'Plots and registry · South Jaipur', 'I help associates and buyers with registry papers.'),
  (8, 'Luxury flats · NRI clients', 'Premium flats in C-Scheme and Vaishali Nagar for NRI buyers.'),
  (9, 'Plots · Ajmer', 'Started in 2026. Learning fast, plots in Ajmer.'),
  (10, 'Rentals and PG · Malviya Nagar', 'PG rooms and flats on rent for students and working people.'),
  (11, 'Plots and flats · Kota', 'Kota market for investors from Jaipur and beyond.'),
  (12, 'Affordable homes · PMAY', 'First homes and PMAY paperwork for families.')
) as v(n, headline, bio)
where p.id = pg_temp.person(v.n);

insert into public.verification_requests (user_id, rera_number, certificate_path, status, reviewed_at, created_at)
select pg_temp.person(n), 'RAJ/A/2026/' || lpad((100 + n)::text, 4, '0'), pg_temp.person(n) || '/rera-demo.jpg',
  'approved', now() - interval '2 days', now() - interval '3 days'
from new_people where verified;

insert into public.consents (user_id, kind, granted, notice_version)
select pg_temp.person(n), kind, kind <> 'public_web_profile' or n % 3 <> 0, '2026-11-14'
from new_people cross join unnest(array['core', 'personalised_feed', 'recruiter_visibility', 'public_web_profile']) kind;

-- Points as rows (game levels of +10, back-dated), spread across every level. Every new person has at least 230 and
-- demo_online.py gives people 1 to 12 at least 220, so all pass level 2, which joining a community needs.
insert into public.point_events (user_id, source, points, source_key, created_at)
select pg_temp.person(n), 'game_level', 10, 'demo-more-' || i, now() - i * interval '53 minutes'
from new_people, generate_series(1, points / 10) i;

-------------------------------------------------------------------------------
-- Follows ('accepted' rows both ways, which makes friends; 'pending' ones one way), the friends map
-------------------------------------------------------------------------------
with linked (requester_id, addressee_id, status, created_at, connected_at) as (
select requester, addressee, status, created_at, case when status = 'accepted' then created_at + interval '3 hours' end
from (values
  (pg_temp.person(13), 'd0000000-0000-4000-8000-000000000001'::uuid, 'accepted', now() - interval '18 days'),
  ('d0000000-0000-4000-8000-000000000001', pg_temp.person(17), 'accepted', now() - interval '16 days'),
  (pg_temp.person(20), 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '13 days'),
  (pg_temp.person(25), 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '11 days'),
  ('d0000000-0000-4000-8000-000000000001', pg_temp.person(32), 'accepted', now() - interval '9 days'),
  (pg_temp.person(27), 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '7 days'),
  (pg_temp.person(39), 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '5 days'),
  ('d0000000-0000-4000-8000-000000000001', pg_temp.person(18), 'accepted', now() - interval '4 days'),
  (pg_temp.person(22), 'd0000000-0000-4000-8000-000000000001', 'pending', now() - interval '3 hours'),
  (pg_temp.person(30), 'd0000000-0000-4000-8000-000000000001', 'pending', now() - interval '1 day'),
  (pg_temp.person(35), 'd0000000-0000-4000-8000-000000000001', 'pending', now() - interval '2 days'),
  ('d0000000-0000-4000-8000-000000000001', pg_temp.person(29), 'pending', now() - interval '1 day')
) as c(requester, addressee, status, created_at)
)
insert into public.follows (follower_id, followee_id, created_at)
select requester_id, addressee_id, created_at from linked
union all
select addressee_id, requester_id, connected_at from linked where status = 'accepted'
on conflict do nothing;

-- The others know each other too: about one pair in six, mostly accepted.
with linked (requester_id, addressee_id, status, created_at, connected_at) as (
select pg_temp.person(a), pg_temp.person(b), case when pg_temp.pick(a::text, b::text, 5) then 'pending' else 'accepted' end,
  now() - ((a + b) % 30) * interval '1 day',
  case when pg_temp.pick(a::text, b::text, 5) then null::timestamptz else now() - ((a + b) % 30) * interval '1 day' + interval '1 hour' end
from generate_series(2, 40) a, generate_series(2, 40) b
where a < b and b >= 13 and pg_temp.pick(b::text, a::text, 6)
)
insert into public.follows (follower_id, followee_id, created_at)
select requester_id, addressee_id, created_at from linked
union all
select addressee_id, requester_id, connected_at from linked where status = 'accepted'
on conflict do nothing;

insert into public.follows (follower_id, followee_id, created_at)
select 'd0000000-0000-4000-8000-000000000001', pg_temp.person(n), now() - n * interval '7 hours'
from unnest(array[13, 14, 15, 17, 20, 23, 25, 27, 29, 32, 36, 39]) n
union all
select pg_temp.person(n), 'd0000000-0000-4000-8000-000000000001', now() - n * interval '5 hours'
from unnest(array[13, 16, 17, 18, 20, 22, 24, 25, 27, 30, 31, 32, 35, 37, 38, 39]) n
union all
select pg_temp.person(a), pg_temp.person(b), now() - ((a * b) % 20) * interval '1 day'
from generate_series(2, 40) a, generate_series(2, 40) b
where a <> b and (a >= 13 or b >= 13) and pg_temp.pick(a::text, b::text, 4)
on conflict do nothing;

insert into public.consents (user_id, kind, granted, notice_version)
select pg_temp.person(n), 'location', true, '2026-11-14' from unnest(array[13, 17, 18, 20, 25, 27, 32, 39]) n;
insert into public.location_areas (user_id, lat, lng) values
  (pg_temp.person(13), 26.91, 75.74), (pg_temp.person(17), 26.85, 75.80), (pg_temp.person(18), 26.83, 75.86),
  (pg_temp.person(20), 26.90, 75.80), (pg_temp.person(25), 26.96, 75.84), (pg_temp.person(27), 26.86, 75.80),
  (pg_temp.person(32), 26.88, 75.79), (pg_temp.person(39), 26.84, 75.82)
on conflict (user_id) do update set lat = excluded.lat, lng = excluded.lng, updated_at = now();

-------------------------------------------------------------------------------
-- Posts 27 to 90, likes and comments
-------------------------------------------------------------------------------
insert into public.posts (id, author_id, kind, body, listing_kind, price_paise, locality, lat, lng, created_at)
select pg_temp.id('d1', n), pg_temp.person(author), kind, body, listing_kind, price_rupees * 100, locality, lat, lng,
  now() - age
from (values
  (27, 13, 'post', 'Just closed a 3 BHK resale in Vaishali Nagar. Buyer and seller both happy, registry next week 🙏 #vaishalinagar #sold', null, null::bigint, null, null::numeric, null::numeric, interval '12 minutes'),
  (28, 17, 'post', 'Ground floor shop, 350 sq ft, on the main Tonk Road service lane. Good footfall, ideal for a pharmacy or bank ATM. #commercial #tonkroad', 'listing', 9800000, 'Tonk Road', 26.849, 75.803, interval '35 minutes'),
  (29, 20, 'post', 'NRI buyers are back after Diwali. Three video-call site visits this week alone. Keep your project videos ready! #nri #markettrend', null, null, null, null, null, interval '50 minutes'),
  (30, 25, 'post', '2 bigha farmhouse land on Delhi Road, 90-A converted, boundary wall done, 15 min from Amer. #farmhouse #delhiroad', 'listing', 18500000, 'Delhi Road', 26.995, 75.855, interval '1 hour 10 minutes'),
  (31, 16, 'short_update', 'Need a 1 BHK on rent near Malviya Nagar for a teacher, budget 10k. #rent #requirement', null, null, null, null, null, interval '1 hour 25 minutes'),
  (32, 32, 'post', 'Kothari Township villa plots, 250 to 500 sq yd, gated with a club house. Associate meet this Saturday 4 pm. #villas #newlaunch', 'visit', null, 'Jagatpura', 26.826, 75.866, interval '1 hour 40 minutes'),
  (33, 15, 'post', 'Jodhpur market note: Pal Road plots up 10% in a year, Jhalamand catching up. Good time for investors from Jaipur. #jodhpur #markettrend', null, null, null, null, null, interval '2 hours'),
  (34, 18, 'post', 'JDA approved plot, 160 sq yd, east facing, 40 ft road. Patta ready. #jdaplots #jagatpura', 'listing', 5200000, 'Jagatpura', 26.831, 75.858, interval '2 hours 20 minutes'),
  (35, 37, 'post', 'Home loan tip: get the buyer''s CIBIL checked before the site visit, not after. Saves a lot of heartbreak. #homeloans #tips', null, null, null, null, null, interval '2 hours 45 minutes'),
  (36, 24, 'post', 'PG for working women, Malviya Nagar, double sharing, food and Wi-Fi included. 5 min from the metro. #pg #malviyanagar', 'rental', 7500, 'Malviya Nagar', 26.856, 75.817, interval '3 hours'),
  (37, 14, 'post', 'Lake view villa in Udaipur, 4 bedrooms with a rooftop terrace facing Fateh Sagar. Perfect second home. #udaipur #villas', 'listing', 32500000, 'Fatehpura', 24.598, 73.700, interval '3 hours 30 minutes'),
  (38, 27, 'post', 'Office space on lease, 1200 sq ft, furnished, Tonk Road near the metro. Lift, power backup, parking for 4 cars. #commercial #lease', 'rental', 85000, 'Tonk Road', 26.858, 75.801, interval '4 hours'),
  (39, 22, 'short_update', 'First site visit with my own client today! Nervous but it went well 😊 #newassociate', null, null, null, null, null, interval '4 hours 20 minutes'),
  (40, 2, 'post', 'Ajmer Road plots, phase 3 opening next week. 111 to 200 sq yd, JDA approved, bank loans available. #ajmerroad #jdaplots', 'listing', 2900000, 'Ajmer Road', 26.880, 75.700, interval '4 hours 45 minutes'),
  (41, 31, 'post', 'Registry tip: e-stamp is now online for Rajasthan. Saves one trip to the treasury. #registrytips', null, null, null, null, null, interval '5 hours 30 minutes'),
  (42, 39, 'post', 'Arora Infra channel partner meet on Friday at Hotel Clarks Amer. Extra 1% for the first 50 bookings. DM me to register. #newlaunch #channelpartner', null, null, null, null, null, interval '6 hours'),
  (43, 30, 'post', '2 BHK resale flat in Mansarovar, 3rd floor, society with a park and lift. Owner relocating. #mansarovar #resale', 'listing', 4100000, 'Mansarovar', 26.866, 75.762, interval '6 hours 40 minutes'),
  (44, 19, 'post', 'Kota hostel season starts in April. Owners, list your rooms now to get the best tenants. #kota #studenthousing', null, null, null, null, null, interval '7 hours 30 minutes'),
  (45, 8, 'post', 'Penthouse in C-Scheme, 4 BHK with a private terrace. Serious NRI buyer wanted. #cscheme #luxury', 'listing', 42000000, 'C-Scheme', 26.906, 75.806, interval '8 hours'),
  (46, 28, 'post', 'Helped a family of five get their PMAY subsidy today. 2.3 lakh less on their loan! #pmay #affordablehousing', null, null, null, null, null, interval '9 hours'),
  (47, 36, 'post', 'Chambal riverfront flats, 2 and 3 BHK, possession in March. Kota''s best address. #kota #flats', 'listing', 4800000, 'Kunhadi', 25.205, 75.832, interval '10 hours'),
  (48, 4, 'post', 'Aravali Heights tower B is fully sold. Tower C bookings open, same price till the 31st. #openhouse #sirsiroad', null, null, null, null, null, interval '11 hours'),
  (49, 34, 'post', 'Small shop on rent in Johari Bazaar, 120 sq ft, ideal for jewellery or textiles. #rent #oldcity', 'rental', 22000, 'Johari Bazaar', 26.920, 75.826, interval '12 hours'),
  (50, 23, 'post', 'Bhiwadi industrial plots, 500 to 2000 sq m, RIICO area. Factory owners from Gurgaon are asking daily. #bhiwadi #industrial', null, null, null, null, null, interval '13 hours'),
  (51, 13, 'post', 'Which do your buyers prefer: a new flat with a 2 year wait or a resale ready to move? Mine are 70% resale this year. #markettrend', null, null, null, null, null, interval '14 hours'),
  (52, 38, 'post', 'Kalwar Road plot, 100 sq yd, under 20 lakh. Perfect for first-time buyers. #kalwarroad #plots', 'listing', 1850000, 'Kalwar Road', 26.968, 75.705, interval '15 hours'),
  (53, 10, 'post', '3 rooms free in a girls'' PG near Gopalpura from 1 January. #pg #rent', 'rental', 8000, 'Gopalpura', 26.874, 75.786, interval '16 hours'),
  (54, 20, 'post', 'Villa in Durgapura, 300 sq yd, 5 bedrooms, home theatre and a lawn. Viewing by appointment. #luxury #villas', 'listing', 38000000, 'Durgapura', 26.843, 75.793, interval '17 hours'),
  (55, 35, 'short_update', 'Ajmer Road site visit on Sunday, two seats left in our car. Who''s coming? #sitevisit', null, null, null, null, null, interval '18 hours'),
  (56, 25, 'post', 'Before buying farmland, check three things: jamabandi, mutation and road access in the revenue map. #land #registrytips', null, null, null, null, null, interval '20 hours'),
  (57, 26, 'post', 'Jodhpur buyers: SBI and Bank of Baroda both cut home loan rates this month. #homeloans #jodhpur', null, null, null, null, null, interval '22 hours'),
  (58, 32, 'post', 'Designed my client''s home myself before selling them the plot 😄 Architecture plus real estate is a great mix. #villas', null, null, null, null, null, interval '1 day'),
  (59, 17, 'post', 'Godown on Sikar Road, 5000 sq ft, 24 ft height, truck access. On lease. #commercial #godown', 'rental', 120000, 'Sikar Road', 26.968, 75.770, interval '1 day 2 hours'),
  (60, 6, 'post', 'Gulmohar Greens phase 2: 60% sold in 3 weeks. Thank you to every associate who brought clients 🙏 #newlaunch', null, null, null, null, null, interval '1 day 4 hours'),
  (61, 29, 'post', 'Homestay land near Badi lake, 1 bigha with a lake view. Tourism zone. #udaipur #land', 'listing', 9500000, 'Badi', 24.612, 73.645, interval '1 day 6 hours'),
  (62, 37, 'post', 'Loan approved in 7 days for a self-employed buyer! The trick: 3 years of ITR ready in one folder. #homeloans', null, null, null, null, null, interval '1 day 8 hours'),
  (63, 18, 'post', 'Sitapura industrial area workers want rentals close by. Owners in Pratap Nagar, this is your chance. #pratapnagar #rent', null, null, null, null, null, interval '1 day 10 hours'),
  (64, 11, 'post', 'Kota coaching hub plots: 3 deals closed this week. Investors from Jaipur and Ajmer. #kota', null, null, null, null, null, interval '1 day 12 hours'),
  (65, 27, 'post', 'Showroom on JLN Marg, 2200 sq ft, double height glass front. Ideal for cars or furniture. #commercial', 'listing', 65000000, 'JLN Marg', 26.873, 75.811, interval '1 day 15 hours'),
  (66, 16, 'post', 'Studio flat on rent in Mahesh Nagar, furnished, all bills included. #rent #maheshnagar', 'rental', 11000, 'Mahesh Nagar', 26.881, 75.792, interval '1 day 18 hours'),
  (67, 21, 'post', 'Kishangarh marble belt: plots near the new airport road picking up. #ajmer #plots', null, null, null, null, null, interval '1 day 21 hours'),
  (68, 13, 'post', 'Corner 3 BHK in Vaishali Nagar, park facing, 2 covered parkings. #vaishalinagar #resale', 'listing', 9200000, 'Vaishali Nagar', 26.913, 75.743, interval '2 days'),
  (69, 39, 'post', 'Arora Heights site visit Sunday 11 am. Lunch for associates and clients. #sitevisit #newlaunch', 'visit', null, 'Pratap Nagar', 26.801, 75.822, interval '2 days 3 hours'),
  (70, 28, 'post', '1 BHK affordable flat in Sanganer, under the state housing scheme. #affordablehousing #sanganer', 'listing', 1650000, 'Sanganer', 26.820, 75.794, interval '2 days 5 hours'),
  (71, 5, 'post', 'Twelve years in this business and one rule never failed me: never hide a problem from the buyer. #tips', null, null, null, null, null, interval '2 days 8 hours'),
  (72, 33, 'post', 'Farmland on Jaisalmer Road, 10 bigha with a tube well. Good for solar too. #jodhpur #farmland', 'listing', 12000000, 'Jaisalmer Road', 26.310, 72.950, interval '2 days 11 hours'),
  (73, 22, 'post', 'What is the one document you always ask for before a site visit? Learning from all of you. #newassociate #question', null, null, null, null, null, interval '2 days 14 hours'),
  (74, 24, 'post', 'Room on rent in a family home, Triveni Nagar, for a working woman. #rent #triveninagar', 'rental', 6500, 'Triveni Nagar', 26.836, 75.807, interval '2 days 18 hours'),
  (75, 20, 'post', 'Women associates of Jaipur, our monthly meetup is on the 20th. New members welcome 💪 #womeninrealestate', null, null, null, null, null, interval '3 days'),
  (76, 31, 'post', 'Plot in Pratap Nagar, 120 sq yd, housing board scheme, all dues clear. #pratapnagar #plots', 'listing', 3600000, 'Pratap Nagar', 26.799, 75.825, interval '3 days 4 hours'),
  (77, 15, 'post', 'Shop in Sardarpura market, Jodhpur, 200 sq ft. Rented to a bank, 7% yearly return. #jodhpur #commercial', 'listing', 6000000, 'Sardarpura', 26.288, 73.011, interval '3 days 8 hours'),
  (78, 36, 'post', 'Kota flats: possession in 3 months, 10% down payment only. #kota #flats', null, null, null, null, null, interval '3 days 12 hours'),
  (79, 7, 'post', 'Reminder: from January, the agent RERA renewal fee goes up. Renew this month. #rera', null, null, null, null, null, interval '4 days'),
  (80, 32, 'post', 'Villa in Gopalpura, 4 bedrooms, corner plot, modern design. Open house Saturday. #gopalpura #villas', 'visit', null, 'Gopalpura', 26.872, 75.784, interval '4 days 6 hours'),
  (81, 40, 'post', '2 BHK on rent in Vaishali Nagar, Ajmer, near the bus stand. #ajmer #rent', 'rental', 9000, 'Vaishali Nagar, Ajmer', 26.475, 74.640, interval '4 days 12 hours'),
  (82, 25, 'post', 'Agra Road farmhouse, 3 bigha, mango orchard and a small cottage. #farmhouse #agraroad', 'listing', 21000000, 'Agra Road', 26.905, 75.940, interval '5 days'),
  (83, 37, 'post', 'Balance transfer can save your buyer lakhs on an old loan. Ask me how. #homeloans', null, null, null, null, null, interval '5 days 8 hours'),
  (84, 17, 'post', 'Tonk Road ground floor shops are the most asked-for space in Jaipur right now. Owners, call me. #tonkroad #commercial', null, null, null, null, null, interval '6 days'),
  (85, 12, 'post', 'PMAY camp at Sanganer on Saturday. Bring Aadhaar, income proof and two photos. #pmay', 'visit', null, 'Sanganer', 26.818, 75.796, interval '6 days 6 hours'),
  (86, 14, 'post', 'Udaipur wedding season means a lot of NRI families buy second homes. Have your listings ready. #udaipur', null, null, null, null, null, interval '7 days'),
  (87, 3, 'post', 'Shop in Raja Park, 180 sq ft, corner, on rent. #rajapark #rent', 'rental', 32000, 'Raja Park', 26.892, 75.828, interval '8 days'),
  (88, 19, 'post', 'Flat near Allen Samyak campus, 3 rooms, for 6 students. #kota #rent', 'rental', 24000, 'Talwandi', 25.140, 75.840, interval '9 days'),
  (89, 38, 'post', 'Sikar Road plots, JDA approved, 30 ft road, under 25 lakh. #sikarroad #plots', 'listing', 2400000, 'Sikar Road', 26.975, 75.775, interval '10 days'),
  (90, 13, 'post', 'Joined ProCap today. Looking forward to learning and growing with all of you! 🙏', null, null, null, null, null, interval '14 days')
) as v(n, author, kind, body, listing_kind, price_rupees, locality, lat, lng, age);

insert into public.post_likes (post_id, user_id, created_at)
select post.id, person.id, post.created_at + interval '8 minutes'
from public.posts post
join public.profiles person on person.id <> post.author_id and person.id::text like 'd0000000-%'
where post.id between pg_temp.id('d1', 27) and pg_temp.id('d1', 90)
  and pg_temp.pick(post.id::text, person.id::text, 3)
  and post.created_at + interval '8 minutes' < now()
on conflict do nothing;

insert into public.post_comments (post_id, author_id, body, created_at)
select pg_temp.id('d1', post), pg_temp.person(author), body, now() - age
from (values
  (27, 20, 'Congratulations Rahul! 👏', interval '5 minutes'),
  (27, 4, 'Great work. Which bank did the loan?', interval '3 minutes'),
  (28, 3, 'What is the rent expectation if the owner wants to lease instead?', interval '20 minutes'),
  (28, 27, 'I have a pharmacy chain looking on Tonk Road. Sending you a message.', interval '15 minutes'),
  (29, 8, 'Same here, two NRI calls from Dubai this week.', interval '30 minutes'),
  (30, 5, 'Very good location, I know the area. Clear title?', interval '55 minutes'),
  (30, 25, 'Yes sir, all papers ready. Happy to share.', interval '45 minutes'),
  (31, 24, 'I have one in Malviya Nagar sector 7 for 9500. Sharing details.', interval '1 hour'),
  (32, 18, 'Will bring two clients on Saturday.', interval '1 hour 20 minutes'),
  (32, 22, 'Can new associates join the meet too?', interval '1 hour 10 minutes'),
  (32, 32, 'Of course Tanvi, everyone is welcome!', interval '1 hour'),
  (33, 26, 'Jhalamand is the next big area for sure.', interval '1 hour 30 minutes'),
  (34, 38, 'Rate per sq yd?', interval '2 hours'),
  (34, 18, '32,500 per sq yd, a little negotiable.', interval '1 hour 50 minutes'),
  (35, 12, 'So true. Lost a deal last month because of this.', interval '2 hours 30 minutes'),
  (35, 28, 'Thank you for the tip!', interval '2 hours 10 minutes'),
  (36, 16, 'Is there a lift? My client''s mother will stay.', interval '2 hours 40 minutes'),
  (37, 29, 'Beautiful property. I have a Mumbai buyer interested.', interval '3 hours'),
  (38, 17, 'Good rate for that location.', interval '3 hours 30 minutes'),
  (39, 20, 'Well done Tanvi! The first one is always special 😊', interval '4 hours'),
  (39, 32, 'Keep going, you will close it 💪', interval '3 hours 50 minutes'),
  (39, 5, 'Always take the patta copy with you. Buyers trust it.', interval '3 hours 40 minutes'),
  (40, 35, 'I will be at the site all week, call me for visits.', interval '4 hours 30 minutes'),
  (42, 13, 'Registered. See you on Friday.', interval '5 hours'),
  (42, 22, 'Is the meet open to new associates?', interval '4 hours 50 minutes'),
  (43, 13, 'Good price for Mansarovar.', interval '6 hours'),
  (45, 20, 'I have an NRI client in London looking for exactly this.', interval '7 hours 30 minutes'),
  (46, 12, 'Wonderful! PMAY changes lives.', interval '8 hours 30 minutes'),
  (48, 2, 'Congratulations team Aravali!', interval '10 hours'),
  (50, 15, 'Jodhpur has a new RIICO area too, worth a look.', interval '12 hours'),
  (51, 30, 'Mostly resale for me too. Buyers don''t want to wait.', interval '13 hours'),
  (51, 39, 'New launches are better value though, if the builder is good.', interval '12 hours 30 minutes'),
  (51, 8, 'Depends on the buyer. NRI buyers prefer new.', interval '12 hours'),
  (52, 31, 'Good option for first-time buyers.', interval '14 hours'),
  (54, 8, 'Lovely property Nisha!', interval '16 hours'),
  (55, 38, 'Count me in!', interval '17 hours'),
  (56, 33, 'Very useful. Road access is where most people get cheated.', interval '19 hours'),
  (56, 21, 'Saving this post.', interval '18 hours'),
  (58, 20, 'That''s a great service to offer clients!', interval '23 hours'),
  (60, 4, 'Congratulations! Phase 3 next?', interval '1 day 2 hours'),
  (62, 26, 'Can you share the bank name?', interval '1 day 6 hours'),
  (62, 37, 'Bank of Baroda, Malviya Nagar branch.', interval '1 day 5 hours'),
  (65, 17, 'One car brand is looking on JLN Marg, will connect you.', interval '1 day 12 hours'),
  (68, 37, 'I can help the buyer with the loan.', interval '1 day 22 hours'),
  (71, 13, 'Best advice on this app 🙏', interval '2 days 6 hours'),
  (71, 22, 'Noted sir. Thank you.', interval '2 days 4 hours'),
  (71, 25, 'Couldn''t agree more.', interval '2 days 2 hours'),
  (73, 7, 'The patta or allotment letter, always.', interval '2 days 12 hours'),
  (73, 5, 'And the 90-A order for land.', interval '2 days 11 hours'),
  (73, 31, 'Jamabandi copy for farmland.', interval '2 days 10 hours'),
  (75, 24, 'I will be there!', interval '2 days 20 hours'),
  (75, 32, 'Looking forward to it 💐', interval '2 days 18 hours'),
  (79, 18, 'Thanks for the reminder.', interval '3 days 20 hours'),
  (82, 5, 'Mango orchard farmhouses sell fast. Good one.', interval '4 days 20 hours'),
  (86, 29, 'Very true, our busiest season.', interval '6 days 20 hours'),
  (90, 2, 'Welcome Rahul!', interval '13 days 20 hours'),
  (90, 20, 'Welcome to ProCap 🙏', interval '13 days 18 hours')
) as v(post, author, body, age);

-- A few comments from other people on the demo person's posts, so their notifications are full.
insert into public.post_comments (post_id, author_id, body, created_at)
select post.id, pg_temp.person(v.author), v.body, now() - v.age
from (values (13, 'Very useful post, thank you!', interval '2 hours'),
             (20, 'I have a client for this. Calling you.', interval '1 hour'),
             (32, 'Can we do a site visit together this week?', interval '30 minutes')) as v(author, body, age)
cross join lateral (select id from public.posts where author_id = 'd0000000-0000-4000-8000-000000000001'
                    order by created_at desc limit 1) post;

-------------------------------------------------------------------------------
-- Communities and sub-groups, with threads
-------------------------------------------------------------------------------
insert into public.community_groups (id, parent_id, name, description, city, created_by, created_at)
select pg_temp.id('d2', n), case when parent is null then null else pg_temp.id('d2', parent) end, name, description,
  city, pg_temp.person(creator), now() - age
from (values
  (5, null::integer, 'Jodhpur Property Circle', 'Plots, flats and shops across Jodhpur. Deals, rates and site visits.', 'jodhpur', 15, interval '35 days'),
  (6, null, 'Udaipur Lake City Realtors', 'Villas, homestays and resort land around Udaipur.', 'udaipur', 29, interval '32 days'),
  (7, null, 'Commercial Space Jaipur', 'Shops, offices, showrooms and godowns on sale and lease.', 'jaipur', 17, interval '28 days'),
  (8, null, 'Home Loans and Finance', 'Banks, rates, CIBIL, subsidies and paperwork for your buyers.', 'jaipur', 37, interval '25 days'),
  (9, null, 'Women in Real Estate Rajasthan', 'A place for women associates to share, learn and grow together.', 'jaipur', 20, interval '22 days'),
  (10, null, 'Kota Students Housing', 'Hostels, PGs and flats for students in Kota.', 'kota', 19, interval '18 days'),
  (11, null, 'Farmhouse and Land Deals', 'Farmhouses, agricultural land and conversions around Jaipur.', 'jaipur', 25, interval '15 days'),
  (12, null, 'Luxury Homes Jaipur', 'Villas, penthouses and premium flats for NRI and corporate buyers.', 'jaipur', 32, interval '12 days'),
  (13, 1, 'Ajmer Road Plots', 'Plots between Bhankrota and Mahindra SEZ.', 'jaipur', 2, interval '20 days'),
  (14, 1, 'Jagatpura and Sitapura', 'Plots and villas in South-East Jaipur.', 'jaipur', 18, interval '14 days'),
  (15, 7, 'Shops on Tonk Road', 'Ground floor shops and showrooms along Tonk Road.', 'jaipur', 27, interval '10 days'),
  (16, 8, 'First Home Buyers', 'Help first-time buyers with loans and PMAY.', 'jaipur', 37, interval '9 days'),
  (17, 2, 'RERA Agent Registration', 'Step by step help with agent registration and renewal.', 'jaipur', 7, interval '8 days'),
  (18, 3, 'PG and Hostels', 'PG rooms and hostels for students and working people.', 'jaipur', 24, interval '6 days')
) as v(n, parent, name, description, city, creator, age);

-- Members: the creator as admin; about three in four people of the city; the demo person in the Jaipur ones they
-- would care about. A sub-group's members come from its group, and its creator must be in the group first.
insert into public.community_group_members (group_id, user_id, role)
select pg_temp.id('d2', parent), pg_temp.person(creator), 'member'
from (values (1, 18), (7, 27), (8, 37), (2, 7), (3, 24)) as v(parent, creator)
on conflict do nothing;

insert into public.community_group_members (group_id, user_id, role)
select grp.id, person.id, case when person.id = grp.created_by then 'admin' else 'member' end
from public.community_groups grp
join public.profiles person on person.city = grp.city and person.id::text like 'd0000000-%'
where grp.id between pg_temp.id('d2', 5) and pg_temp.id('d2', 12)
  and (person.id = grp.created_by or not pg_temp.pick(grp.id::text, person.id::text, 4))
on conflict do nothing;

insert into public.community_group_members (group_id, user_id, role)
select pg_temp.id('d2', n), 'd0000000-0000-4000-8000-000000000001', 'member' from unnest(array[7, 8, 11, 12, 13, 14]) n
on conflict do nothing;

insert into public.community_group_members (group_id, user_id, role)
select grp.id, member.user_id, case when member.user_id = grp.created_by then 'admin' else 'member' end
from public.community_groups grp
join public.community_group_members member on member.group_id = grp.parent_id and member.role <> 'removed'
where grp.id between pg_temp.id('d2', 13) and pg_temp.id('d2', 18)
  and (member.user_id = grp.created_by or member.user_id = 'd0000000-0000-4000-8000-000000000001'
       or pg_temp.pick(grp.id::text, member.user_id::text, 2))
on conflict do nothing;

insert into public.group_threads (id, group_id, author_id, title, body, created_at)
select pg_temp.id('d3', n), pg_temp.id('d2', grp), pg_temp.person(author), title, body, now() - age
from (values
  (5, 5, 15, 'Pal Road or Jhalamand for a 5 year investment?', 'A Jaipur investor asked me. What would you say?', interval '4 days'),
  (6, 5, 26, 'Which banks are fastest in Jodhpur right now?', null, interval '2 days'),
  (7, 6, 29, 'Homestay licence: what papers does the buyer need?', 'Lots of buyers want land for homestays near the lakes.', interval '6 days'),
  (8, 7, 17, 'What rent per sq ft are you seeing on Tonk Road?', 'Ground floor, main road facing.', interval '3 days'),
  (9, 7, 27, 'Lease agreements for offices: 3 years or 9 years?', null, interval '1 day'),
  (10, 8, 37, 'CIBIL below 700: what can the buyer do?', 'Two buyers this month with low scores. Ideas?', interval '5 days'),
  (11, 8, 28, 'PMAY 2.0: who qualifies now?', null, interval '2 days'),
  (12, 9, 20, 'How do you handle late evening site visits safely?', 'Sharing what works for me, add yours.', interval '7 days'),
  (13, 9, 24, 'Introduce yourself here 👋', 'Name, area, and what you sell.', interval '20 days'),
  (14, 10, 19, 'Hostel rents for the April season', 'What are owners asking near Talwandi and Landmark City?', interval '3 days'),
  (15, 11, 25, '90-A conversion: how long is it taking now?', null, interval '4 days'),
  (16, 11, 5, 'Farmhouse buyers want ready cottages. Worth building first?', null, interval '1 day'),
  (17, 12, 32, 'Which features sell a luxury villa fastest?', 'Home theatre, pool, lawn, smart home?', interval '5 days'),
  (18, 13, 2, 'Phase 3 rates on Ajmer Road', 'Share what you are hearing from builders.', interval '2 days'),
  (19, 14, 18, 'Sitapura plots near the industrial area: good for rentals?', null, interval '3 days'),
  (20, 15, 27, 'Best corner shops still available on Tonk Road', null, interval '2 days'),
  (21, 16, 37, 'Checklist for a first-time buyer''s loan file', 'Let us build one list for everyone.', interval '4 days'),
  (22, 17, 7, 'Renewal process step by step', 'Writing it out here for everyone.', interval '3 days')
) as v(n, grp, author, title, body, age);

insert into public.group_thread_replies (thread_id, author_id, body, created_at)
select pg_temp.id('d3', thread), pg_temp.person(author), body, now() - age
from (values
  (5, 33, 'Jhalamand. Pal Road is already priced in.', interval '3 days 20 hours'),
  (5, 26, 'Pal Road for safety, Jhalamand for growth.', interval '3 days 12 hours'),
  (6, 15, 'SBI Shastri Nagar did 10 days for my client.', interval '1 day 20 hours'),
  (7, 14, 'Land use change and a fire NOC, plus registration with the tourism department.', interval '5 days 20 hours'),
  (8, 3, 'About 250 to 300 per sq ft near the metro.', interval '2 days 20 hours'),
  (8, 34, 'Less in the service lanes, around 180.', interval '2 days 10 hours'),
  (9, 17, '9 years with a 3 year lock-in is standard for banks.', interval '20 hours'),
  (10, 26, 'Add a co-applicant with a good score.', interval '4 days 20 hours'),
  (10, 12, 'Small finance banks accept lower scores, at a higher rate.', interval '4 days 10 hours'),
  (10, 37, 'And clear any small dues first, the score moves in 45 days.', interval '4 days'),
  (11, 37, 'Income up to 18 lakh a year, first home, and the house in the woman''s name or joint.', interval '1 day 20 hours'),
  (12, 32, 'I always share live location with my family and meet clients at the site gate, not their car.', interval '6 days 20 hours'),
  (12, 4, 'Same. And I avoid visits after 7 pm.', interval '6 days 10 hours'),
  (12, 24, 'Good tips. I take a colleague along for new clients.', interval '6 days'),
  (13, 30, 'Sneha, Mansarovar, resale flats 🙂', interval '19 days'),
  (13, 16, 'Simran, Malviya Nagar, rentals.', interval '18 days'),
  (13, 34, 'Aisha, old city, shops on rent.', interval '17 days'),
  (13, 22, 'Tanvi, new launches. Just started!', interval '10 days'),
  (14, 36, '12 to 15 thousand for a single room with food.', interval '2 days 20 hours'),
  (15, 25, 'About 3 months if the file is complete.', interval '3 days 20 hours'),
  (15, 5, 'Took 4 months for mine last year.', interval '3 days 10 hours'),
  (16, 25, 'Yes, a small cottage doubles the interest.', interval '20 hours'),
  (17, 20, 'A pool and a lawn. Everything else is a bonus.', interval '4 days 20 hours'),
  (17, 8, 'Smart home features impress NRI buyers.', interval '4 days 10 hours'),
  (18, 35, 'Builders are quoting 19,000 to 21,000 per sq yd.', interval '1 day 20 hours'),
  (18, 2, 'Pink City Realty phase 3 starts at 18,500.', interval '1 day 12 hours'),
  (19, 31, 'Yes, workers want rooms within 2 km.', interval '2 days 20 hours'),
  (20, 17, 'Two left near Gopalpura bypass. Message me.', interval '1 day 20 hours'),
  (21, 28, 'Aadhaar, PAN, 6 months of bank statements, salary slips or ITR.', interval '3 days 20 hours'),
  (21, 12, 'Property papers and the sale agreement too.', interval '3 days 12 hours'),
  (22, 18, 'Thank you! Renewed mine yesterday using this.', interval '2 days')
) as v(thread, author, body, age);

insert into public.group_thread_upvotes (thread_id, user_id)
select thread.id, member.user_id
from public.group_threads thread
join public.community_group_members member on member.group_id = thread.group_id and member.role <> 'removed'
where thread.id between pg_temp.id('d3', 5) and pg_temp.id('d3', 22) and member.user_id <> thread.author_id
  and pg_temp.pick(thread.id::text, member.user_id::text, 2)
on conflict do nothing;
update public.group_threads thread
set upvote_count = (select count(*) from public.group_thread_upvotes vote where vote.thread_id = thread.id)
where thread.id between pg_temp.id('d3', 5) and pg_temp.id('d3', 22);

-------------------------------------------------------------------------------
-- Companies, projects, offers, recruiting
-------------------------------------------------------------------------------
insert into public.companies (id, name, city, about, created_by, created_at)
select pg_temp.id('d4', n), name, city, about, pg_temp.person(owner), now() - age
from (values
  (4, 'Marwar Estates', 'jodhpur', 'Plotted colonies and shopping complexes in Jodhpur since 2012.', 15, interval '50 days'),
  (5, 'Lakecity Realtors', 'udaipur', 'Villas, homestays and resort land around the lakes of Udaipur.', 29, interval '42 days'),
  (6, 'Shekhawat Land Co.', 'jaipur', 'Farmhouse estates on Delhi Road and Agra Road with clear titles.', 25, interval '38 days'),
  (7, 'Skyline Developers', 'jaipur', 'Office towers and showrooms on Tonk Road and JLN Marg.', 27, interval '33 days'),
  (8, 'Chambal Homes', 'kota', 'Riverfront flats and plotted townships in Kota.', 36, interval '27 days'),
  (9, 'Arora Infra', 'jaipur', 'Mid-size flats and villas in Pratap Nagar, Jagatpura and Ajmer Road.', 39, interval '21 days'),
  (10, 'Kothari Township', 'jaipur', 'Gated villa townships designed by architects, Jagatpura.', 32, interval '16 days')
) as v(n, name, city, about, owner, age);

insert into public.company_members (company_id, user_id, role)
select pg_temp.id('d4', company), pg_temp.person(person), role
from (values (4, 15, 'owner'), (4, 26, 'editor'), (5, 29, 'owner'), (5, 14, 'editor'), (6, 25, 'owner'),
             (7, 27, 'owner'), (8, 36, 'owner'), (8, 19, 'editor'), (9, 39, 'owner'), (9, 22, 'editor'),
             (10, 32, 'owner')) as v(company, person, role);

insert into public.company_projects (company_id, name, locality, description, created_at)
select pg_temp.id('d4', company), name, locality, description, now() - age
from (values
  (4, 'Marwar Residency', 'Pal Road', 'JDA approved plots, 150 to 300 sq yd, with a park in every block.', interval '40 days'),
  (4, 'Sardarpura Trade Centre', 'Sardarpura', 'Shops and offices in the heart of Jodhpur.', interval '20 days'),
  (5, 'Fateh Sagar Villas', 'Fatehpura', '4 bedroom villas with lake views.', interval '35 days'),
  (5, 'Badi Lake Homestays', 'Badi', 'Plots for homestays in the tourism zone.', interval '15 days'),
  (6, 'Amer Farms', 'Delhi Road', '1 to 3 bigha farmhouse plots, 90-A converted.', interval '30 days'),
  (6, 'Mango Orchard Estate', 'Agra Road', 'Farmhouses inside a mango orchard.', interval '10 days'),
  (7, 'Skyline Business Park', 'Tonk Road', 'Grade A offices near the metro, from 600 sq ft.', interval '25 days'),
  (7, 'Skyline Showrooms', 'JLN Marg', 'Double height showrooms on the main road.', interval '8 days'),
  (8, 'Chambal Riverfront', 'Kunhadi', '2 and 3 BHK flats facing the riverfront.', interval '20 days'),
  (9, 'Arora Heights', 'Pratap Nagar', '2 and 3 BHK flats, possession in 2027.', interval '18 days'),
  (9, 'Arora Villas', 'Ajmer Road', 'Independent villas, 4 BHK.', interval '6 days'),
  (10, 'Kothari Greens', 'Jagatpura', 'Gated villa plots, 250 to 500 sq yd, with a club house.', interval '12 days')
) as v(company, name, locality, description, age);

insert into public.company_offers (company_id, kind, title, details, starts_on, ends_on, created_by)
select pg_temp.id('d4', company), kind, title, details, current_date - started, current_date + ends, pg_temp.person(creator)
from (values
  (4, 'incentive', 'Extra 1% on Marwar Residency', 'On every plot booked this month.', 3, 27, 15),
  (5, 'target', 'Sell 2 villas, win a weekend at a lake resort', 'For associates who close 2 Fateh Sagar Villas bookings.', 5, 40, 29),
  (6, 'incentive', '₹25,000 bonus per farmhouse', 'For each Amer Farms booking before the new year.', 7, 20, 25),
  (7, 'incentive', 'One month''s rent as commission', 'For every Skyline Business Park office leased.', 2, 60, 27),
  (8, 'target', 'Book 5 flats, get a gold coin', 'Chambal Riverfront bookings in December.', 1, 30, 36),
  (9, 'incentive', 'Extra 1% for the first 50 bookings', 'Arora Heights channel partner launch offer.', 4, 25, 39),
  (10, 'target', 'Top associate of the month gets ₹1 lakh', 'Most Kothari Greens bookings this month.', 6, 24, 32)
) as v(company, kind, title, details, started, ends, creator);

insert into public.offer_views (offer_id, user_id, created_at)
select o.id, p.id, now() - interval '1 day'
from public.company_offers o join public.profiles p on p.id::text like 'd0000000-%'
where pg_temp.pick(o.id::text, p.id::text, 2)
on conflict do nothing;
insert into public.offer_opt_ins (offer_id, user_id, created_at)
select v.offer_id, v.user_id, now() - interval '20 hours'
from public.offer_views v where pg_temp.pick(v.user_id::text, v.offer_id::text, 4)
on conflict do nothing;

insert into public.company_follows (company_id, user_id)
select c.id, p.id
from public.companies c join public.profiles p on p.id::text like 'd0000000-%'
where c.id between pg_temp.id('d4', 4) and pg_temp.id('d4', 10) and pg_temp.pick(c.id::text, p.id::text, 2)
on conflict do nothing;

insert into public.contact_requests (company_id, person_id, sent_by, message, status, created_at, decided_at)
select pg_temp.id('d4', company), person, pg_temp.person(sender), message, status, now() - age,
  case when status = 'declined' then now() - age + interval '2 hours' end
from (values
  (6, 'd0000000-0000-4000-8000-000000000001'::uuid, 25, 'Namaste! We are adding associates for Amer Farms on Delhi Road. ₹25,000 bonus per booking. Interested?', 'pending', interval '6 hours'),
  (9, 'd0000000-0000-4000-8000-000000000001', 39, 'Hello, we saw your profile and would love you in the Arora Heights channel partner programme. Extra 1% for early bookings.', 'pending', interval '1 day'),
  (9, pg_temp.person(16), 39, 'We are looking for associates in Malviya Nagar for Arora Heights. Can we talk?', 'pending', interval '2 days'),
  (9, pg_temp.person(30), 39, 'Join our channel partner programme for Arora Heights, Pratap Nagar.', 'pending', interval '3 days'),
  (9, pg_temp.person(24), 39, 'Would you like to sell Arora Heights flats? Good commission.', 'declined', interval '4 days'),
  (7, pg_temp.person(34), 27, 'We need associates for office leasing on Tonk Road. One month''s rent as commission.', 'pending', interval '1 day'),
  (10, pg_temp.person(18), 32, 'Your Jagatpura plot experience is exactly what Kothari Greens needs. Let''s talk.', 'pending', interval '2 days')
) as v(company, person, sender, message, status, age);

-------------------------------------------------------------------------------
-- Chats: five more direct chats and three group chats for the demo person
-------------------------------------------------------------------------------
insert into public.conversations (id, kind, direct_key, title, created_by, created_at)
select pg_temp.id('d5', n), kind,
  case when kind = 'direct' then least('d0000000-0000-4000-8000-000000000001', pg_temp.person(other)::text) || ':'
    || greatest('d0000000-0000-4000-8000-000000000001', pg_temp.person(other)::text) end,
  title, pg_temp.person(creator),
  now() - age
from (values
  (5, 'direct', 13, null, 13, interval '5 days'),
  (6, 'direct', 17, null, 1, interval '4 days'),
  (7, 'direct', 20, null, 20, interval '2 days'),
  (8, 'direct', 25, null, 25, interval '3 days'),
  (9, 'direct', 32, null, 32, interval '1 day'),
  (10, 'group', null, 'Jagatpura deals', 1, interval '6 days'),
  (11, 'group', null, 'Weekend site visits', 20, interval '4 days'),
  (12, 'group', null, 'Home loan help', 37, interval '3 days')
) as v(n, kind, other, title, creator, age);

insert into public.conversation_members (conversation_id, user_id, role)
select pg_temp.id('d5', chat), pg_temp.person(person),
  role
from (values
  (5, 1, 'member'), (5, 13, 'member'), (6, 1, 'member'), (6, 17, 'member'), (7, 1, 'member'), (7, 20, 'member'),
  (8, 1, 'member'), (8, 25, 'member'), (9, 1, 'member'), (9, 32, 'member'),
  (10, 1, 'admin'), (10, 13, 'member'), (10, 18, 'member'), (10, 22, 'member'), (10, 32, 'member'), (10, 38, 'member'),
  (11, 20, 'admin'), (11, 1, 'member'), (11, 4, 'member'), (11, 27, 'member'), (11, 35, 'member'), (11, 39, 'member'),
  (12, 37, 'admin'), (12, 1, 'member'), (12, 12, 'member'), (12, 28, 'member'), (12, 30, 'member')
) as v(chat, person, role);

insert into public.messages (conversation_id, sender_id, body, created_at)
select pg_temp.id('d5', chat), pg_temp.person(sender),
  body, now() - age
from (values
  (5, 13, 'Hi! I saw your post about the Jagatpura plot requirement.', interval '5 days'),
  (5, 1, 'Yes, still looking. 200 sq yd, east facing.', interval '5 days' - interval '10 minutes'),
  (5, 13, 'I don''t have one there, but my friend Ritu does. Shall I connect you?', interval '5 days' - interval '30 minutes'),
  (5, 1, 'Please do, thank you!', interval '5 days' - interval '35 minutes'),
  (5, 13, 'Also, I have a 3 BHK resale in Vaishali Nagar if any of your clients needs one.', interval '6 hours'),
  (5, 1, 'Send me the details, I have one family looking in West Jaipur.', interval '5 hours'),
  (6, 1, 'Imran bhai, any ground floor shop on Tonk Road under 1 crore?', interval '4 days'),
  (6, 17, 'One near the metro, 350 sq ft, 98 lakh. Owner is flexible.', interval '4 days' - interval '20 minutes'),
  (6, 1, 'My client wants to see it on Saturday.', interval '3 days'),
  (6, 17, 'Done. 11 am at the shop. I''ll send the location.', interval '3 days' - interval '15 minutes'),
  (6, 17, 'The owner agreed to 94 lakh 👍', interval '2 hours'),
  (7, 20, 'Hello! My NRI client in London wants a 3 BHK in C-Scheme. You mentioned one?', interval '2 days'),
  (7, 1, 'Yes, 1.35 Cr, ready to move. I can do a video call tour tomorrow.', interval '2 days' - interval '25 minutes'),
  (7, 20, 'Perfect. 9 pm India time works for them.', interval '1 day 23 hours'),
  (7, 20, 'They loved it! They want to talk about the price.', interval '40 minutes'),
  (8, 25, 'I have a client for a farmhouse plot. Do you have buyers asking for Delhi Road?', interval '3 days'),
  (8, 1, 'Not right now, but I''ll keep you in mind sir.', interval '3 days' - interval '1 hour'),
  (8, 25, 'Our Amer Farms project has a ₹25,000 bonus per booking this month.', interval '1 day'),
  (8, 1, 'That''s good. Please send the brochure.', interval '23 hours'),
  (8, 25, 'Sent on WhatsApp too. Site visit any day.', interval '22 hours'),
  (9, 32, 'Hi! Would you like to join our associate meet for Kothari Greens on Saturday?', interval '1 day'),
  (9, 1, 'Sure, what time?', interval '23 hours'),
  (9, 32, '4 pm at the site. Tea and snacks 🙂', interval '22 hours'),
  (9, 32, 'Also, the top associate this month gets ₹1 lakh!', interval '25 minutes'),
  (10, 1, 'Made this group for Jagatpura deals. Share plots and requirements here.', interval '6 days'),
  (10, 18, 'Great idea! I have 4 JDA plots there right now.', interval '6 days' - interval '20 minutes'),
  (10, 32, 'Kothari Greens is in Jagatpura too, villa plots from 250 sq yd.', interval '5 days'),
  (10, 38, 'Any buyer for 100 sq yd? I have two near the railway station.', interval '4 days'),
  (10, 22, 'Can I bring my first client for a visit with someone here?', interval '3 days'),
  (10, 18, 'Of course Tanvi, come with me on Sunday.', interval '3 days' - interval '10 minutes'),
  (10, 13, 'Rates near Mahal Road are up 6% since Diwali.', interval '1 day'),
  (10, 18, 'Sunday visit at 10 am, meet at the Jagatpura flyover.', interval '1 hour'),
  (11, 20, 'This weekend: Saturday Durgapura villa, Sunday Ajmer Road plots.', interval '4 days'),
  (11, 4, 'I''ll come for Sunday.', interval '4 days' - interval '30 minutes'),
  (11, 35, 'I''ll drive, there are two seats left.', interval '3 days'),
  (11, 27, 'Can we add the Skyline showroom on Monday?', interval '2 days'),
  (11, 39, 'And Arora Heights the next weekend please 🙏', interval '1 day'),
  (11, 20, 'Done. Sharing the plan for next week tomorrow.', interval '3 hours'),
  (12, 37, 'Ask your loan questions here. I reply every evening.', interval '3 days'),
  (12, 28, 'Can a buyer with a 680 CIBIL get a loan?', interval '3 days' - interval '2 hours'),
  (12, 37, 'Yes, from a small finance bank, or add a co-applicant with a good score.', interval '2 days'),
  (12, 30, 'What is the best rate for women buyers this month?', interval '1 day'),
  (12, 37, 'SBI has 0.05% less for women. Bank of Baroda is close.', interval '20 hours'),
  (12, 12, 'Thank you sir, very helpful 🙏', interval '2 hours')
) as v(chat, sender, body, age);

update public.conversation_members member set joined_at = c.created_at
from public.conversations c
where c.id = member.conversation_id and c.id between pg_temp.id('d5', 5) and pg_temp.id('d5', 12);

-- The demo person has read four of the new chats and not the other four, so the Unread filter has something to show.
update public.conversation_members member set read_up_to = (
  select max(created_at) - case when member.conversation_id in (pg_temp.id('d5', 7), pg_temp.id('d5', 9),
    pg_temp.id('d5', 10), pg_temp.id('d5', 11)) then interval '1 second' else interval '0' end
  from public.messages message where message.conversation_id = member.conversation_id)
where member.user_id = 'd0000000-0000-4000-8000-000000000001'
  and member.conversation_id between pg_temp.id('d5', 5) and pg_temp.id('d5', 12);

-------------------------------------------------------------------------------
-- Q&A: ten more questions
-------------------------------------------------------------------------------
insert into public.questions (id, author_id, topic, title, body, created_at)
select pg_temp.id('d6', n), pg_temp.person(author), topic, title, body, now() - age
from (values
  (1, 22, 'rera_legal', 'Do I need my own RERA registration if I work under a company?', 'I am new and work with a bigger associate.', interval '3 days'),
  (2, 16, 'rentals', 'How much security deposit is normal for a flat in Jaipur?', null, interval '2 days 12 hours'),
  (3, 30, 'society', 'Can a society stop an owner from renting out the flat?', 'One society in Mansarovar is refusing tenants.', interval '2 days'),
  (4, 21, 'land', 'What is the difference between khasra and khatoni?', null, interval '1 day 20 hours'),
  (5, 26, 'home_loans', 'Can a buyer get a home loan for a plot only, without construction?', null, interval '1 day 12 hours'),
  (6, 34, 'taxes_fees', 'Who pays the brokerage GST, the buyer or the seller?', null, interval '1 day 4 hours'),
  (7, 38, 'land', 'Is a society patta plot safe to buy in 2026?', 'Clients keep asking me.', interval '20 hours'),
  (8, 19, 'rentals', 'Do students in Kota need a police verification for rent?', null, interval '14 hours'),
  (9, 28, 'home_loans', 'How long does the PMAY subsidy take to reach the loan account?', null, interval '9 hours'),
  (10, 40, 'taxes_fees', 'What is TDS on property purchase above 50 lakh?', null, interval '3 hours')
) as v(n, author, topic, title, body, age);

insert into public.answers (id, question_id, author_id, body, created_at)
select pg_temp.id('d7', n), pg_temp.id('d6', question), pg_temp.person(author), body, now() - age
from (values
  (1, 1, 7, 'Yes. Every agent who brings buyers needs their own RERA registration, even if they work with a company.', interval '2 days 20 hours'),
  (2, 1, 2, 'It is quick to do online. Join the RERA Agent Registration sub-group, the steps are there.', interval '2 days 16 hours'),
  (3, 2, 24, 'Two months of rent is common. Some owners in posh areas ask for three.', interval '2 days 8 hours'),
  (4, 2, 10, 'For PGs it is usually one month.', interval '2 days 4 hours'),
  (5, 3, 31, 'No. A society cannot stop an owner from renting, but it can ask for tenant details and police verification.', interval '1 day 20 hours'),
  (6, 4, 25, 'Khasra is the plot number in the revenue map. Khatoni lists who owns which khasra.', interval '1 day 16 hours'),
  (7, 4, 33, 'Always check both before any land deal.', interval '1 day 12 hours'),
  (8, 5, 37, 'Yes, many banks give plot loans, usually up to 70% of the value, if construction starts within 2 to 3 years.', interval '1 day 8 hours'),
  (9, 6, 27, 'GST applies to the brokerage, paid by whoever pays the brokerage, usually both sides pay their own.', interval '1 day'),
  (10, 7, 5, 'Only if the society is regularised by JDA. Otherwise the loan is hard and the buyer takes a risk.', interval '16 hours'),
  (11, 7, 18, 'Ask for the JDA regularisation letter. No letter, no deal.', interval '12 hours'),
  (12, 8, 36, 'Yes, police verification of tenants is required in Kota. Most hostel owners do it online.', interval '10 hours'),
  (13, 9, 37, 'Usually 3 to 4 months after the first disbursement.', interval '6 hours'),
  (14, 10, 17, 'The buyer deducts 1% TDS and deposits it with Form 26QB within 30 days.', interval '1 hour')
) as v(n, question, author, body, age);

update public.questions q set accepted_answer_id = v.answer
from (values (pg_temp.id('d6', 1), pg_temp.id('d7', 1)), (pg_temp.id('d6', 4), pg_temp.id('d7', 6)),
             (pg_temp.id('d6', 5), pg_temp.id('d7', 8))) as v(question, answer)
where q.id = v.question;

insert into public.question_votes (question_id, user_id)
select q.id, p.id from public.questions q, public.profiles p
where q.id between pg_temp.id('d6', 1) and pg_temp.id('d6', 10) and p.id::text like 'd0000000-%' and p.id <> q.author_id
  and pg_temp.pick(q.id::text, p.id::text, 3)
on conflict do nothing;
insert into public.answer_votes (answer_id, user_id)
select a.id, p.id from public.answers a, public.profiles p
where a.id between pg_temp.id('d7', 1) and pg_temp.id('d7', 14) and p.id::text like 'd0000000-%' and p.id <> a.author_id
  and pg_temp.pick(a.id::text, p.id::text, 2)
on conflict do nothing;

-------------------------------------------------------------------------------
-- Portfolios, saved posts, games, invites
-------------------------------------------------------------------------------
insert into public.portfolio_items (user_id, kind, title, detail, year)
select pg_temp.person(person), kind, title, detail, year
from (values
  (13, 'achievement', '25 resale flats sold in 2025', 'Vaishali Nagar and Mansarovar', 2025),
  (13, 'project', '3 BHK resale, Vaishali Nagar', 'Closed in 18 days', 2026),
  (17, 'achievement', 'Leased 40 shops on Tonk Road', 'Banks, pharmacies and showrooms', 2024),
  (20, 'achievement', 'Top NRI associate, Agarwal Homes', 'Buyers from 6 countries', 2025),
  (20, 'project', 'Penthouse, C-Scheme', 'Sold to a family in Dubai', 2026),
  (25, 'project', 'Amer Farms', '60 farmhouse plots sold', 2025),
  (32, 'project', 'Kothari Greens', 'Designed and launched the township', 2026),
  (37, 'achievement', '300 home loans arranged', 'With 8 banks', 2026)
) as v(person, kind, title, detail, year);

insert into public.saved_posts (user_id, post_id)
select 'd0000000-0000-4000-8000-000000000001', pg_temp.id('d1', n) from unnest(array[28, 35, 45, 56, 62, 71]) n
on conflict do nothing;

insert into public.game_progress (user_id, game_id, levels_solved, stars, streak, last_played_on)
select pg_temp.person(p.n), g, 2 + abs(hashtext(p.n || g)) % 30, 0, abs(hashtext(g || p.n)) % 8,
  current_date - (abs(hashtext(p.n::text)) % 3)
from new_people p, unnest(array['realty_rush', 'tower_sort', 'smash_city']) g
where not pg_temp.pick(p.n::text, g, 4)
on conflict do nothing;
update public.game_progress set stars = levels_solved * 2 + streak
where user_id in (select pg_temp.person(n) from new_people);

insert into public.invites (invitee_id, inviter_id, created_at)
select pg_temp.person(invitee), pg_temp.person(inviter),
  now() - interval '5 days'
from (values (16, 1), (22, 1), (30, 1), (24, 20), (34, 20), (35, 2), (40, 21)) as v(invitee, inviter)
on conflict do nothing;

commit;

-- The tables cron fills hourly or nightly, filled now.
select private.refresh_trending_hashtags();
select private.refresh_points_leaderboard();
select private.refresh_viral_weekly((date_trunc('week', now()) - interval '8 weeks')::date);
select private.refresh_city_insights((date_trunc('week', now()) - interval '8 weeks')::date);
