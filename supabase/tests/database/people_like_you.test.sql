-- People like you also liked: people who engaged with the same things are paired nightly, and what they liked or
-- watched lately is lifted in each other's Home feed and Tours, at most +2; one shared post is no taste, people
-- without the personalised-feed consent are never compared, nobody reads the pairs, and old overlap is forgotten.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, phone, aud, role)
select ('f9000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9464000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 8) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('f9000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Person ' || n, 'jaipur', true
from generate_series(1, 8) n;
-- 1 is me, 2 shares my taste, 3 shares one post with me, 4 shares my taste but gave no consent; 5 to 8 post.
insert into public.consents (user_id, kind, granted, notice_version)
select ('f9000000-0000-0000-0000-00000000000' || n)::uuid, 'personalised_feed', true, '2026-11-14' from generate_series(1, 3) n;

insert into public.posts (id, author_id, body, created_at) values
  ('fa000000-0000-0000-0000-000000000001', 'f9000000-0000-0000-0000-000000000005', 'One', now() - interval '3 days'),
  ('fa000000-0000-0000-0000-000000000002', 'f9000000-0000-0000-0000-000000000005', 'Two', now() - interval '3 days'),
  ('fa000000-0000-0000-0000-000000000003', 'f9000000-0000-0000-0000-000000000005', 'Three', now() - interval '3 days'),
  ('fa000000-0000-0000-0000-000000000004', 'f9000000-0000-0000-0000-000000000006', 'Similar pick', now() - interval '1 hour'),
  ('fa000000-0000-0000-0000-000000000005', 'f9000000-0000-0000-0000-000000000007', 'One-post pick', now() - interval '1 hour'),
  ('fa000000-0000-0000-0000-000000000006', 'f9000000-0000-0000-0000-000000000008', 'No-consent pick', now() - interval '1 hour');
insert into public.tours (id, author_id, caption, video_path, created_at) values
  ('fb000000-0000-0000-0000-000000000001', 'f9000000-0000-0000-0000-000000000006', 'Peer tour', 'a/1.mp4', now() - interval '1 hour'),
  ('fb000000-0000-0000-0000-000000000002', 'f9000000-0000-0000-0000-000000000007', 'Other tour', 'a/2.mp4', now() - interval '1 hour');

insert into public.post_likes (user_id, post_id)
select ('f9000000-0000-0000-0000-00000000000' || who)::uuid, ('fa000000-0000-0000-0000-00000000000' || post)::uuid
from (values (1, 1), (1, 2), (1, 3), (2, 1), (2, 2), (2, 3), (3, 1), (4, 1), (4, 2), (4, 3)) likes(who, post);
insert into public.events (user_id, name, subject_type, subject_id, occurred_at) values
  ('f9000000-0000-0000-0000-000000000002', 'like', 'post', 'fa000000-0000-0000-0000-000000000004', now() - interval '30 minutes'),
  ('f9000000-0000-0000-0000-000000000002', 'view', 'tour', 'fb000000-0000-0000-0000-000000000001', now() - interval '30 minutes'),
  ('f9000000-0000-0000-0000-000000000003', 'like', 'post', 'fa000000-0000-0000-0000-000000000005', now() - interval '30 minutes'),
  ('f9000000-0000-0000-0000-000000000004', 'like', 'post', 'fa000000-0000-0000-0000-000000000006', now() - interval '30 minutes');

select private.refresh_similar_people();
-- The order checks run without exploration, which would otherwise lift a random few.
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select false $$;

select is((select round(similarity::numeric, 3) from public.similar_people
           where user_id = 'f9000000-0000-0000-0000-000000000001' and similar_id = 'f9000000-0000-0000-0000-000000000002'),
  0.775, 'three shared of my three and their five: similarity 3 / √15');
select is((select count(*)::integer from public.similar_people where user_id = 'f9000000-0000-0000-0000-000000000001'), 1,
  'one shared post makes no pair, and someone without the consent is never compared');

set local role authenticated;
set local request.jwt.claims = '{"sub": "f9000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$select * from public.similar_people$$, '42501', null, 'nobody reads who is similar to whom');

create temporary table ranked on commit drop as
  select p.body, f.score from public.ranked_feed(now()) f join public.posts p on p.id = f.post_id;
create function pg_temp.score(wanted text) returns numeric language sql as $$ select score from ranked where body = wanted $$;

select is(pg_temp.score('Similar pick') - pg_temp.score('One-post pick'), 2.000000000,
  'what someone with my taste liked lately is lifted, at most +2');
select is(pg_temp.score('No-consent pick'), pg_temp.score('One-post pick'),
  'what someone without the consent liked lifts nothing');
select results_eq($$select t.caption from public.ranked_tours(now()) f join public.tours t on t.id = f.tour_id
                    order by f.score desc, f.tour_id desc$$,
  $$values ('Peer tour'), ('Other tour')$$, 'a tour someone with my taste watched comes first');

reset role;
update public.post_likes set created_at = now() - interval '31 days' where user_id = 'f9000000-0000-0000-0000-000000000002';
select private.refresh_similar_people();
select is((select count(*)::integer from public.similar_people where user_id = 'f9000000-0000-0000-0000-000000000001'), 0,
  'once what we shared is over 30 days old, we are no longer paired');
set local role authenticated;
select is((select f.score from public.ranked_feed(now()) f where f.post_id = 'fa000000-0000-0000-0000-000000000004'),
          (select f.score from public.ranked_feed(now()) f where f.post_id = 'fa000000-0000-0000-0000-000000000005'),
  '... and their picks stop being lifted in my feed');

select * from finish();
rollback;
