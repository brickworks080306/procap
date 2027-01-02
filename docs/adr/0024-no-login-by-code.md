# 0024: No log-in by code

Date: 2027-01-02. Status: accepted. Replaces the "a code by SMS stays as another way in" part of 0018.

## Context

A phone number or email connected to an account could also be used to log in with a one-time code instead of the
password. The founders want log-in to work one way, like Instagram: a username (or the phone or email) and the
password, or Google. A code should only prove who someone is when they sign up and when they forgot their password.

## Decision

- **Log in:** username, phone or email with the password, or Continue with Google. In the app and on the website
  (admin panel and company dashboard) there is no "log in with a code" any more.
- **Codes are used only** to sign up (phone through `phone-signup`, email through Supabase's email code) and for
  Forgot password (`phone-signup`, to the account's phone, or its email when it has no phone).
- **Server side:** the `send-sms` function (Supabase's Send SMS hook) is deleted, and production has no SMS provider,
  so Supabase cannot send a log-in code at all. The phone provider stays on because accounts made before 0018 log in
  with their number and password.
- **Website:** staff who forgot their password reset it in the app; the sign-in page says so.

## Consequences

- Strangers can no longer run up the SMS bill through Supabase's code endpoint; every SMS goes through `phone-signup`
  and its per-number and per-address limits.
- Signing up with an email that already has an account still logs that person in after the email code, because
  Supabase's email code does both. This gives nothing a password reset by email would not, so it is left as it is.
