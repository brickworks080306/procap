-- Demo project only, run by demo_bulk.py after the posts and their photos exist: likes and comments on the bulk
-- demo posts (ids d51 and d52), from the bulk demo people. Running it again changes nothing.

begin;

create function pg_temp.chance(seed text) returns double precision language sql immutable
  as $$ select (hashtextextended(seed, 7) & 1048575) / 1048576.0 $$;

-- No notifications or points for these, and the counts are set once at the end.
set local session_replication_role = replica;

create temp table busy_posts on commit drop as
select id, author_id, created_at, photos <> '[]' as has_photos, 3 + floor(power(pg_temp.chance('likes' || id), 2) * 45)::integer as likes
from public.posts p
where (id::text like 'd5100000-%' or id::text like 'd5200000-%')
  and not exists (select 1 from public.post_likes l where l.post_id = p.id);

insert into public.post_likes (post_id, user_id, created_at)
select p.id, person.id, p.created_at + pg_temp.chance(p.id::text || i) * (now() - p.created_at)
from busy_posts p, generate_series(1, p.likes * case when p.has_photos then 2 else 1 end) i,
  lateral (select ('d5000000-0000-4000-8000-' || lpad((1 + floor(pg_temp.chance(i || 'liker' || p.id) * 5200)::integer)::text, 12, '0'))::uuid as id) person
where person.id <> p.author_id
on conflict do nothing;

insert into public.post_comments (post_id, author_id, body, created_at)
select p.id, person.id,
  (array['Nice one!', 'Sent you a message.', 'Is this still available?', 'Good to know, thank you.', 'Very useful, sharing with my team.',
    'I have a buyer for this, please call.', 'Bahut badhiya!', 'Great work, congratulations!', 'Please share more details.',
    'Same here in my area.', 'Following for updates.', 'Interested. Can we talk tomorrow?']
  )[1 + floor(pg_temp.chance(i || 'words' || p.id) * 12)::integer],
  p.created_at + pg_temp.chance(i || 'said' || p.id) * (now() - p.created_at)
from busy_posts p, generate_series(1, floor(pg_temp.chance('comments' || p.id) * 5)::integer) i,
  lateral (select ('d5000000-0000-4000-8000-' || lpad((1 + floor(pg_temp.chance(i || 'commenter' || p.id) * 5200)::integer)::text, 12, '0'))::uuid as id) person
where person.id <> p.author_id;

update public.posts p set
  like_count = (select count(*) from public.post_likes l where l.post_id = p.id),
  comment_count = (select count(*) from public.post_comments c where c.post_id = p.id)
from busy_posts b where b.id = p.id;

commit;

select private.refresh_points_leaderboard();
