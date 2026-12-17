import { NextResponse, type NextRequest } from "next/server";
import {
  createStaffClient,
  supabaseEnv,
  supabaseServiceKey,
} from "../../../lib/supabase/server";

/** Google sends staff and company staff back here after "Continue with Google". It opens the panel only for an account
 * that already exists with Google connected (in the app's Settings). Every ProCap account has a confirmed phone (one
 * phone, one account), so a Google account without one was made by this very sign-in: it is signed out and removed,
 * because this site never creates accounts. */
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
  if (data.user.phone)
    return NextResponse.redirect(new URL(destination, request.url));

  await supabase.auth.signOut();
  await removeAccount(data.user.id);
  return signInPage("google-no-account");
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
