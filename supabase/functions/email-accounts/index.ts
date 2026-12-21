// Several ProCap accounts per Gmail (ADR 0020). The signed-in person calls it:
//   {action: "send", email}           → sends a 6-digit code to the Gmail, to link it to this account
//   {action: "confirm", email, code}  → checks the code and links the Gmail (at most 3 accounts per Gmail)
//   {action: "switch", account}       → after signing in with the Gmail (Google or an email code) in the last 15
//                                       minutes, opens another account on it: answers a one-time `token_hash` that
//                                       the app trades for that account's session
// Codes are Supabase's own email codes (sent with Supabase's mail settings). Every limit is kept in the database.
// No emails or codes are logged.
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2.45.4";
import { readCode, readEmail, signedInRecently, uuidPattern } from "./rules.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
};

function reply(body: Record<string, unknown>, status = 200): Response {
  return Response.json(body, { status, headers: cors });
}

type Caller = { id: string; lastSignInAt?: string };

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return reply({ error: "method" }, 405);
  let body: Record<string, unknown>;
  try {
    body = await request.json();
  } catch {
    return reply({ error: "bad_request" }, 400);
  }
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  try {
    const token = request.headers.get("authorization")?.replace(/^Bearer /, "") ?? "";
    const { data, error } = await supabase.auth.getUser(token);
    if (error || !data.user) return reply({ error: "not_signed_in" }, 401);
    const caller: Caller = { id: data.user.id, lastSignInAt: data.user.last_sign_in_at };
    if (body.action === "send") return await sendCode(supabase, caller, body);
    if (body.action === "confirm") return await confirmCode(supabase, caller, body);
    if (body.action === "switch") return await openAccount(supabase, caller, body);
    return reply({ error: "bad_request" }, 400);
  } catch {
    return reply({ error: "server" }, 500);
  }
});

async function allowed(supabase: SupabaseClient, key: string, most: number, since: string): Promise<boolean> {
  const { data, error } = await supabase.rpc("count_email_try", { key, most, since });
  if (error) throw error;
  return data === true;
}

/** Supabase's own email codes, through a client that keeps no session. */
function emailAuth() {
  return createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    auth: { persistSession: false, autoRefreshToken: false },
  }).auth;
}

async function sendCode(supabase: SupabaseClient, caller: Caller, body: Record<string, unknown>): Promise<Response> {
  const email = readEmail(body.email);
  if (!email) return reply({ error: "email_invalid" }, 400);
  if (!(await allowed(supabase, `send:${caller.id}`, 5, "1 hour")) || !(await allowed(supabase, `send-to:${email}`, 5, "1 hour"))) {
    return reply({ error: "too_many_codes" }, 429);
  }
  // Supabase sends codes only to a sign-in account with that email, so a Gmail nobody holds yet gets one, with no
  // password and no profile. Signing in with that Gmail later opens it, like any new account.
  const holder = await supabase.rpc("email_holder", { address: email });
  if (holder.error) throw holder.error;
  if (!holder.data) {
    const created = await supabase.auth.admin.createUser({ email, email_confirm: false });
    if (created.error) return reply({ error: "email_failed" }, 502);
  }
  const { error } = await emailAuth().signInWithOtp({ email, options: { shouldCreateUser: false } });
  if (error) return reply({ error: error.status === 429 ? "too_many_codes" : "email_failed" }, error.status === 429 ? 429 : 502);
  return reply({ status: "sent" });
}

async function confirmCode(supabase: SupabaseClient, caller: Caller, body: Record<string, unknown>): Promise<Response> {
  const email = readEmail(body.email);
  const code = readCode(body.code);
  if (!email || !code) return reply({ error: "wrong_code" }, 400);
  if (!(await allowed(supabase, `confirm:${caller.id}`, 10, "15 minutes")) || !(await allowed(supabase, `confirm-to:${email}`, 10, "15 minutes"))) {
    return reply({ error: "too_many_tries" }, 429);
  }
  const checked = await emailAuth().verifyOtp({ email, token: code, type: "email" });
  if (checked.error || !checked.data.session) return reply({ error: "wrong_code" }, 400);
  // The code opened a session for the Gmail's holder only to prove the Gmail; it is ended at once.
  await supabase.auth.admin.signOut(checked.data.session.access_token, "local");
  const linked = await supabase.rpc("link_account_email", { account: caller.id, address: email });
  if (linked.error) throw linked.error;
  if (linked.data !== "ok") return reply({ error: linked.data }, 409);
  return reply({ status: "linked" });
}

async function openAccount(supabase: SupabaseClient, caller: Caller, body: Record<string, unknown>): Promise<Response> {
  const account = typeof body.account === "string" ? body.account : "";
  if (!uuidPattern.test(account)) return reply({ error: "bad_request" }, 400);
  if (!signedInRecently(caller.lastSignInAt, new Date())) return reply({ error: "sign_in_again" }, 403);
  if (!(await allowed(supabase, `switch:${caller.id}`, 20, "1 hour"))) return reply({ error: "too_many_tries" }, 429);
  const accounts = await supabase.rpc("email_accounts_for", { person: caller.id });
  if (accounts.error) throw accounts.error;
  if (!(accounts.data as { user_id: string }[]).some((row) => row.user_id === account)) {
    return reply({ error: "not_allowed" }, 403);
  }
  const target = await supabase.auth.admin.getUserById(account);
  const email = target.data.user?.email;
  if (target.error || !email) return reply({ error: "not_allowed" }, 403);
  const link = await supabase.auth.admin.generateLink({ type: "magiclink", email });
  if (link.error) throw link.error;
  return reply({ token_hash: link.data.properties.hashed_token });
}
