import { NextResponse, type NextRequest } from "next/server";
import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { staffCookieOptions, supabaseEnv, type SignInArea } from "./lib/supabase/server";

/** Refreshes the sign-in before each staff and company page, because pages themselves cannot write the new cookies.
 * Company pages may also use the admin panel's sign-in (createCompanyClient), so both are refreshed there. */
export async function proxy(request: NextRequest) {
  const { url, anonKey } = supabaseEnv();
  const newCookies: { name: string; value: string; options: CookieOptions }[] = [];
  const newHeaders: Record<string, string> = {};
  const areas: SignInArea[] = request.nextUrl.pathname.startsWith("/company") ? ["company", "admin"] : ["admin"];
  for (const area of areas) {
    const supabase = createServerClient(url, anonKey, {
      cookieOptions: staffCookieOptions(area),
      cookies: {
        getAll: () => request.cookies.getAll(),
        setAll(cookiesToSet, headers) {
          cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
          newCookies.push(...cookiesToSet);
          Object.assign(newHeaders, headers);
        },
      },
    });
    await supabase.auth.getClaims();
  }
  const response = NextResponse.next({ request });
  newCookies.forEach(({ name, value, options }) => response.cookies.set(name, value, options));
  // Keeps a refreshed session out of shared caches.
  Object.entries(newHeaders).forEach(([key, value]) => response.headers.set(key, value));
  return response;
}

export const config = { matcher: ["/admin/:path*", "/company/:path*"] };
