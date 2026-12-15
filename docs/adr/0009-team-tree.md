# 9. Team tree on the profile

Date: 10 Dec 2026 · Status: accepted (asked for by the owner)

## Context

The owner asked for a Team section on the profile: a tree showing who a person works under and who works under them. Each person chooses who sees it: only themselves, their followers, or everyone. Real estate teams work this way: a leader brings in associates, who bring in their own. The PRD's teams (join many, team leaderboard) are a different, later feature. This tree is the "who brought whom" line.

## Decisions

| Area | Decision | Why |
|---|---|---|
| Shape | `team_links` (leader, member, `accepted_at`); at most one leader per person (a partial unique index), any number of members | A tree, not a graph: "who am I under" has one answer |
| Consent to be claimed | A leader invites with `invite_to_team()`, and the person accepts with `accept_team_invite()`; nobody writes links directly. Either side deletes a link or an invite at any time | Nobody can show someone as theirs without that person agreeing, and anyone can leave |
| Loops | Accepting walks up the new leader's chain and refuses (`team_loop`) if the person is already above them. Accepts run one at a time under an advisory lock | Two accepts at once cannot close a loop that neither sees alone |
| Rank | Inviting needs Silver (level 3, "Create a team" in the PRD ladder; refused with `silver_needed`); joining needs Bronze (level 2, "Join teams"; `level_too_low`) | The PRD unlocks, without inventing new ones |
| Moving | Accepting another leader's invite leaves the old leader and drops other waiting invites | One step, like changing jobs, with no "leave first" chore |
| Who sees | `team_settings.visibility`, written only through `set_team_visibility()`: `only_me`, `followers` (the default) or `everyone`. A link shows to its two people, and to others only when both people's choices allow it (`private.can_see_team()` in the read rule) | The tree stops wherever someone keeps their team private, so a leader with an "everyone" setting cannot reveal a member who chose "only me" |
| Reading | `team_leaders()` (up to 20 levels, top down) and `team_members()` (20 at a time, newest first, saying whether a visible team continues under each) run as the reader, so the read rule decides what they return | One rule for every way of reading the tree |
| Limits | 50 invites a day (`private.enforce_action_limit()`, counted in `private.action_log`, which nobody can delete from, so taking invites back does not reset the count; found in the security review, which found and fixed the same hole in follows, follow requests and connection requests); an invite notifies the person (`team_invite`) and joining notifies the leader (`team_joined`) | A stranger can trigger invites, so they are rate-limited |
| App | A fourth folder tab, Team, on your own profile: invites (Accept or Decline), "Who sees my team", the chain of leaders straight down to you, then your members, each team opening in place. Leave and Remove are undone with Undo. Someone else's profile shows their tree and Add to team | Familiar tree arrows; the chain runs straight down so a long one fits a small phone |

## Later

- Team points and leaderboards (the PRD's teams) can read the same links once they are built.
