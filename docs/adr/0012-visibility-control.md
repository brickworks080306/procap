# 0012: Visibility control

Date: 2026-12-15. Status: accepted.

## Decision

Admins and moderators can raise or lower the organic reach of a person, a company, a team or a community group from
level 1 to 5; level 3 is the default and changes nothing. A post takes its company's level if it is a company post,
else its author's own level, else the level of the nearest team leader above the author with a team level. Each level
is worth one day of freshness: 2 points in `ranked_feed()` (1 point per 12 hours of age) and 0.5 in `ranked_tours()`
(1 point per 2 days); the newest-first feeds shift each item's time by a day per level. A group's level multiplies its
member count by 2 per level above 3 (halves it per level below) for the Groups page order. Plan:
`docs/plans/visibility-control-plan.md`.

## How

- Levels live in `private.visibility_levels`, every change in `private.visibility_log` (with a required reason, kept
  for good). The app cannot read either.
- `private.refresh_visibility()` (every 5 minutes) resolves team levels into `private.author_levels`, then each
  covered post and tour into `private.post_levels` and `private.tour_levels` with the time it ranks at. Triggers give
  new posts and tours their level at once. The feeds join these small tables; they never walk the team tree.
- The levels are not columns on `posts` or `tours`, because every signed-in person can read those rows.
- The newest-first feeds merge the next page of Level 3 items (the `posts` and `tours` time indexes) with the next
  page of levelled items (the `ranked_at` indexes), so both stay index walks.
- The Groups page reads `city_groups()`, a server function, because the order depends on private levels.

## Why

- A level is "a day" so staff can reason about it, and Level 1 is never hidden: hiding is a moderation decision with
  its own rules and appeals.
- Working the levels out in a job keeps the cost off every feed request and keeps the feeds within their 300 ms budget
  when a team tree is large.
