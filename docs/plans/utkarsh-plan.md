# Build plan: Utkarsh's areas

Status: **approved by Utkarsh on 14 Nov 2026.** Work started 14 Nov 2026.

## Overview

This plan covers the ProCap areas Utkarsh owns (see `docs/intent/procap.md`): foundation, feed, video, chat, network, sharing loop, notifications, admin panel, company dashboard, friends map, chat analysis and security. Rashika's areas (games, courses, quiz, ranks, payments, store release) get their own plan.

Tasks are vertical slices: each one gives a user something that works, from the database to the screen. Each fits in one focused session.

**Every task, before the next one starts:**
- every "Done when" line is proved by a test or a check on a real phone or browser
- every screen is checked in light and dark mode
- the diff is minimal, per the `CLAUDE.md` code rules
- the diff doesn't unexpectedly change Rashika's work
- the quality bar in `CLAUDE.md` is met: tests for new logic, row-level security tests for new tables, the speed budgets, and the learning-curve rules for new screens
- `code-review` and `simplify` have been run on the diff

**Every checkpoint:** 3 to 5 real associates who use only WhatsApp, Instagram and Facebook try the new screens with no help. Anything they get stuck on is fixed before the next phase.

**Honest size:** 47 tasks. At about four tasks a week, Utkarsh's side needs **13 to 15 weeks**, not 12. The intent says the date moves rather than features being cut, so the weeks below are a target, and the checkpoints show where the slip is.

## Architecture decisions

These affect both partners, so they are settled in week 1 and written as ADRs in `docs/adr/`.

| Decision | Choice | Why |
|---|---|---|
| Flutter app structure | `riverpod` for state, `go_router` for navigation, `supabase_flutter` for the backend, ARB files for text | The most common and best-documented choices, so Claude's code is predictable and easy for a human to review |
| Folders | `app/lib/features/<feature>/` holding its screens, state and data access; `app/lib/core/` for theme, router, Supabase client and translations | One obvious home per feature; each partner works in their own folders |
| Live messages | Supabase Realtime **Broadcast** on private channels, for chat, typing and Quiz Battle | Postgres Changes checks access rules once per subscriber and slows down as chat grows |
| Media during the build | Photos in Supabase Storage; video on Bunny Stream, pay as you go from week 3 | Free tier where possible; video needs real testing early on low-cost phones |
| OTP during the build | Sign-up test numbers (`TEST_PHONE_CODES`). MSG91 keys for `phone-signup` are added before launch; there is no log-in by code (ADR 0024) | Free, and the keys are a small change |
| Points | Utkarsh's areas never compute rank. They only add rows to `point_events` through one server function that Rashika owns | Ranks are Rashika's; one door in keeps the fraud rules in one place |
| Web | One Next.js app in `web/`, with route groups for public pages, `/company` and `/admin` | One codebase, one deploy, Astryx throughout |

## Contracts with Rashika

A quick chat in week 1 settles these, so neither side builds the same thing twice (Task 0.4).

| Contract | Owner | Used by |
|---|---|---|
| `profiles`, `consents`, `events`, `notifications` tables | Utkarsh | Both |
| `point_events` table and the `award_points(user, source, ref)` function | Rashika | Utkarsh's teams, posts and invites call it |
| `certificates` and `user_badges` tables (read only for Utkarsh) | Rashika | Public profile, certificate check page, share cards |
| Share card renderer, called as `ShareCard.certificate(...)` and similar | Utkarsh | Rashika's courses, games and ranks |
| `notify(user, kind, payload)` function | Utkarsh | Both |
| Approval queue in admin for courses | Utkarsh builds the queue | Rashika's course upload |
| Realtime Broadcast channel pattern (from the chat work) | Utkarsh | Rashika's Quiz Battle |
| App shell: five tabs, theme, router | Utkarsh | Rashika adds Learn and Play screens into it |

**Working alongside Rashika:** this plan leaves Rashika's code alone by default. Where a task needs something of Rashika's (rank, points, certificates, the course engine), it uses Rashika's version rather than building a second one. If that isn't ready yet, check with Rashika, or use a simple placeholder in the meantime. The Learn and Play tabs start empty for Rashika to fill.

---

## Phase 0: Setup (week 1)

### Task 0.1: Scaffold the repo (M)
Create `app/` (Flutter, Android and iOS, package `in.brickbytes.procap`), `web/` (Next.js with Astryx; move the root npm packages here) and `supabase/` (`supabase init`). Add a `.gitignore` for each.
Set up the test tools: Flutter `integration_test` in `app/`; Playwright and Reticle (`npx @reticlehq/server init`) in `web/`; database tests in `supabase/tests/`. Write `README.md` (how to set up and run each part) and `ARCHITECTURE.md` (folders, data flow, key modules) for future developers.
- **Done when:** a new developer can follow `README.md` from a clean Mac to a running app; `flutter run` opens a blank app on Android and iOS simulators; `web/` serves an Astryx page; `supabase start` runs locally; one sample test passes in each layer.
- **Check:** `flutter analyze`, the web build, `astryx doctor` and the sample tests all pass.
- **Needs:** nothing.

### Task 0.2: CI on GitHub Actions (S)
Run on every push to main: `flutter analyze` and `flutter test` for `app/`; typecheck, lint, test and build for `web/`; `supabase db lint` and the database tests.
- **Done when:** a push shows green checks; a deliberate type error turns them red.
- **Needs:** 0.1.

### Task 0.3: Theme, text and app shell (M)
Port the Astryx neutral tokens (colour, spacing, radius, type) into the Flutter theme, light and dark. Set up ARB translation files (English now, empty Hindi file). Build the five-tab shell (Home, Learn, Play, Chat, Profile) with `go_router`.
- **Done when:** the five tabs switch; the app follows the phone's light or dark setting and the user can override it; no screen has a hard-coded colour, size or string; switching phone language to Hindi falls back to English without errors.
- **Check:** widget test for the tab shell; checked on a phone.
- **Needs:** 0.1.

### Task 0.4: Shared schema and ADRs (M)
Write the first migration for the shared tables (`profiles`, `consents`, `devices`, `events` split by month, `notifications`, `audit_log`), with row-level security and database tests. Write ADRs for the decisions above. Go through the contracts table with Rashika.
- **Done when:** `supabase test db` proves a user can read only their own private rows.
- **Needs:** 0.1.

### Task 0.5: Accounts list (S)
A step-by-step checklist (made with the wizard skill) for the steps only the partners can do: Apple Developer, Google Play Console, Firebase project, free Supabase project in Mumbai, WhatsApp Business, SMS DLT registration.
- **Done when:** each account is opened or has an application in progress.
- **Needs:** nothing. Start on day 1, because Apple and DLT approvals take weeks.

**Checkpoint 0:** the app builds on both platforms, CI is green and the shared schema is merged. App cold start is measured on a low-cost Android phone and is under 2 seconds.

---

## Phase 1: Foundation (weeks 1–2)

### Task 1.1: Phone OTP login (M)
Phone number screen, OTP screen, session kept on the phone, sign out. Uses Supabase test numbers.
- **Done when:** a test number signs in, stays signed in after a restart, and can sign out; a wrong OTP shows a clear error.
- **Check:** widget tests for both screens; checked on Android and iOS.
- **Needs:** 0.3, 0.4.

### Task 1.2: Language picker and onboarding (M)
First screen picks the language. After login: name, photo, city, company (optional) and an age check (18+). Saving the invite code from the install link moved to Task 6.4, where invite links are built.
- **Done when:** a new user reaches the Home tab with a filled profile; under-18 is refused politely.
- **Needs:** 1.1.

### Task 1.3: Consent screen and consent records (M)
The notice and the six consent switches from the PRD table. Each choice is stored with its date and notice version. Add a `hasConsent(user, kind)` check on the server and in the app.
- **Change from the PRD order:** consent comes *before* the profile form (language → phone → consent → profile), because DPDP needs notice and consent before personal data is stored. The database enforces it. Optional switches start off (no pre-ticked consent).
- **Done when:** signup cannot finish without the required consents; optional switches can be changed later in settings, and each change adds a new record.
- **Check:** database test that a feature query refuses data without consent.
- **Needs:** 1.2.

### Task 1.4: Profile view and edit (M)
Own profile and others' profiles: photo, name, city, company, skills, education, experience, plus places for certificates, badges and rank (filled by Rashika's data).
- **Done when:** a user edits their profile and another user sees the change; private fields stay hidden.
- **Needs:** 1.3.

### Task 1.5: One phone, one account (S)
Bind the device on login; block a second account on the same device; rate-limit OTP requests.
- **Done when:** a second signup on the same phone is refused; OTP requests are limited to one per minute per number (the 5-in-10-minutes rule needs the production SMS hook, so it moved to Task 11.4).
- **Needs:** 1.1.

### Task 1.6: RERA verification request (S)
The user enters a RERA number and uploads the certificate; the request goes to a review table (reviewed in the admin panel, Task 8.3).
- **Done when:** the request is saved with the file and shows as pending on the profile.
- **Needs:** 1.4.

**Checkpoint 1:** a new user installs, signs up, gives consent and edits a profile, on both platforms. Review with Utkarsh before continuing.

---

## Phase 2: Feed (weeks 2–3)

### Task 2.1: Text post and feed list (M)
One `posts` table with a type field (post, short update). Create a text post; the Home feed loads 10 at a time with cursor pagination; pull to refresh.
- **Done when:** two users see each other's posts, newest first; scrolling loads more without repeats.
- **Needs:** 1.4.

### Task 2.2: Photo posts (M)
Pick or take photos, compress them on the phone, upload to storage, save the link and a small preview.
- **Done when:** a photo post shows the preview fast on a slow network, and the full image on tap.
- **Needs:** 2.1.

### Task 2.3: Likes and comments (M)
Like and unlike, comment, reply. Counts are kept on the post row by the server.
- **Done when:** counts stay right when two phones like at the same moment; comments paginate.
- **Check:** database test for concurrent likes.
- **Needs:** 2.1.

### Task 2.4: Hashtags (S)
Tags taken from post text, a tag page, and a city trending list from an hourly job.
- **Done when:** tapping a tag lists its posts; the trending list updates on schedule.
- **Needs:** 2.1.

### Task 2.5: Event logging (S)
Log view, like, share and skip to `events` in batches, only for users who have the matching consent.
- **Done when:** events arrive for a consenting user and none for a user who turned it off.
- **Needs:** 2.1, 1.3.

### Task 2.6: Report button and posting limits (S)
Report on posts and comments (and later on reels, profiles and chat); rows go to `reports`. Rate-limit posting.
- **Done when:** a report is saved with its reason; spam posting is blocked.
- **Needs:** 2.3.

**Checkpoint 2:** posting and browsing work on a low-cost Android phone on a slow network. The feed shows content in under 1 second on 4G, with cached posts instantly. A database load test with 10 lakh seeded posts keeps the feed query under 300 ms.

---

## Phase 3: Video (weeks 3–4)

This phase carries the most risk, so it comes early.

### Task 3.1: Reels upload (M)
Record or pick a video up to 60 seconds, compress it on the phone, upload it to the video service (see open question 1), and save the link once processing finishes.
- **Done when:** a 60-second reel uploads on 4G and becomes playable; an upload that fails can be retried.
- **Needs:** 2.1.

### Task 3.2: Reels player (M)
A full-screen vertical swipe player; 480p by default; the next reel loads in advance; low data mode on by default.
- **Done when:** swiping plays smoothly on a low-cost Android phone; data used per minute is close to the 4.5 MB estimate.
- **Needs:** 3.1.

### Task 3.3: Stories (S)
24-hour photo and video stories, shown as a ring row at the top of Home.
- **Done when:** a story disappears after 24 hours; viewed stories are marked as seen.
- **Needs:** 3.1.

### Task 3.4: Rule-based feed ranking (M)
A server function scores posts and reels by follow, city, freshness and popularity, and the feed reads from it.
- **Done when:** a fresh post from a connection in the same city ranks above an old one from a stranger; a user who turned off personalisation gets a plain newest-first feed.
- **Check:** database tests for the scoring order.
- **Needs:** 2.5, 3.2.

**Checkpoint 3:** video works on a low-cost phone. Measure data use and record it in the cost estimate.

---

## Phase 4: Chat (weeks 4–5)

### Task 4.1: One-to-one text chat (M)
Conversations and messages (split by month), sent through Realtime Broadcast on a private channel; the last 50 messages are kept on the phone.
- **Done when:** two phones chat live; a message sent while the other phone is offline arrives when it reconnects; no one outside the chat can join the channel.
- **Check:** database test for channel access.
- **Needs:** 1.4.

### Task 4.2: Push notifications for chat (M)
Firebase Cloud Messaging on Android, and on iOS through APNs once the Apple account exists. A closed app gets a push for a new message.
- **Done when:** a push arrives on Android with the app closed, and tapping it opens the chat.
- **Needs:** 4.1, 0.5 (Firebase; Apple for iOS).

### Task 4.3: Photos and voice notes (M)
Send photos and hold-to-record voice notes, with playback.
- **Done when:** both send and play on Android and iOS.
- **Needs:** 4.1.

### Task 4.4: Group chat and read receipts (M)
Group conversations with admins; delivered and read ticks.
- **Done when:** a group of 5 chats live; ticks update correctly.
- **Needs:** 4.1.

### Task 4.5: Messages to non-connections (S)
5 free conversations with non-connections, then blocked (packs and premium come later through Rashika's payments, free for now). Add a report button in chat.
- **Done when:** the sixth new non-connection chat is blocked with a clear message.
- **Needs:** 4.1, 5.1.

**Checkpoint 4:** two phones can chat, with push. A load test with a few hundred simultaneous chats stays within the Realtime plan limits. Hand the Broadcast pattern to Rashika for Quiz Battle.

---

## Phase 5: Network (weeks 5–6)

### Task 5.1: Connections and follows (M)
Connect (request and accept), follow, and a suggestions list by city and company.
- **Done when:** a connection request is accepted and both appear in each other's lists; suggestions leave out existing connections.
- **Needs:** 1.4.

### Task 5.2: Teams (M)
Create a team (for Silver rank and up, checked against Rashika's rank), invite and join, and allow one person in many teams. A member who stays active for 7 days awards points through `award_points`.
- **Done when:** a team is created and joined; the 7-day point is awarded once and never twice.
- **Needs:** 5.1, Rashika's `award_points`.

### Task 5.3: Team leaderboard (S)
Weekly team table built by a scheduled job, reset every Monday.
- **Done when:** the board matches the points in `point_events` for the week.
- **Needs:** 5.2.

### Task 5.4: Groups and discussion threads (M)
Groups and sub-groups, threads with upvotes, and group admins who can remove posts and members.
- **Done when:** a thread sorts by upvotes; a group admin removes a post.
- **Needs:** 2.3.

### Task 5.5: Portfolio and explore cities (S)
Projects worked on and achievements on the profile; a city directory of companies and projects.
- **Done when:** both show real rows and paginate.
- **Needs:** 1.4, 9.1 (companies table).

**Checkpoint 5:** teams compete on a weekly board.

---

## Phase 6: Sharing loop (weeks 6–7)

### Task 6.1: Share card renderer (M)
Draw a card on the phone (name, photo, rank, QR, invite link), sized for WhatsApp Status and Instagram Stories, and open the share sheet. Expose it for Rashika's certificates, badges and game scores.
- **Done when:** a card shares to WhatsApp and the link in it carries the user's invite code.
- **Needs:** 1.4.

### Task 6.2: Public profile page on the web (M)
`procap.brickbytes.in/u/<handle>` built with Astryx: photo, rank, badges, certificates, verified tick, and a "Get your own" button. Cached at the edge.
- **Done when:** the page loads in under 2.5 seconds on a phone and hides everything the user has not made public.
- **Check:** `astryx doctor --built`; checked in a browser with the console clear.
- **Note:** the neutral theme loads Figtree with a render-blocking Google Fonts `@import`. Self-host the font (one `@font-face` per weight, `font-display: swap`) before this page ships, or LCP will miss its budget.
- **Needs:** 0.1, 1.4.

### Task 6.3: Certificate check page (S)
`/c/<certificate-id>` shows whether a certificate is real; the QR code on the certificate opens it.
- **Done when:** a real ID shows the holder and course; a fake ID shows "not found".
- **Needs:** 6.2, Rashika's `certificates` table.

### Task 6.4: Invite links and deep links (M)
Links open the app when it is installed, or the Play Store or App Store otherwise, and keep the invite code through install (Android App Links, iOS Universal Links, Play install referrer).
- **Done when:** a fresh install from a link records who invited the user (saved during onboarding); the inviter's team gets credit after 7 active days.
- **Needs:** 6.1, 1.2, Apple account for iOS.

### Task 6.5: Viral dashboard (S)
In admin: shares per user, installs per share, viral coefficient, by week and city.
- **Done when:** the numbers match the raw `events` and `invites` rows for a test week.
- **Needs:** 6.4, 8.1.

**Checkpoint 6:** a share brings an install, and the dashboard counts it.

---

## Phase 7: Notifications (week 7)

### Task 7.1: Notification system (M)
A `notify()` function writes a row and sends a push; an in-app notifications list; a daily limit per user; settings per kind.
- **Done when:** a like, comment, connection request and team event each notify; the daily limit holds; turning a kind off stops it.
- **Needs:** 4.2.

---

## Phase 8: Admin panel (weeks 8–9)

### Task 8.1: Admin shell and staff roles (M)
`/admin` with staff login and roles (moderator, verifier, admin). Every staff action writes to `audit_log`.
- **Done when:** non-staff are refused at the server, not only hidden in the UI; every action leaves an audit row.
- **Needs:** 0.4, 6.2.

### Task 8.2: Moderation queue (M)
Reported items with context; remove, warn, dismiss; three confirmed violations suspend the account; automatic hold after repeated reports.
- **Done when:** a removed post disappears from all feeds; a third strike suspends the account.
- **Needs:** 8.1, 2.6.

### Task 8.3: RERA verification review (S)
Review queue with the uploaded certificate; approve shows the tick everywhere, reject sends the reason.
- **Done when:** approval shows the tick on profile, posts and chat; rejection lets the user retry.
- **Needs:** 8.1, 1.6.

### Task 8.4: Approval queue for courses and ads (S)
One queue for items that need approval before going live; Rashika's courses and the company ads use it.
- **Done when:** an unapproved course or ad is invisible to users; approval makes it visible.
- **Needs:** 8.1.

### Task 8.5: Fake accounts and point reversal (S)
Remove a fake account and reverse its points through new `point_events` rows.
- **Done when:** the account's leaderboard points drop to zero, with a full audit trail.
- **Needs:** 8.2, Rashika's `point_events`.

**Checkpoint 8:** a moderator can handle a report, a verification and an approval from start to finish.

---

## Phase 9: Company dashboard (weeks 9–10)

### Task 9.1: Company accounts and staff (M)
Companies, company staff and roles; a company page (logo, about, projects, posts) shown on the web and in the app; followers.
- **Done when:** company staff sign in to `/company`; the page appears in the app and can be followed.
- **Needs:** 8.1.

### Task 9.2: Recruiting search (M)
Search associates by city, rank, certificates and experience. Users who turned off "visible to recruiters" are left out. Phone numbers are never shown.
- **Done when:** filters work and paginate; the hidden user never appears.
- **Needs:** 9.1, 1.3.

### Task 9.3: Contact requests (M)
Send a request with an offer; it arrives in the associate's Chat; accept opens a chat, decline is private; monthly cap per company.
- **Done when:** accept opens a chat; a company cannot see other companies' declines; the cap holds.
- **Needs:** 9.2, 4.1.

### Task 9.4: Offers and targets (S)
Post an incentive scheme or target with dates; associates see it in the app; views and opt-ins are tracked.
- **Done when:** the company sees the view and opt-in counts.
- **Needs:** 9.1.

### Task 9.5: Company training (S)
A company uploads a course for its own associates using Rashika's course engine; sees completions and scores for its own team only.
- **Done when:** a company sees its own team's scores and no one else's.
- **Needs:** 9.1, Rashika's courses.

### Task 9.6: Boost a post (M)
Pick a post, city, rank and dates; boosted posts are inserted into the feed by the ranking function; reach and clicks are logged. Free at launch, so budget checks are built but no payment is taken.
- **Done when:** a boosted post appears to the chosen city and rank only, and its reach is counted.
- **Needs:** 9.1, 3.4, 8.4.

### Task 9.7: City insights (S)
City-level counts and trends of associates. Totals only, never individuals.
- **Done when:** the numbers match the database, and no single person can be picked out.
- **Needs:** 9.1.

**Checkpoint 9:** a company can sign in, recruit, post an offer and boost a post.

---

## Phase 10: Friends map and chat analysis (week 10)

### Task 10.1: Friends map (M)
On app open, send an approximate area (not the exact point) for users with the location consent; a MapLibre map shows connections who allow it; hide from chosen people.
- **Done when:** a connection's area shows; a hidden person never sees it; turning off consent removes the user from all maps.
- **Needs:** 5.1, 1.3.

### Task 10.2: Chat topic signals (M)
For users with the chat-analysis consent only: a background job tags chat topics with the cheapest model that works. Results are never shown to staff or companies. One shared AI client with timeouts, retries and cost logging; the prompt lives in a versioned file; a small saved test set.
- **Done when:** a consenting user's chats get topic tags and a non-consenting user's are never read; the cost per message is logged.
- **Needs:** 4.1, 1.3.

---

## Phase 11: Hardening and launch (weeks 11–12)

### Task 11.1: Security pass (M)
Rate limits on messages, requests and posting; access-log review; a database test for every table's access rules; secrets check. Add device attestation (Play Integrity on Android, App Attest on iOS) to `register_device`, because the device id is still chosen by the app.
- **Done when:** every table has an access-rule test; the security review finds no high-severity issues.
- **Needs:** all earlier phases.

### Task 11.2: Account deletion and data export (S)
Delete account (soft for 30 days, then permanent); download my data.
- **Done when:** a deleted account disappears from search and feeds at once, and its rows are gone after 30 days.
- **Needs:** 1.4.

### Task 11.3: Hindi pass (M)
Translate every string in Utkarsh's areas; check the layout with longer Hindi text.
- **Done when:** no English is left on Utkarsh's screens in Hindi mode, and nothing overflows.
- **Needs:** all screens.

### Task 11.4: Switch to real services (M)
Supabase Pro, MSG91 keys for the `phone-signup` function's sign-up and Forgot password codes (it already limits codes per number; there is no log-in by code, ADR 0024), and the production video setup. Apply every row of `docs/production-settings.md`. This starts spending money, so Claude asks the user before signing up.
- **Done when:** a real phone number signs in through WhatsApp OTP; the costs show in each vendor's dashboard.
- **Needs:** 0.5.

### Task 11.5: Low-cost phone and speed testing (M)
Test on two low-cost Android phones and one iPhone; fix anything slow; feed loads in under 1 second on 4G.
- **Done when:** the four PRD flows (signup, verification, course purchase, recruiting) pass on each phone.
- **Needs:** all earlier phases.

### Task 11.6: Closed test fixes (with Rashika) (M)
50 to 100 associates use the app; fix what they report.
- **Done when:** no open crash or blocking bug.
- **Needs:** 11.1–11.5.

**Checkpoint 11:** launch candidate. External security test done; Terms and Privacy reviewed by a lawyer. 5 to 10 associates complete all four PRD flows with no help.

---

## Risks

| Risk | Impact | What reduces it |
|---|---|---|
| Utkarsh's side is about 1.5 times Rashika's | High | The date moves by plan; checkpoints show the slip early. Rashika can take tasks such as 5.5 or 9.7 if they finish early |
| Neither partner knows Flutter | High | Standard packages only (Riverpod, go_router); small tasks; every task checked on a real phone before it is pushed |
| Video on low-cost phones | High | Phase 3 comes early; 480p default; data use measured at Checkpoint 3 |
| Apple account delays block iOS push and deep links | Medium | Apply on day 1; build Android first in 4.2 and 6.4 |
| Shared migrations collide on main | Medium | The pull-first, timestamped-migration rules in `CLAUDE.md` |
| Chat analysis and location raise legal questions | Medium | Consent-gated from the start; lawyer review before launch |

## Settled questions

1. **Video during the build:** Bunny Stream, pay as you go from week 3.
2. **Web domain:** `procap.brickbytes.in`.
3. **Apple account:** company account for BrickBytes; apply for the free D-U-N-S number on day 1.
4. **Brand:** Astryx neutral with a simple text logo now; a real logo and colour come later through the theme.
5. **Test phones:** a low-cost Android, a mid or high-end Android, and an iPhone are available.
6. **Usability testers:** associates the partners know personally.

## Open questions

1. **The "Naya Saathi" rank name.** That's Rashika's area.

## Defaults chosen while building (Utkarsh to confirm)

- **Friends map tiles (10.1):** OpenFreeMap's free tiles (no account, no key) under MapLibre; change `mapStyleUrl` in
  `app/lib/features/friends_map/friends_map_screen.dart` to switch providers. Areas are rounded to about 1 km on the
  server (and on the phone) and kept for 7 days after the person last opened the app; the phone asks for coarse or
  approximate location only. The tile provider must be named in the privacy notice before launch (see
  `docs/production-settings.md`).
- **Minimum iOS raised from 15.0 to 15.5** for MapLibre (any phone on iOS 15.0 can update to 15.8). Android drops the
  precise-location permission the map package adds (`tools:node="remove"`), so the app holds coarse location only.
- **Company tasks (9.1–9.4, 9.7):** see `docs/plans/company-accounts-plan.md`.
