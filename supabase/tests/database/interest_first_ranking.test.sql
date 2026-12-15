-- Interest-first Home feed: no boost for listings or verified ticks; hashtags, property types, localities and
-- authors a person engages with rise; older actions fade and those over 60 days are forgotten; "Not interested"
-- removes a post and sinks its author; seen posts sink; no author fills a page; about 15% of posts on new tags get
-- an exploration bonus; nothing is learned without the personalised-feed consent, which also turns all of it off.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, phone, aud, role)
select ('f6000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, '9463000000' || lpad(n::text, 2, '0'),
       'authenticated', 'authenticated'
from generate_series(1, 19) n;
insert into public.profiles (id, full_name, city, confirmed_adult)
select ('f6000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'Person ' || n, 'jaipur', true
from generate_series(1, 19) n;
update public.profiles set verified = true where id = 'f6000000-0000-0000-0000-000000000003';
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f6000000-0000-0000-0000-000000000001', 'personalised_feed', true, '2026-11-14');

insert into public.posts (id, author_id, body, listing_kind, locality, created_at) values
  -- A verified associate's post and a plain one, same age.
  ('f7000000-0000-0000-0000-000000000002', 'f6000000-0000-0000-0000-000000000003', 'Verified plain', null, null, now() - interval '1 hour'),
  ('f7000000-0000-0000-0000-000000000003', 'f6000000-0000-0000-0000-000000000004', 'Plain', null, null, now() - interval '1 hour'),
  -- Seen, skipped and unseen.
  ('f7000000-0000-0000-0000-000000000004', 'f6000000-0000-0000-0000-000000000005', 'Viewed', null, null, now() - interval '2 hours'),
  ('f7000000-0000-0000-0000-000000000005', 'f6000000-0000-0000-0000-000000000006', 'Skipped', null, null, now() - interval '2 hours'),
  ('f7000000-0000-0000-0000-000000000006', 'f6000000-0000-0000-0000-000000000007', 'Unseen', null, null, now() - interval '2 hours'),
  -- One busy author's four posts, and another author's post as old as the third.
  ('f7000000-0000-0000-0000-000000000007', 'f6000000-0000-0000-0000-000000000008', 'Busy 1', null, null, now() - interval '3 hours'),
  ('f7000000-0000-0000-0000-000000000008', 'f6000000-0000-0000-0000-000000000008', 'Busy 2', null, null, now() - interval '3 hours 1 minute'),
  ('f7000000-0000-0000-0000-000000000009', 'f6000000-0000-0000-0000-000000000008', 'Busy 3', null, null, now() - interval '3 hours 2 minutes'),
  ('f7000000-0000-0000-0000-000000000010', 'f6000000-0000-0000-0000-000000000008', 'Busy 4', null, null, now() - interval '3 hours 3 minutes'),
  ('f7000000-0000-0000-0000-000000000011', 'f6000000-0000-0000-0000-000000000009', 'Other', null, null, now() - interval '3 hours 2 minutes'),
  -- I liked an old #jdaapproved post; then two new posts from other people, one with that hashtag.
  ('f7000000-0000-0000-0000-000000000012', 'f6000000-0000-0000-0000-000000000010', 'Big news #jdaapproved', null, null, now() - interval '2 days'),
  ('f7000000-0000-0000-0000-000000000013', 'f6000000-0000-0000-0000-000000000011', 'Morning #jdaapproved', null, null, now() - interval '4 hours'),
  ('f7000000-0000-0000-0000-000000000014', 'f6000000-0000-0000-0000-000000000012', 'Morning #cricket', null, null, now() - interval '4 hours'),
  -- I liked an old post about a plot; then two new posts from other people, one about a plot, one about a shop.
  ('f7000000-0000-0000-0000-000000000015', 'f6000000-0000-0000-0000-000000000013', 'Plot booking open', null, null, now() - interval '2 days'),
  ('f7000000-0000-0000-0000-000000000016', 'f6000000-0000-0000-0000-000000000014', 'Corner plot for sale', null, null, now() - interval '5 hours'),
  ('f7000000-0000-0000-0000-000000000017', 'f6000000-0000-0000-0000-000000000015', 'Shop space for sale', null, null, now() - interval '5 hours'),
  -- I said "Not interested" to one post; its author has another, as old as a stranger's.
  ('f7000000-0000-0000-0000-000000000018', 'f6000000-0000-0000-0000-000000000016', 'Hidden one', null, null, now() - interval '1 hour'),
  ('f7000000-0000-0000-0000-000000000019', 'f6000000-0000-0000-0000-000000000016', 'More from hidden author', null, null, now() - interval '6 hours'),
  ('f7000000-0000-0000-0000-000000000020', 'f6000000-0000-0000-0000-000000000017', 'Plain twin', null, null, now() - interval '6 hours'),
  -- A Vaishali Nagar listing I like now, viewed two weeks ago and over two months ago.
  ('f7000000-0000-0000-0000-000000000021', 'f6000000-0000-0000-0000-000000000018', 'Vaishali flat', 'listing', 'Vaishali Nagar', now() - interval '70 days');

insert into public.events (user_id, name, subject_type, subject_id, occurred_at) values
  ('f6000000-0000-0000-0000-000000000001', 'view', 'post', 'f7000000-0000-0000-0000-000000000004', now() - interval '10 minutes'),
  ('f6000000-0000-0000-0000-000000000001', 'skip', 'post', 'f7000000-0000-0000-0000-000000000005', now() - interval '10 minutes'),
  ('f6000000-0000-0000-0000-000000000001', 'hide', 'post', 'f7000000-0000-0000-0000-000000000018', now()),
  ('f6000000-0000-0000-0000-000000000001', 'view', 'post', 'f7000000-0000-0000-0000-000000000021', now() - interval '14 days'),
  ('f6000000-0000-0000-0000-000000000001', 'view', 'post', 'f7000000-0000-0000-0000-000000000021', now() - interval '61 days'),
  -- Person 19 has no personalised-feed consent.
  ('f6000000-0000-0000-0000-000000000019', 'view', 'post', 'f7000000-0000-0000-0000-000000000013', now() - interval '1 hour');
insert into public.post_likes (post_id, user_id) values
  ('f7000000-0000-0000-0000-000000000012', 'f6000000-0000-0000-0000-000000000001'),
  ('f7000000-0000-0000-0000-000000000015', 'f6000000-0000-0000-0000-000000000001'),
  ('f7000000-0000-0000-0000-000000000021', 'f6000000-0000-0000-0000-000000000001');

select private.refresh_feed_signals();

select is((select score from public.feed_interests where user_id = 'f6000000-0000-0000-0000-000000000001'
  and kind = 'locality' and subject = 'vaishali nagar'), 3.5::real,
  'a like today counts 3, a view two weeks ago half of 1, and one over 60 days ago nothing');
select is((select score from public.feed_interests where user_id = 'f6000000-0000-0000-0000-000000000001'
  and kind = 'hashtag' and subject = 'jdaapproved'), 3::real, 'hashtags are learned');
select is((select score from public.feed_interests where user_id = 'f6000000-0000-0000-0000-000000000001'
  and kind = 'property_type' and subject = 'plot'), 3::real, 'property types are read from the words and learned');
select is((select score from public.feed_interests where user_id = 'f6000000-0000-0000-0000-000000000001'
  and kind = 'author' and subject = 'f6000000-0000-0000-0000-000000000016'), -8::real, '"Not interested" counts −8');
select is((select count(*)::integer from public.feed_interests where user_id = 'f6000000-0000-0000-0000-000000000019'), 0,
  'nothing is learned about someone without the personalised-feed consent');

-- Exploration: a fixed pick of about 15%, different each day.
-- With no experiment running (the explore_rate arms are tested in feed_experiments.test.sql).
update public.experiments set ended_at = now() - interval '1 second' where key = 'explore_rate';
select ok((select count(*) from generate_series(1, 2000) n
           where private.explore_pick('f6000000-0000-0000-0000-000000000001',
             ('f8000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '2026-12-10')) between 200 and 400,
  'about 15% of new posts are exploration picks');
select ok((select count(*) from generate_series(1, 200) n
           where private.explore_pick('f6000000-0000-0000-0000-000000000001', ('f8000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '2026-12-10')
              <> private.explore_pick('f6000000-0000-0000-0000-000000000001', ('f8000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '2026-12-11')) > 0,
  'tomorrow picks differently');
-- The order checks below run without exploration, which would otherwise lift a random few.
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select false $$;

set local role authenticated;
set local request.jwt.claims = '{"sub": "f6000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$select * from public.feed_interests$$, '42501', null, 'nobody reads the learned interests directly');
select throws_ok($$select * from public.view_counts$$, '42501', null, 'nobody reads the view counts directly');

-- Every page, in order, following the cursor.
create function pg_temp.all_pages() returns table (place integer, post_id uuid, body text, score numeric)
language plpgsql as $$
declare
  last_score numeric;
  last_id uuid;
  got integer;
  done integer := 0;
begin
  loop
    return query
      select done + f.n::integer, f.post_id, p.body, f.score
      from public.ranked_feed(now(), last_score, last_id) with ordinality f(post_id, score, scored_as_of, n)
      join public.posts p on p.id = f.post_id;
    get diagnostics got = row_count;
    done := done + got;
    exit when got < 10;
    select f.score, f.post_id into last_score, last_id
    from public.ranked_feed(now(), last_score, last_id) f order by f.score asc, f.post_id asc limit 1;
  end loop;
end;
$$;
create temporary table ranked on commit drop as select * from pg_temp.all_pages();
create function pg_temp.place(wanted text) returns integer language sql as $$ select place from ranked where body = wanted $$;
create function pg_temp.score(wanted text) returns numeric language sql as $$ select score from ranked where body = wanted $$;

select is((select count(*)::integer from ranked), 19, 'every page together brings each post exactly once, except the one I hid');
select is(pg_temp.place('Hidden one'), null, 'a post I said "Not interested" to never comes back');
select is(pg_temp.score('Verified plain'), pg_temp.score('Plain'), 'a verified tick alone gives no boost');
select ok(pg_temp.place('Morning #jdaapproved') < pg_temp.place('Morning #cricket'),
  'a post with a hashtag I engage with ranks above one of the same age without');
select ok(pg_temp.place('Corner plot for sale') < pg_temp.place('Shop space for sale'),
  'a post about the kind of property I engage with ranks above one of the same age about another');
select ok(pg_temp.place('Plain twin') < pg_temp.place('More from hidden author'),
  'the author of a post I hid sinks below a stranger of the same age');
select ok(pg_temp.place('Unseen') < pg_temp.place('Viewed') and pg_temp.place('Viewed') < pg_temp.place('Skipped'),
  'a post I already saw sinks, and one I scrolled past sinks further');
select ok(pg_temp.place('Other') < pg_temp.place('Busy 3') and pg_temp.place('Other') < pg_temp.place('Busy 4'),
  'no author fills the feed: an author''s third post comes after another author''s post of the same age');

-- With exploration on, a post on tags I never met gets +2; one on a hashtag I know does not.
reset role;
create or replace function private.explore_pick(person uuid, item uuid, day date) returns boolean
language sql immutable set search_path = '' as $$ select true $$;
set local role authenticated;
select is((select score from pg_temp.all_pages() where body = 'Morning #cricket') - pg_temp.score('Morning #cricket'), 2.000000000,
  'an exploration pick among posts new to me gets +2');
select is((select score from pg_temp.all_pages() where body = 'Morning #jdaapproved'), pg_temp.score('Morning #jdaapproved'),
  'a post on a tag I already know is never an exploration pick');

reset role;
insert into public.consents (user_id, kind, granted, notice_version) values
  ('f6000000-0000-0000-0000-000000000001', 'personalised_feed', false, '2026-11-14');
set local role authenticated;
select results_eq(
  $$select p.body from public.ranked_feed(now()) f join public.posts p on p.id = f.post_id
    order by f.score desc, f.post_id desc limit 3$$,
  $$values ('Hidden one'), ('Plain'), ('Verified plain')$$,
  'with personalisation off, the feed is plain newest first (same-age ties by id)'
);

select * from finish();
rollback;
