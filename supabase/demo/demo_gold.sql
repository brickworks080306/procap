-- Lifts the demo login (+91 99999 00001) to Gold (1,500 points) so Boost post opens its options on the demo
-- project. Demo only; never part of the migrations. Running it again adds nothing (same source key).
insert into public.point_events (user_id, source, source_key, points)
select u.id, 'streak_week', 'demo: reach Gold', 1500 - coalesce((select sum(e.points) from public.point_events e where e.user_id = u.id), 0)
from auth.users u
where u.phone = '919999900001'
  and not exists (select 1 from public.point_events e where e.user_id = u.id and e.source_key = 'demo: reach Gold')
  and coalesce((select sum(e.points) from public.point_events e where e.user_id = u.id), 0) < 1500;

select coalesce(sum(e.points), 0) as points, private.current_level(u.id) as level
from auth.users u left join public.point_events e on e.user_id = u.id
where u.phone = '919999900001' group by u.id;
