# 0026: Follow replaces connections

Date: 2027-01-02. Status: accepted.

## Context

ProCap had two links between people: Follow (one-way) and Connect (both agree). People could not tell them apart, and
the founders asked to remove connections completely. Connections also decided who sees your area on the friends map,
who you can message beyond the 5 free chats with strangers, and some of the feed's ranking.

## Decision

- Follow is the only link. Two people who follow each other are **friends** (`private.are_friends`), and friends get
  what connections had: each other's area on the friends map and unlimited chats. Following alone gives neither, so a
  stranger cannot see someone's area just by following them.
- A group adds the people who follow its admin at once, as before; everyone else gets a request to join.
- A private account is seen only by its approved followers.
- `20270102093627_follow_replaces_connections.sql` made connected people follow each other and turned each unanswered
  request into a follow, or a follow request to a private account, without notifying anyone.
- People who share their area had agreed to show it to connections only. The migration put everyone else they already
  followed on their "Hide my area from" list, so nobody appears on a map by being followed back. Location consent
  names friends from notice version 2027-01-02.
- `public.connections` keeps its rows (nothing is erased for now), closed to the app; only "Download my data" reads it.

## Consequences

- The database change and the app go out together: an older app calls functions that no longer exist.
- Unfollowing someone also takes both people off each other's friends map.
