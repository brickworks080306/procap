# 0020: Up to 3 ProCap accounts per Gmail, with an account picker

Date: 2026-12-21. Status: accepted. Extends 0018 (up to 3 accounts per phone number) to email.

## Context

Associates keep more than one account (personal and business) and sign in with Google or an email code, like on
Instagram. Supabase lets one Gmail belong to only one sign-in account, so a second account could not use the same
Gmail: connecting Google failed with "already used by another ProCap account".

## Decision

- **One account holds the Gmail:** the sign-in account whose confirmed email it is, or which has a Google sign-in on
  it. Signing in with Google or an email code opens that account, as before.
- **Other accounts are linked** in `private.account_emails` (one Gmail per account) after Settings → Email sends a
  6-digit code to the Gmail and the person types it. Codes are Supabase's own email codes, sent by the
  `email-accounts` server function; when nobody holds the Gmail yet, the function makes an empty sign-in account for
  it so the code can be sent. At most 3 live accounts per Gmail (`link_account_email()`); an account with its own
  email cannot link another.
- **The picker:** right after a sign-in with Google or an email code, if the Gmail has other accounts, the app shows
  "Which account?" (`SetupStatus.chooseAccount`). Picking another account asks `email-accounts` (action `switch`)
  for a one-time magic-link key for it, which the app trades for that account's session. The function gives it only
  for accounts on an email the caller has proved, and only within 15 minutes of the caller's sign-in, so an old
  session on a lost phone cannot open the other accounts. A password log-in never shows the picker.
- **Limits** (in the database, `private.try_counted`): 5 codes an hour per person and per Gmail, 10 code checks per
  15 minutes per person and per Gmail, 20 switches an hour.

## Consequences

- Whoever controls the Gmail inbox can open every account linked to it, as on Instagram. Linking needs only a signed-in
  session plus the code, not the password; re-linking replaces the earlier Gmail, and Settings shows the linked one.
- Forgot password by email still reaches only the holder.
- Supabase's built-in mailer allows few emails an hour; real use needs our own mail settings (SMTP) before launch.
