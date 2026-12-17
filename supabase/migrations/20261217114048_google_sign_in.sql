-- Google sign-in (2026-12-17): people may sign in with Google, but a ProCap account still belongs to one confirmed
-- phone number (one phone, one account: it stops anyone farming team points with many Gmail IDs). A Google account
-- gets its phone only once the code sent to it is confirmed, so no profile is created before that.

create function private.has_confirmed_phone(person uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$ select exists (select 1 from auth.users u where u.id = person and coalesce(u.phone, '') <> ''); $$;

revoke execute on function private.has_confirmed_phone (uuid) from public, anon;
grant execute on function private.has_confirmed_phone (uuid) to authenticated;

drop policy "People create their own profile after agreeing to the core notice, from a registered phone" on public.profiles;
create policy "People create their own profile after agreeing to the core notice, with a confirmed phone number"
  on public.profiles for insert to authenticated
  with check (
    id = (select auth.uid())
    and private.has_consent((select auth.uid()), 'core')
    and private.has_registered_device((select auth.uid()))
    and private.has_confirmed_phone((select auth.uid()))
  );
