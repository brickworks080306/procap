-- Gives the profile's Team tab something to show on the demo project: a made-up team tree around the demo login
-- (+91 99999 00001, found by phone). Suresh leads Pooja, who leads the demo person; under them Gaurav and Hemant,
-- each with a team of their own; and an invite from Nisha waiting. Everyone in it shows their team to everyone.
-- Written straight into the tables, past the Silver and Bronze checks, because demo people have few points.
-- Demo project only: psql "$DEMO_DB_URL" -v ON_ERROR_STOP=1 -f supabase/demo/demo_teams.sql

create temp table demo_people on commit drop as
select code, case when code = 'me' then (select u.id from auth.users u where u.phone = '919999900001')
                  else ('d0000000-0000-4000-8000-0000000000' || code)::uuid end as id
from unnest(array['me', '07', '10', '19', '20', '21', '23', '27', '31']) code;

insert into public.team_links (leader_id, member_id, created_at, accepted_at)
select leader.id, member.id, now() - make_interval(days => links.days),
       case when links.accepted then now() - make_interval(days => links.days) end
from (values ('07', '10', 60, true), ('10', 'me', 45, true), ('me', '19', 30, true), ('me', '21', 20, true),
             ('19', '23', 15, true), ('19', '31', 10, true), ('21', '27', 5, true), ('20', 'me', 1, false))
     as links (leader_code, member_code, days, accepted)
join demo_people leader on leader.code = links.leader_code
join demo_people member on member.code = links.member_code
on conflict do nothing;

insert into public.team_settings (user_id, visibility)
select id, 'everyone' from demo_people where code <> '20'
on conflict (user_id) do update set visibility = excluded.visibility;
