# Passwords and usernames (decided 2026-12-18)

## What the person sees

- **Sign up:** confirm a phone number (SMS code) or an email (email code), or Continue with Google (Google asks for its
  own password and code when the Gmail is not already signed in on the phone). Then pick a username and a password.
  Then the usual setup (consent, profile).
- **Log in:** one box for username, phone number or email, and the password. Sign up is a button on the same screen.
- **Usernames:** 3 to 30 characters, small letters a to z, numbers, dot and underscore; unique, with capital letters
  counting as the same. Shown on the profile as @username. Can be changed in Edit profile at most once every 14 days.
- **Up to 3 accounts per phone number**, so a person can keep, for example, a personal and a business account.
  Several accounts may be used on one phone (sign out, sign in to the other): the device lock goes.
- **Accounts made before this** pick a username and set a password once, on their next open.
- **Passwords:** at least 8 characters.

## How it works

| Piece | Where |
|---|---|
| Usernames | `public.usernames` (readable by signed-in people; written only through `set_my_username`) |
| Phone numbers of accounts made by phone | `private.account_phones` (the app cannot read it); at most 3 accounts per number |
| SMS codes | `private.phone_codes`: hashed, 10 minutes, 5 tries; sent by the `phone-signup` server function. Until an SMS provider is set up only test numbers (server setting `TEST_PHONE_CODES`) get a code |
| Creating an account by phone | `phone-signup` server function: checks the code, the per-number limit and the username, creates the account (with an internal login address, so several accounts can share a number) and its password |
| Log in | `login_handle(identifier, password)`: finds the accounts for a username, phone or email, checks the password and returns which one to sign in to; 10 tries per identifier per 15 minutes. Then normal Supabase password sign-in |
| Email signup | Supabase email code, then username and password |
| Device lock | Removed: `devices` keeps a row per account and device; `register_device` no longer refuses |
| Profile rule | A profile needs a checked phone or email (replaces "a confirmed phone") |

## Steps

1. Database: usernames, account phones, phone codes, login_handle, device lock removed, tests.
2. Server function `phone-signup` (send code, create account), with tests.
3. App: log in screen, sign up (phone, email, Google), username and password screen for new and existing accounts,
   @username on profiles, change username and password in Settings. English and Hindi; tests.
4. Website: company and admin sign-in with username, phone or email and password.
5. Forgot password: a code to the phone or email, pick the account, set a new password.

## Not yet

- Real SMS to any number needs an SMS provider (MSG91, paid; planned for launch). Until then only test numbers.
- Supabase's own emails (email codes) are limited to a few an hour until a mail service (Resend) is connected.

## Forgot password (added 2026-12-18)

- Login screen → "Forgot password?" → username, phone or email → a 6-digit code → new password → signed straight in.
- The code goes to the account's phone (phone-signup function, same limits as sign-up codes, also to a number that
  already has 3 accounts), or to its email when it has no phone (Supabase's email code).
- A number with several accounts: once the code is right, the person picks which account (the code is checked but
  kept until they pick; wrong tries still count).
- An unknown name gets the same "code sent" answer, so nobody learns who is on ProCap. Lookups: 10 an hour per network
  address.
- Real SMS needs MSG91; until then only test numbers get a code. Email codes need Resend for more than a few an hour.
