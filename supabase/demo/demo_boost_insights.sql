-- Sample visitors for the demo login's running boost (+91 99999 00001), so My boosts and the post's Insights show
-- views, people reached, taps and interested people. Views are from the last four days, never today, so the boost
-- still shows to everyone today. Safe to run again: it adds no one twice.
do $$
declare
  me uuid := (select id from auth.users where phone = '919999900001');
  today date := private.india_today();
  running uuid;
begin
  select b.id into running
  from public.boosts b join public.posts p on p.id = b.post_id
  where p.author_id = me and b.status = 'approved' and b.ends_on >= today
  order by b.created_at
  limit 1;
  if running is null then
    raise exception 'The demo login has no running boost';
  end if;

  insert into public.boost_views (boost_id, user_id, views, last_seen_on, clicked_at, interested_at)
  select running, v.id,
         1 + abs(hashtext(v.id::text)) % 3,
         today - 1 - abs(hashtext(v.id::text || 'day')) % 4,
         case when abs(hashtext(v.id::text || 'tap')) % 4 = 0 then now() - interval '1 day' end,
         case when abs(hashtext(v.id::text || 'lead')) % 9 = 0 then now() - interval '20 hours' end
  from public.profiles v
  where v.id <> me and v.deleted_at is null and v.suspended_at is null
  on conflict (boost_id, user_id) do nothing;

  perform private.refresh_boost_counts();
end
$$;
