-- The browser demo (DEMO_BUILD) has no phone to bind, so it never calls register_device(); but a profile can only be
-- made by an account with a registered device. This gives the demo project's test sign-in numbers a device each, so
-- they can finish setup on procap-app.vercel.app. Demo only; never part of the migrations. Running it again adds nothing.
insert into public.devices (device_id, user_id, platform)
select gen_random_uuid()::text, u.id, 'android'
from auth.users u
where u.phone in ('919999900001', '919999900002', '919999900003')
  and not exists (select 1 from public.devices d where d.user_id = u.id);

select right(u.phone, 4) as phone_end, count(d.device_id) as devices
from auth.users u left join public.devices d on d.user_id = u.id
where u.phone in ('919999900001', '919999900002', '919999900003') group by u.phone order by u.phone;
