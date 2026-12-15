# 7. Similar content with vectors

Date: 10 Dec 2026 · Status: accepted (decided with the owner); the model changed in ADR 0008

## Context

Step 6 of the feed plan. The ranking matches people and posts by tags (author, locality, hashtags, property type, price band). Two posts about the same thing in different words share no tag, so a person who loves "villas in Jagatpura" never meets "independent house near Jagatpura" unless its tags happen to line up. Vectors compare meaning, not words.

## Decisions

| Area | Decision | Why |
|---|---|---|
| Content vectors | The `embed-content` Edge Function turns the text of new posts and tours (up to 3 days old) into 384-number vectors with Supabase's built-in gte-small model, 10 texts a call, every minute while any wait (`content_to_embed()`, `save_content_embeddings()`, service role only; scheduled through `private.call_edge_function()`, which every job that runs an Edge Function now shares). Kept 60 days | Free and inside Supabase: no outside AI service sees the posts. A call gets about 2 seconds of CPU, so calls are small and save as they go |
| What is skipped | Text in Hindi script (gte-small knows English only) and photo-only posts get no vector; in the ranking they count as the middle, neither lifted nor pushed down | Never a penalty for writing in Hindi or posting photos |
| Person vectors | Nightly, each person who allows the personalised feed gets the weighted average of the vectors of what they viewed (1), liked (3) or shared (5) in the last 30 days (`private.refresh_person_vectors()`, `person_vectors`). Rebuilt from scratch, so a withdrawn consent or a deleted account leaves nothing the next night. Nobody reads them | The same weights and consent rule as the group picks (ADR 0005) |
| Ranking | In the `similar_content` experiment's vectors arm, `ranked_feed()` adds the 40 posts from the last 14 days nearest the person (HNSW index, inner product, iterative scan) to the candidates, and both rankings lift each candidate by up to +2 by its closeness rank among the candidates. The control arm ranks exactly as before | A rank, not a raw similarity, because gte-small's similarities sit in a narrow band. The Experiments page shows whether it keeps people coming back before everyone gets it |

## Later

- "People like you" still comes from overlapping engagement (`similar_people`). Once the experiment shows the person vectors help, nearest person vectors can feed `similar_people` too.
- 10 texts a minute is about 14,000 a day. Past that, run embedding in a worker, or embed several texts per model call.
- A model that understands Hindi, when Supabase or a cheap provider offers one.
- `refresh_person_vectors()` rewrites every vector nightly (about 1.5 GB at 10 lakh people). At scale, rebuild only people with new activity and delete only those who left.
- A text the model always fails on is tried again each minute until it is 3 days old.
- `ranked_feed()` and `ranked_tours()` are copied whole into each migration that changes them; a third shared signal should become its own function both join.

**Update 2026-12-11 (keep all data):** content vectors are kept past 60 days. Nothing is deleted on a timer; see migration `keep_all_data`.
