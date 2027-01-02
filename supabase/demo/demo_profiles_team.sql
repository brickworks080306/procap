-- Demo project only, run by demo_profiles.py: a big team under the demo person who signs in with 9999900001 (120 more
-- direct members and 1,700 under them, two levels deep), and projects and achievements on their profile.
-- No notifications or daily limits. Running it again changes nothing.

begin;
set local session_replication_role = replica;

create temp table me on commit drop as select id from auth.users where phone = '919999900001';
-- The demo person's followers come first, so their direct team are people who follow them.
create temp table people on commit drop as
select p.id, row_number() over (order by f.follower_id is null, hashtextextended(p.id::text, 11)) as place
from public.profiles p cross join me
left join public.follows f on f.follower_id = p.id and f.followee_id = me.id
where p.id::text like 'd5000000-%';

-- Places 1 to 120 are direct members. Every third of them leads some of 121 to 1420, a few leading many; and every
-- tenth of those leads some of 1421 to 1820.
create temp table links on commit drop as
select me.id as leader_id, p.id as member_id, p.place from people p, me where place <= 120
union all
select leader.id, p.id, p.place from people p
join people leader on leader.place = 1 + 3 * floor(40 * power((hashtextextended(p.id::text, 12) & 1023) / 1024.0, 1.6))
where p.place between 121 and 1420
union all
select leader.id, p.id, p.place from people p
join people leader on leader.place = 121 + 10 * (hashtextextended(p.id::text, 13) & 63)
where p.place between 1421 and 1820;

insert into public.team_links (leader_id, member_id, created_at, accepted_at)
select leader_id, member_id, since, since
from (select *, now() - interval '2 hours' - place * interval '65 minutes' as since from links) l
on conflict do nothing;
insert into public.team_settings (user_id, visibility) select member_id, 'everyone' from links on conflict do nothing;

insert into public.portfolio_items (id, user_id, kind, title, detail, year, created_at)
select ('d5500000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid, me.id, kind, title, detail, year, now() - i * interval '3 days'
from me, unnest(
  array['achievement', 'achievement', 'project', 'achievement', 'achievement', 'project', 'achievement', 'project', 'achievement', 'project', 'achievement', 'achievement'],
  array['Top associate of the month, Jaipur', '100 site visits in one month', 'Aravali Homes, Jagatpura', 'Team crossed 1,500 associates',
    '50 homes sold', 'Villa plots, Ajmer Road', 'Best team leader, Jaipur', 'Ready flats, Vaishali Nagar', 'Fastest sale: 6 days',
    'Shops on Tonk Road', '25 happy families', 'First home sold'],
  array['December 2026', 'With my whole team', '32 flats sold', 'Direct and under them', 'Across Jaipur', '18 plots sold', 'Voted by the team',
    '14 flats sold', '3 BHK in Malviya Nagar', '9 shops sold', 'All first-time buyers', '2 BHK in Mansarovar'],
  array[2026, 2026, 2026, 2026, 2026, 2026, 2025, 2025, 2025, 2024, 2024, 2023]
) with ordinality as t (kind, title, detail, year, i)
on conflict (id) do nothing;
commit;
