# 0023: The website's server runs next to the database

Date: 2026-12-25

## Context

The live test found every admin panel and company dashboard page taking 1.5 to 3.3 seconds. The website's server
functions ran in Vercel's default region, Washington (iad1), while the Supabase database is in Sydney
(ap-southeast-2). Each page makes several database requests, and each one crossed the Pacific.

## Decision

`web/vercel.json` pins the website's server functions to Sydney (`syd1`), the Vercel region nearest the database.
The browser still reaches the site through Vercel's nearest edge (Mumbai for Jaipur), so only the hop from the edge
to the server is longer, once per page, instead of every database request.

## Consequences

- Admin, company and public profile pages should answer in well under a second instead of 2 to 3.
- If the database ever moves (for example to Mumbai, ap-south-1, nearer our users), change `regions` in
  `web/vercel.json` to the matching Vercel region (`bom1` for Mumbai) in the same change.
- The Hobby plan allows one region, which is all this needs.
