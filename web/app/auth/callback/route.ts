import { NextResponse, type NextRequest } from "next/server";
import {
  createStaffClient,
  supabaseEnv,
  supabaseServiceKey,
} from "../../../lib/supabase/server";

/** Google sends staff and company staff back here after "Continue with Google". It opens the panel only for an account
 * that already has a ProCap profile (made in the app, with Google connected there or used to sign up). A Google
 * account with no profile that this very sign-in just made is signed out and removed, because this site never
 * creates accounts; one made in the app that has not finished setup is only signed out. */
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

  const supabase = await createStaffClient();
  const { data, error } = await supabase.auth.exchangeCodeForSession(code);
  if (error || !data.user) return signInPage("failed");
  if (await hasProfile(data.user.id))
    return NextResponse.redirect(new URL(destination, request.url));

  await supabase.auth.signOut();
  const madeJustNow = Date.now() - Date.parse(data.user.created_at) < 60_000;
  if (madeJustNow) await removeAccount(data.user.id);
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
  if (!response.ok) throw new Error(`profile check failed with ${response.status}`);
  return ((await response.json()) as unknown[]).length > 0;
}

async function removeAccount(userId: string) {
  const { url } = supabaseEnv();
  const serviceKey = supabaseServiceKey();
  await fetch(`${url}/auth/v1/admin/users/${encodeURIComponent(userId)}`, {
    method: "DELETE",
    headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}` },
    signal: AbortSignal.timeout(5000),
  });
}
