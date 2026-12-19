# Admin data export (decided 2026-12-19)

Admins download ProCap's data as spreadsheets (CSV) from the admin panel: **Export data** in the Manage group.

## What can be exported

| Export | One row per | Columns |
|---|---|---|
| People | person who joined in the dates | name, username, city, company, points, level, joined, last active, verified, private account, suspended, deleted; phone and email only when asked for |
| Posts | post made in the dates | author, company, kind, city, text, photos, likes, comments, views, hidden, posted |
| Boosts | boost made in the dates | post, company or person, cities, level, interests, dates, budget in rupees, status, views, reach, clicks, leads |
| Companies | company made in the dates | name, city, followers, verified, legal name, GST, RERA, staff, projects, offers, contact requests; owner name, phone and email only when asked for |
| Daily activity | India day and city | sign-ups, active people, posts, messages, boosts (totals only) |

## Rules

- Admins only (not moderators or verifiers). The database checks the role on every request.
- Dates: up to a year, not in the future, India days. 20 exports a day per admin.
- Phone numbers and emails are left out unless the admin ticks them in and writes why; only for People and
  Companies. The internal login addresses of phone accounts are never exported.
- Every request (with its reason) and every download is written to `audit_log`.
- Files stay in the private `exports` store; nothing is deleted (owner, 2026-12-11). A download link works for one
  minute.

## How it is built

- `request_export` (database) records the request and starts the `build-export` server function; pg_cron starts it
  again every minute while an export waits.
- `build-export` takes the oldest waiting export (held 3 minutes so two runs never build the same one), reads 2,000
  rows at a time in date order through `export_rows` and writes parts of up to 50,000 rows. A run stops after about
  100 seconds; the next carries on from where it stopped. Each part has its own header row and opens on its own.
- Text a spreadsheet would run as a formula (starting `=`, `+`, `-`, `@`) is written with a leading apostrophe.
