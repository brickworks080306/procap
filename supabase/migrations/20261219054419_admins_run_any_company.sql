-- ProCap admins open any company's dashboard from the admin panel and can do everything its owner can: every company
-- rule and function asks private.company_role, so an admin counts as an owner there. Moderators and verifiers do not.
create or replace function private.company_role(company uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select m.role from public.company_members m
      join public.profiles p on p.id = m.user_id and p.deleted_at is null and p.suspended_at is null
      where m.company_id = company and m.user_id = (select auth.uid())),
    case when private.staff_role() = 'admin' then 'owner' end
  );
$$;
