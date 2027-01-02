-- For a demo: over the next 48 hours a demo story and a demo byte (ids d7) come back as just posted and unseen every
-- 10 minutes, oldest first, so there is always something new when the app opens. Real people's are never touched.
-- Run it again for another 48 hours. Stop it early with: select cron.unschedule('demo-story-turns');
begin;
create or replace function demo.story_turn(until timestamptz) returns void language plpgsql set search_path = '' as $$
declare
  story uuid;
  byte uuid;
begin
  if now() >= until then
    perform cron.unschedule('demo-story-turns');
    return;
  end if;
  select id into story from public.stories where id::text like 'd7000000-%' order by created_at, id limit 1;
  select id into byte from public.bytes where id::text like 'd7100000-%' order by created_at, id limit 1;
  delete from public.story_views where story_id = story;
  delete from public.byte_opens where byte_id = byte;
  update public.stories set created_at = now(), expires_at = now() + interval '24 hours' where id = story;
  update public.bytes set created_at = now(), expires_at = now() + interval '24 hours' where id = byte;
end;
$$;
revoke all on function demo.story_turn(timestamptz) from public, anon, authenticated;

-- The other demo logins follow the people who post these, as the first one already does.
insert into public.follows (follower_id, followee_id)
select login.id, author.id
from auth.users login
cross join (
  select author_id as id from public.stories where id::text like 'd7000000-%'
  union
  select author_id from public.bytes where id::text like 'd7100000-%'
) author
where login.phone in ('919999900002', '919999900003', '919999900004')
  and author.id not in (select id from auth.users where phone = '919999900001')
  and author.id <> login.id
on conflict do nothing;

select demo.stories_day();
select cron.schedule('demo-story-turns', '*/10 * * * *',
  format('select demo.story_turn(%L)', now() + interval '48 hours'));
commit;
