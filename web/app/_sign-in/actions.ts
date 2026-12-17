"use server";

import { headers } from "next/headers";
import { redirect } from "next/navigation";
import type { AuthError } from "@supabase/supabase-js";
import {
  createStaffClient,
  supabaseEnv,
  supabaseServiceKey,
} from "../../lib/supabase/server";
import { messages } from "../../messages/en";

export type SignInState = { phone: string | null; error: string | null };

/** Where each sign-in page leads: ProCap staff to the staff panel, company staff to the company dashboard. A fixed
 * list, so a tampered request cannot send anyone elsewhere. */
export type SignInDestination = "/admin" | "/company";

const m = messages.admin;

/** An Indian mobile number in E.164 form (+91 and 10 digits), or null. Same rule as the app's phone_number.dart. */
function toIndianMobile(typed: string): string | null {
  let digits = typed.replace(/\D/g, "");
  if (digits.length > 10 && digits.startsWith("91")) digits = digits.slice(2);
  if (digits.length > 10 && digits.startsWith("0")) digits = digits.slice(1);
  return /^[6-9]\d{9}$/.test(digits) ? `+91${digits}` : null;
}

function isRateLimited(error: AuthError) {
  return error.status === 429 || error.code === "over_request_rate_limit";
}

/** Counts a sign-in try and says whether it may go ahead (allow_staff_sign_in: 20 tries per network address and 10
 * per phone in 10 minutes). This server calls Supabase Auth for everyone, so Auth's own per-address limits would
 * count the server, not the person. The address comes from x-forwarded-for, which Vercel sets itself; behind any
 * other host, make sure the proxy overwrites it. */
async function allowSignInTry(phone: string | null): Promise<boolean> {
  const callerIp =
    (await headers()).get("x-forwarded-for")?.split(",")[0]?.trim() ||
    "unknown";
  const { url } = supabaseEnv();
  const serviceKey = supabaseServiceKey();
  const response = await fetch(`${url}/rest/v1/rpc/allow_staff_sign_in`, {
    method: "POST",
    headers: {
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ caller_ip: callerIp, phone }),
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok)
    throw new Error(`allow_staff_sign_in failed with ${response.status}`);
  return (await response.json()) as boolean;
}

export async function sendCode(
  _previous: SignInState,
  form: FormData,
): Promise<SignInState> {
  const phone = toIndianMobile(String(form.get("phone") ?? ""));
  if (!phone) return { phone: null, error: m.phoneInvalid };
  if (!(await allowSignInTry(phone)))
    return { phone: null, error: m.tooManyTries };
  const supabase = await createStaffClient();
  // Staff sign in to an account they already have; this page never creates one.
  const { error } = await supabase.auth.signInWithOtp({
    phone,
    options: { shouldCreateUser: false },
  });
  // A number with no account, and a number asked for again within a minute (only numbers with an account get that
  // answer), move on to the code step like any other, so the page never tells a stranger whether a number is on
  // ProCap. The code simply does not arrive, or the one already sent still works.
  const sameAsSuccess = [
    "otp_disabled",
    "signup_disabled",
    "over_sms_send_rate_limit",
  ];
  if (error && !sameAsSuccess.includes(error.code ?? "")) {
    return {
      phone: null,
      error: isRateLimited(error) ? m.tooManyTries : m.failed,
    };
  }
  return { phone, error: null };
}

export async function verifyCode(
  destination: SignInDestination,
  previous: SignInState,
  form: FormData,
): Promise<SignInState> {
  const phone = toIndianMobile(previous.phone ?? "");
  const code = String(form.get("code") ?? "").replace(/\D/g, "");
  if (!phone) return { phone: null, error: m.phoneInvalid };
  if (code.length !== 6) return { phone, error: m.codeInvalid };
  if (!(await allowSignInTry(phone))) return { phone, error: m.tooManyTries };
  const supabase = await createStaffClient();
  const { error } = await supabase.auth.verifyOtp({
    phone,
    token: code,
    type: "sms",
  });
  if (error)
    return {
      phone,
      error: isRateLimited(error) ? m.tooManyTries : m.codeInvalid,
    };
  redirect(destinationOrAdmin(destination));
}

/** Starts Google sign-in: Google sends the person back to /auth/callback, which opens [destination] only for an
 * account that already exists with Google connected (see that route). */
export async function signInWithGoogle(
  destination: SignInDestination,
): Promise<void> {
  if (!(await allowSignInTry(null)))
    redirect(`${destinationOrAdmin(destination)}/login#too-many-tries`);
  const requestHeaders = await headers();
  const host = requestHeaders.get("host") ?? "";
  const scheme =
    host.startsWith("localhost") || host.startsWith("127.0.0.1")
      ? "http"
      : "https";
  const supabase = await createStaffClient();
  const { data, error } = await supabase.auth.signInWithOAuth({
    provider: "google",
    options: {
      redirectTo: `${scheme}://${host}/auth/callback?next=${destinationOrAdmin(destination)}`,
    },
  });
  if (error || !data.url)
    redirect(`${destinationOrAdmin(destination)}/login#failed`);
  redirect(data.url);
}

// A fixed list, so a tampered request cannot send anyone elsewhere.
function destinationOrAdmin(destination: string): SignInDestination {
  return destination === "/company" ? "/company" : "/admin";
}
