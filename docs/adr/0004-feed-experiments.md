# 4. Feed experiments and metrics

Date: 10 Dec 2026 · Status: accepted

## Context

The feed's ranking keeps changing (interest first, people like you, exploration). Each change should be judged on what people do, not on guesses, before everyone gets it.

## Decisions

| Area | Decision | Why |
|---|---|---|
| Who gets which arm | `private.experiment_arm(person, key)`: a hash of the key and the person's id picks one of the experiment's arms | Same arm for the whole run, an even split, and no assignments table growing with every person |
| Where experiments live | `experiments` (key, description, arms with the control first, start, end). Started and ended with SQL by the team for now; admins read them | A handful a year; a form can come when non-engineers run them |
| How the ranking uses them | The function that owns a weight reads the arm, as `private.explore_pick()` does for `explore_rate`. `experiment_arm` and `explore_pick` are plain SQL (no security definer, no search_path setting) so Postgres inlines them into the ranking: measured, 2,000 calls cost 12 ms more than before instead of 200 ms | The change stays next to the weight it changes, within the 300 ms budget |
| What is measured | Per day and arm, and for everyone: people, posts seen, engagements (likes, saves, comments, shares), "Not interested", minutes in the feed and tours, back the next day, back within 7 days | The numbers the plan named: time spent, engagement, return rates, "Not interested" rate |
| How | `private.refresh_feed_metrics()` nightly at 02:40 rewrites the last 9 days into `feed_metrics_daily`, read on the web panel's Experiments page (admins) | Never counted live; a day's 7-day return is final a week later |
| Privacy | Only people who allowed the personalised feed have events, so only they are counted. The roll-up never stores a group of fewer than 5 people (a check on the table) | DPDP purpose limits; no number points at one person, whoever reads the table |

## Running an experiment

1. Put the change behind `private.experiment_arm(person, '<key>')` in the ranking function, control first.
2. `insert into public.experiments (key, description, arms) values ('<key>', '<what changes>', '{control,<name>}');`
3. Compare the arms on the Experiments page after at least two weeks.
4. End it with `update public.experiments set ended_at = now() where key = '<key>';`, then make the winner the code for everyone.

## Later

If more experiments read arms inside the ranking, work out each arm once at the top of `ranked_feed()` and pass it down, instead of once per candidate.


At 10 lakh people the nightly roll-up reads a lot of events. When it gets slow it moves to the read replica, and raw events older than 90 days move to archive storage (see the data list).
