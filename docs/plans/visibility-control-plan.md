# Visibility control: plan

Decided 2026-12-15 with Utkarsh. BrickBytes staff can raise or lower how widely the organic content of chosen people, companies, teams and community groups is shown. It costs nothing and is separate from paid boosts.

## What it does

- **Five levels per profile.** Every person, company, team and community group starts at **Level 3**, which changes nothing. Staff can move it up to Level 5 or down to Level 1, and change it again at any time.
- **Several at once.** Staff can pick one or many profiles and give them all the same level.
- **Who can change it:** admins and moderators, from the admin panel. Nobody in the app sees or changes the levels.
- **Where it works:** the Home feed and Tours. Search, suggestions and paid boosts are not affected.
- **Strength: medium.** Each level is worth one day of freshness.

| Level | Home feed and Tours | Groups page |
|---|---|---|
| 5 | Ranks as if 2 days newer | Counts as 4 times its members |
| 4 | Ranks as if 1 day newer | Counts as 2 times its members |
| 3 (default) | No change | No change |
| 2 | Ranks as if 1 day older | Counts as half its members |
| 1 | Ranks as if 2 days older | Counts as a quarter of its members |

Level 1 content is never hidden. It still reaches the people who follow or are connected to its author, just lower down. Hiding stays a moderation action (reports), not a visibility level.

## Which level a post gets

A post takes exactly one level:

1. **A company post** (a post made as a company) takes the **company's** level.
2. **Any other post** takes its **author's own level** if staff set one.
3. **Otherwise, the team level:** the level of the nearest leader above the author who has a team level set. A team level covers the leader's whole team, every level down the tree, but not the leader's own posts, which use rule 2.
4. **Otherwise, Level 3.**

A **community group's** level moves the group up or down on the Groups page. Group levels don't change anyone's posts, because group threads don't appear in the Home feed.

## How it is built

### Database (one migration, with row-level security and tests)

- **`private.visibility_levels`:** one row per profile whose level isn't 3. It holds the kind (person, company, team or group), the profile's id, the level (1–5), and who set it and when. Only server functions can read or write it.
- **`private.visibility_log`:** one row for every change: who, when, the profile, the old and new level, and a reason (required). Rows are never deleted, matching the keep-all-data decision.
- **`private.author_levels`:** the resolved level for each person whose posts aren't Level 3, using rules 2 and 3 above. A background job recomputes it when a level or a team link changes, so the feed never walks the team tree while someone waits.
- **`community_groups.ranked_members`:** member count × the level factor, kept up to date by the same job, with an index for the Groups page.
- **Staff functions:**
    - `set_visibility_level(kind, ids[], level, reason)`: up to 100 profiles per call. Only admins and moderators may call it. It checks every input and writes the log.
    - `visibility_levels_list(kind, cursor)`: the non-default levels, paged, for the admin page.

### Ranking

- **Home feed (`ranked_feed`):** adds `2 × (level − 3)` points; a feed post loses 1 point per 12 hours of age, so that is one day per level.
    - Raised posts (Level 4–5) from the last 7 days also join the candidates, up to 200, so they can reach people who don't follow the author.
    - People who turned off the personalised feed get the newest-first feed, with each post's time moved by the level, one day per level. This uses nothing about them, so it needs no consent.
- **Tours (`ranked_tours`):** adds `0.5 × (level − 3)` points; Tours lose 1 point per 2 days, so this is also one day per level.
- **Sponsored posts:** untouched, since paid boosts have their own rules.

### Admin panel (web, Astryx)

- **A new page, Visibility,** in the staff menu:
    - Search people, companies, teams (by leader) and community groups.
    - Tick one or several.
    - Pick a level from 1 to 5, write a short reason, and press Save.
- **A list of everything not at Level 3,** filterable by kind, with **Reset to 3**.
- **History:** each profile's changes, from the log.
- **Undo:** a short undo after Save instead of an "are you sure?" step.

### App

- **The Groups page** sorts by `ranked_members` instead of the member count.
- Nothing else changes in the app, because the feeds are ranked on the server.

## Tests

- **Database:**
    - Only admins and moderators can set levels; nobody else can read or write them.
    - A reason is required, levels are limited to 1–5, and at most 100 profiles go in one call.
    - Every change writes the log.
    - The level rules: company beats author, author beats team, the nearest leader wins, and leaders aren't covered by their own team level.
    - A Level 5 post ranks above an equal Level 3 post, and a Level 1 post below it, in the feed, the newest-first feed and Tours.
    - A Level 1 post still reaches followers.
    - Sponsored posts are unchanged.
    - The Groups page order follows the group's level.
- **App:** a Groups page test for the new order.
- **Web:** a Playwright run of the Visibility page: pick two people, set Level 5, check the log, reset.
- **Security review:** run before release, since this changes who sees what.

## Build order

1. The migration, staff functions and their database tests.
2. Feed and Tours ranking, with ranking tests.
3. The admin Visibility page.
4. The Groups page order.
5. Security review, then deploy to the live project after a go-ahead.

## Open points

- **Telling users:** people are not told their level. If a public policy on "how the feed works" is published, it should say that BrickBytes adjusts reach.
- **Strength:** can be changed later in one server setting, without a rebuild.
