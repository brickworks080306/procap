# 0019: Hired associates of a company

Date: 2026-12-19. Status: accepted.

## Context

Any associate could opt in to any company's incentives and targets. Companies want only the people who work for them
to take part, and they want to see who opted in.

## Decision

- `company_associates` links a person to a company: `invited`, `applied`, `active` or `ended`.
- Both ways in: the company invites (dashboard, by profile code) and the person accepts in the app, or the person taps
  "Work with us" and the company approves.
- Everyone still sees a company's running offers. Only `active` associates can opt in (row rule on `offer_opt_ins`).
- Staff see who opted in to an offer through `offer_opt_in_people()`, newest 100.
- Leaving, removing, declining and cancelling set `ended`; rows are kept, as all ProCap data is for now.
- People who had already opted in to Aravali Homes' target were made its associates (`supabase/demo/demo_aravali_associates.sql`).

## Consequences

An associate can work for several companies at once. Company staff (owner, editor) are not associates unless added.
