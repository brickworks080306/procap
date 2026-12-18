# 0018: Passwords, usernames and up to 3 accounts per phone number

Date: 2026-12-18. Status: accepted. Replaces parts of 0017 (one phone, one account; Google accounts confirming a phone).

## Context

Associates asked to log in like Instagram, with a username and password instead of an SMS code every time, and to keep
more than one account (for example a personal and a business one) on one number and one phone.

## Decision

- **Log in:** one box for username, phone number or email, and the password. A code by SMS and Google stay as other
  ways in. `login_handle` finds the account the password belongs to (10 tries per name in 15 minutes); the answer is
  the same for a wrong name and a wrong password.
- **Sign up:** a phone number (SMS code) or an email (email code) proves the person, or Google does; then they pick a
  username and a password (at least 8 characters).
- **Usernames:** unique, 3 to 30 small letters, numbers, dot and underscore; names that look like ProCap staff are
  refused; changed at most once every 14 days.
- **Up to 3 accounts per phone number.** Accounts made by phone get an internal login address
  (`<id>@accounts.procap.brickbytes.in`) and keep their number in `private.account_phones`, which the app cannot
  read. The `phone-signup` server function sends the code (hashed, 10 minutes, 5 tries, 5 codes an hour per number)
  and makes the account.
- **Several accounts on one phone (device):** the device lock is gone; `devices` keeps one row per account and phone.
- **A profile needs a checked phone or a checked email** (replaces "a confirmed phone").
- **Older accounts** pick a username and set a password once, on their next open.

## Consequences

- Fake accounts are slowed by the per-number limit and by codes, not stopped outright; team points still count only
  verified, active members.
- SMS goes through MSG91 (decided 2026-12-18): sign-up codes from `phone-signup`, log-in codes through Supabase's Send SMS hook (`send-sms`). Until its keys are set, only test numbers (`TEST_PHONE_CODES`) get a code.
- Email codes need Supabase's email templates to include the code (`{{ .Token }}`), and real volume needs a mail
  service (Resend).
- Not built yet: "Forgot password" for accounts made by phone. Accounts made by email or Google, and older phone
  accounts, can log in with a code and change the password in Settings.
