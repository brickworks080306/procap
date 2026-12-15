# 6. Tap heatmaps

Date: 10 Dec 2026 · Status: accepted (decided with the owner)

## Context

Step 5 of the feed plan. Many associates are not very literate, and the plans ask that anything they get stuck on is fixed. Watching a few people try each screen catches a lot, but not what thousands of people miss every day. A heatmap of where people tap shows buttons nobody finds and places people tap that do nothing.

## Decisions

| Area | Decision | Why |
|---|---|---|
| What is recorded | Tap heatmaps only: the screen's route pattern (`/home/people/:userId`, never the filled-in address), where the tap landed as a fraction of the screen, and the time. No text, no images, no screen recording | The least that answers "what do people miss" (owner's choice) |
| Who | About 1 in 10 sessions (`tapsSampledProvider`, decided again at each sign-in), only for people who allow a personalised feed under the 2026-12-10 notice, the first that mentions taps. Someone who agreed to an earlier notice is not recorded until they choose again | Under the existing switch (owner's choice); DPDP needs the notice before the consent |
| How it travels | `TapRecorder` around every screen queues taps (a finger lifted where it touched down; scrolls and swipes are skipped) in the same batching logger as `events` (`EventLogger`, 50 a batch, every 30 seconds and when the app goes to the background, consent and notice version asked before each batch) into `screen_taps`, which nobody can read back. 600 taps per 10 minutes per person, then `rate_limited` | Reuses the logger; nothing waits on the network |
| Keeping it | Raw taps live about an hour: `private.roll_up_screen_taps()` (hourly at :07) moves taps older than 10 minutes into `tap_heatmap`, per screen, day and cell of a 20 × 40 grid, in one statement so no tap is counted twice; days older than 30 are deleted | The heatmap holds no person; 30 days (owner's choice) |
| Reading it | The web panel's Heatmaps page (admins only), through `tap_heatmap_screens()` and `tap_heatmap_cells()`, which run as the caller, so row-level security leaves anyone else with nothing | Precomputed counts, at most 800 cells a screen |

## Later

- A dialog or sheet opened without the router is recorded under the screen beneath it. Give them routes if their heatmaps are wanted.
- `tap_heatmap` is at most about 60 screens × 30 days × 800 cells; `tap_heatmap_screens()` adds it up live, which is fine for one admin page. Precompute it if the page gets slow.
- The rate-limit trigger counts once per tap. If inserts into `screen_taps` get heavy, give `private.enforce_rate_limit()` a statement-level form that counts once per batch.

**Update 2026-12-11 (keep all data):** counted taps are marked (`rolled_up_at`) instead of deleted, and heatmap days are kept; the admin page still reads the last 30 days. Nothing is deleted on a timer; see migration `keep_all_data`.
