# ProCap: confirmed intent

Confirmed by Utkarsh on 13 Nov 2026. Where this file and `docs/spec/` disagree, this file wins.

## Intent

| | |
|---|---|
| Outcome | ProCap launches on Android and iOS with every feature in the PRD, all polished, plus the full web side: admin panel, company dashboard, public profile and share pages |
| Users | Real estate associates in Jaipur first; developer companies on the web dashboard |
| Timeline | Build starts Mon 16 Nov 2026. Store submission planned around 7 Feb 2027 |
| If behind | The launch date moves. Features and polish are not cut |
| Success | 2,000 daily active users in Jaipur in the first month after launch |
| Constraints | Two full-time partners, neither has used Flutter before, so Claude writes most code. Free tiers and test modes during the build; paid plans switch on at launch |
| Out of scope | Inventory and plot booking (stays in BrickBytes' developer software), cash prizes or paid game entry, metro cities |

## Owners

| Owner | Areas |
|---|---|
| Utkarsh | Foundation (OTP login, onboarding, consent, profile, RERA verification), posts and feed (post, status, like, comment), network (follows, teams, groups, reels, stories), friends map, chat, notifications, sharing loop (share cards, public profiles, invite links, viral dashboard), company dashboard and admin panel (web), security |
| Rashika | Games, courses, quiz, ranks, payment integration, iOS and Play Store release |
| Both | UI/UX |

## Decisions

| Topic | Decision |
|---|---|
| Platforms | Android and iOS together at launch, from one Flutter codebase |
| Web | Next.js on Vercel, with the Astryx design system (theme-neutral) |
| App look | The Flutter theme matches Astryx neutral (colours, spacing and type ported as tokens). Light and dark mode on app and web: follow the phone's setting by default, with a switch |
| Code | Minimal and precise: the smallest complete change, no extra abstraction (ponytail plugin on for the project). Top-notch UI/UX and architecture. Readable by hired developers, who join after funding (about mid-2027) |
| Quality | No bugs tolerated; security top-notch (private data); built to scale to 10 lakh users without a rewrite; fast loading everywhere. The quality bar and speed budgets are in `CLAUDE.md` |
| Learning curve | Users who know only WhatsApp, Instagram and Facebook use every feature without help or searching. Familiar patterns, icon plus word, one main action per screen, few simple words. Real associates test each checkpoint |
| Testing | Each task is fully tested before the next starts: database tests, Flutter unit, widget and integration tests, Playwright and Reticle on the web |
| Working together | The partners are close friends; no approval or confirmation is ever needed between them. Each Claude session sticks to its owner's areas by default, so they don't step on each other's work |
| Repo | One repo: `app/` (Flutter), `web/` (Next.js), `supabase/` (migrations, functions) |
| Backend | Supabase. Free tier during the build, Pro before launch. Mumbai region |
| Web domain | `procap.brickbytes.in` |
| Brand | Astryx neutral and a text logo for now; a real logo later through the theme |
| Apple account | Company account for BrickBytes (needs a D-U-N-S number) |
| Other vendors | Free tiers and test modes during the build (test OTP numbers, Vercel hobby). Bunny Stream pay as you go from week 3. MSG91 and WhatsApp OTP switch on near launch |
| Language | English first. Hindi added in week 11, before launch. Every string is translatable from day 1 |
| AI | The cheapest model that works for each task, picked by testing |
| Recruiting | Companies can find any associate (as in the PRD). Contact is by request only |
| Chat analysis | Ships at launch, only for users who turn on its consent switch |
| Payments | Built for launch, but everything is free for the first 2 to 3 months |
| First users | Developer clients invite their teams; 20 to 30 team leaders signed first; Meta ads; BrickBytes' own consented contact lists |
| Content | AI drafts courses, quiz questions, game levels and scripts; someone at BrickBytes with real estate knowledge reviews them |
| Git | Both partners push straight to main. Migrations are shared (rules in `CLAUDE.md`) |
| Claude sessions | Each partner runs their own Claude session for their own areas. Both follow the repo's `CLAUDE.md` |
| Keeping data (2026-12-11) | Nothing is deleted on a timer: events, taps, content vectors, expired stories, unposted photos and limit logs are all kept. Staff will get a way to export data; anything to remove is removed by hand later. Deletions a person asks for still happen (a post, a withdrawn consent, their account after 30 days) |
| Levels (2026-12-11) | Every feature is open to every user from level 1; this replaces the PRD's rank unlocks. Levels still count points and rank people, and the ring around a person's photo (profile, feed, chats, stories, search) takes their level's colour. The one unlock left is selling your own courses, at Platinum (level 5) |
| Profile insights (2026-12-15) | Everyone from level 1 sees their own insights: profile visits, people reached, likes, comments and shares, followers, best posts, viewers' cities and levels, and per-post numbers. Views count everyone, whatever their personalised-feed choice, as totals. Who visited a profile is shown by name only between people who both turned on "Show my name when I visit profiles"; off hides your name and the names of your visitors. Plan: `docs/plans/profile-insights-plan.md` |
| Visibility control (2026-12-15) | Admins and moderators set a person's, company's, team's or community group's organic reach from level 1 to 5 (default 3) in the admin panel's Visibility page; each level is a day of freshness in the Home feed and Tours, and doubles or halves a group's weight on the Groups page. Users never see their level. Plan: `docs/plans/visibility-control-plan.md` |
| Video upload (2026-12-16) | People post their own property tours and video stories. Videos stay in Supabase Storage (free) for now, shrunk on the phone to 480p and at most 60 seconds; Bunny Stream comes later. Why: `docs/adr/0015-video-upload.md` |
| Notifications list (2026-12-16) | The list shows 8 at a time with a Show more button, and only the last 30 days. Older notifications stay stored (nothing is deleted); they are just not shown. A private account always sees a Follow requests card at the top with how many are waiting. |
| Business verification (2026-12-17) | Developer companies register themselves in the app (Settings → Business account): registered name, city, GST and RERA numbers, a photo of the RERA registration, registered office address (must match GST), optional working address, and the owner's name, mobile and email. A verifier or admin approves in the admin panel's Business checks page, which creates the company with the applicant as owner and emails them. An AI first check (approving clear cases, sending doubtful ones to staff) comes when an AI key exists. Why: `docs/adr/0016-business-verification.md` |
| Google sign-in (2026-12-17) | "Continue with Google" on the app login and on the company and admin sign-in. A new Google account confirms its phone number once with a code before anything else (one phone, one account); existing accounts connect Google in Settings. Why: `docs/adr/0017-google-sign-in.md` |
| Passwords and usernames (2026-12-18) | Log in with username, phone or email and a password; sign up with a phone or email code (or Google), then a username and password. Up to 3 accounts per number, several accounts on one phone; older accounts set a username and password once. Why: `docs/adr/0018-passwords-and-usernames.md` |
| Places on posts (2027-01-02) | Anyone can add a place to any post; it shows as a dot on the Map to about 100 m, never exactly. Such a post can be marked Listing, Site visit or Rental, which the Map's filters use. Tapping a dot shows a small overview of the posts there. The phone's location is only used when it is already allowed or the person asks to go to their area. |
| Finding a place (2027-01-02) | Adding a location has a search for real places in Rajasthan, in English or Hindi letters, and the area's name fills in by itself when the pin moves. Typing a known area's name moves the pin there; any other name is kept as typed. The names are our own copy of OpenStreetMap's, so searches and pins never leave ProCap (ADR 0027). |
| Story replies (2027-01-02) | Someone else's story has a message box; a reply goes to the chat with its author, marked as a reply to their story. Tapping their name opens their profile. The story waits meanwhile. |
| Bytes in a row (2027-01-02) | While watching a byte, a tap opens the next unopened one and Back leaves. The next never opens by itself, because a byte opens only once. |

## Known risks

1. **Workload is uneven.** Utkarsh's areas are roughly twice Rashika's. The plan is sized honestly, and the launch may move past week 12.
2. **Accounts take time.** Apple Developer, Google Play Console, WhatsApp Business and SMS DLT registration do not exist yet. Open them in week 1; Apple approval for a company can take 1 to 3 weeks.
3. **No lawyer yet.** Chat analysis, location sharing, recruiting reach and DPDP consent wording need legal review before launch.
4. **Errors in the spec docs are not fixed yet.** In `business-plan.md`, a course cut taken on the full price loses about ₹15 per sale, not "about 10%". Also, the Jaipur target (2,000 daily users ≈ 4,000 monthly) sits in a larger column than the revenue table uses.
