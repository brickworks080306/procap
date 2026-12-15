-- Daily limits on actions people can undo (follow, follow request, connection request, team invite, company follow)
-- count every action, so undoing it (unfollow, withdraw, remove) and repeating cannot get round the limit and notify everyone.
begin;
create extension if not exists pgtap with schema extensions;
select plan(5);

insert into auth.users (id, phone, aud, role)
select ('7e200000-0000-0000-0000-00000000000' || n)::uuid, '946800000' || n, 'authenticated', 'authenticated'
from generate_series(1, 3) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('7e200000-0000-0000-0000-000000000001', 'Script', 'jaipur', true),
  ('7e200000-0000-0000-0000-000000000002', 'Private target', 'jaipur', true),
  ('7e200000-0000-0000-0000-000000000003', 'Public target', 'jaipur', true);
insert into public.companies (id, name, city) values ('7e210000-0000-0000-0000-000000000001', 'Test Homes', 'jaipur');
update public.profiles set private_account = true where id = '7e200000-0000-0000-0000-000000000002';
select set_config('request.jwt.claims', '{"sub": "7e200000-0000-0000-0000-000000000001", "role": "authenticated"}', true);
set local role authenticated;

select throws_ok($t$do $$ begin
    for n in 1..201 loop
      perform public.follow_person('7e200000-0000-0000-0000-000000000002');
      delete from public.follow_requests where target_id = '7e200000-0000-0000-0000-000000000002';
    end loop;
  end $$$t$, 'rate_limited', 'asking to follow and withdrawing still counts toward 200 a day');

select lives_ok($t$select public.follow_person('7e200000-0000-0000-0000-000000000003')$t$,
  'each kind of action has its own limit: following still works after the follow requests ran out');
delete from public.follows where followee_id = '7e200000-0000-0000-0000-000000000003';

select throws_ok($t$do $$ begin
    for n in 1..201 loop
      perform public.follow_person('7e200000-0000-0000-0000-000000000003');
      delete from public.follows where followee_id = '7e200000-0000-0000-0000-000000000003';
    end loop;
  end $$$t$, 'rate_limited', 'following and unfollowing still counts toward 200 a day');

select throws_ok($t$do $$ begin
    for n in 1..51 loop
      perform public.request_connection('7e200000-0000-0000-0000-000000000003');
      perform public.remove_connection('7e200000-0000-0000-0000-000000000003');
    end loop;
  end $$$t$, 'rate_limited', 'asking to connect and taking it back still counts toward 50 a day');

select throws_ok($t$do $$ begin
    for n in 1..201 loop
      insert into public.company_follows (company_id) values ('7e210000-0000-0000-0000-000000000001');
      delete from public.company_follows where company_id = '7e210000-0000-0000-0000-000000000001';
    end loop;
  end $$$t$, 'rate_limited', 'following a company and unfollowing still counts toward 200 a day');

select * from finish();
rollback;
