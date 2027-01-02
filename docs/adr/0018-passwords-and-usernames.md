# 0018: Passwords, usernames and up to 3 accounts per phone number

Date: 2026-12-18. Status: accepted; log-in by code removed by 0024. Replaces parts of 0017 (one phone, one account; Google accounts confirming a phone).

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

## Security review, 2026-12-18

Hardened in `20261218113749_login_hardening.sql`:
- Password log-in is limited per network address (30 per 15 minutes), per name from one address (10) and per name overall (50), so a stranger cannot lock someone out from one address; an unknown name costs the same password check, so the answer time does not reveal who is on ProCap.
- Sign-up codes are limited per network address (5 an hour, 20 a day), per number (5 an hour, 10 a day) and for all of ProCap (3,000 a day, raise as sign-ups grow), so strangers cannot run up the SMS bill. A number that already has 3 accounts gets the same "sent" answer and no SMS. Codes are deleted a day after the last one.
- Names containing procap or brickbytes (also with 0 or 1) are reserved; a name someone changes away from stays theirs for 14 days.
- Test sign-up numbers stop working once MSG91 is set up; the website's Google sign-in never deletes an account.
- Production must have Confirm phone and Confirm email on (docs/production-settings.md), or anyone could sign up with someone else's number or address.
