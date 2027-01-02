# ProCap Architecture

Nov 13, 2026 · @Utkarsh

ProCap runs on a Flutter app, one managed backend (Supabase) and one media network (Bunny), which a team of one or two developers can operate; the estimated running cost is about ₹13,500 a month at 2,000 users and about ₹6 per user per month as it grows.

## System at a glance

Three front ends talk to one backend, and the backend calls six outside services.

&#91;embedded content: system map · 3 clients, 1 backend, 6 services\]

The app sends and plays video and photos directly with Bunny, so media traffic never passes through the backend; Supabase only stores the links.

## Stack

The stack is chosen for ease of management first and cost second: managed services wherever one exists, and two main vendors.

| Part | Choice | Why | Alternative if needed |
| --- | --- | --- | --- |
| Mobile app | Flutter, Android first | Decided; one codebase, iOS possible later | None |
| Web: public profiles, share pages, web quiz | Next.js on Vercel | The team already uses Vercel; fast pages for share links | Cloudflare Pages |
| Web: company dashboard and admin panel | Next.js on Vercel | Same codebase as the public web | Flutter web |
| Backend and database | Supabase (Postgres) | The team already uses it; database, login, realtime, functions and backups in one service | Firebase; own server on AWS Mumbai |
| Login | Supabase Auth with phone OTP | Built in | Firebase Auth |
| OTP delivery | WhatsApp authentication message first, SMS through MSG91 as fallback | WhatsApp is about ₹0.115 a message; SMS ₹0.16 to ₹0.25 and needs DLT registration | SMS only |
| Chat and live quiz | Supabase Realtime | No separate chat server to run | Self-hosted chat server at very large scale |
| Video: reels, stories, lessons | Bunny Stream | Upload, conversion, adaptive playback and delivery in one; priced per GB | Cloudflare Stream (per minute) |
| Photos, share cards, files | Bunny Storage and CDN | Same vendor as video; low per-GB price | Supabase Storage; Cloudflare R2 |
| Push notifications | Firebase Cloud Messaging | Free; standard on Android | OneSignal |
| In-app payments | Google Play Billing | Required by Play policy for digital goods in the app | Alternative billing with a gateway (lower Play fee) |
| Company payments and creator payouts | Razorpay on the web | 2% plus GST; UPI, cards, payouts | Cashfree |
| Games | Flame engine inside the Flutter app | Same app, same login, no second download | Unity only if 3D is ever needed |
| AI feed | Postgres scoring with pgvector | No extra system at launch | Separate ranking service at 1 lakh users |
| AI tagging and virtual buyer | A hosted AI model through its API | Pay per use, no model to run | Scripted only (no AI cost) |
| Search | Postgres full-text search | Built in | Typesense at 50,000 users |
| Map | MapLibre with an open map tile provider | Low cost | Google Maps |
| Analytics and crash reports | PostHog and Sentry | Free tiers cover launch | Firebase Analytics, Crashlytics |

## How each feature is built

Each feature uses the same few building blocks, so there is little to operate.

| Feature | How it works | Optimised by |
| --- | --- | --- |
| Posts, short updates | One posts table with a type field; photos go to Bunny; the app loads 10 items at a time | Small image versions made on upload; counts kept on the post row; feed cached on the phone |
| Reels and stories | The app uploads video straight to Bunny Stream, which makes several quality levels; playback picks the level that fits the network | 480p default, next reel preloaded, 60-second cap, uploads compressed on the phone |
| Course lessons | Same video system; paid lessons use signed links that expire | Download for offline viewing in low data mode |
| Chat | Messages saved in Postgres and pushed through Realtime; push alert when the app is closed; voice notes and photos on Bunny | Messages table split by month; last 50 messages cached on the phone |
| Groups, discussions | Posts and comments scoped to a group, with upvotes | Same engine as the feed |
| Teams and leaderboards | Team tables plus a points ledger; leaderboards recalculated by a scheduled job | Weekly tables precomputed, not counted live |
| Rank and badges | Every point is a row in an append-only ledger; rank is derived from it | Fraud rules run on the ledger; reversals are new rows |
| Tests and certificates | Random questions from a pool, timed on the server; certificate page on the web with a QR check | Certificate image drawn on the phone |
| Share cards | Drawn on the phone as an image; link carries the inviter's code | No server cost per card |
| Public profile and invite links | Web page per user; link opens the app if installed, else the Play Store with the invite remembered | Pages cached at the edge |
| Quiz Battle | Two players join a Realtime channel; the server sends questions and scores answers | Questions preloaded; server decides the winner |
| Property Hunt | Flame game with level data loaded from the database | Levels are data, so new cities need no app update |
| Sales Simulation | Scripted branching chats at launch; AI buyer added for free-form replies | AI calls only on free-form turns |
| AI feed | Every view, like, share and skip is logged; a scheduled job scores content per user by interest, city, freshness and popularity | Starts as rules; learning model later using the same log |
| Hashtags | Tag table linked to posts; trending list per city from a scheduled job | Precomputed hourly |
| Ads | Campaign, audience and budget tables; ads are inserted into the feed by the ranking function; impressions and clicks logged | Budget checks in the database |
| Friends map | The app sends an approximate location when opened; shown to friends (people who follow each other) who are allowed | No background tracking, which saves battery and cost |
| Notifications | Events create notification rows; a function sends push through FCM with daily limits per user | Batched |
| Recruiting, offers, training | Tables behind the company web dashboard | Same backend, different screens |
| Moderation and admin | Report rows feed a queue in the admin panel; every action is logged | Automatic hold after repeated reports |

## Database design

One Postgres database holds everything at launch, organised into ten areas.

| Area | Main tables |
| --- | --- |
| Identity | users, profiles, verifications, consents, devices |
| Network | follows, teams, team\_members, groups, group\_members |
| Companies | companies, company\_members, offers, targets, recruit\_requests |
| Content | posts, media, comments, reactions, hashtags, post\_hashtags, reports |
| Chat | conversations, conversation\_members, messages, message\_receipts |
| Learning | courses, lessons, questions, enrollments, lesson\_progress, test\_attempts, certificates |
| Rank | point\_events, ranks, badges, user\_badges, streaks, leaderboards |
| Games | games, levels, game\_sessions, battles, daily\_challenges |
| Money | products, purchases, subscriptions, creator\_earnings, payouts, ad\_campaigns, ad\_spend |
| Platform | events, notifications, invites, share\_links, moderation\_actions, audit\_log |

**Rules every table follows**

- Row-level security is on for every table, so a user can read only what they are allowed to.
- Content, users and leaderboards carry a city and a language, which is how new cities open without new systems.
- Points are never edited as totals. Every change is a new row in point\_events.
- Phone numbers sit in a table the app cannot read.
- The messages and events tables are split by month, so old data can be archived cheaply.
- Deletes are soft for 30 days, then permanent, to honour account deletion requests.
- The events table records every view, like, share and skip from day one. This is the raw material for the AI feed.

## Running cost per month

The estimate is about ₹13,500 a month at 2,000 users, inside the ₹10,000 to ₹25,000 limit, and video delivery is the largest line at every level.

| Monthly, in ₹ | 2,000 users | 5,000 | 10,000 | 50,000 | 1 lakh | 10 lakh |
| --- | --- | --- | --- | --- | --- | --- |
| Daily active users assumed | 1,000 | 2,500 | 5,000 | 25,000 | 50,000 | 5,00,000 |
| Supabase: database, login, chat, functions | 2,800 | 3,500 | 10,000 | 41,500 | 1,04,200 | 12,68,100 |
| Video: Bunny Stream | 5,800 | 14,500 | 28,900 | 1,44,700 | 2,89,300 | 28,93,300 |
| Photos and files: Bunny CDN | 400 | 1,000 | 2,000 | 10,200 | 20,400 | 2,03,900 |
| OTP messages | 700 | 1,800 | 3,500 | 17,700 | 35,400 | 3,54,000 |
| Web hosting: Vercel | 1,900 | 1,900 | 1,900 | 3,800 | 14,100 | 56,400 |
| AI: tagging and virtual buyer | 700 | 1,800 | 3,500 | 17,600 | 35,200 | 3,52,500 |
| Monitoring, analytics, map tiles | 0 | 0 | 4,800 | 18,800 | 47,000 | 2,35,000 |
| Buffer, 10% | 1,200 | 2,400 | 5,500 | 25,400 | 54,600 | 5,36,300 |
| **Total** | **13,500** | **26,800** | **60,100** | **2,79,700** | **6,00,300** | **58,99,500** |
| Per user | 6.8 | 5.4 | 6.0 | 5.6 | 6.0 | 5.9 |

The 2,000 daily users target for Jaipur sits between the first two columns, at roughly ₹22,000 a month.

**Assumptions**

| Item | Assumption | Basis |
| --- | --- | --- |
| Exchange rate | ₹94 per US dollar | [Mid-market rate, 8 November 2026](https://currencybeacon.com/rates/USD/INR) |
| Activity | Half of users active each day | Estimate |
| Video watched | 15 minutes per active user per day at 480p, about 4.5 MB a minute | Estimate |
| Video uploaded | 5% of active users post one 30-second reel a day; kept 12 months | Estimate |
| Bunny delivery | $0.03 per GB in Asia | [Bunny pricing, October 2026](https://www.kunalganglani.com/blog/bunnynet-vs-cloudflare-2026) |
| Bunny storage | $0.01 per GB a month | Same |
| Supabase plan | Pro at $25 a month: 1 lakh monthly users, 8 GB database, 500 live connections, 5 million realtime messages | [Supabase pricing 2026](https://www.putthrough.com/blog/supabase-pricing) |
| Supabase overages | $10 per 1,000 extra live connections; $2.50 per million extra messages; $0.00325 per user above 1 lakh | Same |
| Supabase compute | Small at 2,000 to 5,000 users, Medium at 10,000, Large at 50,000, XL plus a replica at 1 lakh, three 4XL at 10 lakh | Sizes are estimates; confirm on Supabase's pricing page |
| OTP | 1.5 messages per user a month at ₹0.20 plus GST | [MSG91 rates](https://richautomate.in/blog/msg91-pricing-india-2026) |
| AI | $0.0005 per post tagged; $0.004 per virtual buyer session; 5% of active users play one a day | Estimate; depends on the model chosen |
| Not included | Salaries, moderation staff, marketing, legal, payment gateway and store fees |  |

**How to lower the bill**

- Bunny lists a volume network from $0.005 per GB. If it performs well in India, the video line falls by up to 80%.
- A 60-second cap on reels and a data-saver default hold video use down.
- WhatsApp OTP at about ₹0.115 is cheaper than SMS.
- Scripted Sales Simulation removes most of the AI line.

**How to read it:** the video line scales with minutes watched. If associates watch 30 minutes a day and not 15, that line doubles.

## Scaling plan

The same design carries ProCap to about 50,000 users with only larger database sizes; real changes begin after that.

| User level | What changes | Why |
| --- | --- | --- |
| 2,000 to 10,000 | Nothing but database size: Small, then Medium | One database handles it |
| 50,000 | Large database with a read replica; search moves to Typesense; the events log moves to a separate analytics store; feeds precomputed by scheduled jobs | Reads, search and analytics start to slow the main database |
| 1 lakh | XL database plus replica; a cache for hot feeds; messages archived by month; a small ranking service for the learning model; negotiated video delivery rates | Feed and chat volume; enough data for machine learning |
| 10 lakh | Database split by area (chat apart from social); a dedicated chat service if realtime fees dominate; several replicas; on-call rota; vendor contracts | Single-database limits; cost control |

**Opening a new city**

- No new servers or databases. A city is a value on users, content, levels and leaderboards.
- New work is content: localities, projects, quiz questions, Property Hunt levels, and a language pack where needed.
- Media is delivered from Bunny's network, which already serves every Indian city.
- Each city adds its own leaderboards, hashtags and Top 10 by a setting in the admin panel.

**Signals that it is time to move up a level**

- Database processor use stays above 70% at peak hours.
- Feed loads take longer than one second on a normal connection.
- Live connections approach the plan's limit.
- The monthly bill for one line grows faster than users do.

**Lock-in:** Supabase is standard Postgres, so the data can be moved to any Postgres host if costs or limits require it.

## Security and privacy in the build

The consent table in the PRD is enforced in code, and the points below are part of the launch build.

- **Consent records:** each switch is stored with its date and version, and features check it before using data.
- **Fewer fake accounts:** at most 3 accounts per phone number, and every account proves a phone or email with a code (ADR 0018).
- **Paid video protection:** course lessons play through signed, expiring links.
- **Server-side rules:** scores, points, purchases and test timing are decided on the server, never trusted from the app.
- **Rate limits:** on OTP requests, messages to people who are not friends, contact requests and posting.
- **Backups:** daily database backups, kept for 7 days on the Supabase Pro plan.
- **Access logs and audit log:** who in BrickBytes viewed or changed what. Needed for the 72-hour breach reporting rule.
- **Chat content:** stored for delivery and reports. Automated topic signals run only for users who switched that consent on; no staff screen shows chat text except for a reported message.
- **Data location:** choose Supabase's India region. Bunny and other vendors may store or route data outside India; the DPDP Rules add limits on sending personal data abroad, so confirm vendor locations with the lawyer.
- **Secrets:** payment and AI keys live only in server functions.
- **Before launch:** one external security test of login, payments and chat.

## 12-week build plan

Every feature fits in 12 weeks only at the simple depth set in the PRD, with no spare week; any slip moves the launch.

| Week | Build | Ready at the end of the week |
| --- | --- | --- |
| 1 | Project setup, database, OTP login, consent, profile, design system, admin shell | A user can sign up and edit a profile |
| 2 | Feed, posts, likes, comments, hashtags, photo upload, event logging | Posting and browsing work |
| 3 | Reels, stories, short updates, video pipeline, rule-based ranking | Video works on a low-cost phone |
| 4 | Chat one-to-one and groups, voice notes, push notifications | Two phones can chat |
| 5 | Follows, groups and discussions, teams, leaderboards | Teams compete |
| 6 | Courses, lessons, quizzes, tests, certificates, badges, rank engine | A certificate can be earned |
| 7 | Share cards, public web profiles, invite links, viral dashboard | A share brings an install |
| 8 | Quiz Battle and Property Hunt | Two games playable |
| 9 | Sales Simulation, daily challenge, competitions, Play Billing for premium, certificates and courses, creator upload and approval | Money can be taken |
| 10 | Company dashboard: page, recruiting requests, training, offers and targets, boost a post; friends map; verification | A company can use it |
| 11 | Moderation queue, Hindi pass, low-cost phone testing, speed, security test, Terms and Privacy | Launch candidate |
| 12 | Closed test with 50 to 100 associates, fixes, Play Store submission | Submitted |

**What the plan depends on**

- **Content made in parallel by non-developers:** launch courses, at least 500 quiz questions, Property Hunt levels for Jaipur, Sales Simulation scripts, Hindi text. Without this the app ships empty.
- **Decisions frozen in week 1:** the open points in the PRD. A change after week 4 costs a week or more.
- **Accounts opened in week 1:** Play Console, DLT registration for SMS, WhatsApp Business, Razorpay, Bunny, Supabase Pro. Some approvals take weeks.
- **Play Store review time** is outside the team's control.
- **Claude writes most of the code; the developers review, test on real phones and release.** Testing on real low-cost phones is the step that cannot be skipped.

**If it slips:** the features safest to move after launch are the ads manager, friends map, stories, creator courses and Sales Simulation with AI. The core loop (learn, certificate, rank, share, team) should never be the part that is cut.

## One-time and fixed costs

Setup costs are small; the amounts not listed here need a quote.

| Item | Cost | Note |
| --- | --- | --- |
| Google Play developer account | $25 once (about ₹2,350) | [Fee as reported](https://tms-outsource.com/blog/posts/google-play-store-fees/) |
| Razorpay KYC | ₹199 plus tax, once | [Razorpay](https://razorpay.com/blog/best-payment-gateway-pricing-saas-india-tco-guide/) |
| Razorpay per payment | 2% plus 18% GST on the fee | [Standard pricing](https://www.analyticsinsight.net/amp/story/fintech/top-5-payment-gateways-for-indian-startups-for-2027-pricing-features-and-which-one-wins) |
| Google Play service fee | 15% of in-app digital sales; 11% with alternative billing | [Google](https://support.google.com/googleplay/android-developer/answer/13306652?hl=en) |
| DLT registration for SMS | Varies by operator | Needed before the first OTP SMS |
| WhatsApp Business platform fee through MSG91 | ₹500 a month | [MSG91 rates](https://richautomate.in/blog/msg91-pricing-india-2026) |
| Domain name | Yearly, small | For profile and share links |
| Lawyer: Terms, Privacy Policy, consent wording | Quote needed | Before launch |
| External security test | Quote needed | Week 11 |
| Apple developer account | $99 a year | Only when an iPhone app is added |

## Sources

Prices come from the pages below as found on 12 and 13 November 2026. They are comparison and review pages, so confirm each price on the vendor's own pricing page before signing up.

- [Supabase pricing 2026: plans, compute and overages](https://www.putthrough.com/blog/supabase-pricing)
- [Supabase Pro plan limits](https://www.jetadmin.io/blog/supabase-pricing-2026-guide-to-plans-limits-and-real-world-costs/)
- [Bunny and Cloudflare pricing compared, October 2026](https://www.kunalganglani.com/blog/bunnynet-vs-cloudflare-2026)
- [Video CDN providers compared, including Bunny Stream and Cloudflare Stream](https://swarmify.com/blog/best-video-cdn-providers/)
- [MSG91 pricing: SMS, OTP and WhatsApp](https://richautomate.in/blog/msg91-pricing-india-2026)
- [WhatsApp OTP against SMS OTP in India](https://quickauth.in/blog/whatsapp-otp-vs-sms-otp-india)
- [Google Play billing requirements for India](https://support.google.com/googleplay/android-developer/answer/13306652?hl=en)
- [Payment gateways for Indian startups: Razorpay pricing](https://www.analyticsinsight.net/amp/story/fintech/top-5-payment-gateways-for-indian-startups-for-2027-pricing-features-and-which-one-wins)
- [US dollar to rupee rate](https://currencybeacon.com/rates/USD/INR)
- [DPDP Rules 2025 notified](https://www.mondaq.com/india/data-protection/1708164/digital-personal-data-protection-rules-2025-notified)
