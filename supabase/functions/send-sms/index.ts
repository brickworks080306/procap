// Supabase Auth's "Send SMS" hook: Auth calls this instead of a built-in SMS provider whenever it sends a code (logging
// in with a code). It checks Auth's signature (secret SEND_SMS_HOOK_SECRET, "v1,whsec_..."), then sends the code
// through MSG91 like phone-signup does. Numbers and codes are never logged.
import { Webhook } from "https://esm.sh/standardwebhooks@1.0.0";
import { msg91Setup, sendCodeSms } from "../_shared/msg91.ts";
import { readHookPayload } from "./payload.ts";

function failed(status: number, message: string): Response {
  return Response.json({ error: { http_code: status, message } }, { status });
}

Deno.serve(async (request) => {
  const secret = Deno.env.get("SEND_SMS_HOOK_SECRET");
  const sms = msg91Setup();
  if (!secret || !sms) return failed(503, "SMS is not set up");
  const body = await request.text();
  try {
    new Webhook(secret.replace("v1,whsec_", "")).verify(body, Object.fromEntries(request.headers));
  } catch {
    return failed(401, "Bad signature");
  }
  const message = readHookPayload(JSON.parse(body));
  if (!message) return failed(400, "Not an Indian mobile number or 6-digit code");
  if (!(await sendCodeSms(sms, message.phone, message.code))) return failed(502, "MSG91 did not accept the SMS");
  return Response.json({});
});
