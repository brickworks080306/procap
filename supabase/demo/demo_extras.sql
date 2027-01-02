-- Demo project only, after demo_data.sql: what the base demo leaves empty, so every screen has something to show.
-- Maps (friends map and Nearby listings), Q&A, saved posts, games, invites, staff and reports, more follows, and the
-- hourly and nightly tables (leaderboard, trends, city insights) filled at once. demo_online.py replaces the demo
-- person's id (d…001) with the signed-in person's.

begin;

-- Follows: the demo person follows nine people and eleven follow back; others follow each other too.
insert into public.follows (follower_id, followee_id)
select 'd0000000-0000-4000-8000-000000000001', ('d0000000-0000-4000-8000-0000000000' || lpad(n::text, 2, '0'))::uuid
from generate_series(2, 10) n
union all
select ('d0000000-0000-4000-8000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'd0000000-0000-4000-8000-000000000001'
from generate_series(2, 12) n
union all
select ('d0000000-0000-4000-8000-0000000000' || lpad(a::text, 2, '0'))::uuid, ('d0000000-0000-4000-8000-0000000000' || lpad(b::text, 2, '0'))::uuid
from generate_series(2, 12) a, generate_series(2, 12) b where a <> b and (a + b) % 3 = 0
on conflict do nothing;

-- The friends map: the demo person and their friends allow it, each with an area around
-- Malviya Nagar, Jaipur (areas are kept to two decimals, about a kilometre).
insert into public.consents (user_id, kind, granted, notice_version)
select who, kind, true, '2026-11-14'
from unnest(array['d0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002',
  'd0000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000004',
  'd0000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000008']::uuid[]) who,
  unnest(array['location']) kind
union all
select 'd0000000-0000-4000-8000-000000000001', kind, true, '2026-11-14'
from unnest(array['personalised_feed', 'recruiter_visibility', 'public_web_profile']) kind;

insert into public.location_areas (user_id, lat, lng) values
  ('d0000000-0000-4000-8000-000000000001', 26.85, 75.81),
  ('d0000000-0000-4000-8000-000000000002', 26.87, 75.80),
  ('d0000000-0000-4000-8000-000000000003', 26.89, 75.82),
  ('d0000000-0000-4000-8000-000000000004', 26.84, 75.83),
  ('d0000000-0000-4000-8000-000000000005', 26.86, 75.78),
  ('d0000000-0000-4000-8000-000000000008', 26.83, 75.80)
on conflict (user_id) do update set lat = excluded.lat, lng = excluded.lng, updated_at = now();

-- Nearby: listings, site visits and rentals within 1 to 5 km of Malviya Nagar. Some existing posts become postings;
-- eight new ones (photos added by demo_online.py).
update public.posts p set listing_kind = v.kind, price_paise = v.price, locality = v.locality, lat = v.lat, lng = v.lng
from (values
  ('d1000000-0000-4000-8000-000000000001', 'listing', 4500000 * 100::bigint, 'Durgapura', 26.842, 75.795),
  ('d1000000-0000-4000-8000-000000000005', 'rental', 28000 * 100::bigint, 'Raja Park', 26.888, 75.824),
  ('d1000000-0000-4000-8000-000000000009', 'rental', 9000 * 100::bigint, 'Malviya Nagar', 26.853, 75.812),
  ('d1000000-0000-4000-8000-000000000013', 'visit', null, 'Jawahar Nagar', 26.879, 75.832),
  ('d1000000-0000-4000-8000-000000000006', 'listing', 3200000 * 100::bigint, 'Jagatpura', 26.832, 75.846),
  ('d1000000-0000-4000-8000-000000000011', 'listing', 6800000 * 100::bigint, 'Tonk Road', 26.861, 75.800),
  ('d1000000-0000-4000-8000-000000000014', 'listing', 9500000 * 100::bigint, 'Sanganer', 26.824, 75.790)
) as v(id, kind, price, locality, lat, lng)
where p.id = v.id::uuid;

insert into public.posts (id, author_id, body, listing_kind, price_paise, locality, lat, lng, created_at) values
  ('d1000000-0000-4000-8000-000000000019', 'd0000000-0000-4000-8000-000000000002', '3 BHK resale flat, 1650 sq ft, 4th floor with lift and covered parking. Ready to move. #resale', 'listing', 8200000 * 100::bigint, 'Malviya Nagar', 26.851, 75.815, now() - interval '5 hours'),
  ('d1000000-0000-4000-8000-000000000020', 'd0000000-0000-4000-8000-000000000004', '2 BHK on rent, semi-furnished, near the metro. Family preferred. #rent', 'rental', 16500 * 100::bigint, 'Gandhi Nagar', 26.872, 75.802, now() - interval '9 hours'),
  ('d1000000-0000-4000-8000-000000000021', 'd0000000-0000-4000-8000-000000000005', 'Site visit Saturday 11 am: JDA plots, 111 to 250 sq yd, 30 ft road. Meet at the gate. #sitevisit', 'visit', null, 'Sitapura', 26.811, 75.838, now() - interval '14 hours'),
  ('d1000000-0000-4000-8000-000000000022', 'd0000000-0000-4000-8000-000000000006', 'Independent house, 200 sq yd, 4 bedrooms, corner plot. Clear title, loan approved. #house', 'listing', 15500000 * 100::bigint, 'Bajaj Nagar', 26.866, 75.809, now() - interval '20 hours'),
  ('d1000000-0000-4000-8000-000000000023', 'd0000000-0000-4000-8000-000000000008', 'Office space on rent, 600 sq ft, first floor, main road facing. #commercial', 'rental', 35000 * 100::bigint, 'Tonk Road', 26.858, 75.803, now() - interval '1 day'),
  ('d1000000-0000-4000-8000-000000000024', 'd0000000-0000-4000-8000-000000000010', '1 BHK studio for students and working people, all bills included. #rent', 'rental', 8500 * 100::bigint, 'Malviya Nagar', 26.848, 75.818, now() - interval '30 hours'),
  ('d1000000-0000-4000-8000-000000000025', 'd0000000-0000-4000-8000-000000000003', 'Showroom for sale on the main market road, 900 sq ft with basement. #commercial', 'listing', 21000000 * 100::bigint, 'Durgapura', 26.838, 75.799, now() - interval '2 days'),
  ('d1000000-0000-4000-8000-000000000026', 'd0000000-0000-4000-8000-000000000001', 'Open house Sunday at Triveni Nagar: 2 and 3 BHK flats, bank loans on the spot. #openhouse', 'visit', null, 'Triveni Nagar', 26.836, 75.806, now() - interval '3 hours');

-- Q&A: questions in every topic, with answers, votes and one accepted answer. Counts come from the triggers.
insert into public.questions (id, author_id, topic, title, body, created_at) values
  ('d2000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000009', 'rera_legal', 'How do I check if a project is RERA registered in Rajasthan?', 'A client asked me today and I was not sure of the steps.', now() - interval '2 days'),
  ('d2000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000008', 'home_loans', 'Which bank gives the fastest home loan approval in Jaipur right now?', null, now() - interval '30 hours'),
  ('d2000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001', 'taxes_fees', 'What is the stamp duty for women buyers in Rajasthan?', 'Is it different for joint names?', now() - interval '20 hours'),
  ('d2000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000012', 'rentals', 'Is a rent agreement for 11 months enough, or should we register it?', null, now() - interval '12 hours'),
  ('d2000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000003', 'land', 'What does 90-A conversion mean for agricultural land?', 'Seeing this on many farmhouse listings.', now() - interval '6 hours'),
  ('d2000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000011', 'society', 'Who pays the society maintenance during a rental, owner or tenant?', null, now() - interval '2 hours');

insert into public.answers (id, question_id, author_id, body, created_at) values
  ('d3000000-0000-4000-8000-000000000001', 'd2000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000007', 'Open the RERA Rajasthan website, choose Registered Projects and search by project name or district. The certificate shows the registration number and validity.', now() - interval '40 hours'),
  ('d3000000-0000-4000-8000-000000000002', 'd2000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', 'Also ask the builder for the RERA number on the brochure and match it on the website.', now() - interval '38 hours'),
  ('d3000000-0000-4000-8000-000000000003', 'd2000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000004', 'SBI and HDFC were both about 10 days for my clients last month, if the papers are complete.', now() - interval '26 hours'),
  ('d3000000-0000-4000-8000-000000000004', 'd2000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000005', 'Women buyers pay a lower stamp duty than men in Rajasthan. For joint names with a man, the men''s rate applies to his share.', now() - interval '18 hours'),
  ('d3000000-0000-4000-8000-000000000005', 'd2000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000010', 'Check the latest rate on the IGRS Rajasthan site before registry, it changes with the budget.', now() - interval '16 hours'),
  ('d3000000-0000-4000-8000-000000000006', 'd2000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000005', '90-A is the order that converts agricultural land for residential or other use. Without it, you cannot get a building plan approved.', now() - interval '5 hours'),
  ('d3000000-0000-4000-8000-000000000007', 'd2000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001', 'For 11 months a notarised agreement is common, but registering it protects both sides if there is a dispute.', now() - interval '10 hours');

update public.questions set accepted_answer_id = 'd3000000-0000-4000-8000-000000000001' where id = 'd2000000-0000-4000-8000-000000000001';

insert into public.question_votes (question_id, user_id)
select q.id, p.id from public.questions q, public.profiles p
where q.id::text like 'd2000000-%' and p.id <> q.author_id and (hashtext(q.id::text || p.id::text) % 3) = 0
on conflict do nothing;
insert into public.answer_votes (answer_id, user_id)
select a.id, p.id from public.answers a, public.profiles p
where a.id::text like 'd3000000-%' and p.id <> a.author_id and (hashtext(a.id::text || p.id::text) % 2) = 0
on conflict do nothing;

-- Saved posts.
insert into public.saved_posts (user_id, post_id)
select 'd0000000-0000-4000-8000-000000000001', id::uuid from unnest(array[
  'd1000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000011', 'd1000000-0000-4000-8000-000000000013',
  'd1000000-0000-4000-8000-000000000019', 'd1000000-0000-4000-8000-000000000022']) id
on conflict do nothing;

-- Games: progress in all three for everyone who plays.
insert into public.game_progress (user_id, game_id, levels_solved, stars, streak, last_played_on)
select p.id, g, 3 + abs(hashtext(p.id::text || g)) % 25, 0, abs(hashtext(g || p.id::text)) % 6, current_date - (abs(hashtext(p.id::text)) % 3)
from public.profiles p, unnest(array['realty_rush', 'tower_sort', 'smash_city']) g
where p.id::text like 'd0000000-%' or p.id = 'd0000000-0000-4000-8000-000000000001'
on conflict do nothing;
update public.game_progress set stars = levels_solved * 2 + streak;

-- The demo person invited two newer associates (their team).
insert into public.invites (invitee_id, inviter_id) values
  ('d0000000-0000-4000-8000-000000000009', 'd0000000-0000-4000-8000-000000000001'),
  ('d0000000-0000-4000-8000-000000000012', 'd0000000-0000-4000-8000-000000000001')
on conflict do nothing;

-- The staff panel: the demo person is an admin, with a few reports waiting in the moderation queue.
insert into public.staff_members (user_id, role) values ('d0000000-0000-4000-8000-000000000001', 'admin')
on conflict (user_id) do update set role = 'admin';
insert into public.reports (reporter_id, subject_type, subject_id, reason, created_at) values
  ('d0000000-0000-4000-8000-000000000004', 'post', 'd1000000-0000-4000-8000-000000000014', 'spam', now() - interval '3 hours'),
  ('d0000000-0000-4000-8000-000000000007', 'post', 'd1000000-0000-4000-8000-000000000014', 'scam', now() - interval '2 hours'),
  ('d0000000-0000-4000-8000-000000000010', 'post', 'd1000000-0000-4000-8000-000000000012', 'other', now() - interval '1 hour')
on conflict do nothing;

-- A developer company wants to talk to the demo person (recruiting).
insert into public.contact_requests (company_id, person_id, sent_by, message, created_at)
select c.id, 'd0000000-0000-4000-8000-000000000001', m.user_id,
  'Hi Navya, we are hiring senior associates for our Jagatpura launch. Can we talk this week?', now() - interval '4 hours'
from public.companies c join public.company_members m on m.company_id = c.id
where m.user_id <> 'd0000000-0000-4000-8000-000000000001'
limit 1;

commit;

-- The tables cron fills hourly or nightly, filled now.
select private.refresh_trending_hashtags();
select private.refresh_points_leaderboard();
select private.refresh_viral_weekly((date_trunc('week', now()) - interval '8 weeks')::date);
select private.refresh_city_insights((date_trunc('week', now()) - interval '8 weeks')::date);
