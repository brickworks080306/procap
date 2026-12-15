# 5. Age and gender for a new person's feed, and the raw events archive

Date: 10 Dec 2026 · Status: accepted (decided with the owner)

## Context

Step 4 of the feed plan. A new person has no likes or views yet, so "people like you" has nothing to go on. And raw events grow fastest of all data (about 60 million a day at 10 lakh users); the feed and the metrics only read the last 60 days of them.

## Decisions

| Area | Decision | Why |
|---|---|---|
| What is asked | Optional age range (18–24, 25–34, 35–44, 45–54, 55+) and gender (woman, man, other), at signup and under Privacy choices, with the reason shown. Skipping both keeps no row | DPDP: a stated purpose and only what it needs. ProCap is for adults (signup asks for 18+), so no child's data is collected |
| Where | `demographics`, read and changed only by its owner; in `export_my_data()`; removed with the account | Not on `profiles`, which other people read |
| Its only use | Until someone has similar people of their own (`similar_people`), `private.peer_picks()` gives them their group's picks: what people of the same age range and gender viewed, liked or shared in the last 7 days (`group_picks`, nightly at 02:55 by `private.refresh_group_picks()`; group names from `private.group_keys()`, the narrowest group that has picks first: both answers, then age, then gender). Someone whose similar people all withdrew the consent counts as having none. The favourite pulls +1.5, below a strong interest of the person's own | Fixes the cold start without guessing anything about anyone |
| Consent and privacy | Only with the personalised-feed consent, on both sides; groups of fewer than 5 people are never used; each person counts once per item; nobody reads the groups | No feed can hint at what one person watched |
| Archive | Once a whole month of `events` is over 90 days old, its partition is detached from `events`, archived as gzip NDJSON pieces of up to 10,000 rows in the private `event-archive` bucket (`events/YYYY-MM/part-00001.ndjson.gz`), then dropped. The `archive-events` Edge Function does the work every 5 minutes while a month is unfinished (`event_archive_next_piece()`, `event_archive_piece_saved()`, service role only) | Supabase Storage needs no new vendor (owner's choice). Small pieces keep each step short, light on memory and safe to retry |
| Archive privacy | Lines carry a code instead of the person's id: an HMAC with a key made for that month and destroyed when the month is done | Anonymous, so the archive needs no deletion when an account goes, and months cannot be linked into a history of one person |
| Safety | Detaching first freezes the month: no insert, delete or account purge can change it while it is archived, so the pieces always add up to the whole month and dropping the detached table locks nothing the app uses. Detaching waits at most 2 seconds for its brief lock on `events`, else the next run retries | No full count under a lock, no restarts, no stale files |

## Later

- At about 1 lakh users, move archiving to a worker that streams whole months, and consider Cloudflare R2 (cheaper per GB).
- Detaching briefly locks `events`; at scale switch to `detach partition concurrently` from a worker.
- `refresh_similar_people` and `refresh_group_picks` each read recent events nightly; at scale both should read one daily roll-up.

**Update 2026-12-11 (keep all data):** events are no longer archived or dropped after 90 days; the `archive-events` job is unscheduled (its functions stay, for when the owner chooses to archive). Nothing is deleted on a timer; see migration `keep_all_data`.
