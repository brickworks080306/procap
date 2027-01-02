import { test } from "@playwright/test";

// Test people are made and removed through the local Supabase admin API (keys in .env.local, see README).
process.loadEnvFile(".env.local");
export const supabaseUrl = process.env.SUPABASE_URL!;
export const admin = {
  apikey: process.env.SUPABASE_SERVICE_ROLE_KEY!,
  Authorization: `Bearer ${process.env.SUPABASE_SERVICE_ROLE_KEY}`,
  "Content-Type": "application/json",
};

export type TestPerson = { id: string; shareCode: string };
const people: TestPerson[] = [];
const files: { bucket: string; path: string }[] = [];

/** A 1×1 image, for photos and certificates. Storage checks only the stated type, so it also stands in for a JPEG. */
const testImage = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=", "base64");

/** Stores a small image at [path] in [bucket], as [contentType]; it is removed after the tests. */
export async function uploadTestImage(bucket: string, path: string, contentType = "image/png") {
  const response = await fetch(`${supabaseUrl}/storage/v1/object/${bucket}/${path}`, {
    method: "POST",
    headers: { ...admin, "Content-Type": contentType },
    body: testImage,
  });
  if (!response.ok) throw new Error(`upload to ${bucket} failed: ${response.status}`);
  files.push({ bucket, path });
}

/** Writes rows as the service role, returning them. */
export async function insertRows<T>(table: string, rows: Record<string, unknown> | Record<string, unknown>[]): Promise<T[]> {
  const response = await fetch(`${supabaseUrl}/rest/v1/${table}`, {
    method: "POST",
    headers: { ...admin, Prefer: "return=representation" },
    body: JSON.stringify(rows),
  });
  if (!response.ok) throw new Error(`insert into ${table} failed: ${response.status} ${await response.text()}`);
  return response.json() as Promise<T[]>;
}

/** Changes rows matching [filter] (a PostgREST query such as "id=eq.123") as the service role. */
export async function updateRows(table: string, filter: string, values: Record<string, unknown>) {
  const response = await fetch(`${supabaseUrl}/rest/v1/${table}?${filter}`, {
    method: "PATCH",
    headers: admin,
    body: JSON.stringify(values),
  });
  if (!response.ok) throw new Error(`update of ${table} failed: ${response.status} ${await response.text()}`);
}

/** A test person with a profile and the password web-test-password. With [phone], they sign in with that number. */
export async function makePerson(
  name: string,
  profile: Record<string, unknown> = {},
  { phone, shownOnWeb = false }: { phone?: string; shownOnWeb?: boolean } = {},
): Promise<TestPerson> {
  const run = Math.random().toString(36).slice(2, 8);
  const sign = phone
    ? { phone, phone_confirm: true, password: "web-test-password" }
    : { email: `web-${run}@example.test`, password: "web-test-password", email_confirm: true };
  const response = await fetch(`${supabaseUrl}/auth/v1/admin/users`, { method: "POST", headers: admin, body: JSON.stringify(sign) });
  if (!response.ok) throw new Error(`creating ${name} failed: ${response.status} ${await response.text()}`);
  const user = (await response.json()) as { id: string };
  const [row] = await insertRows<{ share_code: string }>("profiles", {
    id: user.id,
    full_name: name,
    city: "jaipur",
    confirmed_adult: true,
    ...profile,
  });
  if (shownOnWeb) {
    await insertRows("consents", { user_id: user.id, kind: "public_web_profile", granted: true, notice_version: "2026-11-15" });
  }
  const person = { id: user.id, shareCode: row.share_code };
  people.push(person);
  return person;
}

test.afterAll(async () => {
  for (const file of files.splice(0)) {
    await fetch(`${supabaseUrl}/storage/v1/object/${file.bucket}`, {
      method: "DELETE",
      headers: admin,
      body: JSON.stringify({ prefixes: [file.path] }),
    });
  }
  for (const person of people.splice(0)) {
    await fetch(`${supabaseUrl}/auth/v1/admin/users/${person.id}`, { method: "DELETE", headers: admin });
  }
});

/** Opens the page, collecting console errors. */
export async function openPage(page: import("@playwright/test").Page, path: string) {
  const problems: string[] = [];
  page.on("console", (message) => {
    if (message.type() === "error") problems.push(message.text());
  });
  await page.goto(path);
  return problems;
}
