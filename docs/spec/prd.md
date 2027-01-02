# ProCap PRD

Nov 12, 2026 · @Utkarsh

BrickBytes ProCap is one Android app and web link where real estate associates learn, earn certificates, rank up, play, network and build teams, and where developer companies recruit, train and advertise. Jaipur first, Hindi and English, built in Flutter.

## Product in one view

Everything a user does in the five pillars adds to one profile, and that profile is what companies and other associates look at.

&#91;embedded content: product map · 5 pillars, 1 profile, 2 base layers\]

The core loop runs: learn, pass a test, earn a badge, rank up, unlock creator status, sell courses, earn.

## Users and what each gets

ProCap serves three parties, and the associate is the one the product is designed around.

| Party | Who | What they get | What they pay for |
| --- | --- | --- | --- |
| Associate | Brokers, channel partners and their sub-associates. Open join; verified tick after RERA check | Courses, certificates, badges, rank, games, a public profile link, teams, feed, reels, chat, offers from companies | Premium (about ₹99 a month), certificates and badges, courses, messages to non-connections after 5 free, team creation |
| Company | Developers of plots, flats and villas | Company page, recruiting from the whole market, training sessions, offers and targets, ads, city insights | Free at launch. Paid recruiting contact, plans and ads switch on later |
| Creator | An associate who has reached the creator rank | Tools to publish and sell courses | BrickBytes keeps 20 to 30% of each sale |
| BrickBytes | Platform owner | All platform data, held under the consent terms; revenue from the three rows above | Running cost, moderation, support |

**Out of scope:** inventory management and plot booking. Those stay in BrickBytes' custom developer software.

**Age:** 18 and above only, checked at signup.

## Feature list by pillar

Every feature ships at launch, as decided; the last column says how deep each one goes in the first version.

| Pillar | Feature | What it does | Launch depth |
| --- | --- | --- | --- |
| Learn | Courses | Video lessons with a quiz after each; Hindi and English | Full, with BrickBytes' own courses |
| Learn | Creator courses | Creator-rank associates upload, price and sell courses; BrickBytes approves each one | Simple: upload, price, approve, buy |
| Learn | Company training | Companies run recorded or live sessions for their associates | Simple: recorded video plus quiz; live later |
| Prove | Tests and certificates | Timed test, pass mark, certificate with ID and QR check | Full |
| Prove | Badges | Awarded for tests, streaks, games, team wins | Full |
| Prove | Rank ladder | One ladder from points; unlocks features | Full |
| Network | Profile | Skills, education, experience, certificates, rank, verified tick, public web link | Full |
| Network | Connections | Connect, follow, suggestions | Full |
| Network | Chat | One-to-one and group chat, voice notes, photos | Full for text, voice, photo |
| Network | Groups and communities | Groups, sub-groups, discussion threads with upvotes, questions and answers | Simple: groups and threads |
| Network | Teams | In-app teams; one person can join many; team leaderboard | Full |
| Network | Portfolio | Projects worked on, achievements, posts | Simple |
| Network | Explore cities | Companies and projects in other cities | Simple: directory |
| Social | Feed | Posts with photo, video, text; like, comment, share | Full |
| Social | Reels | Short vertical video | Full |
| Social | Short updates | Tweet-style text posts | Full (same engine as feed) |
| Social | Stories | 24-hour photo and video | Simple |
| Social | Hashtags | Tag pages and city trending list | Full |
| Social | Friends map | Live location of connections | Simple: last-seen area, refreshed when the app opens |
| Play | Games | Property hunt, sales simulation, quiz battles | Three games; see Games |
| Play | Competitions | Team against team, company against company, weekly city board | Full |
| Company | Company page | Profile, projects, posts, followers | Full |
| Company | Recruiting | Search associates, paid contact requests | Simple: search and request |
| Company | Offers and targets | Post incentive schemes and targets to associates | Simple: post and track views |
| Company | Ads manager | Campaign, audience, budget, results; boost a post | Simple: boost a post, pick city and rank |
| Platform | AI feed | Interest-based ranking of feed, reels, people, courses | Rule-based first; learning model as data grows |
| Platform | Admin panel | Moderation queue, course approval, verification, viral dashboard | Full |

## Rank, points, badges and certificates

Rank comes from team building, activity and games, as decided; certificates come only from passing tests.

**Points**

| Source | Examples | Guard against gaming |
| --- | --- | --- |
| Team building | A member joins your team and stays active for 7 days; team wins a weekly competition | Counts only verified, active members; at most 3 accounts per phone number |
| Activity | Lesson finished, test passed, post that earns reactions, helpful answer, daily streak | Daily cap per source; reactions from the same few accounts are discounted |
| Games | Level cleared, battle won, daily challenge | Daily cap; no points for replaying a cleared level |

**Rank ladder (proposed names)**

| Rank | Unlocks |
| --- | --- |
| 1 Naya Saathi | Feed, chat, first lessons, basic games |
| 2 Bronze | Join teams, groups, stories |
| 3 Silver | Create a team, hashtag challenges |
| 4 Gold | Boost own posts, host group competitions |
| 5 Platinum | Creator status: publish and sell courses |
| 6 Diamond | City leaderboard feature, mentor badge |

**Certificates and badges**

- A certificate needs a passed test. Each has a unique ID and a QR code that opens a public check page.
- Tests draw questions at random from a pool, are timed, and allow a retry after 24 hours.
- Badges are automatic. The numbered Founding Member badge goes to the first 1,000 users.
- The verified tick is separate from rank and needs a RERA registration check.

**Open point:** rank does not include real sales. A later version can add a developer-confirmed sales badge without changing the ladder.

## Games

Three games ship at launch, each built from short rounds of one to three minutes and each feeding points to rank.

| Game | How it plays | What it teaches | Hook |
| --- | --- | --- | --- |
| Property Hunt | A buyer card appears with budget, area and need. The player picks the best match from a set of plots or flats on a map before the timer ends. Levels get harder | Matching buyers to property, knowing localities | Levels, stars, city map that fills in as levels clear |
| Sales Simulation | A chat-style role play. A virtual buyer raises objections and the player chooses or speaks replies. A score follows with what worked | Objection handling, pitch, closing | New buyer personalities each week; score to share |
| Quiz Battle | Two players or two teams answer the same 7 questions live. Fastest correct answer wins the round | RERA, documents, loans, project facts | Rematch, win streaks, team battles |

**Shared rules**

- Daily challenge: one task a day across the three games, with a streak counter.
- Leaderboards: friends, team, company and city, reset every Monday.
- Weekend tournaments with a featured badge for winners.
- Variable rewards: a spin after each daily challenge gives bonus points or a mystery badge.
- A challenge link lets a non-user play one Quiz Battle round on the web, then asks them to install to keep the score.
- No cash prizes and no paid entry. That keeps the games outside real-money gaming rules; confirm with a lawyer before adding any prize.

## Engagement and virality

Every feature must give the user a reason to return tomorrow and something to share outside the app.

&#91;embedded content: viral loop · 6 steps\]

The share card is the step everything depends on: if cards are not shared, the loop stops.

**Engagement hooks**

| Hook | How it works | Tied to |
| --- | --- | --- |
| Daily streak | One small task a day keeps the streak | Learning, games |
| Points for everything | All actions feed one rank ladder | Rank |
| Weekly leaderboards | City, company, team; reset every Monday | Competition |
| Variable rewards | Spin, mystery badge, bonus points | Daily challenge |
| Short sessions | Reels, 60-second quiz rounds, quick game levels | Free minutes in the day |
| Social pull | Notifications such as: your team needs 200 points to win | Teams |
| Status on show | Rank frame and badges on every post and chat | Profile |
| Limited-time events | Weekend tournaments, festival specials, company wars | Competitions |
| Personal feed | Content ranked by each user's interests | AI feed |

**Things users share outside ProCap**

| Shareable | Format | Where it leads |
| --- | --- | --- |
| Certificate, badge, rank-up, streak, game score | Image or short video sized for WhatsApp Status and Instagram Stories, with name, photo, rank, link and QR | Public profile page with a Get your own button |
| Weekly Top 10 in the city | Card per person on the list | City leaderboard page |
| Quiz challenge: can you beat my score? | Link | One round on the web, then install |
| Profile link | Digital visiting card for the WhatsApp bio and for buyers | Public profile |
| Company project creative with the associate's name and number | Image with ProCap mark | Company page |
| Reels saved outside the app | Video with ProCap logo and username | Creator's profile |

**Measured in the admin panel:** shares per user, installs per share, and the viral coefficient.

**Guard rails:** the strongest rewards go to learning, team activity and real work, with reels as the lighter layer. Notification limits per day stop the app from becoming a nuisance.

## UI and UX rules

The test for every screen is that a person who uses only Facebook and WhatsApp can work it without help.

1. **Five bottom tabs, never more:** Home, Learn, Play, Chat, Profile. Each has an icon and a word.
2. **Copy familiar patterns:** the feed behaves like Facebook, chat like WhatsApp, reels like Instagram.
3. **Log in with a username, phone number or email and a password,** like Instagram; Continue with Google is the other way in. There is no log-in by code (decided 2027-01-02, `docs/adr/0024-no-login-by-code.md`); a forgotten password is reset with a code to the account's phone or email. Sign up proves a phone number or an email with a code, then picks a username and password. Up to 3 accounts per phone number (decided 2026-12-18, `docs/adr/0018-passwords-and-usernames.md`).
4. **Language picked on the first screen.** Hindi first, simple everyday words.
5. **One main action per screen,** as one large button.
6. **Voice and video before typing:** voice notes, voice search, video lessons.
7. **Built for low-cost Android phones:** small app size, low data mode on by default, works on weak networks.
8. **Unlock by rank:** a new user sees feed, chat, first lessons and basic games. Other features appear as rank rises.
9. **Business tools live apart:** the ads manager and company dashboard are a web section for company staff.

**First two minutes**

1. Pick language.
2. Enter phone number, enter OTP.
3. Name, photo, city, company (optional).
4. Consent screen with clear switches.
5. Watch one reel, answer three quiz questions, receive the first badge and a share card.

**Before launch:** watch 5 to 10 associates use the app with no help, and simplify every screen where they stop.

## Key flows

Four flows carry most of the product; each is a straight run of steps.

**A. Signup to first badge**

1. Install from a share link or the Play Store. The link remembers who invited the user.
2. Language, phone number, OTP.
3. Name, photo, city, company.
4. Consent screen.
5. Guided first reel, first quiz, first badge.
6. Share card offered for WhatsApp Status. The inviter's team gets credit after 7 active days.

**B. Verification (RERA tick)**

1. User taps Get verified on the profile.
2. Enters RERA registration number and uploads the certificate.
3. BrickBytes team checks it against the state RERA site.
4. Approved: tick appears on profile, posts and chat. Rejected: reason shown, retry allowed.

**C. Course purchase and certificate**

1. User opens a course, watches the free preview.
2. Pays through the store billing or UPI option shown.
3. Lessons unlock; a quiz follows each lesson.
4. Final test. Pass: certificate with ID and QR, plus a share card. Fail: retry after 24 hours.
5. Creator's share is recorded and paid out monthly.

**D. Company recruits an associate**

1. Company staff search by city, rank, certificates and experience on the web dashboard.
2. They send a contact request with the offer. Each request uses one paid credit once pricing is on.
3. The associate sees the request in Chat and accepts or declines.
4. On accept, a chat opens. Phone numbers are shared only if the associate chooses to.
5. The company cannot see declines from other companies.

## Companies

Companies work from a web dashboard, and everything is free for them at launch with pricing switched on later.

| Tool | What the company does | What it sees |
| --- | --- | --- |
| Company page | Logo, about, projects, posts, reels, open positions | Followers, post reach |
| Recruiting | Search all associates, send contact requests | Rank, certificates, city, experience; never phone numbers before acceptance |
| Training sessions | Upload a course or schedule a session for its own associates; set a test | Who finished, test scores |
| Offers and targets | Publish an incentive scheme or a sales target with dates | Views, who opted in |
| Ads manager | Boost a post or run a campaign by city, area, rank and interest; set budget and dates | Reach, clicks, leads, spend |
| Competitions | Sponsor a company-against-company or team contest | Leaderboard, participation |
| Insights | City-level counts and trends of associates | Totals and trends only |

**Rules that protect associates and companies**

- A company's own team data (its associates' internal ranking and training scores) is visible only to that company.
- Ads and courses are approved by BrickBytes before going live.
- Recruiting contact is by request only, with a monthly cap per company.

**Unsettled:** any associate is reachable for recruiting, as decided. Developers who fear losing their teams may refuse to promote ProCap; see Open decisions.

## Data, consent, privacy and moderation

BrickBytes holds all platform data, and each use of it is covered by a named consent the user can see and switch off.

| Data | Used for | Consent at signup | User control |
| --- | --- | --- | --- |
| Profile, activity, teams, rank | Running the app, rank, leaderboards | Required to use the app | Edit, delete account |
| Views, likes, watch time, searches; in about 1 in 10 sessions, where people tap (screen and position only) | Personalised feed and suggestions; tap heatmaps to find what people miss | Separate switch | Off gives a non-personalised feed and no taps |
| Interests, city, rank | Ad targeting | Separate switch | Off gives non-targeted ads |
| Location | Friends map for connections | Separate switch, with the phone's own permission | Off, or hide from chosen people |
| Chat content | Delivery, report handling, automated topic signals | Separate switch, stated in plain words | Off keeps chats for delivery and reports only |
| Profile data shown to companies | Recruiting search, city insights | Separate switch | Hide from recruiters |
| Profile visits, post views and shares (counted for everyone, as totals) | The owner's insights: how many saw them, from which cities and levels (groups under 5 hidden) | Required to use the app | None; nobody sees who viewed a post |
| A visitor's name on a profile they visit | "Who visited my profile" | Separate switch, off by default | On shows your name to people you visit, and theirs to you; off hides both |
| Phone number | Login only | Required | Never shown without the user's choice |

**Compliance points**

- India's [DPDP Rules were notified on 13 November 2025](https://www.mondaq.com/india/data-protection/1708164/digital-personal-data-protection-rules-2025-notified), with [up to 18 months to comply](https://www.storyboard18.com/amp/digital/breaking-govt-notifies-final-dpdp-rules-sets-staggered-rollout-with-key-obligations-for-data-fiduciaries-84201.htm). ProCap is built to those rules from the first version.
- A notice must come with or before each consent request, so the consent screen is part of signup.
- Breach reporting has a 72-hour deadline, so access logs and an incident runbook are needed at launch.
- Terms and Privacy Policy are drafted to match this table and reviewed by a lawyer before launch.

**Moderation**

- Every post, reel, comment, profile and chat has a Report button.
- Reports go to a BrickBytes queue with a target of review within 24 hours.
- Courses, ads and verification requests are approved before going live.
- Three confirmed violations suspend the account; fake accounts are removed and their points reversed.
- Group admins can remove posts and members in their own groups.

## Success metrics and launch targets

The Jaipur launch succeeds if associates return on their own, share outside the app, and bring others in.

| Metric | What it shows | Target for Jaipur |
| --- | --- | --- |
| Daily active users | Habit | 2,000 |
| Day-7 and day-30 return rate | Whether the app holds people | Set after the first month of data |
| Share cards sent per active user per week | Viral push | Set after the first month of data |
| Installs per share link | Viral pull | Set after the first month of data |
| Viral coefficient (new users each user brings) | Organic growth | Above 1 |
| Certificates earned per month | Learning value | Set after the first month of data |
| Verified profiles | Trust | Set after the first month of data |
| Paying associates | Revenue from users | Set after the first month of data |
| Companies active on the dashboard | Revenue from developers | 3 by the end of month 3 after launch (proposed) |

Only the 2,000 daily users target is decided. The others need a baseline before a number is honest.

## Open decisions and risks

Six points need a decision from the partners before the build starts.

| # | Point | Why it matters | Options |
| --- | --- | --- | --- |
| 1 | Everything in 3 months with 1 to 2 developers | The largest risk to quality. A weak first version will not spread | Keep all features at the simple depth shown above, or launch the core first and add the rest in months 4 to 6 |
| 2 | Recruiting reaches any associate | Developers are the paying side and may block an app that lets rivals take their people | Keep as is; or add an Open to offers switch; or cap requests per company |
| 3 | Rank without real sales | A badge that does not prove selling ability carries less weight with developers | Keep as is; or add a developer-confirmed sales badge later |
| 4 | Chat content analysed | Needs explicit consent; associates may move sensitive talk back to WhatsApp | Automated topic signals only, no human reading, never shared with companies |
| 5 | Location on for connections | Needs a clear permission and an easy off switch | On after consent, with hide-from options |
| 6 | First users through Meta ads using existing associate data | That data may belong to developer clients, and those associates did not agree to this use | Check client contracts; ask developers to invite their own associates |

**Still to price:** ads, company plans, recruiting credits, certificate fees, message packs, team creation fee.
