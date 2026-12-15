-- Hindi-aware vectors (step 7, ADR 0008): content vectors now come from OpenAI's text-embedding-3-small, which reads
-- Hindi, English and Hinglish, instead of the built-in gte-small, which read English only. Same 384 numbers, so the
-- tables and the nearest-post index stay. Only post and tour text is sent, and only from the embed-content Edge
-- Function, with a key kept in the function's secrets.

-- Vectors from two models cannot be compared, so the old ones go: new posts get new vectors within minutes, and the
-- nightly job rebuilds person vectors from them.
delete from public.post_embeddings;
delete from public.tour_embeddings;
delete from public.person_vectors;

-- As before, but text in Hindi script waits for a vector too; only photo-only posts and empty tours never do.
create or replace function public.content_to_embed(max_rows integer)
returns table (subject_type text, subject_id uuid, content text)
language sql
stable
security definer
set search_path = ''
as $$
  select w.subject_type, w.subject_id, w.content
  from (
    select 'post' as subject_type, p.id as subject_id, p.body as content, p.created_at
    from public.posts p
    where p.created_at > now() - interval '3 days' and p.hidden_at is null
      and not exists (select 1 from public.post_embeddings e where e.post_id = p.id)
    union all
    select 'tour', t.id, nullif(concat_ws('. ', t.caption, t.locality), ''), t.created_at
    from public.tours t
    where t.created_at > now() - interval '3 days'
      and not exists (select 1 from public.tour_embeddings e where e.tour_id = t.id)
  ) w
  where w.content is not null
  order by w.created_at desc
  limit max_rows;
$$;

-- As before, but each vector is scaled to length 1 on the way in, so the inner product the ranking uses always ranks
-- like cosine, whatever the model returns.
create or replace function public.save_content_embeddings(rows jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.post_embeddings (post_id, embedding)
  select r.subject_id, extensions.l2_normalize(r.embedding::extensions.vector(384))
  from jsonb_to_recordset(rows) as r (subject_type text, subject_id uuid, embedding text)
  where r.subject_type = 'post' and exists (select 1 from public.posts p where p.id = r.subject_id)
  on conflict do nothing;

  insert into public.tour_embeddings (tour_id, embedding)
  select r.subject_id, extensions.l2_normalize(r.embedding::extensions.vector(384))
  from jsonb_to_recordset(rows) as r (subject_type text, subject_id uuid, embedding text)
  where r.subject_type = 'tour' and exists (select 1 from public.tours t where t.id = r.subject_id)
  on conflict do nothing;
$$;
