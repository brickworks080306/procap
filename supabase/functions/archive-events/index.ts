// Moves raw events older than 90 days to the private event-archive bucket, a compressed piece at a time (see
// migration events_archive): asks the database for the next piece, gzips it, uploads it, reports it saved, and stops
// after about two minutes; pg_cron calls it again every 5 minutes while a month is unfinished. Called with the
// service role key only: the platform has already checked the token's signature, and any other role is turned away.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { callerRole } from "../_shared/caller_role.ts";

type Piece = { month: string; piece: number; path: string; last_id: number; row_count: number; lines: string };

const timeBudgetMs = 120_000;

async function gzip(text: string): Promise<Uint8Array> {
  const compressed = new Blob([text]).stream().pipeThrough(new CompressionStream("gzip"));
  return new Uint8Array(await new Response(compressed).arrayBuffer());
}

Deno.serve(async (request) => {
  if (callerRole(request) !== "service_role") return new Response("Forbidden", { status: 403 });
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey);
  const started = Date.now();
  let archived = 0;
  try {
    while (Date.now() - started < timeBudgetMs) {
      const next = await supabase.rpc("event_archive_next_piece");
      if (next.error) throw next.error;
      const piece = (next.data as Piece[])[0];
      if (!piece) break;
      // A retried piece has the same name and content, so overwriting it is safe.
      const upload = await supabase.storage
        .from("event-archive")
        .upload(piece.path, await gzip(piece.lines + "\n"), { contentType: "application/gzip", upsert: true });
      if (upload.error) throw upload.error;
      const saved = await supabase.rpc("event_archive_piece_saved", {
        month: piece.month,
        piece: piece.piece,
        last_id: piece.last_id,
      });
      if (saved.error) throw saved.error;
      archived += piece.row_count;
    }
  } catch (error) {
    return Response.json({ archived, error: (error as Error).message }, { status: 500 });
  }
  return Response.json({ archived });
});
