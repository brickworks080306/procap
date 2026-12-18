// Checks on what a visitor sends to phone-signup, kept apart from the server so they can be tested on their own.

/** An Indian mobile number as stored: 91 and 10 digits starting 6 to 9, or null if it is not one. */
export function normalisePhone(input: unknown): string | null {
  if (typeof input !== "string") return null;
  const digits = input.replace(/[\s()+-]/g, "");
  const local = digits.length === 12 && digits.startsWith("91") ? digits.slice(2) : digits;
  return /^[6-9][0-9]{9}$/.test(local) ? `91${local}` : null;
}

/** The fixed codes of test numbers, from the TEST_PHONE_CODES setting: "919999900001=123456,919999900002=123456". */
export function testPhoneCodes(setting: string | undefined): Map<string, string> {
  const codes = new Map<string, string>();
  for (const pair of (setting ?? "").split(",")) {
    const [phone, code] = pair.trim().split("=");
    if (phone && /^[0-9]{6}$/.test(code ?? "")) codes.set(phone, code);
  }
  return codes;
}

export const usernamePattern = /^(?!\.)(?!.*\.\.)(?!.*\.$)[a-z0-9._]{3,30}$/;
export const minPasswordLength = 8;
export const maxPasswordLength = 72; // bcrypt reads no further

export type NewAccount = { phone: string; code: string; username: string; password: string };

/** The new account's details if they are all well formed, or the reason they are not. */
export function readNewAccount(body: Record<string, unknown>): NewAccount | { error: string } {
  const phone = normalisePhone(body.phone);
  if (!phone) return { error: "phone_invalid" };
  const code = typeof body.code === "string" ? body.code.trim() : "";
  if (!/^[0-9]{6}$/.test(code)) return { error: "wrong_code" };
  const username = typeof body.username === "string" ? body.username.trim().toLowerCase() : "";
  if (!usernamePattern.test(username)) return { error: "username_invalid" };
  const password = typeof body.password === "string" ? body.password : "";
  if (password.length < minPasswordLength || password.length > maxPasswordLength) return { error: "password_invalid" };
  return { phone, code, username, password };
}

export type Reset = { identifier: string; code: string; password: string; username?: string };

/** The username, phone number or email a reset is for, trimmed, or null if there is none. */
export function readIdentifier(input: unknown): string | null {
  const identifier = typeof input === "string" ? input.trim() : "";
  return identifier.length > 0 && identifier.length <= 254 ? identifier : null;
}

/** A forgotten-password reset if it is well formed, or the reason it is not. [username] picks one of several
 * accounts on a number ("" for the one without a username). */
export function readReset(body: Record<string, unknown>): Reset | { error: string } {
  const identifier = readIdentifier(body.identifier);
  if (!identifier) return { error: "bad_request" };
  const code = typeof body.code === "string" ? body.code.trim() : "";
  if (!/^[0-9]{6,8}$/.test(code)) return { error: "wrong_code" };
  const password = typeof body.password === "string" ? body.password : "";
  if (password.length < minPasswordLength || password.length > maxPasswordLength) return { error: "password_invalid" };
  const username = typeof body.username === "string" ? body.username.trim().toLowerCase() : undefined;
  return username === undefined ? { identifier, code, password } : { identifier, code, password, username };
}
