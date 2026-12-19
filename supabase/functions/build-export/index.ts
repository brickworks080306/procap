// Builds admin data exports (docs/plans/admin-data-export.md). The database calls this when an admin asks for an
// export, and pg_cron every minute while one waits. Each run takes the oldest waiting export, reads its rows page by
// page in date order and writes them as CSV parts of up to 50,000 rows to the private `exports` store; a run stops
// after about 100 seconds and the next one carries on where it left off. Called with the service role key only. No
// rows are logged.
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2.45.4";
import { callerRole } from "../_shared/caller_role.ts";
import { columnsOf, csvLine } from "./csv.ts";

const pageRows = 2000;
const partRows = 50_000;
const runMillis = 100_000;

type Export = { id: string; dataset: string; include_contacts: boolean; next_after: string | null; parts: number };
type Row = { next_after: string; row_data: Record<string, unknown> };

Deno.serve(async (request) => {
  if (callerRole(request) !== "service_role") return new Response("Forbidden", { status: 403 });
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const started = Date.now();
  let parts = 0;
  while (Date.now() - started < runMillis) {
    const claimed = await supabase.rpc("claim_export");
    if (claimed.error) return Response.json({ parts, error: "claim" }, { status: 500 });
    const job = (claimed.data as Export[])[0];
    if (!job) break;
    try {
      parts += await build(supabase, job, started);
    } catch {
      await supabase.rpc("fail_export", { export_id: job.id });
    }
  }
  return Response.json({ parts });
});

/** Writes parts of [job] until it is done or the run's time is up; returns how many parts were written. */
async function build(supabase: SupabaseClient, job: Export, started: number): Promise<number> {
  let after = job.next_after;
  let part = job.parts;
  let written = 0;
  while (Date.now() - started < runMillis) {
    let lines = "";
    let columns: string[] | null = null;
    let rows = 0;
    let done = false;
    while (rows < partRows) {
      const page = await supabase.rpc("export_rows", { export_id: job.id, after, max_rows: pageRows });
      if (page.error) throw page.error;
      const found = page.data as Row[];
      for (const row of found) {
        columns ??= columnsOf(row.row_data, job.include_contacts);
        lines += csvLine(columns.map((column) => row.row_data[column]));
      }
      rows += found.length;
      if (found.length > 0) after = found[found.length - 1].next_after;
      // Activity sends a week of days per call, so only an empty page means the end.
      if (found.length === 0 || (job.dataset !== "activity" && found.length < pageRows)) {
        done = true;
        break;
      }
      if (Date.now() - started >= runMillis) break;
    }
    // An export with no rows still gets one part, so the admin sees it finished.
    if (rows > 0 || part === 0) {
      part += 1;
      const header = columns ? csvLine(columns) : "";
      const file = new Blob(["﻿" + header + lines], { type: "text/csv" });
      const upload = await supabase.storage.from("exports").upload(`${job.id}/part-${part}.csv`, file, { upsert: true });
      if (upload.error) throw upload.error;
      const saved = await supabase.rpc("save_export_part", {
        export_id: job.id, part, part_rows: rows, next_after: after, done,
      });
      if (saved.error) throw saved.error;
      written += 1;
    } else if (done) {
      const saved = await supabase.rpc("save_export_part", {
        export_id: job.id, part, part_rows: 0, next_after: after, done: true,
      });
      if (saved.error) throw saved.error;
    }
    if (done) break;
  }
  return written;
}
