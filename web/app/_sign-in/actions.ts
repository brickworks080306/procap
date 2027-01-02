"use server";

import { headers } from "next/headers";
import { redirect } from "next/navigation";
import type { AuthError } from "@supabase/supabase-js";
import {
  createStaffClient,
  type SignInArea,
  supabaseEnv,
  supabaseServiceKey,
} from "../../lib/supabase/server";
import { messages } from "../../messages/en";

export type PasswordState = { error: string | null };

/** Where each sign-in page leads: ProCap staff to the staff panel, company staff to the company dashboard. A fixed
 * list, so a tampered request cannot send anyone elsewhere. */
export type SignInDestination = "/admin" | "/company";

const m = messages.admin;

function isRateLimited(error: AuthError) {
  return error.status === 429 || error.code === "over_request_rate_limit";
}

/** Counts a sign-in try and says whether it may go ahead (allow_staff_sign_in: 20 tries per network address in 10
 * minutes). This server calls Supabase Auth for everyone, so Auth's own per-address limits would
 * count the server, not the person. The address comes from x-forwarded-for, which Vercel sets itself; behind any
 * other host, make sure the proxy overwrites it. */
async function callerIp(): Promise<string> {
  return (
    (await headers()).get("x-forwarded-for")?.split(",")[0]?.trim() || "unknown"
  );
}

async function allowSignInTry(): Promise<boolean> {
  const { url } = supabaseEnv();
  const serviceKey = supabaseServiceKey();
  const response = await fetch(`${url}/rest/v1/rpc/allow_staff_sign_in`, {
    method: "POST",
    headers: {
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ caller_ip: await callerIp(), phone: null }),
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok)
    throw new Error(`allow_staff_sign_in failed with ${response.status}`);
  return (await response.json()) as boolean;
}

/** Signs in with a username, phone number or email and the password, like the app: login_handle finds the account
 * the password belongs to, then Supabase signs in to it. A wrong name and a wrong password give the same answer.
 * This server asks on the person's behalf, so it passes their address for login_handle's per-address limits. */
export async function signInWithPassword(
  destination: SignInDestination,
  _previous: PasswordState,
  form: FormData,
): Promise<PasswordState> {
  const identifier = String(form.get("identifier") ?? "").trim();
  const password = String(form.get("password") ?? "");
  if (!identifier || !password) return { error: m.wrongLogin };
  if (!(await allowSignInTry())) return { error: m.tooManyTries };
  const supabase = await createStaffClient(areaOf(destination));
  const found = await findLogin(identifier, password);
  if (found === "too_many_tries") return { error: m.tooManyTries };
  if (found === "failed") return { error: m.failed };
  const account = found[0];
  if (!account) return { error: m.wrongLogin };
  const { error } = account.email
    ? await supabase.auth.signInWithPassword({ email: account.email, password })
    : await supabase.auth.signInWithPassword({
        phone: `+${account.phone}`,
        password,
      });
  if (error)
    return { error: isRateLimited(error) ? m.tooManyTries : m.wrongLogin };
  redirect(destinationOrAdmin(destination));
}

type LoginHandle = { email: string | null; phone: string | null };

async function findLogin(
  identifier: string,
  password: string,
): Promise<LoginHandle[] | "too_many_tries" | "failed"> {
  const { url } = supabaseEnv();
  const serviceKey = supabaseServiceKey();
  const response = await fetch(`${url}/rest/v1/rpc/login_handle`, {
    method: "POST",
    headers: {
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ identifier, password, caller_ip: await callerIp() }),
    signal: AbortSignal.timeout(5000),
  });
  if (response.ok) return (await response.json()) as LoginHandle[];
  const error = (await response.json().catch(() => null)) as {
    message?: string;
  } | null;
  return error?.message === "too_many_tries" ? "too_many_tries" : "failed";
}

/** Starts Google sign-in: Google sends the person back to /auth/callback, which opens [destination] only for an
 * account that already exists with Google connected (see that route). */
export async function signInWithGoogle(
  destination: SignInDestination,
): Promise<void> {
  if (!(await allowSignInTry()))
    redirect(`${destinationOrAdmin(destination)}/login#too-many-tries`);
  const requestHeaders = await headers();
  const host = requestHeaders.get("host") ?? "";
  const scheme =
    host.startsWith("localhost") || host.startsWith("127.0.0.1")
      ? "http"
      : "https";
  const supabase = await createStaffClient(areaOf(destination));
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
/** Which sign-in a form signs in to: the company dashboard's or the admin panel's (see SignInArea). */
function areaOf(destination: string): SignInArea {
  return destinationOrAdmin(destination) === "/company" ? "company" : "admin";
}

function destinationOrAdmin(destination: string): SignInDestination {
  return destination === "/company" ? "/company" : "/admin";
}
