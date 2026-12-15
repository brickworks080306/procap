# Profile insights plan

Owner: Utkarsh. Decided with the user on 2026-12-15.

## Decisions

- **Everyone gets insights from level 1.**
- **Totals count everyone.** Views, people reached and shares count every person who saw or shared, whether or not
  they turned on the personalised feed. The owner sees totals only, never who viewed a post.
- **Who visited my profile, by name, both ways.** A new privacy switch, "Show my name when I visit profiles"
  (`visit_names`), off until the person turns it on, on the consent screen and in Privacy choices.
  - Switch on: your name shows on the profiles you visit, and you see the names of visitors who also have it on.
  - Switch off: you visit without your name, and you see only how many people visited, not who.
  - A visitor with the switch off is counted, and listed only as "N people visited privately".

## What people see

**Insights** button (icon plus word) on your own profile, next to Create, Share and Saved.

1. Period chips: 7 days, 30 days, 90 days.
2. Four tiles, each with the change from the period before:
   - Profile visits
   - People reached (different people who saw any of your posts)
   - Likes, comments and shares
   - Followers gained minus followers lost
3. A trend line for the tapped tile, one point per day.
4. Your best posts: top 5 published in the period, by people reached, each with views, likes, comments and shares.
5. Who sees you: top cities and level mix of the people who saw your posts. Any group under 5 people is hidden.
6. Profile visitors: names (with the reciprocal rule above), newest first, paged.

**View insights** under each of your own posts: views, people reached, likes, comments, shares, saves, and for a
boosted post the boost's views shown apart from the organic ones.

Insights never show or hint at a visibility level set by staff.

## Data (all private, read only through functions)

| Table | One row per | Written by |
|---|---|---|
| `private.post_views` | post and viewer: views, last day seen | `count_post_views(post_ids)` from the app, for everyone; one view per person per post per day; own posts not counted |
| `private.post_totals` | post: views, people reached, shares | the same function and `count_post_share(post)` |
| `private.profile_visits` | profile and visitor: visits, last visit | `count_profile_visit(profile)`; one per person per profile per day; own profile not counted |
| `private.insights_daily` | person and day: visits, views, likes, comments, shares, followers gained and lost | the functions above and triggers on likes, comments, saves and `follows`, as counters, so the screen never counts rows live |
| `private.insights_reach`, `private.insights_audience` | person and period (7, 30, 90 days): people reached; viewers per city and level (5 or more) | an hourly job, only for people whose posts were seen or shared since yesterday |

Reading: `my_insights(days)`, `my_insights_trend(days)`, `my_top_posts(days)`, `post_insights(post)`,
`profile_visitors(cursor)`. Each checks that the caller asks about themselves.

## Storage note

`post_views` keeps one row per person per post they ever saw, because people reached needs it and approximate
counting (`hll`) is not offered on Supabase. About 1 GB a year at 10,000 users; at 10 lakh users about 2 GB a day.
Before that size, move it to approximate counting or a separate store, or keep only recent months (a decision for
later, since nothing is deleted for now).

## Consent and privacy

- New PRD consent row: post and profile view totals shown to owners are part of running the app; names on profile
  visits need the `visit_names` switch, both ways.
- The privacy notice must say that post owners see view totals, and that visitor names show only with the switch.

## Tests

- Database: who can read whose insights; one view per day; own views not counted; the reciprocal name rule; the
  under-5 floor; follower changes; counters match the rows.
- App: Insights screen states (loading, empty, error, data), period switch, post insights, the new switch.
