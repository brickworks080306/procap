import "server-only";

/** Sends one email through Resend. Returns false when no email service is set up yet (RESEND_API_KEY and RESEND_FROM
 * unset), so the caller can say the email was not sent; throws if Resend refuses it. */
export async function sendEmail(to: string, subject: string, text: string): Promise<boolean> {
  const apiKey = process.env.RESEND_API_KEY;
  const from = process.env.RESEND_FROM;
  if (!apiKey || !from) return false;
  const response = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from, to: [to], subject, text }),
  });
  if (!response.ok) throw new Error(`Resend refused the email: ${response.status}`);
  return true;
}
