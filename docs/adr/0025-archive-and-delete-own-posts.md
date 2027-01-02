# 0025: Archive and delete your own posts

Date: 2027-01-02. Status: accepted.

## Context

People could edit their own posts but not archive or delete them, and the full-screen view of a post opened from a
profile had no "⋯" menu at all. The founders want Instagram's behaviour, and nothing erased from the database for now.

## Decision

- Your own post's "⋯" (on any list and in the full-screen view) offers Edit, Archive and Delete. Archive and Delete
  take the post off the screen at once with Undo, and reach the server only once the Undo bar has gone.
- Settings → Archive lists your archived posts; each one's "⋯" offers Show on profile and Delete.
- Both reuse the post's moderation hidden state with the reasons `archived` and `deleted`, through
  `archive_my_post`, `delete_my_post`, `restore_my_post` and `my_archived_posts`
  (`20270102071357_own_post_archive_and_delete.sql`). Every feed, grid, search and count already skips hidden posts,
  so none of them changed, and the rows stay in the database.
- A post held or removed by moderators cannot be archived, deleted or brought back by its author; a moderator
  releasing a report does not bring back a post its author archived or deleted.

## Consequences

- Points earned by a post stay when it is archived or deleted (only a moderator's removal takes them back); the daily
  points cap keeps posting and deleting from paying off.
- Erasing deleted posts for good, if ever wanted, is one background job over `hidden_reason = 'deleted'`.
