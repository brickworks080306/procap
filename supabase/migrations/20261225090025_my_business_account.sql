-- Where the signed-in person's business account stands, for the app's Settings → Business account.
-- A company the ProCap team added directly (Admin → Companies) has an owner who never sent an application; until now
-- the app showed that owner an empty sign-up form. Owning a company now counts as an approved business account,
-- named after the company, ahead of any application. Otherwise: the latest application, as before.
-- Runs with the caller's own rights: the existing rules already let people read only their own applications and the
-- companies they run.
create function public.my_business_account()
returns table (status text, legal_name text, rejection_reason text)
language sql
stable
security invoker
set search_path = ''
as $$
  select status, legal_name, rejection_reason
  from (
    (select 'approved' as status, c.name as legal_name, null::text as rejection_reason, 0 as rank
     from public.company_members m
     join public.companies c on c.id = m.company_id
     where m.user_id = (select auth.uid()) and m.role = 'owner'
     order by m.created_at
     limit 1)
    union all
    (select a.status, a.legal_name, a.rejection_reason, 1
     from public.business_applications a
     where a.user_id = (select auth.uid())
     order by a.created_at desc
     limit 1)
  ) account
  order by rank
  limit 1;
$$;

revoke execute on function public.my_business_account() from public, anon;
grant execute on function public.my_business_account() to authenticated;
