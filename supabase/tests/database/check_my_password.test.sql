-- Settings → Password checks the current password on the server, with a limit on tries.
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, email, encrypted_password, email_confirmed_at)
values ('c0000000-0000-4000-8000-0000000000a1', 'pw-check@example.test', extensions.crypt('right password', extensions.gen_salt('bf')), now());

select ok(not has_function_privilege('anon', 'public.check_my_password(text)', 'execute'), 'Signed-out visitors cannot check passwords');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c0000000-0000-4000-8000-0000000000a1","role":"authenticated"}', true);

select ok(public.check_my_password('right password'), 'The right current password passes');
select ok(not public.check_my_password('wrong password'), 'A wrong current password fails');
select public.check_my_password('wrong 3');
select public.check_my_password('wrong 4');
select ok(not public.check_my_password('wrong 5'), 'The fifth try still answers');
select throws_ok($$ select public.check_my_password('right password') $$, 'P0001', 'too_many_tries', 'A sixth try within 15 minutes is refused');

select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
select throws_ok($$ select public.check_my_password('x') $$, '42501', null, 'Without a signed-in person it is refused');

select * from finish();
rollback;
