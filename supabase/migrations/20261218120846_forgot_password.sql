-- Forgot password (plan: docs/plans/password-and-username-plan.md). The phone-signup server function finds the
-- account, sends a code to its phone (or its email, for accounts without a phone) and sets the new password once the
-- code is right. Only that function (service role) calls these.

-------------------------------------------------------------------------------
-- The accounts a username, phone number or email belongs to (a number can have up to 3). 10 lookups an hour per
-- network address, so nobody can sweep through numbers.
-------------------------------------------------------------------------------
create function public.reset_target(identifier text, caller_ip text default null)
returns table (user_id uuid, username text, phone text, email text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(coalesce(identifier, '')));
begin
  if not private.try_counted('reset-ip:' || private.caller_ip(caller_ip), 10, interval '1 hour') then
    raise exception 'too_many_tries' using errcode = 'P0001';
  end if;
  if wanted !~ '@' and wanted ~ '^[+0-9 -]+$' then
    wanted := '91' || right(regexp_replace(wanted, '[^0-9]', '', 'g'), 10);
  end if;
  return query
  select u.id, n.username::text, coalesce(a.phone, u.phone::text),
    case when u.email not like '%@accounts.procap.brickbytes.in' then u.email::text end
  from auth.users u
  left join public.usernames n on n.user_id = u.id
  left join private.account_phones a on a.user_id = u.id
  where u.id in (
      select x.user_id from public.usernames x where x.username = wanted
      union all select x.user_id from private.account_phones x where x.phone = wanted
      union all select x.id from auth.users x where x.phone = wanted and wanted ~ '^91[6-9][0-9]{9}$'
      union all select x.id from auth.users x where lower(x.email) = wanted and wanted ~ '@'
        and x.email not like '%@accounts.procap.brickbytes.in')
  order by u.created_at
  limit 3;
end;
$$;

-------------------------------------------------------------------------------
-- A reset code also goes to a number that already has 3 accounts: that limit is only about new accounts.
-------------------------------------------------------------------------------
drop function public.issue_phone_code (text, text, text);
create function public.issue_phone_code(phone text, code text, caller_ip text default null, for_reset boolean default false)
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
  if not for_reset and private.accounts_on_phone(phone) >= 3 then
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

-------------------------------------------------------------------------------
-- keep: check the code but leave it usable, for when a number has several accounts and the person must first pick
-- which one to reset. Wrong tries still count, so guessing stays capped at 5.
-------------------------------------------------------------------------------
drop function public.use_phone_code (text, text);
create function public.use_phone_code(phone text, code text, keep boolean default false)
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
  if not keep then
    update private.phone_codes c set expires_at = '-infinity' where c.phone = saved.phone;
  end if;
  return 'ok';
end;
$$;

revoke execute on function public.reset_target (text, text), public.issue_phone_code (text, text, text, boolean),
  public.use_phone_code (text, text, boolean) from public, anon, authenticated;
grant execute on function public.reset_target (text, text), public.issue_phone_code (text, text, text, boolean),
  public.use_phone_code (text, text, boolean) to service_role;
