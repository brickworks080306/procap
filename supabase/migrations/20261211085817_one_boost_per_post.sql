-- One waiting or running boost per post. Tapping Send for review twice made two boosts of the same post that
-- split one audience between them; a second boost is allowed again once the first is stopped, rejected or over.

-- Boosts already doubled up keep the first one sent; the later ones stop, keeping the views they already had.
update public.boosts b set status = 'stopped'
where b.status in ('pending', 'approved')
  and exists (
    select 1 from public.boosts earlier
    where earlier.post_id = b.post_id
      and earlier.status in ('pending', 'approved')
      and (earlier.created_at, earlier.id) < (b.created_at, b.id)
  );

create unique index boosts_one_active_per_post on public.boosts (post_id) where status in ('pending', 'approved');
