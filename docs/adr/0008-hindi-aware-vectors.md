# 8. Hindi-aware vectors

Date: 10 Dec 2026 · Status: accepted (decided with the owner) · Changes ADR 0007's model

## Context

Step 7 of the feed plan. The built-in gte-small model (ADR 0007) reads English only, so posts in Hindi script got no vector and stayed in the middle of the similar-content lift. Many associates write in Hindi or Hinglish. No model that reads Hindi runs inside Supabase's Edge Functions (gte-small is the only built-in one, and the functions are too small for a multilingual model).

## Decisions

| Area | Decision | Why |
|---|---|---|
| Model | OpenAI `text-embedding-3-small` at 384 dimensions, called by `embed-content` with the `OPENAI_API_KEY` function secret, up to 500 texts per request, every minute while any wait | Reads Hindi, English and Hinglish; $0.02 per million tokens (about ₹50 a month at launch, about ₹5,000 at 10 lakh users). 384 numbers keep the tables and index of ADR 0007 (owner's choice over Gemini, a self-hosted model, or staying English-only) |
| One model only | The migration deletes every gte-small vector; new posts get new ones within minutes and person vectors rebuild nightly | Vectors from two models cannot be compared |
| What is sent | Only the text of posts and tours, already visible to every signed-in member: no names, ids or phone numbers. OpenAI's API does not train on it by default and keeps it at most 30 days for abuse checks | Least data for the purpose. The privacy notice must name OpenAI as a processor before launch |
| Length | Vectors are scaled to length 1 when stored (`save_content_embeddings()`), so the inner product ranks like cosine whatever the model returns | No silent dependence on one model's output |
| Without the key | The function does nothing and answers 503; no vectors means the experiment's vectors arm ranks like the control | Safe until the key is set |

## Later

- At about 10 lakh users, compare the bill with a self-hosted multilingual model.
