// Signing up with a phone number (plan: docs/plans/password-and-username-plan.md). Anyone may call it, so every
// limit is kept in the database: at most 3 accounts per number; codes per number, per network address and per day
// for all of ProCap; 5 wrong tries per code.
//   {action: "send", phone}                               → sends a 6-digit code to the number
//   {action: "create", phone, code, username, password}   → makes the account; the app then signs in with `email`
// Each account gets its own internal login address, so several accounts can share one number. Codes go by SMS through
// MSG91 (_shared/msg91.ts). Until MSG91 is set up, only the test numbers in the TEST_PHONE_CODES setting get a code
// (their fixed one, with no SMS); once it is, test numbers are ignored, so a forgotten setting cannot open accounts
// in production. No numbers or codes are logged.
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2.45.4";
import { normalisePhone, readNewAccount, testPhoneCodes } from "./rules.ts";
import { msg91Setup, newCode, sendCodeSms } from "../_shared/msg91.ts";

const loginDomain = "accounts.procap.brickbytes.in";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
};

function reply(body: Record<string, unknown>, status = 200): Response {
  return Response.json(body, { status, headers: cors });
}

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
    if (body.action === "send") return await sendCode(supabase, body.phone, callerIp(request));
    if (body.action === "create") return await createAccount(supabase, body);
    return reply({ error: "bad_request" }, 400);
  } catch {
    return reply({ error: "server" }, 500);
  }
});

type Client = SupabaseClient;

/** The person's network address, as Supabase's Cloudflare front reports it, for the database's per-address limits. */
function callerIp(request: Request): string | null {
  return request.headers.get("cf-connecting-ip") ?? request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? null;
}

async function sendCode(supabase: Client, input: unknown, ip: string | null): Promise<Response> {
  const phone = normalisePhone(input);
  if (!phone) return reply({ error: "phone_invalid" }, 400);
  const sms = msg91Setup();
  const testCode = sms ? undefined : testPhoneCodes(Deno.env.get("TEST_PHONE_CODES")).get(phone);
  if (!testCode && !sms) return reply({ error: "sms_not_ready" }, 503);
  const code = testCode ?? newCode();
  // Stored (hashed) and counted first, so the limits hold even if the SMS then fails.
  const issued = await supabase.rpc("issue_phone_code", { phone, code, caller_ip: ip });
  if (issued.error) throw issued.error;
  // A number with 3 accounts gets no SMS, but the answer is the same as for any number, so strangers cannot learn
  // who is on ProCap.
  if (issued.data === "number_full") return reply({ status: "sent" });
  if (issued.data !== "ok") return reply({ error: issued.data }, 429);
  if (!testCode && !(await sendCodeSms(sms!, phone, code))) return reply({ error: "sms_failed" }, 502);
  return reply({ status: "sent" });
}

async function createAccount(supabase: Client, body: Record<string, unknown>): Promise<Response> {
  const account = readNewAccount(body);
  if ("error" in account) return reply(account, 400);
  // Checked before the code is used up, so a taken name does not cost the person their code.
  const free = await supabase.rpc("username_available", { wanted: account.username });
  if (free.error) throw free.error;
  if (!free.data) return reply({ error: "username_taken" }, 409);

  const used = await supabase.rpc("use_phone_code", { phone: account.phone, code: account.code });
  if (used.error) throw used.error;
  if (used.data !== "ok") return reply({ error: used.data }, 400);

  const id = crypto.randomUUID();
  const email = `${id}@${loginDomain}`;
  const created = await supabase.auth.admin.createUser({
    id, email, email_confirm: true, password: account.password,
  });
  if (created.error) return reply({ error: "password_invalid" }, 400);

  const finished = await supabase.rpc("finish_phone_account", {
    account: id, phone: account.phone, wanted_username: account.username,
  });
  if (finished.error || finished.data !== "ok") {
    await supabase.auth.admin.deleteUser(id);
    if (finished.error) throw finished.error;
    return reply({ error: finished.data }, 409);
  }
  return reply({ status: "created", email });
}
