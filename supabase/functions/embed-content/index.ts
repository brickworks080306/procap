// Turns the text of new posts and tours into vectors for the similar-content ranking (ADR 0007, ADR 0008) with
// OpenAI's text-embedding-3-small, which reads Hindi, English and Hinglish. Only the text is sent: no names, no ids.
// Asks the database for what still waits, embeds up to 500 texts in one request, stores them, and stops; pg_cron
// calls it again every minute while anything waits. Called with the service role key only; any other role is turned
// away. Does nothing until the OPENAI_API_KEY secret is set.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { callerRole } from "../_shared/caller_role.ts";

type Waiting = { subject_type: "post" | "tour"; subject_id: string; content: string };
type OpenAiEmbeddings = { data: { index: number; embedding: number[] }[] };

// OpenAI takes up to 2,048 texts a request; 500 posts of at most 2,000 characters stay well inside its token limit.
const maxPerCall = 500;

/** One vector per text, in the same order, sized to the 384 numbers the database stores. */
async function embed(texts: string[], apiKey: string): Promise<number[][]> {
  const response = await fetch("https://api.openai.com/v1/embeddings", {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}`, "Content-Type": "application/json" },
    body: JSON.stringify({ model: "text-embedding-3-small", input: texts, dimensions: 384 }),
  });
  // The body of a refusal can echo the request, so only the status is reported.
  if (!response.ok) throw new Error(`OpenAI refused the batch: ${response.status}`);
  const { data } = (await response.json()) as OpenAiEmbeddings;
  return data.sort((a, b) => a.index - b.index).map((item) => item.embedding);
}

Deno.serve(async (request) => {
  if (callerRole(request) !== "service_role") return new Response("Forbidden", { status: 403 });
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  // Not set up yet is a normal state, not a failure: pg_cron calls every minute, and 1,440 errors a day would bury
  // real ones.
  if (!apiKey) return Response.json({ embedded: 0, skipped: "OPENAI_API_KEY is not set" });
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  try {
    const next = await supabase.rpc("content_to_embed", { max_rows: maxPerCall });
    if (next.error) throw next.error;
    const waiting = next.data as Waiting[];
    if (waiting.length === 0) return Response.json({ embedded: 0 });
    const vectors = await embed(waiting.map((item) => item.content), apiKey);
    const rows = waiting.map((item, i) => ({
      subject_type: item.subject_type,
      subject_id: item.subject_id,
      embedding: JSON.stringify(vectors[i]),
    }));
    const saved = await supabase.rpc("save_content_embeddings", { rows });
    if (saved.error) throw saved.error;
    return Response.json({ embedded: rows.length });
  } catch (error) {
    return Response.json({ embedded: 0, error: (error as Error).message }, { status: 500 });
  }
});
