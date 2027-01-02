-- Demo data for the ProCap demo project only (never production, never the local test database: tests expect it
-- empty). Every person, company and phone number here is made up.
-- Sign in as the demo person with test number 91 99999 00001 and code 123456 (a test OTP set on the demo project).
-- Run once on an empty database: psql "$DEMO_DB_URL" -v ON_ERROR_STOP=1 -f supabase/demo/demo_data.sql

begin;

-- People: d001 is the demo person; the rest are other Jaipur-area associates. Phones 9100001000xx are not real
-- mobile numbers (Indian mobiles start with 6 to 9).
-- The sign-in server finds a person only with these set: its instance id, empty (not NULL) token columns, and a
-- phone identity. Without them, the test number fails with "users_phone_key already exists".
insert into auth.users (instance_id, id, phone, aud, role, phone_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token, created_at, updated_at)
select '00000000-0000-0000-0000-000000000000', person.id::uuid, person.phone, 'authenticated', 'authenticated', now(),
  '{"provider": "phone", "providers": ["phone"]}', '{}', '', '', '', '', '', '', '', '', now(), now()
from (values
  ('d0000000-0000-4000-8000-000000000001', '919999900001'),
  ('d0000000-0000-4000-8000-000000000002', '910000100002'),
  ('d0000000-0000-4000-8000-000000000003', '910000100003'),
  ('d0000000-0000-4000-8000-000000000004', '910000100004'),
  ('d0000000-0000-4000-8000-000000000005', '910000100005'),
  ('d0000000-0000-4000-8000-000000000006', '910000100006'),
  ('d0000000-0000-4000-8000-000000000007', '910000100007'),
  ('d0000000-0000-4000-8000-000000000008', '910000100008'),
  ('d0000000-0000-4000-8000-000000000009', '910000100009'),
  ('d0000000-0000-4000-8000-000000000010', '910000100010'),
  ('d0000000-0000-4000-8000-000000000011', '910000100011'),
  ('d0000000-0000-4000-8000-000000000012', '910000100012')) as person(id, phone);
insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select id::text, id, jsonb_build_object('sub', id::text, 'phone', phone, 'phone_verified', true), 'phone', now(), now()
from auth.users where id::text like 'd0000000-%';

insert into public.profiles (id, full_name, city, company_name, confirmed_adult, skills, education, experience_years, verified) values
  ('d0000000-0000-4000-8000-000000000001', 'Aarav Mehta', 'jaipur', 'Mehta Properties', true, '{Plots,Resale flats,Home loans}', 'B.Com, University of Rajasthan', 4, true),
  ('d0000000-0000-4000-8000-000000000002', 'Priya Sharma', 'jaipur', 'Pink City Realty', true, '{JDA plots,Villas}', 'MBA', 7, true),
  ('d0000000-0000-4000-8000-000000000003', 'Rohit Agarwal', 'jaipur', null, true, '{Commercial shops,Rentals}', null, 3, false),
  ('d0000000-0000-4000-8000-000000000004', 'Neha Choudhary', 'jaipur', 'Aravali Homes', true, '{Flats,Site visits}', 'BBA', 5, true),
  ('d0000000-0000-4000-8000-000000000005', 'Vikram Singh Rathore', 'jaipur', null, true, '{Farmhouses,Agricultural land}', null, 12, true),
  ('d0000000-0000-4000-8000-000000000006', 'Anjali Gupta', 'jaipur', 'Gulmohar Developers', true, '{New launches,Channel sales}', 'B.Tech', 2, false),
  ('d0000000-0000-4000-8000-000000000007', 'Suresh Kumawat', 'jaipur', null, true, '{Plots,Registry help}', null, 9, false),
  ('d0000000-0000-4000-8000-000000000008', 'Kavita Jain', 'jaipur', 'Jain Estates', true, '{Luxury flats,NRI clients}', 'M.Com', 6, true),
  ('d0000000-0000-4000-8000-000000000009', 'Manish Saini', 'ajmer', null, true, '{Plots}', null, 1, false),
  ('d0000000-0000-4000-8000-000000000010', 'Pooja Yadav', 'jaipur', null, true, '{Rentals,PG and hostels}', 'B.A.', 2, false),
  ('d0000000-0000-4000-8000-000000000011', 'Deepak Meena', 'kota', 'Meena Associates', true, '{Plots,Flats}', null, 8, true),
  ('d0000000-0000-4000-8000-000000000012', 'Sunita Bairwa', 'jaipur', null, true, '{Affordable housing,PMAY}', null, 3, false);

-- Verified people have an approved RERA request behind their tick (no certificate file: nobody opens it in the demo).
insert into public.verification_requests (user_id, rera_number, certificate_path, status, reviewed_at, created_at)
select id, 'RAJ/A/2026/' || lpad((row_number() over (order by id))::text, 4, '0'), id || '/rera-demo.jpg', 'approved',
  now() - interval '3 days', now() - interval '4 days'
from public.profiles where verified and id::text like 'd0000000-%';

-- Everyone agreed to the core notice, the feed and recruiters; two in three also allow a public web page.
insert into public.consents (user_id, kind, granted, notice_version)
select person.id, kind, kind <> 'public_web_profile' or person.n % 3 <> 0, '2026-11-14'
from (select id, row_number() over (order by id) as n from public.profiles where id::text like 'd0000000-%') person
cross join unnest(array['core', 'personalised_feed', 'recruiter_visibility', 'public_web_profile']) as kind;

-- Aarav and five people follow each other (friends), two more follow him, and he follows one himself.
-- 'accepted' rows are followed both ways, 'pending' ones one way.
with linked (requester_id, addressee_id, status, created_at, connected_at) as (
values
  ('d0000000-0000-4000-8000-000000000002'::uuid, 'd0000000-0000-4000-8000-000000000001'::uuid, 'accepted', now() - interval '20 days', now() - interval '19 days'),
  ('d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000004', 'accepted', now() - interval '15 days', now() - interval '15 days'),
  ('d0000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '12 days', now() - interval '11 days'),
  ('d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000008', 'accepted', now() - interval '9 days', now() - interval '8 days'),
  ('d0000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001', 'accepted', now() - interval '6 days', now() - interval '6 days'),
  ('d0000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000001', 'pending', now() - interval '5 hours', null),
  ('d0000000-0000-4000-8000-000000000012', 'd0000000-0000-4000-8000-000000000001', 'pending', now() - interval '40 minutes', null),
  ('d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000011', 'pending', now() - interval '2 days', null),
  ('d0000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000004', 'accepted', now() - interval '30 days', now() - interval '30 days'),
  ('d0000000-0000-4000-8000-000000000008', 'd0000000-0000-4000-8000-000000000005', 'accepted', now() - interval '25 days', now() - interval '24 days')
)
insert into public.follows (follower_id, followee_id, created_at)
select requester_id, addressee_id, created_at from linked
union all
select addressee_id, requester_id, connected_at from linked where status = 'accepted'
on conflict do nothing;

insert into public.follows (follower_id, followee_id) values
  ('d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000006'),
  ('d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000010'),
  ('d0000000-0000-4000-8000-000000000009', 'd0000000-0000-4000-8000-000000000001'),
  ('d0000000-0000-4000-8000-000000000010', 'd0000000-0000-4000-8000-000000000001');

-- Posts over the last few days; hashtags are picked out by the posts trigger.
insert into public.posts (id, author_id, body, created_at) values
  ('d1000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'New JDA approved plots on Ajmer Road, 150 to 300 sq yd. Site visit this Sunday 10 am, message me to join. #jaipur #jdaplots', now() - interval '25 minutes'),
  ('d1000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000004', 'Closed my 3rd deal this month 🎉 2 BHK in Mansarovar, buyer got the loan approved in 9 days. Thank you team! #mansarovar #sold', now() - interval '1 hour'),
  ('d1000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000005', 'Tip for new associates: always check the patta and the 90-A conversion order before you show agricultural land to a buyer. Saves a lot of trouble later. #registrytips', now() - interval '2 hours'),
  ('d1000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000008', 'NRI client looking for a 3 BHK in Vaishali Nagar or C-Scheme, budget 1.2 to 1.5 Cr, ready to move. Any leads? Sharing commission. #vaishalinagar #requirement', now() - interval '3 hours'),
  ('d1000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000003', 'Shop for rent near Raja Park market, 220 sq ft, ground floor. ₹28,000 per month. #rent #rajapark', now() - interval '5 hours'),
  ('d1000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000006', 'Gulmohar Greens phase 2 bookings open! Associates get an extra 0.5% on bookings before 30 November. Ask me for the brochure. #newlaunch #jaipur', now() - interval '7 hours'),
  ('d1000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000001', 'Looking for a 200 sq yd plot in Jagatpura for a client, east facing preferred. Budget 45 to 55 lakh. #jagatpura #requirement', now() - interval '9 hours'),
  ('d1000000-0000-4000-8000-000000000008', 'd0000000-0000-4000-8000-000000000007', 'RERA registration of a project can be checked on the RERA Rajasthan website in two minutes. Always show the number to your buyer, it builds trust. #rera', now() - interval '14 hours'),
  ('d1000000-0000-4000-8000-000000000009', 'd0000000-0000-4000-8000-000000000010', 'Two PG rooms free near Malviya Nagar for working girls, food included. #rent #malviyanagar', now() - interval '20 hours'),
  ('d1000000-0000-4000-8000-000000000010', 'd0000000-0000-4000-8000-000000000012', 'PMAY subsidy still helps first-time buyers a lot. Happy to explain the paperwork to anyone who needs it. #pmay #homeloans', now() - interval '1 day'),
  ('d1000000-0000-4000-8000-000000000011', 'd0000000-0000-4000-8000-000000000002', 'Prices on Tonk Road went up about 8% this year. Good time for resale owners. #jaipur #markettrend', now() - interval '1 day 4 hours'),
  ('d1000000-0000-4000-8000-000000000012', 'd0000000-0000-4000-8000-000000000011', 'Kota market update: plots near the new coaching hub moving fast. Investors from Jaipur are welcome to call. #kota', now() - interval '1 day 8 hours'),
  ('d1000000-0000-4000-8000-000000000013', 'd0000000-0000-4000-8000-000000000004', 'Weekend open house at Aravali Heights, Sirsi Road. Bring your clients, tea and snacks on us ☕ #openhouse', now() - interval '2 days'),
  ('d1000000-0000-4000-8000-000000000014', 'd0000000-0000-4000-8000-000000000005', 'Farmhouse land on Delhi Road, 1 bigha, road facing. Serious buyers only. #farmhouse', now() - interval '2 days 6 hours'),
  ('d1000000-0000-4000-8000-000000000015', 'd0000000-0000-4000-8000-000000000001', 'Got my RERA verification tick today ✅ Feels good. #rera', now() - interval '3 days'),
  ('d1000000-0000-4000-8000-000000000016', 'd0000000-0000-4000-8000-000000000008', 'Which bank is fastest for home loans this month? Mine took 3 weeks last time. #homeloans', now() - interval '3 days 5 hours'),
  ('d1000000-0000-4000-8000-000000000017', 'd0000000-0000-4000-8000-000000000009', 'Started as an associate in Ajmer this week. Excited to learn from all of you! 🙏', now() - interval '4 days'),
  ('d1000000-0000-4000-8000-000000000018', 'd0000000-0000-4000-8000-000000000006', 'Site visit photos from Gulmohar Greens coming soon. 40% of phase 1 already sold. #newlaunch', now() - interval '5 days');

-- Likes and comments go through the normal triggers, so the counts and Aarav's notifications are real.
insert into public.post_likes (post_id, user_id, created_at)
select post.id, person.id, post.created_at + interval '10 minutes'
from public.posts post
join public.profiles person on person.id <> post.author_id
where post.id::text like 'd1000000-%' and person.id::text like 'd0000000-%'
  and (get_byte(decode(md5(post.id::text || person.id::text), 'hex'), 0) % 3) = 0;

insert into public.post_comments (post_id, author_id, body, created_at) values
  ('d1000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'I will come with two clients. Please share the location.', now() - interval '15 minutes'),
  ('d1000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000007', 'What is the rate per sq yd?', now() - interval '10 minutes'),
  ('d1000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000002', 'Congratulations Neha! 👏', now() - interval '50 minutes'),
  ('d1000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000008', 'Great work. Which bank?', now() - interval '45 minutes'),
  ('d1000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001', 'I have one in C-Scheme, sending you details in chat.', now() - interval '2 hours'),
  ('d1000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000005', 'I know an owner near Sitapura, will call you.', now() - interval '8 hours'),
  ('d1000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000003', 'Check Gulmohar Greens, they have east facing plots.', now() - interval '6 hours'),
  ('d1000000-0000-4000-8000-000000000015', 'd0000000-0000-4000-8000-000000000002', 'Well deserved 👍', now() - interval '2 days 20 hours'),
  ('d1000000-0000-4000-8000-000000000016', 'd0000000-0000-4000-8000-000000000012', 'SBI was quick for my client, about 10 days.', now() - interval '3 days'),
  ('d1000000-0000-4000-8000-000000000017', 'd0000000-0000-4000-8000-000000000001', 'Welcome Manish! Ask anything here.', now() - interval '3 days 20 hours');

-- Groups (the member trigger keeps member_count right) with threads and replies.
insert into public.community_groups (id, name, description, city, created_by, created_at) values
  ('d2000000-0000-4000-8000-000000000001', 'Jaipur Plot Dealers', 'Plots, JDA approvals and site visits across Jaipur.', 'jaipur', 'd0000000-0000-4000-8000-000000000002', now() - interval '40 days'),
  ('d2000000-0000-4000-8000-000000000002', 'RERA Help Desk', 'Questions about RERA registration, documents and rules.', 'jaipur', 'd0000000-0000-4000-8000-000000000007', now() - interval '30 days'),
  ('d2000000-0000-4000-8000-000000000003', 'Rentals and PG Jaipur', 'Shops, flats and PG rooms for rent.', 'jaipur', 'd0000000-0000-4000-8000-000000000010', now() - interval '20 days'),
  ('d2000000-0000-4000-8000-000000000004', 'New Associates Jaipur', 'Just started? Learn the basics with others.', 'jaipur', 'd0000000-0000-4000-8000-000000000005', now() - interval '10 days');

insert into public.community_group_members (group_id, user_id, role)
select grp.id, person.id, case when person.id = grp.created_by then 'admin' else 'member' end
from public.community_groups grp
join public.profiles person on person.city = 'jaipur'
where grp.id::text like 'd2000000-%' and person.id::text like 'd0000000-%'
  and (person.id = grp.created_by or (get_byte(decode(md5(grp.id::text || person.id::text), 'hex'), 0) % 4) <> 0);

insert into public.group_threads (id, group_id, author_id, title, body, upvote_count, created_at) values
  ('d3000000-0000-4000-8000-000000000001', 'd2000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000005', 'Best areas for plots under 30 lakh?', 'Clients keep asking. Where do you send them?', 0, now() - interval '3 days'),
  ('d3000000-0000-4000-8000-000000000002', 'd2000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'JDA vs society patta: how do you explain it to buyers?', null, 0, now() - interval '1 day'),
  ('d3000000-0000-4000-8000-000000000003', 'd2000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000007', 'Documents needed for agent RERA registration', 'PAN, Aadhaar, photo, address proof and the fee. Anything else?', 0, now() - interval '5 days'),
  ('d3000000-0000-4000-8000-000000000004', 'd2000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000012', 'How did you get your first client?', null, 0, now() - interval '2 days');

insert into public.group_thread_replies (thread_id, author_id, body, created_at) values
  ('d3000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'Ajmer Road beyond Bhankrota, and Diggi Road.', now() - interval '2 days 20 hours'),
  ('d3000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000007', 'Kalwar Road is still under 30 lakh for 100 sq yd.', now() - interval '2 days 10 hours'),
  ('d3000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000005', 'I tell them JDA patta means the loan is easy. Society patta needs regularisation first.', now() - interval '20 hours'),
  ('d3000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000008', 'Also the GST number if you have one.', now() - interval '4 days'),
  ('d3000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000005', 'From my own family and friends. Then they sent their friends.', now() - interval '1 day 12 hours'),
  ('d3000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001', 'WhatsApp status with good photos of every site visit worked for me.', now() - interval '1 day');

insert into public.group_thread_upvotes (thread_id, user_id)
select thread.id, member.user_id
from public.group_threads thread
join public.community_group_members member on member.group_id = thread.group_id
where thread.id::text like 'd3000000-%' and member.user_id <> thread.author_id
  and (get_byte(decode(md5(thread.id::text || member.user_id::text), 'hex'), 0) % 2) = 0;
update public.group_threads thread set upvote_count = (select count(*) from public.group_thread_upvotes vote where vote.thread_id = thread.id)
where thread.id::text like 'd3000000-%';

-- Developer companies with projects and offers.
insert into public.companies (id, name, city, about, created_by, created_at) values
  ('d4000000-0000-4000-8000-000000000001', 'Gulmohar Developers', 'jaipur', 'Plotted townships and villas on Ajmer Road and Jagatpura since 2009.', 'd0000000-0000-4000-8000-000000000006', now() - interval '60 days'),
  ('d4000000-0000-4000-8000-000000000002', 'Aravali Homes', 'jaipur', 'Affordable 2 and 3 BHK flats near Sirsi Road and Vaishali Nagar.', 'd0000000-0000-4000-8000-000000000004', now() - interval '45 days'),
  ('d4000000-0000-4000-8000-000000000003', 'Pink City Infra', 'jaipur', 'Commercial complexes and shops on Tonk Road.', null, now() - interval '30 days');

insert into public.company_members (company_id, user_id, role) values
  ('d4000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000006', 'owner'),
  ('d4000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000004', 'owner');

insert into public.company_projects (company_id, name, locality, description) values
  ('d4000000-0000-4000-8000-000000000001', 'Gulmohar Greens Phase 2', 'Ajmer Road', 'JDA approved plots, 111 to 300 sq yd, with a club house.'),
  ('d4000000-0000-4000-8000-000000000001', 'Gulmohar Villas', 'Jagatpura', '3 and 4 BHK independent villas.'),
  ('d4000000-0000-4000-8000-000000000002', 'Aravali Heights', 'Sirsi Road', '2 and 3 BHK flats, ready to move.'),
  ('d4000000-0000-4000-8000-000000000003', 'Pink City Trade Centre', 'Tonk Road', 'Shops and offices near the metro.');

insert into public.company_offers (company_id, kind, title, details, starts_on, ends_on, created_by) values
  ('d4000000-0000-4000-8000-000000000001', 'incentive', 'Extra 0.5% on Phase 2 bookings', 'For every booking made before the end of the month.', current_date - 5, current_date + 15, 'd0000000-0000-4000-8000-000000000006'),
  ('d4000000-0000-4000-8000-000000000002', 'target', 'Book 3 flats, win a trip to Udaipur', 'For associates who close 3 bookings at Aravali Heights.', current_date - 2, current_date + 28, 'd0000000-0000-4000-8000-000000000004');

insert into public.company_follows (company_id, user_id)
select company.id, person.id
from public.companies company
join public.profiles person on person.id::text like 'd0000000-%'
where company.id::text like 'd4000000-%' and (get_byte(decode(md5(company.id::text || person.id::text), 'hex'), 0) % 2) = 0;

-- Chats: three direct chats and one group chat for Aarav. The messages trigger fills each chat's last message.
insert into public.conversations (id, kind, direct_key, title, created_by, created_at) values
  ('d5000000-0000-4000-8000-000000000001', 'direct', 'd0000000-0000-4000-8000-000000000001:d0000000-0000-4000-8000-000000000002', null, 'd0000000-0000-4000-8000-000000000002', now() - interval '3 days'),
  ('d5000000-0000-4000-8000-000000000002', 'direct', 'd0000000-0000-4000-8000-000000000001:d0000000-0000-4000-8000-000000000008', null, 'd0000000-0000-4000-8000-000000000001', now() - interval '2 hours'),
  ('d5000000-0000-4000-8000-000000000003', 'direct', 'd0000000-0000-4000-8000-000000000001:d0000000-0000-4000-8000-000000000005', null, 'd0000000-0000-4000-8000-000000000005', now() - interval '1 day'),
  ('d5000000-0000-4000-8000-000000000004', 'group', null, 'Sunday site visit', 'd0000000-0000-4000-8000-000000000002', now() - interval '6 hours');

insert into public.conversation_members (conversation_id, user_id, role) values
  ('d5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'member'),
  ('d5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'member'),
  ('d5000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000001', 'member'),
  ('d5000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000008', 'member'),
  ('d5000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001', 'member'),
  ('d5000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000005', 'member'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000002', 'admin'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001', 'member'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000004', 'member'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000007', 'member');

insert into public.messages (conversation_id, sender_id, body, created_at) values
  ('d5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'Hi Aarav, are you free for the Ajmer Road site visit on Sunday?', now() - interval '3 days'),
  ('d5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'Yes, I will bring two clients.', now() - interval '3 days' + interval '5 minutes'),
  ('d5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'Great. Rate is ₹18,500 per sq yd for now.', now() - interval '20 minutes'),
  ('d5000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000001', 'Kavita ji, I have a 3 BHK in C-Scheme for your NRI client. 1.35 Cr, ready to move.', now() - interval '2 hours'),
  ('d5000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000008', 'Perfect! Can you send photos? The client is on a call tonight.', now() - interval '90 minutes'),
  ('d5000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000005', 'There is an owner near Sitapura with a 200 sq yd east facing plot.', now() - interval '1 day'),
  ('d5000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001', 'Thank you sir! What is the asking price?', now() - interval '23 hours'),
  ('d5000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000005', '52 lakh, a little negotiable.', now() - interval '22 hours'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000002', 'Meeting point: Bhankrota petrol pump, 10 am Sunday.', now() - interval '6 hours'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000004', 'I will be there 👍', now() - interval '5 hours'),
  ('d5000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000007', 'Me too, with one client.', now() - interval '4 hours');

-- Everyone has been in their chat since it began, so a group's earlier messages are not hidden as from before they
-- joined (joined_at would otherwise be the time this script ran, after the back-dated messages).
update public.conversation_members member set joined_at = c.created_at
from public.conversations c
where c.id = member.conversation_id and c.id::text like 'd5000000-%';

-- Aarav has read everything except the newest message in each chat, so the chat list shows unread chats.
update public.conversation_members member set read_up_to = (
  select max(created_at) - interval '1 second' from public.messages message where message.conversation_id = member.conversation_id)
where member.user_id = 'd0000000-0000-4000-8000-000000000001' and member.conversation_id::text like 'd5000000-%';

insert into public.portfolio_items (user_id, kind, title, detail, year)
select 'd0000000-0000-4000-8000-000000000001', kind, title, detail, year
from (values ('achievement', '2 BHK resale, Mansarovar', 'Sold in 21 days', 2026),
             ('project', '150 sq yd plot, Jagatpura', 'First-time buyer', 2025)) as item(kind, title, detail, year);

select private.refresh_trending_hashtags();

commit;
