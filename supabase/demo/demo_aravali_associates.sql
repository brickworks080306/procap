-- Makes everyone who already opted in to Aravali Homes' offers its active associates. They joined before opting in
-- was limited to associates (2026-12-19). Safe to run again.
insert into public.company_associates (company_id, user_id, status, joined_at)
select distinct o.company_id, i.user_id, 'active', now()
from public.offer_opt_ins i
join public.company_offers o on o.id = i.offer_id
where o.company_id = 'd4000000-0000-4000-8000-000000000002'
on conflict (company_id, user_id) do update set status = 'active', joined_at = coalesce(public.company_associates.joined_at, now()), ended_at = null;

select count(*) as aravali_associates from public.company_associates
where company_id = 'd4000000-0000-4000-8000-000000000002' and status = 'active';
