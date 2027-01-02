# ProCap

BrickBytes ProCap: one app where real estate associates learn, earn certificates, rank up, play, network and build teams, and where developer companies recruit, train and advertise. Jaipur first.

Two partners build it, each with their own Claude session. Both sessions follow this file. When you change a convention, change it here and commit.

## Read first

- `docs/intent/procap.md`: confirmed decisions and owners. Wins over the spec where they differ.
- `docs/spec/prd.md`: features, flows, rank, consent table.
- `docs/spec/architecture.md`: stack, how each feature is built, database areas, cost.
- `docs/spec/business-plan.md`: revenue, market, go-to-market.
- `docs/plans/`: build plans per owner. `docs/adr/`: decision records.

## Owners and boundaries

Read `docs/intent/procap.md` for the full list.

- **Utkarsh:** foundation (login, consent, profile, verification), feed and posts, network (connections, teams, groups, reels, stories), friends map, chat, notifications, sharing loop, company dashboard and admin (web), security.
- **Rashika:** games, courses, quiz, ranks, payments, iOS and Play Store release.

The partners are close friends. Neither ever needs approval or confirmation from the other. The owner split exists so that the two Claude sessions don't step on each other's work:

- By default, a session works in its owner's areas and leaves the other partner's code alone. Changing it is fine when the partner asks for that.
- Use the other partner's work as it is, for example `award_points()` or the `certificates` table, rather than building a second copy of it.
- Shared things (`app/lib/core/`, shared tables, CI, package files) can be changed by either partner at any time.

## Quality bar

ProCap will hold private data for up to 10 lakh (1 million) people. After funding (about mid-2027), hired developers will take over this code. Every change is written to that standard.

### Code: minimal, precise, readable by a new hire

The ponytail plugin is on for this project; follow it. The best code is the code never written.

- Write the smallest complete change: reuse what the codebase has, then the platform, then an installed package. Write new code last.
- No abstraction, wrapper, option or "for later" code nobody asked for. No abstraction until three places need it.
- Build exactly what the spec says, no more and no less. If the spec is unclear, ask rather than guess.
- A developer who has never seen the code should understand a file in one read. Use business names (`sendContactRequest`, not `handleData`); plain code over clever code; early returns; files under about 300 lines, functions under about 50.
- Strict types: no `dynamic` in Dart and no `any` in TypeScript.
- Delete code that becomes unused. Comments explain why, never what.
- Keep `README.md` (setup and run) and `ARCHITECTURE.md` (folders, data flow, key modules) up to date when structure changes; record each real decision as an ADR in `docs/adr/`.
- Never cut: validation at trust boundaries, error handling, security, accessibility, or anything in the spec.

### No bugs

- New logic arrives with a test that fails if the logic breaks. Points, money, consent, access rules and anything about who can see what always get tests.
- Bug fixes start with a test that reproduces the bug.
- Handle the empty, slow, offline, duplicate and error cases of every screen, not only the happy path.

### Security: private data is the product's trust

- Every table has row-level security and a database test proving who can and cannot read and write it.
- Authorization is decided on the server for every request, never by hiding a button.
- Validate all input at the server boundary. Rate-limit anything a stranger can trigger.
- Secrets only in server functions and environment settings. No personal data in logs, analytics, error reports or test data.
- Run the `security-review` skill on every change that touches login, consent, chat, payments, location or access rules.

### Scale to 10 lakh users without a rewrite

- Follow the scaling plan in `docs/spec/architecture.md`. One Postgres database carries ProCap to about 50,000 users; the design must not block the later steps (read replicas, a cache, splitting chat).
- Every query uses an index and a cursor; no unbounded lists, no N+1 queries, no counting rows live for leaderboards (precompute them).
- Slow work (push, AI, image processing, leaderboards) runs in background jobs, never while the user waits.
- Large, ever-growing tables (`messages`, `events`) are split by month from the start.

### Speed budgets

| What | Budget |
|---|---|
| App cold start on a low-cost Android phone | under 2 seconds to a usable screen |
| Feed, chat list, profile on 4G | content in under 1 second; cached content shown instantly |
| Server response (p95) | under 300 ms |
| Web pages | LCP under 2.5 s, CLS under 0.1 |
| App download size | as small as possible; check every release |

Show cached content first and refresh in the background. Use skeletons, not spinners. Measure before optimising.

## Easy for everyone: the learning curve

Many ProCap users are not very literate. They use WhatsApp, Instagram and Facebook fluently, and they must be able to use every ProCap feature without hunting for it or being taught.

- **Copy what they already know.** Feed like Facebook, chat like WhatsApp, reels and stories like Instagram: same gestures, same icon positions, same flow. Never invent a new pattern where a familiar one exists.
- **Icon plus a short word** on every tab and main button. Never an icon alone. One exception, decided 2026-12-05: a post's like, comment, share and save row is icons only, exactly like Instagram's, with each icon's name kept for screen readers.
- **One main action per screen**, as one large, obvious button. Everything important is reachable in two taps or fewer from a tab; nothing important hides in a menu.
- **Few words, simple words.** Short labels in everyday Hindi and English. No jargon and no long instructions.
- **Voice and pictures before typing:** voice notes, voice search, video lessons, photos.
- **Show, don't explain.** A new feature is introduced the moment it unlocks, with one short hint on the screen itself, not a tutorial.
- **Mistakes are safe.** Undo instead of "are you sure?"; clear, friendly error messages that say what to do next.
- **Big touch targets** (at least 48 dp), readable text sizes, strong contrast in both light and dark mode.
- **The test:** a person who knows only WhatsApp, Instagram and Facebook can use the screen without help. Each checkpoint in the plans includes watching a few real associates try the new screens; anything they get stuck on is fixed before moving on.

## Skills to use

Pick the matching skill before starting, and say which one was used.

| Work | Skill |
|---|---|
| New feature across several files | `agent-skills:incremental-implementation` |
| New logic or bug fix | `agent-skills:test-driven-development` |
| Bug or failing test | `agent-skills:debugging-and-error-recovery` |
| Screens and components | `ui-ux-pro-max:ui-ux-pro-max` + `example-skills:frontend-design` |
| Data model, module boundaries | `mattpocock-skills:domain-modeling`, `mattpocock-skills:codebase-design` |
| Login, consent, chat, payments, location | `agent-skills:security-and-hardening`, then `security-review` |
| Slow screens or queries | `agent-skills:performance-optimization` |
| An unfamiliar package or API | `agent-skills:source-driven-development` (read the real docs) |
| AI features | `ai-system-design-guide` |
| Finished change | `code-review`, then `simplify` |

## Done means tested

A task is finished only when every acceptance criterion is proved, never because the code was written. Move to the next task only after that.

| Layer | How it is tested |
|---|---|
| Database | `supabase test db`: access rules, functions, constraints |
| App logic and screens | `flutter test`: unit and widget tests |
| App flows | Flutter `integration_test` on a real Android phone and an iOS device or simulator |
| Web | Playwright for flows; Reticle to check the running page from the inside; `astryx doctor --built` |
| Every screen | Checked in light and dark mode, in English and Hindi, on a small low-cost Android screen |

Report test results honestly, including failures.

## Repo layout

| Folder | What | Stack |
|---|---|---|
| `app/` | Mobile app, Android and iOS | Flutter, Flame for games |
| `web/` | Public profiles, share pages, web quiz, company dashboard, admin panel | Next.js on Vercel, Astryx design system |
| `supabase/` | Migrations, edge functions, seed data, tests | Supabase (Postgres) |
| `docs/` | Intent, spec, plans, ADRs | Markdown |

Inside `app/` and `web/`, organise code by feature (`features/chat/`, `features/courses/`), not by type.

## Shared database rules

Both partners push straight to main and both write migrations. To keep them from colliding:

1. Pull main right before you create a migration. Create it with `supabase migration new <name>`, so the file name carries a timestamp.
2. Never edit a migration that is already on main. Fix it forward with a new one.
3. Shared tables (`profiles`, `consents`, `point_events`, `events`, `notifications`, `companies`) are used by both partners; change them with care so the other side keeps working.
4. Row-level security is on for every table, with policies in the same migration that creates the table.
5. Points are never stored as totals. Every change is a new row in `point_events`; a reversal is a new row too.
6. Phone numbers live only where the app cannot read them.
7. Money is integer paise. Times are `timestamptz` in UTC.
8. Anything that decides scores, points, purchases or test timing runs on the server, never in the app.
9. Every list query is paginated with a cursor. No unbounded queries.

## Consent

Each use of data in the PRD consent table (`docs/spec/prd.md`, "Data, consent, privacy and moderation") is checked against the user's stored consent before the data is used. A consent record stores the switch, its value, the date and the version of the notice.

## Text and language

English first; Hindi arrives before launch. Every user-facing string goes through translation files from day 1 (Flutter ARB files, web message catalogs). Never put user-facing text directly in code.

## UI

- **Web:** follow the Astryx rules in `web/AGENTS.md` (loaded through `web/CLAUDE.md`), and run `npx astryx` commands from `web/`. Start pages from `npx astryx build` and `npx astryx template`; no raw `div` or `span`; tokens, never hex or px.
- **App:** the Flutter theme mirrors Astryx neutral tokens (colour, spacing, radius, type). Use theme tokens, never hard-coded colours or sizes.
- **Light and dark mode, everywhere:** both the app and the web follow the phone's setting by default, and the user can switch it. Every screen must work in both.
- The PRD's UI rules apply: five bottom tabs (Home, Learn, Play, Chat, Profile), one main action per screen, login with username, phone or email and a password, or Google; codes only for sign-up and Forgot password (`docs/adr/0018-passwords-and-usernames.md`, `docs/adr/0024-no-login-by-code.md`), built for low-cost Android phones.

## Services during the build

Free tiers and test modes until launch: a free Supabase project, Supabase test OTP numbers, Vercel hobby, store test tracks. Ask the user before signing up for anything paid.

## Secrets

Keys live in `.env` files that are never committed, and in Supabase and Vercel settings. Payment and AI keys are used only in server functions. Never put real customer data in code, tests, seeds or logs.

## Commands

Fill these in as each part is set up.

| Part | Typecheck / lint | Test | Run |
|---|---|---|---|
| `app/` | `flutter analyze` | `flutter test`; queries against local Supabase: `flutter test -t api --run-skipped` (see README); (device flows: `flutter test integration_test --dart-define-from-file=env/device.json` on a real phone) | `flutter run --dart-define-from-file=env/device.json` (see README) |
| `web/` | `npm run typecheck`, `npm run lint` | `npm run test:e2e` (Playwright, port 3317) | `npm run dev` |
| `supabase/` | `supabase db lint` | `supabase test db` | `supabase start` (ports 573xx) |

Device-free build checks: `flutter build apk --debug`, `flutter build ios --simulator --debug`. Don't boot emulators or simulators; they slow the laptop too much. Check on real phones instead.

Before you push: run the checks for each part you touched, and say honestly if any fail. Then run the `simplify` skill on your diff to remove anything extra.
