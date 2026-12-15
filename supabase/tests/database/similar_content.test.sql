-- Similar content: which posts and tours wait for a vector (Hindi script too; photo-only and old ones never do),
-- vectors are stored once and at length 1, a person's vector is the weighted average of what they engaged with and only with consent, old vectors
-- are forgotten, the vectors arm lifts posts and tours close to the person by up to 2 while the control arm and an
-- ended experiment change nothing, and nobody but the server reaches any of it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(18);

insert into auth.users (id, phone, aud, role)
select ('ec000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9462000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 12) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('ec000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Person ' || n, 'jaipur', true
from generate_series(1, 12) n;
-- People 1 to 10 allow the personalised feed; 11 and 12 do not. 12 writes the posts compared below, 11 the others,
-- so the two-posts-per-author rule never mixes into the comparison.
insert into public.consents (user_id, kind, granted, notice_version)
select ('ec000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'personalised_feed', true, '2026-12-10'
from generate_series(1, 10) n;

-- Only this test's posts and tours, so the lists and pages below hold nothing else.
delete from public.posts;
delete from public.tours;

-- A vector pointing along one of its 384 directions, so closeness is easy to reason about.
create function pg_temp.direction(k integer) returns extensions.vector language sql as $$
  select array_agg(case when i = k then 1 else 0 end order by i)::extensions.vector(384) from generate_series(1, 384) i
$$;
-- The consenting person the hash puts in each arm of similar_content (not person 2, who withdraws below).
create temp table arm_person as
select distinct on (arm) id, arm
from (select p.id, private.experiment_arm(p.id, 'similar_content') as arm
      from public.profiles p where p.id::text like 'ec000000-%' and p.id::text < 'ec000000-0000-0000-0000-000000000011'
        and p.id <> 'ec000000-0000-0000-0000-000000000002') a
order by arm, id;
grant select on arm_person to authenticated;

insert into public.posts (id, author_id, body, created_at, photos) values
  ('ed000000-0000-0000-0000-000000000001', 'ec000000-0000-0000-0000-000000000012', 'Plot near Ajmer Road', now() - interval '1 hour', '[]'),
  ('ed000000-0000-0000-0000-000000000002', 'ec000000-0000-0000-0000-000000000012', 'Flat in Mansarovar', now() - interval '1 hour', '[]'),
  ('ed000000-0000-0000-0000-000000000003', 'ec000000-0000-0000-0000-000000000011', 'वैशाली नगर में प्लॉट', now() - interval '1 hour', '[]'),
  ('ed000000-0000-0000-0000-000000000004', 'ec000000-0000-0000-0000-000000000011', null, now() - interval '1 hour', '[{"id": "0123456789abcdef0123456789abcdef", "width": 540, "height": 720}]'),
  ('ed000000-0000-0000-0000-000000000005', 'ec000000-0000-0000-0000-000000000012', 'Old news', now() - interval '40 days', '[]');
insert into public.tours (id, author_id, caption, locality, video_path, created_at) values
  ('ee000000-0000-0000-0000-000000000001', 'ec000000-0000-0000-0000-000000000012', 'Villa walk-through', 'Jagatpura', 'a/1.mp4', now() - interval '1 hour'),
  ('ee000000-0000-0000-0000-000000000002', 'ec000000-0000-0000-0000-000000000012', 'Shop tour', null, 'a/2.mp4', now() - interval '1 hour');

-- Waiting for vectors.
select set_eq($$select subject_id from public.content_to_embed(10)$$,
  $$values ('ed000000-0000-0000-0000-000000000001'::uuid), ('ed000000-0000-0000-0000-000000000002'),
           ('ed000000-0000-0000-0000-000000000003'), ('ee000000-0000-0000-0000-000000000001'),
           ('ee000000-0000-0000-0000-000000000002')$$,
  'new posts and tours with text wait for a vector, in Hindi script too; photo-only and old ones never do');
select is((select content from public.content_to_embed(10) where subject_id = 'ee000000-0000-0000-0000-000000000001'),
  'Villa walk-through. Jagatpura', 'a tour''s text is its caption and locality');

select lives_ok(format($$select public.save_content_embeddings(%L)$$, jsonb_build_array(
  jsonb_build_object('subject_type', 'post', 'subject_id', 'ed000000-0000-0000-0000-000000000001', 'embedding', pg_temp.direction(1)::text),
  jsonb_build_object('subject_type', 'post', 'subject_id', 'ed000000-0000-0000-0000-000000000002', 'embedding', pg_temp.direction(2)::text),
  jsonb_build_object('subject_type', 'tour', 'subject_id', 'ee000000-0000-0000-0000-000000000001', 'embedding', pg_temp.direction(1)::text),
  jsonb_build_object('subject_type', 'tour', 'subject_id', 'ee000000-0000-0000-0000-000000000002', 'embedding', pg_temp.direction(2)::text),
  jsonb_build_object('subject_type', 'post', 'subject_id', 'ed000000-0000-0000-0000-000000000003', 'embedding',
    (select array_agg(case when i = 4 then 2 else 0 end order by i)::extensions.vector(384) from generate_series(1, 384) i)::text),
  jsonb_build_object('subject_type', 'post', 'subject_id', 'ed000000-0000-0000-0000-000000000099', 'embedding', pg_temp.direction(3)::text)
)), 'vectors are stored, and one for a post deleted meanwhile is skipped');
select is((select embedding from public.post_embeddings where post_id = 'ed000000-0000-0000-0000-000000000003'),
  pg_temp.direction(4), 'a vector is stored at length 1, whatever length the model returned');
select is((select count(*)::integer from public.content_to_embed(10)), 0, 'nothing waits once its vector is stored');
select lives_ok(format($$select public.save_content_embeddings(%L)$$, jsonb_build_array(
  jsonb_build_object('subject_type', 'post', 'subject_id', 'ed000000-0000-0000-0000-000000000001', 'embedding', pg_temp.direction(5)::text)
)), 'a retried batch is harmless');
select is((select embedding from public.post_embeddings where post_id = 'ed000000-0000-0000-0000-000000000001'),
  pg_temp.direction(1), 'and keeps the vector already stored');
-- The Hindi post's vector points nowhere near the person below; without it, it counts as the middle in the ranking.
delete from public.post_embeddings where post_id = 'ed000000-0000-0000-0000-000000000003';

-- Person vectors. Every consenting person liked post 1 and viewed post 2; person 11 did too but did not consent.
insert into public.events (user_id, name, subject_type, subject_id, occurred_at)
select ('ec000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, e.name, 'post', e.post::uuid, now() - interval '1 day'
from generate_series(1, 11) n
cross join (values ('like', 'ed000000-0000-0000-0000-000000000001'), ('view', 'ed000000-0000-0000-0000-000000000001'),
                   ('view', 'ed000000-0000-0000-0000-000000000002')) e (name, post);
insert into public.post_embeddings (post_id, embedding, created_at)
values ('ed000000-0000-0000-0000-000000000005', pg_temp.direction(9), now() - interval '61 days');
select private.refresh_person_vectors();

select is((select round((-(embedding operator(extensions.<#>) pg_temp.direction(1)))::numeric, 4) from public.person_vectors
           where user_id = 'ec000000-0000-0000-0000-000000000001'),
  round(3 / sqrt(10)::numeric, 4), 'a person''s vector leans 3 to 1 toward the post they liked over the one they only viewed');
select is((select count(*)::integer from public.person_vectors where user_id = 'ec000000-0000-0000-0000-000000000011'), 0,
  'someone without the personalised-feed consent gets no vector');
select is((select count(*)::integer from public.post_embeddings where post_id = 'ed000000-0000-0000-0000-000000000005')
           + (select count(*)::integer from cron.job where jobname = 'forget-old-content-vectors'), 1,
  'content vectors over 60 days old are kept: no job forgets them');
-- Out of the way of the ranking checks below, which expect only recent posts to have vectors.
delete from public.post_embeddings where post_id = 'ed000000-0000-0000-0000-000000000005';
delete from public.consents where user_id = 'ec000000-0000-0000-0000-000000000002';
select private.refresh_person_vectors();
select is((select count(*)::integer from public.person_vectors where user_id = 'ec000000-0000-0000-0000-000000000002'), 0,
  'a consent withdrawn leaves no vector the next night');

-- The ranking. Post 1 and tour 1 point where the person leans; post 2 and tour 2 point away. The gap between each
-- pair, with the experiment running and after it ends, shows the lift alone.
create function pg_temp.as_person(arm text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', id, 'role', 'authenticated')::text, true)
  from arm_person a where a.arm = $1
$$;
create function pg_temp.post_gap() returns numeric language sql as $$
  select (select score from public.ranked_feed() where post_id = 'ed000000-0000-0000-0000-000000000001')
       - (select score from public.ranked_feed() where post_id = 'ed000000-0000-0000-0000-000000000002')
$$;
create function pg_temp.tour_gap() returns numeric language sql as $$
  select (select score from public.ranked_tours() where tour_id = 'ee000000-0000-0000-0000-000000000001')
       - (select score from public.ranked_tours() where tour_id = 'ee000000-0000-0000-0000-000000000002')
$$;
create temp table gaps (label text primary key, gap numeric);
grant all on gaps to authenticated;

set local role authenticated;
select pg_temp.as_person('vectors');
insert into gaps values ('vectors post', pg_temp.post_gap()), ('vectors tour', pg_temp.tour_gap());
select pg_temp.as_person('control');
insert into gaps values ('control post', pg_temp.post_gap());
reset role;
update public.experiments set ended_at = now() - interval '1 second' where key = 'similar_content';
set local role authenticated;
select pg_temp.as_person('vectors');
insert into gaps values ('ended post', pg_temp.post_gap()), ('ended tour', pg_temp.tour_gap());
select pg_temp.as_person('control');
insert into gaps values ('ended control post', pg_temp.post_gap());

select is((select round(v.gap - e.gap, 6) from gaps v, gaps e where v.label = 'vectors post' and e.label = 'ended post'), 2.0,
  'in the vectors arm, the post closest to the person gets 2 more than the furthest');
select is((select round(v.gap - e.gap, 6) from gaps v, gaps e where v.label = 'vectors tour' and e.label = 'ended tour'), 2.0,
  'and so does the closest tour');
select is((select c.gap - e.gap from gaps c, gaps e where c.label = 'control post' and e.label = 'ended control post'), 0::numeric,
  'the control arm ranks exactly as without the experiment');

-- Nobody but the server.
select throws_ok($$select * from public.person_vectors$$, '42501', null, 'nobody reads person vectors');
select throws_ok($$select * from public.post_embeddings$$, '42501', null, 'nobody reads content vectors');
select throws_ok($$select * from public.content_to_embed(1)$$, '42501', null, 'only the server lists content to embed');
select throws_ok($$select public.save_content_embeddings('[]')$$, '42501', null, 'only the server stores vectors');

select * from finish();
rollback;
