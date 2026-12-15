# 0013: Profile insights

Date: 2026-12-15. Status: accepted.

## Decision

Every person sees insights about their own profile and posts: profile visits, people reached, likes, comments and
shares, net followers, their 5 best posts, their viewers' cities and levels, and per-post numbers. Post views count
everyone, whatever their personalised-feed consent, because owners only ever see totals. Names of profile visitors
are reciprocal: a new `visit_names` consent (off by default) shows your name to the people you visit, and only people
who show theirs see their visitors' names. Plan: `docs/plans/profile-insights-plan.md`.

## How

- The app calls `count_post_views()` (batched, at most 50 posts a call), `count_post_share()` and
  `count_profile_visit()`. Each counts once per person per item per day, never your own, and only what the caller may
  see (`private.can_see_content()`).
- Counts go into private counters (`post_views`, `post_totals`, `profile_visits`, `insights_daily`); triggers on likes,
  comments, saves and follows add to `insights_daily`. Screens read counters only, never count rows live.
- An hourly job (`private.refresh_insights_rollup()`) works out people reached and viewers' cities and levels for 7,
  30 and 90 days, only for authors seen since yesterday; groups under 5 people are never stored.
- Reading functions (`my_insights`, `my_insights_trend`, `my_top_posts`, `my_audience`, `post_insights`,
  `profile_visitors`) work only on the caller's own data. Visibility levels set by staff never appear.

## Why not

- Counting views from the `events` table: it holds only people who allow a personalised feed, so views would
  undercount badly.
- A HyperLogLog sketch for reach: the extension is not available on Supabase, so reach comes from one row per post and
  viewer. That table grows with views; the storage note in the plan says when to move old rows out.
