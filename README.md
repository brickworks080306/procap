# ProCap

BrickBytes ProCap: one app where real estate associates learn, earn certificates, rank up, play, network and build teams, and where developer companies recruit, train and advertise.

What it does and why: `docs/intent/procap.md` and `docs/spec/`. How the code is organised: `ARCHITECTURE.md`. Conventions for people and AI agents: `CLAUDE.md`.

## What you need

| Tool | Version used | For |
|---|---|---|
| Flutter | 3.47 (Dart 3.13) | `app/` |
| Xcode and CocoaPods | Xcode 26 | iOS builds |
| Android Studio (SDK and licenses) | SDK 36 | Android builds |
| Node.js | 24 | `web/` |
| Supabase CLI | 2.117 or later | `supabase/` |
| Docker Desktop | any recent | local Supabase |

## Run it

**Database** (from the repo root):

```bash
supabase start      # local Postgres, Auth, Storage and Realtime on ports 573xx
supabase test db    # database tests
```

`supabase start` prints the local URLs and keys. They are the same for every developer and work only on your machine.

**Mobile app** (`app/`):

```bash
flutter pub get
flutter analyze && flutter test
```

**Checking queries against the database.** Widget tests use fakes, so they cannot tell when the database would reject a query. `test/api/` runs the app's real repositories against the local Supabase (it creates test people and deletes them afterwards). Run it after changing a query or a table the app reads:

```bash
eval "$(cd .. && supabase status -o env | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=')" && export API_URL ANON_KEY SERVICE_ROLE_KEY
flutter test -t api --run-skipped
```

Sign in locally with a test number from `supabase/config.toml`, for example `99999 00001` with code `123456`. No SMS is sent.

### Test on a real phone

The phone must reach Supabase on your laptop, so it needs your laptop's Wi-Fi address instead of `127.0.0.1`:

1. Find the address: `ipconfig getifaddr en0` (for example `192.168.1.20`).
2. Copy `app/env/local.json` to `app/env/device.json` and replace `127.0.0.1` with that address. `device.json` is not committed.
3. Connect the phone by USB (with USB debugging on, for Android), on the same Wi-Fi as the laptop, then:

```bash
flutter run --dart-define-from-file=env/device.json
flutter test integration_test --dart-define-from-file=env/device.json   # full flows on the phone
```

Emulators and simulators work too, but they slow most laptops down a lot.

**Web** (`web/`): the public pages read Supabase with its public key on the server. Put the local values in `web/.env.local` (git-ignored); the service key (server only, never sent to browsers) signs public profile photos, counts staff sign-in tries, and lets the Playwright tests create and delete test people:

```bash
eval "$(cd .. && supabase status -o env | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=')"
printf 'SUPABASE_URL=%s\nSUPABASE_ANON_KEY=%s\nSUPABASE_SERVICE_ROLE_KEY=%s\n' "$API_URL" "$ANON_KEY" "$SERVICE_ROLE_KEY" > .env.local
```

Optional: `RESEND_API_KEY` and `RESEND_FROM` (for example `ProCap <hello@your-domain>`) send the welcome email when a company's business check is approved. Without them the approval still works and the admin panel says no email went.

**Sign-up codes by phone** come from the `phone-signup` server function (`supabase functions deploy phone-signup --no-verify-jwt`). Codes go by SMS through MSG91 once the function secrets `MSG91_AUTH_KEY` and `MSG91_OTP_TEMPLATE_ID` are set (deploy `send-sms` too, with `--no-verify-jwt`, and point Authentication > Hooks > Send SMS at it: `docs/production-settings.md`). Test numbers in the secret `TEST_PHONE_CODES`, for example `919999900004=123456`, get that code and no SMS. **Sign-up codes by email** need Supabase's "Magic Link" email template (Authentication > Emails) to show the code: include `{{ .Token }}`. Set Authentication > Providers > Email > minimum password length to 8.

**Google sign-in** needs, once, in the [Google Cloud console](https://console.cloud.google.com) (APIs & Services > Credentials): an OAuth client of type "Web application" with the redirect URI `https://<project-ref>.supabase.co/auth/v1/callback`. Then in the Supabase dashboard: Authentication > Sign In / Providers > Google (paste the client ID and secret), turn on "Allow manual linking", and under URL Configuration add the redirect URLs `https://procap-app.vercel.app/**`, `https://procap-web.vercel.app/**` and `in.brickbytes.procap://login-callback`.

For invite links to open the Android app (App Links), set `ANDROID_APP_SHA256` on Vercel to the app's SHA-256 signing-key fingerprint, from Play Console > Test and release > App integrity > App signing (comma-separate several, for example a debug build's too), then redeploy. Without it the links still open the web profile, whose Get your own button carries the invite code through the Play Store.

```bash
npm install
npm run dev         # http://localhost:3000
npm run typecheck && npm run lint
npx playwright install chromium   # once
npm run test:e2e    # Playwright, builds and serves on port 3317 (needs psql on PATH: the staff tests reset sign-in limits)
```

Settings that must be mirrored on the hosted Supabase project before launch are listed in `docs/production-settings.md`.

**Web demo of the app** (for showing people, not for users): the Flutter app built for the browser, on Vercel, against a
separate `procap-demo` Supabase project filled with made-up people from `supabase/demo/demo_data.sql` (never load that
file into production or the local test database), then `demo_extras.sql` and `demo_more.sql` (40 people in all, with
posts, communities, companies, chats and Q&A), loaded with `supabase/demo/demo_online.py load`, `extras` and `more`;
`supabase/demo/demo_activity.sql` then adds a new post, like,
comment or chat message every 3 minutes so the demo keeps moving. `supabase/demo/demo_bulk.py` adds 5,200 more people with
posts, photos and property tours; `supabase/demo/demo_profiles.py` adds profile pictures for everyone, and followers, a
big team, posts, stories and bytes around the demo person 9999900001. Phones, voice notes and the share sheet are mobile
features and are limited in the browser.

```bash
flutter build web --release --dart-define=DEMO_BUILD=true \
  --dart-define=SUPABASE_URL=<demo url> --dart-define=SUPABASE_PUBLISHABLE_KEY=<demo key> \
  --dart-define-from-file=env/firebase.json
npx vercel deploy build/web --prod
```

An open web app moves to a new deploy by itself, without asking (`app/lib/core/app_update/`): opening it loads
the newest version, and coming back to it after a minute or more reloads it if main.dart.js's ETag changed. It
never reloads while in use, so nothing half-typed is lost.

**Push notifications** need the Firebase project's public settings at build time; without them the app runs with the
bell only. They are in `app/env/firebase.json` (Firebase project `procap-675a2`, BrickBytes' Google account): add
`--dart-define-from-file=env/firebase.json` next to the Supabase one. They come from Firebase console → Project
settings: General (project number, app ids; the web API key is in the web app's Config snippet) and Cloud Messaging →
Web Push certificates (the VAPID key). These are public identifiers, not secrets; the private service account key lives only in the `send-push` function's secrets (see
`docs/production-settings.md`).

**App icon**: every Android, iOS and web icon size is drawn by `app/tool/make_app_icon.swift` (macOS). After changing
the design, run `swift tool/make_app_icon.swift` from `app/`.

## Troubleshooting

- **iOS build fails with "resource fork, Finder information, or similar detritus not allowed".** The repo is inside a folder synced by iCloud (for example Desktop or Documents), and iCloud adds file attributes that block code signing. Move the repo to a folder iCloud doesn't sync, such as `~/Developer/procap`.
- **A port is already in use.** ProCap uses ports 573xx for Supabase and 3317 for Playwright, so it can run next to other local projects. Change them in `supabase/config.toml` or `web/playwright.config.ts` if they clash.
