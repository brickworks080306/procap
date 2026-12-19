-- Settings → Password asks for the current password first, so someone holding an unlocked phone can't take the account.
-- Checked here, limited to 5 tries per 15 minutes per person; a forgotten password goes through Forgot password instead.
create function public.check_my_password(current_password text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  if me is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if not private.try_counted('my-password:' || me, 5, interval '15 minutes') then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;
  return exists (
    select 1 from auth.users u
    where u.id = me
      and coalesce(u.encrypted_password, '') <> ''
      and u.encrypted_password = extensions.crypt(current_password, u.encrypted_password)
  );
end;
$$;
revoke execute on function public.check_my_password (text) from public, anon;
grant execute on function public.check_my_password (text) to authenticated;
