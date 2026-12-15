-- A running boost on the demo project, so the Home feed shows a sponsored post: a photo post by Gulmohar Developers,
-- approved, aimed at everyone, for 30 days with a ₹5,000 budget, plus some views, taps and interested people so the
-- company's Ads page has numbers. Safe to run again: it replaces its own rows. Never part of the real migrations.
begin;

delete from public.posts where id = 'd5000000-0000-4000-8000-000000000001';

-- Reuses a photo of the staff member's own: post photos live in the writer's folder.
insert into public.posts (id, author_id, company_id, body, photos)
select 'd5000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000006', 'd4000000-0000-4000-8000-000000000001',
  'Gulmohar Greens, Vaishali Nagar: 2 and 3 BHK flats, possession in 2027. Site visits every Sunday. #VaishaliNagar',
  jsonb_build_array(p.photos -> 0)
from public.posts p
where p.author_id = 'd0000000-0000-4000-8000-000000000006' and p.photos <> '[]' and p.company_id is null
order by p.created_at desc
limit 1;

insert into public.boosts (id, company_id, post_id, starts_on, ends_on, budget_paise, status, reviewed_at, created_by)
select 'd5100000-0000-4000-8000-000000000001', 'd4000000-0000-4000-8000-000000000001', 'd5000000-0000-4000-8000-000000000001',
  day, day + 29, 500000, 'approved', now(), 'd0000000-0000-4000-8000-000000000006'
from (select (now() at time zone 'Asia/Kolkata')::date as day) today;

-- Demo associates who already saw it (never the demo login, so it still shows to them): some tapped, two are interested.
insert into public.boost_views (boost_id, user_id, views, last_seen_on, clicked_at, interested_at)
select 'd5100000-0000-4000-8000-000000000001', p.id, 1 + n % 3, (now() at time zone 'Asia/Kolkata')::date - 1,
  case when n % 3 = 0 then now() - interval '1 day' end,
  case when n in (12, 18) then now() - interval '20 hours' end
from generate_series(10, 24) n
join public.profiles p on p.id = ('d0000000-0000-4000-8000-0000000000' || n)::uuid and p.deleted_at is null
where not exists (select 1 from public.company_members m where m.user_id = p.id and m.company_id = 'd4000000-0000-4000-8000-000000000001');

select private.refresh_boost_counts();

commit;
