// Sends waiting pushes (ADR 0014). The database calls this after it queues a push, and pg_cron every minute while
// anything waits. Each run takes up to 2,000 pushes off the queue, writes them in each person's language and sends
// them through Firebase; tokens Firebase no longer knows are forgotten. A push that fails is not retried: the
// notification or message is still waiting in the app. Called with the service role key only; any other role is
// turned away. Does nothing until the FIREBASE_SERVICE_ACCOUNT secret is set. No names or text are logged.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { callerRole } from "../_shared/caller_role.ts";
import { pushContent, type QueuedPush } from "./messages.ts";
import { sendPush, type ServiceAccount } from "./fcm.ts";

const perClaim = 200;
const maxClaims = 10;
// Firebase takes many requests at once; 50 keeps one run quick without tripping its limits.
const atOnce = 50;

Deno.serve(async (request) => {
  if (callerRole(request) !== "service_role") return new Response("Forbidden", { status: 403 });
  const secret = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!secret) return Response.json({ sent: 0, error: "FIREBASE_SERVICE_ACCOUNT is not set" }, { status: 503 });
  const account = JSON.parse(secret) as ServiceAccount;
  const appUrl = Deno.env.get("PUSH_APP_URL");
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  let sent = 0;
  let failed = 0;
  const dead: string[] = [];
  try {
    for (let claim = 0; claim < maxClaims; claim++) {
      const next = await supabase.rpc("claim_pushes", { max_rows: perClaim });
      if (next.error) throw next.error;
      const pushes = next.data as QueuedPush[];
      if (pushes.length === 0) break;
      const jobs = pushes.flatMap((push) => {
        const content = pushContent(push);
        return push.tokens.map((token) => ({ token, content }));
      });
      for (let start = 0; start < jobs.length; start += atOnce) {
        const batch = jobs.slice(start, start + atOnce);
        const results = await Promise.all(batch.map((job) => sendPush(account, job.token, job.content, appUrl)));
        results.forEach((result, i) => {
          if (result === "sent") sent++;
          else if (result === "dead") dead.push(batch[i].token);
          else failed++;
        });
      }
    }
    if (dead.length > 0) {
      const forgotten = await supabase.rpc("forget_dead_push_tokens", { dead_tokens: dead });
      if (forgotten.error) throw forgotten.error;
    }
    return Response.json({ sent, failed, forgotten: dead.length });
  } catch (error) {
    return Response.json({ sent, failed, error: (error as Error).message }, { status: 500 });
  }
});
