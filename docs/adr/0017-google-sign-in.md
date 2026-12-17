# 0017: Google sign-in, with one confirmed phone per account

Date: 2026-12-17. Status: accepted.

## Context

The PRD said "phone number and OTP login only". People asked for "Continue with Google" as a one-tap way in. The phone
number is also what keeps one person to one account, so nobody can farm team points or ranks with many accounts.

## Decision

- The app's login screen offers "Continue with Google" below the phone number. The company dashboard and admin panel
  sign-in offer it too.
- An account made with Google confirms a phone number once, with an SMS code, before anything else (consent, profile).
  The database enforces it: no profile is created for an account without a phone (`private.has_confirmed_phone`).
  If the number already has an account, the person is told to sign in with that number and connect Google in Settings.
- Existing accounts connect Google in Settings (Supabase manual identity linking); then either way signs in.
- The website never creates accounts: a Google account with no phone that reaches it (so made by that very sign-in) is
  signed out and removed.

## Consequences

- One phone, one account still holds for Google accounts.
- Setup needs a Google OAuth client and settings in the Supabase dashboard (README, "Google sign-in").
- On Android, Google returns to the app through `in.brickbytes.procap://login-callback`; iOS comes with the Apple setup.
