// Sending through Firebase Cloud Messaging's HTTP v1 API. Google wants a short-lived access token, made by signing a
// JWT with the Firebase service account's private key; the token is kept until shortly before it runs out.
import type { PushContent } from "./messages.ts";

export type ServiceAccount = { project_id: string; client_email: string; private_key: string };
export type SendResult = "sent" | "dead" | "failed";

let cachedToken: { value: string; expiresAt: number } | undefined;

function base64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const encodeJson = (value: unknown) => base64Url(new TextEncoder().encode(JSON.stringify(value)));

async function accessToken(account: ServiceAccount): Promise<string> {
  if (cachedToken && cachedToken.expiresAt > Date.now() + 60_000) return cachedToken.value;
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${encodeJson({ alg: "RS256", typ: "JWT" })}.${encodeJson({
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  })}`;
  const pem = account.private_key.replace(/-----[A-Z ]+-----/g, "").replace(/\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (char) => char.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned));
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64Url(new Uint8Array(signature))}`,
    }),
  });
  if (!response.ok) throw new Error(`Google refused the service account: ${response.status}`);
  const { access_token, expires_in } = (await response.json()) as { access_token: string; expires_in: number };
  cachedToken = { value: access_token, expiresAt: Date.now() + expires_in * 1000 };
  return access_token;
}

/** The FCM message for one install. [appUrl] is where the web app lives, so a tap in the browser opens the screen. */
export function fcmMessage(token: string, content: PushContent, appUrl: string | undefined) {
  return {
    message: {
      token,
      notification: { title: content.title, body: content.body },
      data: { route: content.route },
      android: { priority: "high", notification: { tag: content.tag } },
      webpush: {
        notification: { tag: content.tag, icon: appUrl ? `${appUrl}/icons/Icon-192.png` : undefined },
        fcm_options: appUrl ? { link: `${appUrl}/#${content.route}` } : undefined,
      },
    },
  };
}

/** Sends one push. "dead" means Firebase no longer knows the token (the app was removed), so it can be forgotten. */
export async function sendPush(
  account: ServiceAccount,
  token: string,
  content: PushContent,
  appUrl: string | undefined,
): Promise<SendResult> {
  const response = await fetch(`https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`, {
    method: "POST",
    headers: { Authorization: `Bearer ${await accessToken(account)}`, "Content-Type": "application/json" },
    body: JSON.stringify(fcmMessage(token, content, appUrl)),
  });
  if (response.ok) return "sent";
  // 404 UNREGISTERED: the install is gone. Anything else (quota, a Google hiccup) is only counted as a failure.
  return response.status === 404 ? "dead" : "failed";
}
