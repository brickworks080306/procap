# ProCap: where data is stored and what storage costs

As of 2026-12-11. All prices come from each provider's official pricing page, read on 2026-12-11 (sources at the end). Amounts are in ₹ at ₹88 to the US dollar; check the day's rate.

## Summary

- **Where data lives:** user details, posts, thoughts, achievements, chats and points are in a Postgres database run by Supabase. Photos and files are in Supabase Storage. Both are managed cloud services, so no servers of our own.
- **Storing the data is cheap.** Even at 10 lakh users after a year, the database and files together cost under ₹1 lakh a month.
- **Delivering photos and videos to phones is the real cost.** It is more than 90% of the storage-related bill.
- **Proposed setup:** keep the database on Supabase. Move photos and videos to Bunny (storage plus delivery network), and send small photo versions to lists and the feed. At 1 lakh users this cuts the monthly bill from about ₹4.1 lakh to about ₹1 lakh.

## Where each kind of data is stored

| Data | Stored in | Today | Proposed |
|---|---|---|---|
| User details, posts' text, thoughts, achievements, teams, likes, comments, chats, points, ads | Database (Postgres) | Supabase | Supabase (no change) |
| Activity log (views, likes, taps; used for the feed algorithm) | Database, one table per month | Supabase | Supabase; months older than 90 days moved to compressed files, nothing deleted |
| Photos (profile, posts, stories, chat, company logos) | File storage | Supabase Storage | Bunny Storage, delivered through Bunny's network |
| Videos (reels, lessons) | Video service | Not built yet | Bunny Stream |

Every table is locked down so a person sees only what they are allowed to see. Phone numbers are kept where the app cannot read them. Nothing is deleted on a timer (decision of 2026-12-11), except an account its owner asks to delete. India's DPDP Act requires that deletion.

## Prices used

| Item | Supabase (Pro plan, $25 a month) | Bunny | Cloudflare R2 (for comparison) |
|---|---|---|---|
| Database disk | 8 GB included, then $0.125 per GB a month | n/a | n/a |
| File storage | 100 GB included, then $0.0213 per GB a month | $0.01 per GB a month (one region) | $0.015 per GB a month, rising to $0.0185 from 2027 |
| Delivery to phones | 250 GB included, then $0.09 per GB ($0.03 when served from its cache) | $0.03 per GB in Asia | Free |
| Video encoding | n/a | Free on Bunny Stream | n/a |

Things to note:
- Bunny's Mumbai storage region is only "planned"; the nearest live one is Singapore. Its delivery network does serve India.
- R2 delivers for free but charges per file read and has no built-in video service. It is a good second option for photos.

## Storage cost per month, one year after reaching each size

| | 10,000 users | 1 lakh users | 10 lakh users |
|---|---|---|---|
| Database size | 64 GB | 640 GB | 6.4 TB |
| Photo and video files | 0.3 TB | 3.1 TB | 31 TB |
| **Today's setup** (all on Supabase, full-size photos) | ₹39,400 | ₹4,14,500 | ₹41,65,400 |
| **Proposed setup** (Supabase database; Bunny files and delivery; small photo versions) | ₹10,200 | ₹1,03,100 | ₹10,32,000 |

Breakdown of the proposed setup at 1 lakh users:

| Part | ₹ per month |
|---|---|
| Database disk (Supabase) | 6,900 |
| Photo and video files (Bunny Storage) | 2,700 |
| Delivering photos (Bunny, small versions) | 6,300 |
| Delivering videos (Bunny, Asia rate) | 87,100 |

Video delivery is most of the bill. Bunny's volume network charges $0.005 per GB instead of $0.03, which would bring video delivery at 1 lakh users from ₹87,100 down to about ₹14,500. Whether it reaches India fast enough needs testing.

These are storage and delivery costs only. Login texts, servers, web hosting and AI are separate.

### Assumptions (estimates, to be replaced with real measurements after launch)

- Half of all registered users open the app each day.
- Each daily user:
    - adds about 35 KB to the database a day, mostly the activity log;
    - uploads about 170 KB of files a day: a photo every few days and an occasional short video;
    - views about 40 photos a day: 300 KB each at full size (the app shrinks photos to 1,600 px today), or 40 KB as a small version;
    - watches about 3 minutes of video a day at 480p, about 22 MB.

## How the costs are kept down

1. **Small photo versions:** about a 320 px copy of each photo for the feed and lists. That's 7 to 8 times less data per photo, so faster on 4G and cheaper.
2. **Bunny for photos and videos:** delivery costs a third of Supabase's, from servers close to users.
3. **Old activity months to file storage:** after 90 days, each month is moved from the database (about $0.125 per GB) to file storage ($0.01 per GB), keeping every record.
4. **Video limits:** 480p by default, reels at most 60 seconds, and a data-saver mode on by default.

## How the app stays fast as data grows

- **In place:**
    - Every list loads 10 to 25 items at a time.
    - Every query uses an index.
    - Leaderboards and counts are prepared in the background.
    - Chats show saved messages instantly.
- **Next:**
    - Save the feed on the phone so it opens instantly.
    - Add small photo versions and the Bunny delivery network.
    - At about 1 lakh users, add a read-only copy of the database and a cache for popular feeds.

## Decisions needed

- Open a Bunny account. It's pay as you go, with a $1 monthly minimum.
- Approve building small photo versions, the saved feed and the monthly archive.

## Sources

- [Supabase pricing](https://supabase.com/pricing)
- [Supabase: disk size](https://supabase.com/docs/guides/platform/manage-your-usage/disk-size)
- [Supabase: storage size](https://supabase.com/docs/guides/platform/manage-your-usage/storage-size)
- [Supabase: egress](https://supabase.com/docs/guides/platform/manage-your-usage/egress)
- [Bunny Storage pricing](https://bunny.net/pricing/storage/)
- [Bunny CDN pricing](https://bunny.net/pricing/)
- [Bunny Stream pricing](https://bunny.net/pricing/stream/)
- [Cloudflare R2 pricing](https://developers.cloudflare.com/r2/pricing/)
