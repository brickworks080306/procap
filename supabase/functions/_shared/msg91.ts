// Sends a 6-digit code by SMS through MSG91's Flow API, with ProCap's DLT-approved code template (the template's
// variable must be named `otp`, e.g. "##otp## is your ProCap code"). Needs the secrets MSG91_AUTH_KEY and
// MSG91_OTP_TEMPLATE_ID; without them nothing is sent. Numbers and codes are never logged.

export type Msg91Setup = { authKey: string; templateId: string };

/** The MSG91 settings, or null when SMS is not set up yet. */
export function msg91Setup(): Msg91Setup | null {
  const authKey = Deno.env.get("MSG91_AUTH_KEY");
  const templateId = Deno.env.get("MSG91_OTP_TEMPLATE_ID");
  return authKey && templateId ? { authKey, templateId } : null;
}

/** The Flow API request for one code to [phone] (91 and 10 digits). */
export function codeSmsRequest(setup: Msg91Setup, phone: string, code: string): Request {
  return new Request("https://control.msg91.com/api/v5/flow", {
    method: "POST",
    headers: { authkey: setup.authKey, "content-type": "application/json", accept: "application/json" },
    body: JSON.stringify({ template_id: setup.templateId, short_url: "0", recipients: [{ mobiles: phone, otp: code }] }),
  });
}

/** Sends the code; true when MSG91 accepted it. */
export async function sendCodeSms(setup: Msg91Setup, phone: string, code: string): Promise<boolean> {
  try {
    const response = await fetch(codeSmsRequest(setup, phone, code), { signal: AbortSignal.timeout(10_000) });
    if (!response.ok) return false;
    const body = (await response.json()) as { type?: string };
    return body.type === "success";
  } catch {
    return false;
  }
}

/** A random 6-digit code, every value equally likely. */
export function newCode(): string {
  const limit = 4_294_000_000; // a multiple of 1,000,000 below 2^32, so no code is more likely than another
  const value = new Uint32Array(1);
  do crypto.getRandomValues(value); while (value[0] >= limit);
  return String(value[0] % 1_000_000).padStart(6, "0");
}
