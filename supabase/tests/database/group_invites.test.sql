-- Group invites: friends and followers join a group at once; anyone else found by name is invited and joins only
-- by saying yes. Only the invitee answers, invites are private to the two people, and they are in the data export.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, phone, aud, role)
  select ('d0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '9120000000' || n, 'authenticated', 'authenticated'
  from generate_series(1, 6) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
  select ('d0000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Person ' || n, 'jaipur', true
  from generate_series(1, 6) n;
-- Person 1 makes the group. 2 is a friend, 3 follows 1, 4 and 5 are strangers, 6 is a suspended stranger.
insert into public.follows (follower_id, followee_id) values
  ('d0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000002'),
  ('d0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001');
insert into public.follows (follower_id, followee_id)
  values ('d0000000-0000-0000-0000-000000000003', 'd0000000-0000-0000-0000-000000000001');
update public.profiles set suspended_at = now() where id = 'd0000000-0000-0000-0000-000000000006';

set local role authenticated;
set local request.jwt.claims = '{"sub": "d0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temporary table grp on commit drop as select public.create_group('Jaipur brokers', array[
  'd0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000003', 'd0000000-0000-0000-0000-000000000004',
  'd0000000-0000-0000-0000-000000000006']::uuid[]) as id;
grant select on grp to authenticated;
insert into public.messages (conversation_id, body) select id, 'Welcome' from grp;

select results_eq($$select user_id::text from public.conversation_members where conversation_id = (select id from grp) order by user_id$$,
  $$values ('d0000000-0000-0000-0000-000000000001'), ('d0000000-0000-0000-0000-000000000002'), ('d0000000-0000-0000-0000-000000000003')$$,
  'the creator, a friend and a follower are in the group at once');
select results_eq($$select invitee_id::text from public.group_invites$$, $$values ('d0000000-0000-0000-0000-000000000004')$$,
  'the stranger is invited; a suspended account is skipped');
select throws_ok($$insert into public.group_invites (conversation_id, invitee_id, inviter_id)
                   select id, 'd0000000-0000-0000-0000-000000000005', 'd0000000-0000-0000-0000-000000000001' from grp$$,
  '42501', null, 'invites are made only by adding people to a group');
select throws_ok($$select public.add_group_members((select id from grp), array['d0000000-0000-0000-0000-000000000001']::uuid[])$$,
  'P0001', 'invalid_group', 'nobody adds themselves');
select public.add_group_members((select id from grp), array['d0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000005']::uuid[]);
select results_eq($$select invitee_id::text from public.group_invites order by invitee_id$$,
  $$values ('d0000000-0000-0000-0000-000000000004'), ('d0000000-0000-0000-0000-000000000005')$$,
  'an admin adding people invites strangers, and never invites a member');

set local request.jwt.claims = '{"sub": "d0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::integer from public.group_invites), 0, 'other members do not see who was invited');
select throws_ok($$select public.accept_group_invite((select id from grp))$$, 'P0001', 'invite_not_found',
  'nobody accepts an invite that is not theirs');

set local request.jwt.claims = '{"sub": "d0000000-0000-0000-0000-000000000004", "role": "authenticated"}';
reset role;
select is((select count(*)::integer from public.notifications where user_id = 'd0000000-0000-0000-0000-000000000004'
             and kind = 'group_invite' and subject_id = (select id from grp)), 1, 'the invited person is told');
set local role authenticated;
select results_eq($$select title, inviter_name from public.my_group_invites()$$, $$values ('Jaipur brokers', 'Person 1')$$,
  'they see the group''s name and who invited them');
select is((select count(*)::integer from public.messages), 0, 'until they say yes, they read nothing of the group');
select is(jsonb_array_length(public.export_my_data() -> 'group_invites'), 1, 'the data export includes their invites');
select lives_ok($$select public.accept_group_invite((select id from grp))$$, 'Join');
select ok(exists (select 1 from public.conversation_members where conversation_id = (select id from grp)
             and user_id = 'd0000000-0000-0000-0000-000000000004'), 'and they are in the group');
select is((select count(*)::integer from public.group_invites), 0, 'the invite is used up');
select throws_ok($$select public.accept_group_invite((select id from grp))$$, 'P0001', 'invite_not_found',
  'it cannot be accepted twice');

set local request.jwt.claims = '{"sub": "d0000000-0000-0000-0000-000000000005", "role": "authenticated"}';
select public.decline_group_invite((select id from grp));
select is((select count(*)::integer from public.group_invites), 0, 'Decline takes the invite away');
select ok(not exists (select 1 from public.conversation_members where conversation_id = (select id from grp)
             and user_id = 'd0000000-0000-0000-0000-000000000005'), 'and they are not in the group');

select * from finish();
rollback;
