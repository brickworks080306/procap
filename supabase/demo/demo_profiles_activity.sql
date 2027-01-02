-- Demo project only, run by demo_profiles.py at the end: likes and comments on the demo person's own posts (ids d53
-- and d54) from their followers, and a nightly job that keeps the demo stories and bytes from running out.
-- Running it again changes nothing.

begin;
set local session_replication_role = replica;

create function pg_temp.chance(seed text) returns double precision language sql immutable
  as $$ select (hashtextextended(seed, 7) & 1048575) / 1048576.0 $$;
create temp table quiet_posts on commit drop as
select id, author_id, created_at, 0.03 + pg_temp.chance('liked' || id) * 0.17 as liked
from public.posts p
where (id::text like 'd5300000-%' or id::text like 'd5400000-%')
  and not exists (select 1 from public.post_likes l where l.post_id = p.id);

insert into public.post_likes (post_id, user_id, created_at)
select p.id, f.follower_id, p.created_at + pg_temp.chance(f.follower_id::text || p.id) * (now() - p.created_at)
from quiet_posts p join public.follows f on f.followee_id = p.author_id
where pg_temp.chance(p.id::text || f.follower_id) < p.liked
on conflict do nothing;

insert into public.post_comments (post_id, author_id, body, created_at)
select post_id, follower_id, (array['So true!', 'Well said, Navya ji.', 'Needed to hear this today.', 'Beautiful!', 'Congratulations!',
    'Sent you a message.', 'Same experience here.', 'Please share more like this.', 'Interested, calling you tomorrow.',
    'Bahut badhiya!', 'Great tip, thank you.', 'This made my day.'])[nth], created_at
from (
  select p.id as post_id, f.follower_id, p.created_at + pg_temp.chance('said' || f.follower_id || p.id) * (now() - p.created_at) as created_at,
    row_number() over (partition by p.id order by pg_temp.chance('talks' || f.follower_id || p.id)) as place,
    1 + (row_number() over (partition by p.id order by pg_temp.chance('talks' || f.follower_id || p.id)) * 5
      + (hashtextextended(p.id::text, 1) & 7)) % 12 as nth
  from quiet_posts p join public.follows f on f.followee_id = p.author_id
) talk
where place <= 3 + (hashtextextended(post_id::text, 2) & 7);

update public.posts p set
  like_count = (select count(*) from public.post_likes l where l.post_id = p.id),
  comment_count = (select count(*) from public.post_comments c where c.post_id = p.id)
from quiet_posts q where q.id = p.id;

insert into public.post_hashtags (post_id, tag, post_created_at)
select distinct p.id, lower(tag[1]), p.created_at from public.posts p join quiet_posts q on q.id = p.id,
  lateral regexp_matches(p.body, '#(\w+)', 'g') tag
on conflict do nothing;

-- Stories and bytes last 24 hours. Every night the demo ones (ids d7) start again as new and unseen; real people's
-- are never touched. Stop it with: select cron.unschedule('demo-stories-day');
create schema if not exists demo;
revoke all on schema demo from public, anon, authenticated;
create or replace function demo.stories_day() returns void language plpgsql set search_path = '' as $$
begin
  update public.stories set created_at = now() - age, expires_at = now() - age + interval '24 hours'
  from (select id as story, (hashtextextended(id::text, 3) & 127) * interval '1 minute' as age from public.stories
        where id::text like 'd7000000-%') fresh where id = story;
  update public.bytes set created_at = now() - age, expires_at = now() - age + interval '24 hours'
  from (select id as byte, (hashtextextended(id::text, 3) & 127) * interval '1 minute' as age from public.bytes
        where id::text like 'd7100000-%') fresh where id = byte;
  delete from public.story_views where story_id::text like 'd7000000-%';
  delete from public.byte_opens where byte_id::text like 'd7100000-%';
end;
$$;
select cron.schedule('demo-stories-day', '30 21 * * *', 'select demo.stories_day()');
commit;
