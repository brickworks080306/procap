// Checks on what the app sends to email-accounts, kept apart from the server so they can be tested on their own.

/** An email address in small letters, or null if it does not look like one. */
export function readEmail(input: unknown): string | null {
  if (typeof input !== "string") return null;
  const email = input.trim().toLowerCase();
  if (email.length > 254 || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return null;
  // Accounts made by phone have internal login addresses; nobody may link one as their Gmail.
  return email.endsWith("@accounts.procap.brickbytes.in") ? null : email;
}

/** A 6-digit code, or null. */
export function readCode(input: unknown): string | null {
  const code = typeof input === "string" ? input.trim() : "";
  return /^[0-9]{6}$/.test(code) ? code : null;
}

export const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

/** Opening another account needs a sign-in with the Gmail in the last 15 minutes, so an old session on a lost phone
 * cannot be used to open the person's other accounts. */
export function signedInRecently(lastSignInAt: string | undefined, now: Date, minutes = 15): boolean {
  if (!lastSignInAt) return false;
  const at = Date.parse(lastSignInAt);
  return Number.isFinite(at) && now.getTime() - at <= minutes * 60_000 && at <= now.getTime() + 60_000;
}
