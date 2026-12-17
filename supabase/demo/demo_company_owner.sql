-- Makes the third test sign-in number (+91 99999 00003) the owner of the demo company Aravali Homes, so someone can
-- sign in to the company dashboard (procap-web.vercel.app/company). Run after that number has signed up in the app
-- (and after demo_devices.sql). Demo only; never part of the migrations. Running it again adds nothing.
insert into public.company_members (company_id, user_id, role)
select c.id, p.id, 'owner'
from public.companies c, public.profiles p join auth.users u on u.id = p.id
where c.name = 'Aravali Homes' and u.phone = '919999900003'
on conflict (company_id, user_id) do update set role = 'owner';
