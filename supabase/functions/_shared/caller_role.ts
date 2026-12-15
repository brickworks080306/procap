/** The role in the caller's token. The platform verifies the token's signature before a function runs, and its key
 * may be in either the old or the new format, so the role is what a function checks. */
export function callerRole(request: Request): string | undefined {
  const payload = request.headers.get("Authorization")?.replace(/^Bearer /, "").split(".")[1];
  if (!payload) return undefined;
  try {
    return JSON.parse(atob(payload.replace(/-/g, "+").replace(/_/g, "/"))).role;
  } catch {
    return undefined;
  }
}
