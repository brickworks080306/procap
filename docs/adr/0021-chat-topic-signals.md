# 0021: Chat topic signals with word rules, for the person's own Home feed

Date: 2026-12-21. Status: accepted.

## Context

The PRD promises "automated topic signals" from chats, only for people who turn on the chat-analysis consent, with no
human reading and nothing shared with companies. It did not say what the topics are for or how they are found.

## Decision

- **Use:** a person's chat topics raise matching posts and tours in their own Home feed, like their views do (decided
  by Utkarsh, 2026-12-21). They need the personalised-feed consent as well.
- **How:** the same word rules that read posts: localities named in posts and tours in the last 90 days (whole words),
  property type and price band ("45 lakh", "1.2 cr", Hindi too). No AI, so it is free and chat text never leaves the
  database. An AI model can replace the rules later if they miss too much.
- **Only the person's own messages** are read for them; what others send them is not.
- **Stored:** `private.chat_topics`, one row per person, day and tag with a count; never chat text. Nobody in the app
  or on the staff panel can read it; it is in the person's data export. The hourly `private.tag_chat_topics()` job
  reads messages since its last run, starting at deployment (older chats are never analysed). Rows over 60 days are
  deleted; turning the consent off deletes the person's rows at once.
- **Weight:** a mention counts +2, at most 3 a day per tag, fading by half every 14 days.

## Consequences

- Topics phrased without these words are missed; that is the price of not sending chats to an AI company.
- The job checks every consenting sender's new messages against the list of localities; at large scale it may need a
  locality lookup table instead of a match per name.
- The consent wording and this use need the lawyer's review before launch (docs/intent/procap.md).
