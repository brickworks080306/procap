import { defineConfig } from "@playwright/test";

// Port 3317 is ProCap's own, so tests never hit another local app's server.
const baseURL = "http://localhost:3317";

// A made-up signing-key fingerprint for the Android App Links file, plus a malformed one it must drop.
export const testAndroidFingerprint = Array.from({ length: 32 }, (_, i) => (i * 7 % 256).toString(16).padStart(2, "0").toUpperCase()).join(":");

export default defineConfig({
  testDir: "./e2e",
  use: { baseURL },
  webServer: {
    command: "npm run build && npx next start -p 3317",
    url: baseURL,
    reuseExistingServer: false,
    timeout: 180_000,
    // Keep the CI settings (Supabase address and keys) and add the fingerprints.
    env: {
      ...(Object.fromEntries(Object.entries(process.env).filter(([, value]) => value !== undefined)) as Record<string, string>),
      ANDROID_APP_SHA256: `${testAndroidFingerprint.toLowerCase()}, not-a-fingerprint`,
    },
  },
});
