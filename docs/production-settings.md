# Production settings

`supabase/config.toml` configures only the local stack. Set the hosted Supabase project in its dashboard. **Never run `supabase config push`**: it would copy the local test sign-in numbers (fixed code `123456`) to production. Everything below must be set by hand before launch. Keep this list current whenever a local setting is added or changed.

## Auth

| Setting | Production value | Local value | Why |
|---|---|---|---|
| Phone sign-in | Phone provider on, **Confirm phone on** | Phone provider on, confirmations on | Log in with a code. New phone accounts are made only by the `phone-signup` function, which keeps the 3-accounts-per-number limit; with Confirm phone off, anyone could sign up with someone else's number without a code (security review 2026-12-18) |
| SMS provider | Authentication > Hooks > Send SMS → HTTPS, URL `https://<ref>.supabase.co/functions/v1/send-sms`; copy the hook secret into the function secret `SEND_SMS_HOOK_SECRET` | Placeholder Twilio values | Codes go through MSG91 (`_shared/msg91.ts`) |
| MSG91 | Function secrets `MSG91_AUTH_KEY` and `MSG91_OTP_TEMPLATE_ID` (a DLT-approved template whose variable is `otp`, e.g. "##otp## is your ProCap code. Do not share it.") | None | Used by `send-sms` and `phone-signup` |
| Sign-up test numbers | **None**: remove the function secret `TEST_PHONE_CODES` | `TEST_PHONE_CODES` | They get a fixed code without an SMS |
| Test OTP numbers | **None** | `919999900001`–`03` with code `123456` | Test numbers bypass SMS; never ship them |
| SMS max frequency | 60 seconds | 60 seconds | Matches the app's "Send again" timer |
| Codes per number | At most 5 in 10 minutes, enforced in the Send SMS hook | Not enforced locally | Supabase has no per-number counter; the hook must keep one |
| Email sign-in | On; **Confirm email on**; minimum password length 8; "Magic Link" template shows the code with `{{ .Token }}` | Confirmations on | Sign-up by email code and password log-in (ADR 0018). With Confirm email off, anyone could sign up with an address they don't own and have it count as checked |
| Leaked password protection | On (Authentication > Policies; needs the Pro plan) | Not available | Refuses passwords known from data breaches |
| Email sending | Custom SMTP: Resend (`smtp.resend.com`, port 465, user `resend`, password = Resend API key), sender on a verified domain | Inbucket | Supabase's own mail sends only a few an hour |

## Database and storage

| Setting | Production value | Why |
|---|---|---|
| Region | Mumbai (`ap-south-1`) | DPDP data location (see `docs/spec/architecture.md`) |
| Plan | Pro before launch | Daily backups, no pausing (intent doc) |
| Migrations | Apply `supabase/migrations/` in order with `supabase db push` | Same schema as tested locally |
| `avatars` bucket | Created by migration `onboarding` | Private, 2 MB, JPEG/PNG/WebP |
| `pg_cron` job `create-event-partitions` | Created by migration `shared_tables`; check it ran on the 1st of each month | A failed run lets events pile into the default partition |
| `pg_cron` jobs `purge-deleted-accounts` and `remove-stored-files` | Created by migrations `account_deletion_and_export` and `stored_file_removal` | Accounts deleted over 30 days ago are removed nightly, then their files |
| Vault secrets `project_url` and `service_role_key` | Add both in the dashboard (Project Settings → Vault): the project's API URL and the service role key in its JWT form (`eyJ…`, under API Keys → Legacy; the functions read the role from it, so an `sb_secret_…` key is refused) | Without them `remove-stored-files`, `archive-events` and `embed-content` never run: removed people's photos stay in storage (DPDP), events are never archived and new posts get no vectors |
| Place names | `python supabase/places/import_places.py places.sql`, then `supabase db query --linked -f places.sql`; again a few times a year | Fills `private.places` from OpenStreetMap. While it is empty, place search finds nothing and areas get no name (ADR 0027) |
| Edge Function `remove-stored-files` | `supabase functions deploy remove-stored-files` | Deletes queued files through the storage API |
| Edge Function `archive-events` | `supabase functions deploy archive-events` | Moves months of events over 90 days old to the private `event-archive` bucket, then drops them (needs the two vault secrets above) |
| Edge Function `embed-content` | `supabase functions deploy embed-content` | Turns new posts' and tours' text into vectors for the similar-content ranking, up to 500 texts a minute (needs the two vault secrets above and `OPENAI_API_KEY`) |
| Function secret `OPENAI_API_KEY` | `supabase secrets set OPENAI_API_KEY=…` with a key from a paid OpenAI account (Settings → API keys); never in the app or the web | Without it no post gets a vector and the similar-content experiment's vectors arm ranks like the control. Name OpenAI as a processor in the privacy notice (ADR 0008) |
| Edge Function `send-push` | `supabase functions deploy send-push` | Sends queued pushes through Firebase Cloud Messaging (needs the two vault secrets above and `FIREBASE_SERVICE_ACCOUNT`) |
| Function secrets `FIREBASE_SERVICE_ACCOUNT` and `PUSH_APP_URL` | `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"` with the key from Firebase console → Project settings → Service accounts → Generate new private key (delete the file afterwards; never in the app or the web); `PUSH_APP_URL` is the web app's address, for taps in the browser | Without the key no push is sent and the app works with the bell only (ADR 0014) |
| Database tests on the live project | `supabase test db --linked` after each `db push` | Access rules proven on the real database too |

## Web (Vercel)

| Setting | Production value | Why |
|---|---|---|
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | The live project's values, as server environment variables | Public profile pages read through `public_profile()` |
| `SUPABASE_SERVICE_ROLE_KEY` | The live project's service role key, server only (never a `NEXT_PUBLIC_` variable) | Signs public profile photos (visitors cannot read photo storage) and counts staff and company sign-in tries (`allow_staff_sign_in`) |
| Domain | `procap.brickbytes.in` | Share links, QR codes and the app's `PUBLIC_WEB_URL` point here |

## Before launch: privacy notice

| Item | Why |
|---|---|
| Name OpenFreeMap (map tiles for the friends map) in the privacy notice's list of processors, or self-host the tiles | Opening the friends map loads tiles around friends' areas from `tiles.openfreemap.org`, which sees the viewer's IP address and the region shown |
| Say that friends (people who follow each other) can see when a person last opened the app (the friends map shows "seen 2 hours ago") | The area is refreshed on each app open |
| Name Google (Firebase Cloud Messaging) in the privacy notice's list of processors, and say that chat pushes show the sender and the start of the message unless "Show message text" is off | Push text, including chat previews, passes through Google's servers to reach the phone (ADR 0014) |
