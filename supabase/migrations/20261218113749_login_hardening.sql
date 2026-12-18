-- Login and phone sign-up hardening, from the 2026-12-18 security review (docs/adr/0018-passwords-and-usernames.md):
--   * password log-in: limits per network address as well as per name, and the same answer time for unknown names;
--   * sign-up codes: limits per network address, per number per day and for the whole of ProCap per day, so strangers
--     cannot make ProCap send paid SMS to numbers they choose; codes are deleted a day after the last one;
--   * usernames: names containing procap or brickbytes (also written with 0 or 1) are reserved, and a name someone
--     changes away from stays theirs for 14 days.
-- The caller's network address comes from cf-connecting-ip, which Supabase's Cloudflare front sets and a caller
-- cannot; the website and the phone-signup function, which call from their own servers, pass the person's address.

-------------------------------------------------------------------------------
-- The caller's network address: the one passed in by ProCap's own servers (service role), else Cloudflare's.
-------------------------------------------------------------------------------
create function private.caller_ip(passed_ip text)
returns text
language sql
stable
set search_path = ''
as $$
  select left(coalesce(
    case when (select auth.role()) = 'service_role' then nullif(btrim(passed_ip), '') end,
    nullif(current_setting('request.headers', true)::json ->> 'cf-connecting-ip', ''),
    'unknown'), 64);
$$;
revoke execute on function private.caller_ip (text) from public, anon, authenticated;

-- Whether [key] still has room for a try (fewer than [most] since [since]); if so, counts this one. Uses the staff
-- sign-in try log, which a daily job empties of tries older than a day.
create function private.try_counted(key text, most int, since interval)
returns boolean
language plpgsql
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtext(key));
  if (select count(*) from (select 1 from private.staff_sign_in_attempts a
        where a.attempt_key = key and a.attempted_at > now() - since limit most) r) >= most then
    return false;
  end if;
  insert into private.staff_sign_in_attempts (attempt_key) values (key);
  return true;
end;
$$;
revoke execute on function private.try_counted (text, int, interval) from public, anon, authenticated;

-------------------------------------------------------------------------------
-- Usernames.
-------------------------------------------------------------------------------
create or replace function private.is_reserved_username(name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select name ~ '(^|[._])(admin|support|help|staff|moderator|official|team|system)([._]|$)'
    -- Anywhere in the name, also written with 0 for o or 1 for l: "procapindia", "pr0cap", "brickbytesjaipur".
    or translate(replace(replace(name, '.', ''), '_', ''), '01', 'ol') ~ '(procap|brickbytes)'
    or name in ('root', 'me', 'settings', 'login', 'signup', 'u');
$$;

-- Names people changed away from in the last 14 days stay theirs, so nobody can take over a known name the moment
-- its owner renames.
create table private.released_usernames (
  username text primary key,
  released_by uuid not null references auth.users (id) on delete cascade,
  released_at timestamptz not null default now()
);
alter table private.released_usernames enable row level security;

create function private.username_held(name text, person uuid)
returns boolean
language sql
stable
set search_path = ''
as $$
  select exists (select 1 from private.released_usernames r
    where r.username = name and r.released_by is distinct from person and r.released_at > now() - interval '14 days');
$$;
revoke execute on function private.username_held (text, uuid) from public, anon, authenticated;

create or replace function public.set_my_username(new_username text)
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
  if private.username_held(name, me) then
    raise exception 'username_taken';
  end if;
  begin
    insert into public.usernames (user_id, username) values (me, name)
    on conflict (user_id) do update set username = excluded.username, changed_at = now();
  exception when unique_violation then
    raise exception 'username_taken';
  end;
  if current_name.username is not null then
    insert into private.released_usernames (username, released_by) values (current_name.username, me)
    on conflict (username) do update set released_by = excluded.released_by, released_at = now();
  end if;
  delete from private.released_usernames r where r.username = name;
  return name;
end;
$$;

create or replace function public.username_available(wanted text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select lower(btrim(wanted)) ~ '^[a-z0-9._]{3,30}$'
    and not private.is_reserved_username(lower(btrim(wanted)))
    and not exists (select 1 from public.usernames u where u.username = lower(btrim(wanted)))
    and not private.username_held(lower(btrim(wanted)), (select auth.uid()));
$$;

create or replace function public.finish_phone_account(account uuid, phone text, wanted_username text)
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
  if private.username_held(name, account) then
    return 'username_taken';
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

-------------------------------------------------------------------------------
-- Sign-up codes: per network address 5 an hour and 20 a day, per number 5 an hour and 10 a day, and at most 3,000 a
-- day for the whole of ProCap (raise it as sign-ups grow). Returns 'ok', 'number_full', 'too_many_codes' or 'busy'.
-------------------------------------------------------------------------------
drop function public.issue_phone_code (text, text);
create function public.issue_phone_code(phone text, code text, caller_ip text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  ip text := private.caller_ip(caller_ip);
  recent timestamptz[];
begin
  -- Counted before anything about the number is looked at, so probing numbers costs tries too.
  if not private.try_counted('sms-ip-hour:' || ip, 5, interval '1 hour')
     or not private.try_counted('sms-ip-day:' || ip, 20, interval '1 day') then
    return 'too_many_codes';
  end if;
  if not private.try_counted('sms-all-day', 3000, interval '1 day') then
    return 'busy';
  end if;
  perform pg_advisory_xact_lock(hashtext('phone_code:' || phone));
  if private.accounts_on_phone(phone) >= 3 then
    return 'number_full';
  end if;
  select array(select t from unnest(c.sent_at) t where t > now() - interval '1 day') into recent
  from private.phone_codes c where c.phone = issue_phone_code.phone;
  if coalesce(cardinality(recent), 0) >= 10
     or (select count(*) from unnest(coalesce(recent, '{}')) t where t > now() - interval '1 hour') >= 5 then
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
revoke execute on function public.issue_phone_code (text, text, text) from public, anon, authenticated;
grant execute on function public.issue_phone_code (text, text, text) to service_role;

-- Codes, and with them the numbers of people who never finished signing up, are kept only a day after the last one.
select cron.schedule('forget-phone-codes', '25 4 * * *',
  $$delete from private.phone_codes c where not exists (select 1 from unnest(c.sent_at) t where t > now() - interval '1 day')$$);

-------------------------------------------------------------------------------
-- Password log-in. Limits per 15 minutes: 30 tries per network address, 10 per name from one address, and 50 per
-- name from anywhere (so a stranger cannot lock someone out from a single address). An unknown name costs the same
-- password check as a known one, so the answer time does not say who is on ProCap.
-------------------------------------------------------------------------------
drop function public.login_handle (text, text);
create function public.login_handle(identifier text, password text, caller_ip text default null)
returns table (email text, phone text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(coalesce(identifier, '')));
  digits text := regexp_replace(wanted, '[^0-9]', '', 'g');
  ip text := private.caller_ip(caller_ip);
  candidates uuid[];
begin
  if wanted = '' or coalesce(password, '') = '' then
    return;
  end if;
  if wanted !~ '@' and wanted ~ '^[+0-9 -]+$' then
    digits := right(digits, 10);
    wanted := '91' || digits;
  end if;
  if not private.try_counted('login-ip:' || ip, 30, interval '15 minutes')
     or not private.try_counted('login:' || left(wanted, 120) || ':' || ip, 10, interval '15 minutes')
     or not private.try_counted('login:' || left(wanted, 120), 50, interval '15 minutes') then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;

  select array_agg(u.id) into candidates
  from auth.users u
  where u.id in (
      select n.user_id from public.usernames n where n.username = wanted
      union all select a.user_id from private.account_phones a where a.phone = wanted
      union all select p.id from auth.users p where p.phone = wanted and wanted ~ '^91[6-9][0-9]{9}$'
      union all select e.id from auth.users e where lower(e.email) = wanted and wanted ~ '@'
        and e.email not like '%@accounts.procap.brickbytes.in')
    and coalesce(u.encrypted_password, '') <> '';
  if candidates is null then
    -- The same work as checking a real password (Supabase hashes with cost 10).
    perform extensions.crypt(password, extensions.gen_salt('bf', 10));
    return;
  end if;

  return query
  select u.email::text, case when u.email is null then u.phone::text end
  from auth.users u
  where u.id = any (candidates)
    -- A case, so the password is checked only against the matched accounts, whatever order the database picks.
    and case when u.id = any (candidates) then u.encrypted_password = extensions.crypt(password, u.encrypted_password) end
  order by u.created_at
  limit 1;
end;
$$;
revoke execute on function public.login_handle (text, text, text) from public;
grant execute on function public.login_handle (text, text, text) to anon, authenticated, service_role;
