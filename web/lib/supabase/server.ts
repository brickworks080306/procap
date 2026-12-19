import "server-only";
import { cache } from "react";
import { cookies } from "next/headers";
import { connection } from "next/server";
import { redirect } from "next/navigation";
import { createServerClient } from "@supabase/ssr";

export function supabaseEnv() {
  const url = process.env.SUPABASE_URL;
  const anonKey = process.env.SUPABASE_ANON_KEY;
  if (!url || !anonKey) throw new Error("SUPABASE_URL and SUPABASE_ANON_KEY must be set (see README).");
  return { url, anonKey };
}

/** The link to a file in one of the public buckets (post-photos, company-logos), which anyone with the link may open. */
export function publicFileUrl(bucket: "post-photos" | "company-logos", path: string) {
  return `${supabaseEnv().url}/storage/v1/object/public/${bucket}/${path}`;
}

/** The service key, for the few server-only steps that act as ProCap itself. It never reaches a browser. */
export function supabaseServiceKey() {
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!serviceKey) throw new Error("SUPABASE_SERVICE_ROLE_KEY must be set on the server (see README).");
  return serviceKey;
}

/** The two signed-in parts of the site. Each keeps its own session, so an admin account and a company account can be
 * signed in side by side in one browser without one signing the other out. */
export type SignInArea = "admin" | "company";

/** The session cookies of ProCap staff and company staff: unreadable by page scripts, so a script slipped into any page
 * of the site could not take a session. (Supabase's defaults suit browser clients; this site has none.) The company
 * sign-in is sent only to /company pages, so the admin panel always acts as the admin, even in a browser that is also
 * signed in to a company. */
export function staffCookieOptions(area: SignInArea) {
  return area === "company"
    ? ({ name: "sb-procap-co", httpOnly: true, secure: true, sameSite: "lax", path: "/company" } as const)
    : ({ name: "sb-procap-admin", httpOnly: true, secure: true, sameSite: "lax", path: "/" } as const);
}

/** A Supabase client acting as the signed-in staff member, whose session lives in cookies. It holds no secret key:
 * every query runs with the staff member's own rights, so the database's staff rules decide what they may do.
 * Make a new one for each request. */
export async function createStaffClient(area: SignInArea) {
  // Staff pages are per person and never prerendered (so a build needs no settings); the client also reads the clock,
  // which prerendering refuses.
  await connection();
  const { url, anonKey } = supabaseEnv();
  const cookieStore = await cookies();
  return createServerClient(url, anonKey, {
    cookieOptions: staffCookieOptions(area),
    cookies: {
      getAll: () => cookieStore.getAll(),
      setAll(cookiesToSet) {
        try {
          cookiesToSet.forEach(({ name, value, options }) => cookieStore.set(name, value, options));
        } catch {
          // Pages cannot set cookies; only server actions can. proxy.ts refreshes the session before every page.
        }
      },
    },
  });
}

/** The client for company pages and actions: the company sign-in if there is one (only on /company pages), otherwise
 * the admin panel's, which is how the admin panel shows and edits a company's pages. The database decides what either
 * may do there (an admin counts as an owner; other staff count as nobody). */
export async function createCompanyClient() {
  const company = await createStaffClient("company");
  const { data } = await company.auth.getClaims();
  return data ? company : createStaffClient("admin");
}

/** The signed-in person's client and id, for staff and company pages; anyone not signed in goes to [signInPath].
 * Cached per request, because a layout and its page both ask. */
export const signedInClient = cache(async (signInPath: "/admin/login" | "/company/login") => {
  const supabase = signInPath === "/company/login" ? await createCompanyClient() : await createStaffClient("admin");
  const { data } = await supabase.auth.getClaims();
  if (!data) redirect(signInPath);
  return { supabase, userId: data.claims.sub };
});

/** Ids from forms and links are checked against this before any request. */
export const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

/** Share codes are 8 readable letters and digits (the database's own check). Anything else is refused before any
 * request, so a made-up link costs nothing. */
export const shareCodePattern = /^[a-hj-km-np-z2-9]{8}$/;

/** The id of the live person with this profile code (shown in their share link, typed in any case), or null. */
export async function personIdByShareCode(supabase: Awaited<ReturnType<typeof createStaffClient>>, typedCode: string) {
  const shareCode = typedCode.trim().toLowerCase();
  if (!shareCodePattern.test(shareCode)) return null;
  const { data, error } = await supabase.from("profiles").select("id").eq("share_code", shareCode).maybeSingle<{ id: string }>();
  if (error) throw error;
  return data?.id ?? null;
}
