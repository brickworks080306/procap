-- Team tree: anyone invites and joins, at any level; only the invited person accepts; one leader each; no
-- loops; who sees a link follows both people's choices (only me, followers, everyone); either side ends a link;
-- nobody writes links or others' settings directly.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

insert into auth.users (id, phone, aud, role)
select ('7e000000-0000-0000-0000-00000000000' || n)::uuid, '946600000' || n, 'authenticated', 'authenticated'
from generate_series(1, 6) n;
insert into public.profiles (id, full_name, city, confirmed_adult) values
  ('7e000000-0000-0000-0000-000000000001', 'Top leader', 'jaipur', true),
  ('7e000000-0000-0000-0000-000000000002', 'Middle leader', 'jaipur', true),
  ('7e000000-0000-0000-0000-000000000003', 'Member', 'jaipur', true),
  ('7e000000-0000-0000-0000-000000000004', 'Follower', 'jaipur', true),
  ('7e000000-0000-0000-0000-000000000005', 'Stranger', 'jaipur', true),
  ('7e000000-0000-0000-0000-000000000006', 'Newcomer', 'jaipur', true);
-- 1, 2 and 3 reach Silver (600 points); 6 stays at level 1.
insert into public.point_events (user_id, source, source_key, points)
select ('7e000000-0000-0000-0000-00000000000' || n)::uuid, 'streak_week', 'seed', 600 from generate_series(1, 3) n;
insert into public.follows (follower_id, followee_id)
select '7e000000-0000-0000-0000-000000000004', ('7e000000-0000-0000-0000-00000000000' || n)::uuid from generate_series(1, 3) n;
delete from public.notifications;

create function pg_temp.as_person(n integer) returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub": "7e000000-0000-0000-0000-00000000000' || n || '", "role": "authenticated"}', true)
$$;
create function pg_temp.leaders_of(n integer) returns text language sql as $$
  select coalesce(string_agg(full_name, ' > ' order by depth desc), '')
  from public.team_leaders(('7e000000-0000-0000-0000-00000000000' || n)::uuid)
$$;
create function pg_temp.members_of(n integer) returns text language sql as $$
  select coalesce(string_agg(full_name || case when leads_team then ' +' else '' end, ', ' order by full_name), '')
  from public.team_members(('7e000000-0000-0000-0000-00000000000' || n)::uuid)
$$;

set local role authenticated;

-- Inviting.
select pg_temp.as_person(6);
select lives_ok($$select public.invite_to_team('7e000000-0000-0000-0000-000000000003')$$,
  'at level 1 anyone adds people to a team');
delete from public.team_links where leader_id = '7e000000-0000-0000-0000-000000000006';
select throws_ok($$insert into public.team_links (leader_id, member_id) values
  ('7e000000-0000-0000-0000-000000000006', '7e000000-0000-0000-0000-000000000003')$$, '42501', null,
  'nobody writes links directly, so nobody claims someone without asking');
select pg_temp.as_person(1);
select lives_ok($$select public.invite_to_team('7e000000-0000-0000-0000-000000000002')$$, 'a Silver leader invites someone');
select lives_ok($$select public.invite_to_team('7e000000-0000-0000-0000-000000000002')$$, '... and inviting again changes nothing');
select throws_ok($$select public.invite_to_team('7e000000-0000-0000-0000-000000000001')$$, 'person_not_found',
  'nobody joins their own team');
select pg_temp.as_person(2);
select is((select count(*)::integer from public.my_team_invites()), 1, 'the invited person sees the invite');
select is((select kind from public.notifications where user_id = '7e000000-0000-0000-0000-000000000002'), 'team_invite',
  '... and is told about it');
select pg_temp.as_person(4);
select is((select count(*)::integer from public.team_links where member_id = '7e000000-0000-0000-0000-000000000002'), 0,
  'a waiting invite shows to nobody else, even followers');
select pg_temp.as_person(3);
select throws_ok($$select public.accept_team_invite('7e000000-0000-0000-0000-000000000001')$$, 'invite_not_found',
  'nobody accepts an invite meant for someone else');

-- Joining.
select pg_temp.as_person(2);
select lives_ok($$select public.accept_team_invite('7e000000-0000-0000-0000-000000000001')$$, 'the invited person joins');
select pg_temp.as_person(1);
select is((select kind from public.notifications where user_id = '7e000000-0000-0000-0000-000000000001'), 'team_joined',
  '... and the leader is told');
select pg_temp.as_person(2);
select public.invite_to_team('7e000000-0000-0000-0000-000000000003');
select public.invite_to_team('7e000000-0000-0000-0000-000000000006');
select pg_temp.as_person(3);
select public.accept_team_invite('7e000000-0000-0000-0000-000000000002');
select pg_temp.as_person(6);
select lives_ok($$select public.accept_team_invite('7e000000-0000-0000-0000-000000000002')$$,
  'at level 1 anyone joins a team');
delete from public.team_links where member_id = '7e000000-0000-0000-0000-000000000006';
select throws_ok($$update public.team_links set accepted_at = now()$$, '42501', null, '... nor accepts by writing the link');

-- No loops: the top leader cannot join a team under their own member.
select pg_temp.as_person(3);
select public.invite_to_team('7e000000-0000-0000-0000-000000000001');
select pg_temp.as_person(1);
select throws_ok($$select public.accept_team_invite('7e000000-0000-0000-0000-000000000003')$$, 'team_loop',
  'nobody ends up under their own team');

-- Who sees the tree, with everyone on the default (followers).
select pg_temp.as_person(4);
select is(pg_temp.leaders_of(3), 'Top leader > Middle leader', 'a follower of everyone sees the whole chain, top down');
select is(pg_temp.members_of(1), 'Middle leader +', '... and who is under whom, with a sign where a team continues');
select pg_temp.as_person(5);
select is(pg_temp.leaders_of(3) || pg_temp.members_of(1), '', 'a stranger sees no team');
select pg_temp.as_person(3);
select is(pg_temp.leaders_of(3), 'Middle leader', 'a member sees their own leader, and above only as far as they may');

-- Only me.
select pg_temp.as_person(3);
select public.set_team_visibility('only_me');
select pg_temp.as_person(4);
select is(pg_temp.leaders_of(3), '', 'once someone keeps their team to themselves, followers no longer see their link');
select is(pg_temp.members_of(1), 'Middle leader', '... and the tree above stops showing that a team continues');
select pg_temp.as_person(2);
select is(pg_temp.members_of(2), 'Member', '... while the leader still sees their own member');

-- Everyone: a link shows to strangers only when both people choose everyone.
select pg_temp.as_person(2);
select public.set_team_visibility('followers');
select public.set_team_visibility('everyone');
select pg_temp.as_person(5);
select is(pg_temp.members_of(1), '', 'one person choosing everyone is not enough');
select pg_temp.as_person(1);
select throws_ok($$insert into public.team_settings (user_id, visibility) values ('7e000000-0000-0000-0000-000000000003', 'everyone')$$,
  '42501', null, 'nobody writes a choice directly, not even for someone else');
select public.set_team_visibility('everyone');
select pg_temp.as_person(5);
select is(pg_temp.members_of(1), 'Middle leader', '... both choosing it shows the link to anyone signed in');
select is((select count(*)::integer from public.team_settings), 0, 'nobody reads another person''s choice');
select throws_ok($$update public.team_settings set visibility = 'everyone' where user_id = '7e000000-0000-0000-0000-000000000003'$$,
  '42501', null, 'nobody writes over a choice either');
reset role;
select is((select visibility from public.team_settings where user_id = '7e000000-0000-0000-0000-000000000003'), 'only_me',
  '... nor changes it');

-- Ending links.
set local role authenticated;
select pg_temp.as_person(5);
delete from public.team_links where leader_id = '7e000000-0000-0000-0000-000000000001';
select pg_temp.as_person(1);
select is(pg_temp.members_of(1), 'Middle leader', 'a stranger cannot remove anyone from a team');
select pg_temp.as_person(3);
delete from public.team_links where member_id = '7e000000-0000-0000-0000-000000000003';
select pg_temp.as_person(2);
select is(pg_temp.members_of(2), '', 'a member leaves a team');

-- Taking invites back does not reset the daily limit (it would let a script notify everyone).
set local role authenticated;
select pg_temp.as_person(2);
select throws_ok($t$do $$ begin
    for n in 1..51 loop
      perform public.invite_to_team('7e000000-0000-0000-0000-000000000005');
      delete from public.team_links where leader_id = auth.uid() and member_id = '7e000000-0000-0000-0000-000000000005';
    end loop;
  end $$$t$, 'rate_limited', 'inviting and taking back still counts toward 50 invites a day');

select * from finish();
rollback;
