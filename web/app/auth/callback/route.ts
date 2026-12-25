import { NextResponse, type NextRequest } from "next/server";
import {
  createStaffClient,
  supabaseEnv,
  supabaseServiceKey,
} from "../../../lib/supabase/server";

/** Google sends staff and company staff back here after "Continue with Google". It opens the panel only for an account
 * that already has a ProCap profile (made in the app, with Google connected there or used to sign up). Any other
 * Google account is signed out and never removed: an account this sign-in just made cannot be told apart for certain
 * from one the person made in the app a moment ago (security review 2026-12-18). */
export async function GET(request: NextRequest) {
  const destination =
    request.nextUrl.searchParams.get("next") === "/company"
      ? "/company"
      : "/admin";
  const signInPage = (reason: string) =>
    NextResponse.redirect(
      new URL(`${destination}/login#${reason}`, request.url),
    );
  const code = request.nextUrl.searchParams.get("code");
  if (!code) return signInPage("failed");

  const supabase = await createStaffClient(destination === "/company" ? "company" : "admin");
  const { data, error } = await supabase.auth.exchangeCodeForSession(code);
  if (error || !data.user) return signInPage("failed");
  if (await hasProfile(data.user.id))
    return NextResponse.redirect(new URL(destination, request.url));

  // This browser only: Supabase's default would also sign the person out of the app on their phone.
  await supabase.auth.signOut({ scope: "local" });
  return signInPage("google-no-account");
}

async function hasProfile(userId: string): Promise<boolean> {
  const { url } = supabaseEnv();
  const serviceKey = supabaseServiceKey();
  const response = await fetch(
    `${url}/rest/v1/profiles?id=eq.${encodeURIComponent(userId)}&select=id`,
    {
      headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}` },
      signal: AbortSignal.timeout(5000),
    },
  );
  if (!response.ok)
    throw new Error(`profile check failed with ${response.status}`);
  return ((await response.json()) as unknown[]).length > 0;
}
