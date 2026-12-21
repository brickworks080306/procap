-- Supabase keeps emails in small letters (auth.users.email and auth.identities.email are indexed that way).
-- Several ProCap accounts per Gmail (at most 3), like several per phone number. One sign-in account holds the Gmail
-- (its confirmed email, or a Google sign-in on it): signing in with Google or an email code opens it. Other accounts
-- are linked to the same Gmail in private.account_emails, after a code sent to that Gmail; the server function
-- email-accounts then lets the holder pick which account to open. Only that function (service role) changes links.
create table private.account_emails (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null check (email = lower(email) and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  created_at timestamptz not null default now()
);
create index account_emails_email_idx on private.account_emails (email);

-- The emails [person] has proved are theirs: a confirmed real email, and the email of a Google sign-in on the account.
-- Internal login addresses (accounts made by phone) never count.
create function private.proved_emails(person uuid)
returns setof text
language sql
stable
security definer
set search_path = ''
as $$
  select lower(u.email) from auth.users u
    where u.id = person and u.email_confirmed_at is not null and u.email not like '%@accounts.procap.brickbytes.in'
  union
  select i.email from auth.identities i where i.user_id = person and i.provider = 'google' and i.email is not null;
$$;
revoke execute on function private.proved_emails (uuid) from public, anon, authenticated;

-- Every live ProCap account (with a profile) on [address]: those that hold it and those linked to it.
create function private.accounts_on_email(address text)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select on_email.id from (
    select u.id from auth.users u
      where u.email = lower(address) and u.email_confirmed_at is not null
    union
    select i.user_id from auth.identities i where i.provider = 'google' and i.email = lower(address)
    union
    select a.user_id from private.account_emails a where a.email = lower(address)
  ) on_email
  join public.profiles p on p.id = on_email.id and p.deleted_at is null and p.suspended_at is null;
$$;
revoke execute on function private.accounts_on_email (text) from public, anon, authenticated;

-- The accounts [person] may open after signing in with their Gmail: every live account on an email they proved,
-- themselves first. Only for the email-accounts function and for the person themselves (my_email_accounts).
create function public.email_accounts_for(person uuid)
returns table (user_id uuid, username text, full_name text, avatar_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select a.id, n.username, p.full_name, p.avatar_path
  from (select private.accounts_on_email(e) as id from private.proved_emails(person) e) a
  join public.profiles p on p.id = a.id
  left join public.usernames n on n.user_id = a.id
  group by a.id, n.username, p.full_name, p.avatar_path
  order by a.id <> person, p.full_name
  limit 10;
$$;
revoke execute on function public.email_accounts_for (uuid) from public, anon, authenticated;
grant execute on function public.email_accounts_for (uuid) to service_role;

create function public.my_email_accounts()
returns table (user_id uuid, username text, full_name text, avatar_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select * from public.email_accounts_for((select auth.uid()));
$$;
revoke execute on function public.my_email_accounts () from public, anon;
grant execute on function public.my_email_accounts () to authenticated;

-- The Gmail linked to the signed-in account, if any (shown in Settings).
create function public.my_linked_email()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select a.email from private.account_emails a where a.user_id = (select auth.uid())),
    (select e from private.proved_emails((select auth.uid())) e limit 1));
$$;
revoke execute on function public.my_linked_email () from public, anon;
grant execute on function public.my_linked_email () to authenticated;

-- Links [account] to [address] after the function checked the code sent there. 'ok', 'has_email' (the account already
-- has an email of its own) or 'email_full' (3 accounts already use it).
create function public.link_account_email(account uuid, address text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(address));
begin
  perform pg_advisory_xact_lock(hashtext('account-email:' || wanted));
  if exists (select 1 from private.proved_emails(account) e where e = wanted)
     or exists (select 1 from private.account_emails a where a.user_id = account and a.email = wanted) then
    return 'ok';
  end if;
  if exists (select 1 from private.proved_emails(account)) then
    return 'has_email';
  end if;
  if (select count(*) from private.accounts_on_email(wanted)) >= 3 then
    return 'email_full';
  end if;
  insert into private.account_emails (user_id, email) values (account, wanted)
    on conflict (user_id) do update set email = excluded.email, created_at = now();
  return 'ok';
end;
$$;
revoke execute on function public.link_account_email (uuid, text) from public, anon, authenticated;
grant execute on function public.link_account_email (uuid, text) to service_role;

-- Counts an email-accounts request against [key]; false once [most] were made within [since]. For the function only.
create function public.count_email_try(key text, most int, since interval)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select private.try_counted('email-accounts:' || key, most, since);
$$;
revoke execute on function public.count_email_try (text, int, interval) from public, anon, authenticated;
grant execute on function public.count_email_try (text, int, interval) to service_role;

-- The sign-in account that holds [address] as its own email, if any (the function sends the code to it).
create function public.email_holder(address text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select u.id from auth.users u where u.email = lower(btrim(address)) order by u.created_at limit 1;
$$;
revoke execute on function public.email_holder (text) from public, anon, authenticated;
grant execute on function public.email_holder (text) to service_role;
