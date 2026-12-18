-- Passwords and usernames (2026-12-18, docs/plans/password-and-username-plan.md): people log in with a username, phone
-- number or email and a password; up to 3 accounts may share a phone number, and several accounts may be used on one
-- phone, so the device lock goes. An account made by phone signs in through an internal login address
-- (<id>@accounts.procap.brickbytes.in, which never receives mail), because Supabase allows each phone number on only
-- one login.

-------------------------------------------------------------------------------
-- Usernames: unique, Instagram-style, changed at most once every 14 days.
-------------------------------------------------------------------------------
create table public.usernames (
  user_id uuid primary key references auth.users (id) on delete cascade,
  username text not null unique
    check (username ~ '^[a-z0-9._]{3,30}$' and username !~ '^\.' and username !~ '\.$' and username !~ '\.\.'),
  changed_at timestamptz not null default now()
);

alter table public.usernames enable row level security;
revoke all on public.usernames from anon, authenticated;
grant select on public.usernames to authenticated;
create policy "Signed-in people see usernames" on public.usernames for select to authenticated using (true);

-- Names people could mistake for ProCap itself.
create function private.is_reserved_username(name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select name ~ '(^|[._])(procap|brickbytes|admin|support|help|staff|moderator|official|team|system)([._]|$)'
    or name in ('root', 'me', 'settings', 'login', 'signup', 'u');
$$;

-- Sets or changes the signed-in person's username. Raises username_invalid, username_reserved, username_taken or
-- username_too_soon (a change within 14 days of the last).
create function public.set_my_username(new_username text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  name text := lower(btrim(coalesce(new_username, '')));
  current_name public.usernames;
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if name !~ '^[a-z0-9._]{3,30}$' or name ~ '^\.' or name ~ '\.$' or name ~ '\.\.' then
    raise exception 'username_invalid';
  end if;
  if private.is_reserved_username(name) then
    raise exception 'username_reserved';
  end if;
  select * into current_name from public.usernames u where u.user_id = me for update;
  if current_name.username = name then
    return name;
  end if;
  if current_name.user_id is not null and current_name.changed_at > now() - interval '14 days' then
    raise exception 'username_too_soon';
  end if;
  begin
    insert into public.usernames (user_id, username) values (me, name)
    on conflict (user_id) do update set username = excluded.username, changed_at = now();
  exception when unique_violation then
    raise exception 'username_taken';
  end;
  return name;
end;
$$;

-- Whether a username can still be taken (the signup screen asks while the person types).
create function public.username_available(wanted text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select lower(btrim(wanted)) ~ '^[a-z0-9._]{3,30}$'
    and not private.is_reserved_username(lower(btrim(wanted)))
    and not exists (select 1 from public.usernames u where u.username = lower(btrim(wanted)));
$$;

revoke execute on function private.is_reserved_username (text) from public, anon, authenticated;
revoke execute on function public.set_my_username (text) from public, anon;
grant execute on function public.set_my_username (text) to authenticated;
revoke execute on function public.username_available (text) from public;
grant execute on function public.username_available (text) to anon, authenticated;

-------------------------------------------------------------------------------
-- Phone numbers of accounts made by phone (the app cannot read them), at most 3 accounts per number, counting the
-- accounts made before this that log in with the number itself.
-------------------------------------------------------------------------------
create table private.account_phones (
  user_id uuid primary key references auth.users (id) on delete cascade,
  -- As Supabase stores phone numbers: 91 and the 10 digits.
  phone text not null check (phone ~ '^91[6-9][0-9]{9}$'),
  created_at timestamptz not null default now()
);
create index account_phones_phone_idx on private.account_phones (phone);

create function private.accounts_on_phone(phone text)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select (select count(*) from private.account_phones a where a.phone = accounts_on_phone.phone)::int
    + (select count(*) from auth.users u where u.phone = accounts_on_phone.phone)::int;
$$;
revoke execute on function private.accounts_on_phone (text) from public, anon, authenticated;

-------------------------------------------------------------------------------
-- SMS codes for signing up by phone: stored hashed, valid 10 minutes, 5 wrong tries, 5 codes an hour per number.
-- Only the phone-signup server function (service role) uses these.
-------------------------------------------------------------------------------
create table private.phone_codes (
  phone text primary key check (phone ~ '^91[6-9][0-9]{9}$'),
  code_hash text not null,
  expires_at timestamptz not null,
  wrong_tries int not null default 0,
  sent_at timestamptz[] not null default '{}'
);

-- Saves a new code for [phone]. Returns 'ok', 'number_full' (3 accounts already) or 'too_many_codes'.
create function public.issue_phone_code(phone text, code text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  recent timestamptz[];
begin
  perform pg_advisory_xact_lock(hashtext('phone_code:' || phone));
  if private.accounts_on_phone(phone) >= 3 then
    return 'number_full';
  end if;
  select array(select t from unnest(c.sent_at) t where t > now() - interval '1 hour') into recent
  from private.phone_codes c where c.phone = issue_phone_code.phone;
  if coalesce(cardinality(recent), 0) >= 5 then
    return 'too_many_codes';
  end if;
  insert into private.phone_codes as c (phone, code_hash, expires_at, sent_at)
  values (issue_phone_code.phone, extensions.crypt(code, extensions.gen_salt('bf')), now() + interval '10 minutes', array[now()])
  on conflict on constraint phone_codes_pkey do update
    set code_hash = excluded.code_hash, expires_at = excluded.expires_at, wrong_tries = 0,
        sent_at = coalesce(recent, '{}') || now();
  return 'ok';
end;
$$;

-- Checks a code once; a right code is used up. Returns 'ok', 'wrong_code' or 'expired' (also after 5 wrong tries).
create function public.use_phone_code(phone text, code text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  saved private.phone_codes;
begin
  select * into saved from private.phone_codes c where c.phone = use_phone_code.phone for update;
  if saved.phone is null or saved.expires_at < now() or saved.wrong_tries >= 5 then
    return 'expired';
  end if;
  if saved.code_hash <> extensions.crypt(code, saved.code_hash) then
    update private.phone_codes c set wrong_tries = c.wrong_tries + 1 where c.phone = saved.phone;
    return 'wrong_code';
  end if;
  update private.phone_codes c set expires_at = '-infinity' where c.phone = saved.phone;
  return 'ok';
end;
$$;

-- Records a new phone account's number and username, once the server function has made the login. Refuses a 4th
-- account on the number or a taken username, so the function removes the login again.
create function public.finish_phone_account(account uuid, phone text, wanted_username text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  name text := lower(btrim(wanted_username));
begin
  perform pg_advisory_xact_lock(hashtext('phone_code:' || phone));
  if private.accounts_on_phone(phone) >= 3 then
    return 'number_full';
  end if;
  if name !~ '^[a-z0-9._]{3,30}$' or name ~ '^\.' or name ~ '\.$' or name ~ '\.\.' or private.is_reserved_username(name) then
    return 'username_invalid';
  end if;
  begin
    insert into public.usernames (user_id, username) values (account, name);
  exception when unique_violation then
    return 'username_taken';
  end;
  insert into private.account_phones (user_id, phone) values (account, finish_phone_account.phone);
  return 'ok';
end;
$$;

revoke execute on function public.issue_phone_code (text, text), public.use_phone_code (text, text),
  public.finish_phone_account (uuid, text, text) from public, anon, authenticated;
grant execute on function public.issue_phone_code (text, text), public.use_phone_code (text, text),
  public.finish_phone_account (uuid, text, text) to service_role;

-------------------------------------------------------------------------------
-- Log in: which account a username, phone number or email and password belong to. Nothing is returned for a wrong
-- password or an unknown name, so the answer never says whether someone is on ProCap. 10 tries per name in 15
-- minutes; Supabase's own sign-in limits apply on top.
-------------------------------------------------------------------------------
create function public.login_handle(identifier text, password text)
returns table (email text, phone text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(coalesce(identifier, '')));
  digits text := regexp_replace(wanted, '[^0-9]', '', 'g');
  try_key text;
begin
  if wanted = '' or coalesce(password, '') = '' then
    return;
  end if;
  if wanted !~ '@' and wanted ~ '^[+0-9 -]+$' then
    digits := right(digits, 10);
    wanted := '91' || digits;
  end if;
  try_key := 'login:' || left(wanted, 120);
  perform pg_advisory_xact_lock(hashtext(try_key));
  if (select count(*) from (select 1 from private.staff_sign_in_attempts a
        where a.attempt_key = try_key and a.attempted_at > now() - interval '15 minutes' limit 10) r) >= 10 then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;
  insert into private.staff_sign_in_attempts (attempt_key) values (try_key);

  return query
  select u.email::text, case when u.email is null then u.phone::text end
  from auth.users u
  where u.id in (
      select n.user_id from public.usernames n where n.username = wanted
      union all select a.user_id from private.account_phones a where a.phone = wanted
      union all select p.id from auth.users p where p.phone = wanted and wanted ~ '^91[6-9][0-9]{9}$'
      union all select e.id from auth.users e where lower(e.email) = wanted and wanted ~ '@'
        and e.email not like '%@accounts.procap.brickbytes.in')
    and coalesce(u.encrypted_password, '') <> ''
    and u.encrypted_password = extensions.crypt(password, u.encrypted_password)
  order by u.created_at
  limit 1;
end;
$$;

revoke execute on function public.login_handle (text, text) from public;
grant execute on function public.login_handle (text, text) to anon, authenticated;

-- What the signed-in account still has to set up: a username, a password.
create function public.my_login_setup()
returns table (has_username boolean, has_password boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.usernames n where n.user_id = (select auth.uid())),
    coalesce((select u.encrypted_password from auth.users u where u.id = (select auth.uid())), '') <> '';
$$;
revoke execute on function public.my_login_setup () from public, anon;
grant execute on function public.my_login_setup () to authenticated;

-------------------------------------------------------------------------------
-- A profile needs a checked phone number or email (replaces "a confirmed phone": email and Google signups count).
-------------------------------------------------------------------------------
create function private.has_checked_contact(person uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from auth.users u where u.id = person
    and (coalesce(u.phone, '') <> '' or u.email_confirmed_at is not null));
$$;
revoke execute on function private.has_checked_contact (uuid) from public, anon;
grant execute on function private.has_checked_contact (uuid) to authenticated;

drop policy "People create their own profile after agreeing to the core notice, with a confirmed phone number" on public.profiles;
create policy "People create their own profile after agreeing to the core notice, with a checked phone or email"
  on public.profiles for insert to authenticated
  with check (
    id = (select auth.uid())
    and private.has_consent((select auth.uid()), 'core')
    and private.has_registered_device((select auth.uid()))
    and private.has_checked_contact((select auth.uid()))
  );
drop function private.has_confirmed_phone (uuid);

-------------------------------------------------------------------------------
-- Several accounts may be used on one phone (sign out, sign in to another): each account keeps its own device row.
-------------------------------------------------------------------------------
alter table public.devices drop constraint devices_pkey;
alter table public.devices add primary key (device_id, user_id);

create or replace function public.register_device(device_id text, platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  insert into public.devices as d (device_id, user_id, platform)
  values (register_device.device_id, (select auth.uid()), register_device.platform)
  on conflict on constraint devices_pkey do update set last_seen_at = now();
end;
$$;
