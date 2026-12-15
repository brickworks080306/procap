# 3. Private accounts

Date: 10 Dec 2026 · Status: accepted

## Context

People asked to choose who sees their posts, and to see in Notifications who followed them and who wants to. The partners chose Instagram's model, because users already know it.

## Decisions

| Area | Decision | Why |
|---|---|---|
| Default | Accounts are public (`profiles.private_account = false`). Followers stay when an account goes private; going public approves everyone who asked | Same as Instagram; switching costs nobody their audience |
| What strangers see | Name, photo, city, company, verified tick, headline, bio and the follower counts. Not posts (and their comments and hashtags), portfolio, tours or follower lists | People can still find and ask to follow a private account |
| Who sees everything | The owner, approved followers and connections | A connection is a stronger tie than a follow, so it counts as approved |
| Where it is enforced | One function, `private.can_see_content(author)`, inside the RLS policies of `posts`, `portfolio_items` and `tours`, and in `follow_list()`, `search_everything()`, `ranked_feed()` and `ranked_tours()` | Every read path decides on the server; the app's lock screen only explains a gap the server already made |
| Following | `follow_person()` follows a public account at once and creates a `follow_requests` row for a private one. Direct inserts into `follows` are refused for private accounts unless connected. Approve with `approve_follow_request()`, decline or cancel by deleting the row | One door, so the private check cannot be skipped |
| Notifications | `new_follower` (to the person followed), `follow_requested` (to the private account) and `follow_accepted` (to the requester, instead of `new_follower` to the owner) go through `private.notify()`, so each can be turned off | Uses the existing rules: no self-notices, daily limits, repeats collapsed |
| Limits | 200 follow requests a day per person | Same as follows; strangers can trigger it |

## Known gaps, accepted

- Photos in the `post-photos` and `tours` buckets are served by public links. The links have random ids and cannot be listed, so a stranger needs the link from someone who could see it. Signed links would cost a request per photo; revisit if a leak is reported.
- Trending hashtag counts include private posts. They show only counts, never the posts.
- Stories and bytes were already followers only and are unchanged.
