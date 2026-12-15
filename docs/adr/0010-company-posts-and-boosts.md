# 0010: Company posts and boosts

Date: 2026-12-11. Status: accepted. Plan Tasks 9.6 (boost a post) and 8.4 (ads approved before going live).

## Decision

- **Company posts are ordinary posts.** `posts.company_id` marks a post a company's staff member wrote for the
  company. It gets likes, comments, sharing and moderation like any post; the app shows the company's logo and name
  instead of the person. A company's post is for everyone even if the writer's account is private, earns the writer
  no points, and does not appear on the writer's own profile. Companies post from the web dashboard (`/company/<id>/ads`).
- **A boost is a row in `boosts`**: post, audience (cities, lowest rank, interests as `locality:`, `property_type:` or
  `hashtag:` tags, the same spelling as `feed_interests`), days in India time, budget in paise, and the price per view
  fixed when it is made (10 paise). Staff can only create and stop boosts; the status moves to `approved` or
  `rejected` only through `review_boost()`, which moderators and admins run from the panel's Ad approvals page.
- **The feed asks for one boosted post per page of 10** (`sponsored_post()`), separately from `ranked_feed()`, and
  the app puts it after the fifth post with a "Sponsored" label. Keeping it apart leaves the organic ranking and its
  experiments untouched and makes the one-in-ten limit a property of the page.
- **A view counts when the server hands the post out**, at most once a day per person and boost (`boost_views`, one
  row per person reached). Counting on the server keeps spend decided by the server, as money must be.
- **Counts and the budget are refreshed every 5 minutes** (`private.refresh_boost_counts()`): views, reach, clicks
  and leads per boost, then boosts past their budget or last day are finished. The feed never counts rows live, and no
  single boost row is updated on every view. A boost can run a few views over in that window; it is charged at most
  its budget.
- **Targeting needs the `ad_targeting` consent.** With it, the city, rank and interests decide; without it, a person
  only gets boosts aimed at everyone (PRD: "off gives non-targeted ads").
- **A lead is someone who taps "I'm interested"** on the boosted post: the company then sees their name and city
  (`boost_leads()`, 20 at a time) and may send them a contact request even if they did not let companies find them.
  Undo takes it back. Phone numbers are never shown.
- **Free at launch:** no payment is taken; the budget is still enforced so paid boosts need only a payment step.

## Gold members boost their own posts (added 2026-12-11)

The PRD's rank table unlocks "Boost own posts" at Gold (level 4). A personal boost is a `boosts` row with no company:

- **Same table, same pipeline.** Review, budget, once a day per person, counting and finishing are the company
  boost's; only who may create, see and stop it differs. Row-level security allows the insert only for the person's
  own post (not a company post), at level 4 or above (`private.current_level()`); only they and moderators see it,
  only they stop it, and `review_boost()` refuses a moderator's own boost.
- **No leads.** "I'm interested" is for a company to contact someone; `set_boost_interest()` refuses a personal
  boost and the app hides the button.
- **Skipped while the owner's account is private,** because readers who do not follow them could not open the post.
- **A Boost post button under the person's own posts** (feed, photo viewer, Thoughts), as Instagram has it, not in
  a menu; below Gold it opens the lock sheet.
- **Simple choices in the app:** my city or every city, 3, 7 or 14 days, and Rs 100, 500 or 1,000. Rank and
  interest targeting stay on the company dashboard. My boosts (Settings) shows status, views, people, taps and spend,
  with Stop and Undo.

## Views spread over the days (added 2026-12-11)

Without pacing, a boost was shown as fast as people opened the feed, so Rs 100 over 14 days could use all its views
on the first afternoon and the days meant nothing. Now `private.refresh_boost_counts()` (every 5 minutes) works out
today's share, the views the budget still buys divided by the days left including today, and sets
`boosts.paused_on` to today once it is reached; `sponsored_post()` skips a boost paused today. A slow day is made up
on later days. It can run a few views over in those 5 minutes, as the budget can. Money now decides how many people
see a boost, and days how long it keeps showing; the app's Boost screen says both (the big number, and "about N a day
for D days"). Company boosts are paced the same way.

## Why not

- Boosted rows inside `ranked_feed()`: mixes paid and organic scoring and makes the frequency limit depend on scores.
- A separate company-posts table: would copy likes, comments, photos, moderation and sharing.
- Counting a view when the card is on screen: the phone would decide spend, and a modified app could inflate it.

### One boost per post (2026-12-11)

A post has at most one boost waiting for review or running (`boosts_one_active_per_post`, a partial unique
index). Tapping Send for review twice had made duplicate boosts that split one audience. Once a boost is stopped,
rejected or finished, the post can be boosted again. The migration stopped the later duplicates already in the
database, keeping the first boost sent. The app and the company dashboard show a plain message instead of an error.
