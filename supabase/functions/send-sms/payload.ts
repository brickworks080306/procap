/** The number (91 and 10 digits) and code in Auth's Send SMS hook payload, or null if they are not as expected. */
export function readHookPayload(payload: unknown): { phone: string; code: string } | null {
  const { user, sms } = (payload ?? {}) as { user?: { phone?: unknown }; sms?: { otp?: unknown } };
  const phone = typeof user?.phone === "string" ? user.phone.replace(/^\+/, "") : "";
  const code = typeof sms?.otp === "string" ? sms.otp : "";
  return /^91[6-9][0-9]{9}$/.test(phone) && /^[0-9]{6}$/.test(code) ? { phone, code } : null;
}
