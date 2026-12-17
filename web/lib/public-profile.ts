import "server-only";
import { cacheLife } from "next/cache";
import { shareCodePattern, supabaseEnv, supabaseServiceKey } from "./supabase/server";

/** What a public profile page shows: only the fields the person agreed to show on the web. */
export type PublicProfile = {
  fullName: string;
  photoUrl: string | null;
  city: string;
  companyName: string | null;
  skills: string[];
  verified: boolean;
  shareCode: string;
};

function supabase() {
  const { url, anonKey: key } = supabaseEnv();
  return { url, headers: { apikey: key, Authorization: `Bearer ${key}`, "Content-Type": "application/json" } };
}

type PublicProfileRow = {
  full_name: string;
  avatar_path: string | null;
  city: string;
  company_name: string | null;
  skills: string[];
  verified: boolean;
  share_code: string;
};

/** The public profile behind a share code, or null when there is none, the person has not agreed to show it on the
 * web, or the account was deleted (all look the same, so a page never reveals whether a code exists). Cached for at
 * most two minutes, so turning the page off or deleting the account takes effect within two minutes. */
export async function getPublicProfile(code: string): Promise<PublicProfile | null> {
  "use cache";
  cacheLife({ stale: 60, revalidate: 60, expire: 120 });
  if (!shareCodePattern.test(code)) return null;
  const { url, headers } = supabase();
  const response = await fetch(`${url}/rest/v1/rpc/public_profile`, {
    method: "POST",
    headers,
    body: JSON.stringify({ code }),
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok) throw new Error(`public_profile failed with ${response.status}`);
  const rows = (await response.json()) as PublicProfileRow[];
  const row = rows[0];
  if (!row) return null;
  return {
    fullName: row.full_name,
    photoUrl: row.avatar_path ? await signedPhotoUrl(row.avatar_path) : null,
    city: row.city,
    companyName: row.company_name,
    skills: row.skills,
    verified: row.verified,
    shareCode: row.share_code,
  };
}

const photoPathPattern = /^[0-9a-f-]{36}\/[A-Za-z0-9_-][A-Za-z0-9._-]*$/;

/** A link to the profile photo that works for 5 minutes (a little longer than the page is cached). Visitors cannot
 * read the private photo store at all, so this server signs the one photo public_profile() named, with the service
 * key, which never leaves the server. No photo rather than a broken page. */
async function signedPhotoUrl(path: string): Promise<string | null> {
  // The service key can sign any file, so only ever sign "<person id>/<file name>" in the photo store: a ".." or extra
  // folder would reach other stores (the database refuses such paths too; this is the second lock).
  if (!photoPathPattern.test(path)) return null;
  const { url } = supabase();
  const serviceKey = supabaseServiceKey();
  const objectPath = path.split("/").map(encodeURIComponent).join("/");
  const response = await fetch(`${url}/storage/v1/object/sign/avatars/${objectPath}`, {
    method: "POST",
    headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}`, "Content-Type": "application/json" },
    body: JSON.stringify({ expiresIn: 300 }),
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok) return null;
  const { signedURL } = (await response.json()) as { signedURL: string };
  return `${url}/storage/v1${signedURL}`;
}

/** The Play Store page for ProCap; the referrer carries the share code, so a new install knows who invited them
 * (read by the app during onboarding, Task 6.4). */
export function installLink(shareCode?: string): string {
  const store = "https://play.google.com/store/apps/details?id=in.brickbytes.procap";
  return shareCode ? `${store}&referrer=${encodeURIComponent(`ref=${shareCode}`)}` : store;
}
