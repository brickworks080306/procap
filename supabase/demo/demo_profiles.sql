-- Demo project only, after demo_bulk.py: gives the demo person who signs in with 9999900001 about 1,250 followers and
-- 650 people they follow, and thoughts (text posts). demo_profiles.py runs it, then adds the pictures.
-- No notifications, points or daily limits. Running it again changes nothing.

begin;
set local session_replication_role = replica;

create function pg_temp.chance(seed text) returns double precision language sql immutable
  as $$ select (hashtextextended(seed, 7) & 1048575) / 1048576.0 $$;
create temp table me on commit drop as select id from auth.users where phone = '919999900001';

-- People with something to show (posts, tours, comments) always follow and are followed, and are the newest.
create temp table circle on commit drop as
select p.id, busy, pg_temp.chance('circle' || p.id) as draw,
  case when busy then now() - pg_temp.chance('since' || p.id) * interval '3 days'
    else now() - interval '3 days' - pg_temp.chance('since' || p.id) * interval '80 days' end as since
from public.profiles p, lateral (select exists (select 1 from public.posts where author_id = p.id)
  or exists (select 1 from public.tours where author_id = p.id) as busy) b
where p.id::text like 'd5000000-%';

insert into public.follows (follower_id, followee_id, created_at)
select c.id, me.id, c.since from circle c, me where c.busy or c.draw < 0.18
union all
select me.id, c.id, c.since + interval '5 minutes' from circle c, me where c.busy or c.draw < 0.06
on conflict do nothing;

insert into public.posts (id, author_id, kind, body, city, created_at)
select ('d5300000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid, me.id, 'post', body, 'jaipur',
  now() - i * interval '41 hours' - interval '90 minutes'
from me, unnest(array[
  'A buyer said no to me three times last year. Today the same buyer called first. Keep following up, kindly.',
  'What do you tell a family that loves the flat but not the price? I show them two more, then come back to the first one.',
  'Sunday plan: two site visits, one registry talk, and lunch at home for once.',
  'New associates: save every number with the area they want. In six months that list is worth gold. #tips',
  'Honest question: do you still print brochures, or is everything on the phone now?',
  'Rain or no rain, a promise is a promise. Site visit done. Shoes ruined, buyer happy.',
  'Jagatpura or Vaishali Nagar for a first home? Tell me why. #jaipur',
  'The best advice I got in my first year: listen for ten minutes before you show anything.',
  'Finished another ProCap course tonight. Slowly getting better at the paperwork part.',
  'Never rush an elderly seller. That house is forty years of their life.',
  'If you share a lead, share it fully: name, budget, area and timeline. It saves everyone time. #tips',
  'Two deals fell through this week. Starting Monday fresh. Who is with me?',
  'My team crossed fifty site visits this month. So proud of every one of them!',
  'Small thing that works: send the buyer a photo of the sunrise from the balcony, not just the kitchen.',
  'Which area in Jaipur will surprise everyone in 2027? My vote is Tonk Road. #jaipur',
  'Learned today: always ask who else in the family will decide. Then invite them too.'
]) with ordinality as t (body, i)
on conflict (id) do nothing;
commit;
