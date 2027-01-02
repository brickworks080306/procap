import { execFileSync } from "node:child_process";
import { expect, test, type Page } from "@playwright/test";
import { admin, insertRows, makePerson, openPage, supabaseUrl, updateRows, uploadTestImage } from "./test-people";

// Supabase test OTP numbers (supabase/config.toml): the code is always 123456 and no SMS is sent.
const staffPhone = "919999900001";
const notStaffPhone = "919999900002";
// Has no account until the last test: the earlier tests use it as a number nobody signed up with.
const companyOwnerPhone = "919999900003";

/** One value from the local database, as text. */
const psql = (sql: string) =>
  execFileSync("psql", ["postgresql://postgres:postgres@127.0.0.1:57322/postgres", "-qtAc", sql]).toString().trim();

// The tests sign in with the same test numbers, so they run one after the other.
test.describe.configure({ mode: "serial" });

// Sign-in tries are limited per address and phone (allow_staff_sign_in); every local run uses the same ones, so each
// test starts from zero. The local database's address is in supabase/config.toml.
test.beforeEach(() => {
  execFileSync("psql", ["postgresql://postgres:postgres@127.0.0.1:57322/postgres", "-qc", "delete from private.staff_sign_in_attempts"]);
});

async function signIn(page: Page, phone: string, area: "/admin" | "/company" = "/admin") {
  const problems = await openPage(page, area);
  await expect(page).toHaveURL(new RegExp(`${area}/login$`));
  await page.getByRole("button", { name: "Sign in with a code instead" }).click();
  await page.getByLabel("Phone number").fill(phone.slice(2));
  await page.getByRole("button", { name: "Send code" }).click();
  await page.getByLabel("Code from SMS").fill("123456");
  await page.getByRole("button", { name: "Sign in", exact: true }).click();
  return problems;
}

/** A page's link in the side menu (the Overview also links some pages from its cards). */
function menuLink(page: Page, name: string) {
  return page.getByRole("navigation").getByRole("link", { name: new RegExp(`^${name}`) });
}

test("an admin signs in, decides reports, approves a RERA check, adds a moderator and a company, and reads growth, experiments and heatmaps", async ({ page }) => {
  const staff = await makePerson("Admin Asha", {}, { phone: staffPhone });
  await insertRows("staff_members", { user_id: staff.id, role: "admin" });
  const author = await makePerson("Spammer Sam");
  const reporter = await makePerson("Reporter Ravi");
  const photoId = "0123456789abcdef0123456789abcdef";
  await uploadTestImage("post-photos", `${author.id}/${photoId}`, "image/jpeg");
  const [post] = await insertRows<{ id: string }>("posts", {
    author_id: author.id,
    body: "Buy followers cheap",
    photos: [{ id: photoId, width: 1, height: 1 }],
  });
  await insertRows("reports", { reporter_id: reporter.id, subject_type: "post", subject_id: post.id, reason: "spam" });
  // After the report, the author cleans the post up; the moderator must still see what was reported.
  await updateRows("posts", `id=eq.${post.id}`, { body: "Nice plots on Ajmer Road" });
  // A photo sent in a chat and reported by the person who got it.
  const [chat] = await insertRows<{ id: string }>("conversations", { created_by: author.id });
  await insertRows("conversation_members", [
    { conversation_id: chat.id, user_id: author.id },
    { conversation_id: chat.id, user_id: reporter.id },
  ]);
  const messageId = crypto.randomUUID();
  const chatPhotoPath = `${chat.id}/${messageId}.jpg`;
  await uploadTestImage("chat-media", chatPhotoPath, "image/jpeg");
  await insertRows("messages", {
    id: messageId,
    conversation_id: chat.id,
    sender_id: author.id,
    kind: "photo",
    media_path: chatPhotoPath,
    media_width: 1,
    media_height: 1,
  });
  await insertRows("reports", { reporter_id: reporter.id, subject_type: "message", subject_id: messageId, reason: "adult" });
  const agent = await makePerson("Agent Neha");
  const certificatePath = `${agent.id}/rera.png`;
  await uploadTestImage("rera-certificates", certificatePath);
  await insertRows("verification_requests", { user_id: agent.id, rera_number: "RAJ/A/2019/1234", certificate_path: certificatePath });
  const newModerator = await makePerson("Moderator Mohan");

  const problems = await signIn(page, staffPhone);

  // The Overview: each queue's card, then the menu opens each page.
  await expect(page).toHaveURL(/\/admin$/);
  await expect(page.getByRole("heading", { name: "Needs you" })).toBeVisible();
  await expect(page.getByRole("main").getByRole("link", { name: "Reports" })).toBeVisible();
  await expect(page.getByRole("main").getByRole("link", { name: "RERA checks" })).toBeVisible();
  await expect(page.getByRole("main").getByText("Waiting", { exact: true }).first()).toBeVisible();
  await menuLink(page, "Reports").click();
  await expect(page).toHaveURL(/\/admin\/reports$/);
  await expect(page.getByText("Nice plots on Ajmer Road")).toBeVisible();
  await expect(page.getByText("1 edit", { exact: true })).toBeVisible();
  await expect(page.getByText("Edited after it was reported")).toBeVisible();
  await expect(page.getByRole("button", { name: "What it said before" })).toBeVisible();
  await expect(page.getByText("Buy followers cheap")).toBeVisible();
  // The moderator sees what they judge: the post's photo, and the chat photo through a short-lived link.
  await expect(page.locator(`img[src$="/storage/v1/object/public/post-photos/${author.id}/${photoId}"]`)).toHaveCount(1);
  await expect(page.locator(`img[src*="/storage/v1/object/sign/chat-media/${chat.id}/${messageId}.jpg"]`)).toHaveCount(1);
  await page.getByRole("button", { name: "Remove" }).first().click();
  await expect(page.getByText("Nice plots on Ajmer Road")).toHaveCount(0);
  await page.getByRole("button", { name: "Dismiss" }).click();
  await expect(page.getByText("No open reports.")).toBeVisible();
  const [removed] = await fetch(`${supabaseUrl}/rest/v1/posts?id=eq.${post.id}&select=hidden_reason`, { headers: admin }).then(
    (response) => response.json() as Promise<{ hidden_reason: string }[]>,
  );
  expect(removed.hidden_reason).toBe("removed");

  // RERA checks: the certificate opens through a short-lived link, and approving gives the tick.
  await menuLink(page, "RERA checks").click();
  await expect(page.getByText("RAJ/A/2019/1234")).toBeVisible();
  await expect(page.getByRole("link", { name: /Open certificate/ })).toHaveAttribute("href", /\/storage\/v1\/object\/sign\/rera-certificates\//);
  await page.getByRole("button", { name: "Reject" }).click();
  await expect(page.getByText("Write why, so the person can fix it.")).toBeVisible();
  await page.getByRole("button", { name: "Approve" }).click();
  await expect(page.getByText("No RERA checks waiting.")).toBeVisible();
  const [verified] = await fetch(`${supabaseUrl}/rest/v1/profiles?id=eq.${agent.id}&select=verified`, { headers: admin }).then(
    (response) => response.json() as Promise<{ verified: boolean }[]>,
  );
  expect(verified.verified).toBe(true);

  // Staff: add by profile code.
  await menuLink(page, "Staff").click();
  await page.getByLabel(/Their profile code/).fill("zzzz2222");
  await page.getByRole("button", { name: "Add staff: Moderator" }).click();
  await expect(page.getByText("No person has that code.")).toBeVisible();
  await page.getByLabel(/Their profile code/).fill(newModerator.shareCode);
  await page.getByRole("button", { name: "Add staff: Moderator" }).click();
  await expect(page.getByText("Moderator Mohan")).toBeVisible();

  // Companies: an admin adds one with its first owner.
  const owner = await makePerson("Owner Omkar");
  await menuLink(page, "Companies").click();
  const companyName = `Omkar Homes ${owner.shareCode}`;
  await page.getByLabel("Company name").fill(companyName);
  await page.getByLabel(/Owner's profile code/).fill(owner.shareCode);
  await page.getByRole("button", { name: "Add company" }).click();
  await expect(page.getByRole("listitem").filter({ hasText: companyName })).toContainText("Jaipur · 0 followers");
  // Opening it shows its pages inside the admin panel, where an admin changes them like its owner.
  await page.getByRole("link", { name: new RegExp(companyName) }).click();
  await expect(page).toHaveURL(/\/admin\/companies\/[0-9a-f-]+$/);
  await expect(page.getByRole("heading", { level: 1, name: companyName })).toBeVisible();
  await page.getByRole("link", { name: "Company page", exact: true }).click();
  await expect(page).toHaveURL(/\/admin\/companies\/[0-9a-f-]+\/profile$/);
  await page.getByLabel("About the company").fill("Set by a ProCap admin");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByText("Saved").first()).toBeVisible();
  const [saved] = await fetch(`${supabaseUrl}/rest/v1/companies?name=eq.${encodeURIComponent(companyName)}&select=id,about`, {
    headers: admin,
  }).then((response) => response.json() as Promise<{ id: string; about: string }[]>);
  expect(saved.about).toBe("Set by a ProCap admin");
  // The company's own dashboard sends an admin back here.
  await page.goto(`/company/${saved.id}/offers`);
  await expect(page).toHaveURL(new RegExp(`/admin/companies/${saved.id}$`));
  await page.getByRole("link", { name: "All companies" }).click();
  await fetch(`${supabaseUrl}/rest/v1/companies?name=eq.${encodeURIComponent(companyName)}`, { method: "DELETE", headers: admin });

  // Growth: the hourly roll-up, three weeks back (the job rewrites only the last two).
  const week = new Date(Date.now() - 21 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  await insertRows("viral_weekly", { week, city: "ajmer", shares: 5, sharers: 2, invited_joins: 2 });
  await menuLink(page, "Growth").click();
  const ajmer = page.getByRole("row").filter({ hasText: "Ajmer" });
  await expect(ajmer).toContainText("0.40");
  await expect(ajmer).toContainText("1.00");
  await fetch(`${supabaseUrl}/rest/v1/viral_weekly?week=eq.${week}&city=eq.ajmer`, { method: "DELETE", headers: admin });

  // Experiments: one night's roll-up for everyone, ten days back, so both "back" rates count it.
  const day = new Date(Date.now() - 10 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  await insertRows("feed_metrics_daily", {
    day, experiment: "all", arm: "all", people: 10, views: 50, engagements: 5, hides: 1, minutes: 20,
    back_next_day: 4, back_within_7_days: 6,
  });
  await menuLink(page, "Experiments").click();
  const everyone = page.getByRole("row").filter({ hasText: "Everyone" });
  for (const value of ["5.0", "10.0%", "2.0%", "40.0%", "60.0%"]) await expect(everyone).toContainText(value);
  await expect(page.getByRole("heading", { name: "explore_rate" })).toBeVisible();
  await fetch(`${supabaseUrl}/rest/v1/feed_metrics_daily?day=eq.${day}`, { method: "DELETE", headers: admin });

  // Heatmaps: the hourly roll-up's counts for two screens; the most tapped one opens first, the other by its link.
  const today = new Date().toISOString().slice(0, 10);
  await insertRows("tap_heatmap", [
    { screen: "/e2e/home", day: today, cell_x: 10, cell_y: 39, taps: 900 },
    { screen: "/e2e/chat", day: today, cell_x: 0, cell_y: 0, taps: 800 },
  ]);
  await menuLink(page, "Heatmaps").click();
  await expect(page.getByRole("img", { name: "Where people tap on /e2e/home" })).toBeVisible();
  await page.getByRole("link", { name: "/e2e/chat" }).click();
  await expect(page.getByRole("img", { name: "Where people tap on /e2e/chat" })).toBeVisible();
  await fetch(`${supabaseUrl}/rest/v1/tap_heatmap?screen=like.%2Fe2e%2F*`, { method: "DELETE", headers: admin });

  await page.getByRole("button", { name: "Sign out" }).click();
  await expect(page).toHaveURL(/\/admin\/login$/);
  expect(problems).toEqual([]);
});

test("staff raise two people's visibility, undo it, save again, read the history and reset one", async ({ page }) => {
  await makePerson("Visible Meera");
  await makePerson("Visible Mohit");
  const meeraRow = () => page.getByRole("listitem").filter({ hasText: "Visible Meera" });

  // Admin Asha from the first test.
  const problems = await signIn(page, staffPhone);
  await menuLink(page, "Visibility").click();
  await expect(page).toHaveURL(/\/admin\/visibility$/);
  await page.getByLabel("Name or profile code").fill("Visible M");
  await page.getByRole("button", { name: "Search" }).click();
  await page.getByRole("checkbox", { name: "Visible Meera" }).check();
  await page.getByRole("checkbox", { name: "Visible Mohit" }).check();
  await page.getByRole("combobox", { name: "New level" }).click();
  await page.getByRole("option", { name: "5 · most reach" }).click();
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByText("Write a short reason (3 to 300 letters).")).toBeVisible();
  await page.getByLabel("Reason, kept in the log").fill("Top sellers this month");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByText("Saved for 2.")).toBeVisible();
  await expect(page.getByText(/^Level 5 · set by Admin Asha/)).toHaveCount(2);

  await page.getByRole("button", { name: "Undo" }).click();
  await expect(page.getByText("Undone.")).toBeVisible();
  await expect(page.getByText(/^Level 5 · set by Admin Asha/)).toHaveCount(0);
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByText("Saved for 2.")).toBeVisible();

  await meeraRow().getByRole("link", { name: "History" }).click();
  await expect(page.getByText("3 → 5: Top sellers this month")).toHaveCount(2);
  await expect(page.getByText("5 → 3: Undo")).toBeVisible();
  await meeraRow().getByRole("button", { name: "Reset to 3" }).click();
  await expect(meeraRow()).toHaveCount(0);
  await expect(page.getByText(/^Level 5 · set by Admin Asha/)).toHaveCount(1);
  expect(problems).toEqual([]);
});

test("an admin starts an export, contacts need a reason, and a finished export downloads", async ({ page }) => {
  // Admin Asha from the first test.
  const problems = await signIn(page, staffPhone);
  await menuLink(page, "Export data").click();
  await expect(page).toHaveURL(/\/admin\/export$/);
  await page.getByRole("checkbox", { name: "Include phone numbers and emails" }).check();
  await page.getByRole("button", { name: "Start export" }).click();
  await expect(page.getByText("Write why you need phone numbers and emails (3 to 300 letters).")).toBeVisible();
  await page.getByLabel("Why you need phone numbers and emails, kept in the log").fill("Calling new members");
  await page.getByRole("button", { name: "Start export" }).click();
  await expect(page.getByText("Export started. It shows below; refresh in a minute.").first()).toBeVisible();
  const row = page.getByRole("listitem").filter({ hasText: "with phones and emails" }).first();
  await expect(row.getByText(/Waiting|Building/)).toBeVisible();

  // The background builder's part, done by hand: one file, then the export marked ready.
  const id = psql("select id from public.admin_exports order by created_at desc limit 1");
  await uploadTestImage("exports", `${id}/part-1.csv`, "text/csv");
  psql(`update public.admin_exports set status = 'ready', parts = 1, row_count = 1 where id = '${id}'`);
  await page.reload();
  const download = page.waitForEvent("download");
  await row.getByRole("button", { name: "Download" }).click();
  expect((await download).suggestedFilename()).toMatch(/^procap-export-.*-part-1\.csv$/);
  expect(psql(`select count(*) from public.audit_log where action = 'export.downloaded' and target_id = '${id}'`)).toBe("1");
  expect(problems).toEqual([]);
});

test("a signed-in person who is not staff sees nothing from the queues", async ({ page }) => {
  await makePerson("Regular Rita", {}, { phone: notStaffPhone });

  await signIn(page, notStaffPhone);

  await expect(page.getByText("This account is not on the staff list.")).toBeVisible();
  await page.goto("/admin/reports");
  await expect(page.getByText("This account is not on the staff list.")).toBeVisible();
  await expect(page.getByRole("link", { name: "Reports" })).toHaveCount(0);
});

test("an admin who opens the company area is sent to Admin → Companies", async ({ page }) => {
  // Admin Asha from the first test, who runs no company herself.
  await signIn(page, staffPhone);
  await expect(page).toHaveURL(/\/admin$/);

  await page.goto("/company");
  await expect(page).toHaveURL(/\/admin\/companies$/);
});

test("a stranger is sent to sign in, and a number with no account looks like any other", async ({ page }) => {
  await openPage(page, "/admin/staff");
  await expect(page).toHaveURL(/\/admin\/login$/);
  await page.getByRole("button", { name: "Sign in with a code instead" }).click();
  await page.getByLabel("Phone number").fill("9999900003");
  await page.getByRole("button", { name: "Send code" }).click();
  await expect(page.getByLabel("Code from SMS")).toBeVisible();
});

test("staff sign in with a username and password; a wrong password says so", async ({ page }) => {
  const staff = await makePerson("Password Pooja");
  await insertRows("staff_members", { user_id: staff.id, role: "admin" });
  await insertRows("usernames", { user_id: staff.id, username: "pooja.staff" });

  await openPage(page, "/admin");
  await page.getByLabel("Username, phone or email").fill("pooja.staff");
  await page.getByLabel("Password").fill("not the password");
  await page.getByRole("button", { name: "Sign in", exact: true }).click();
  await expect(page.getByText("Wrong username or password.", { exact: false })).toBeVisible();

  await page.getByLabel("Password").fill("web-test-password");
  await page.getByRole("button", { name: "Sign in", exact: true }).click();
  await expect(page).toHaveURL(/\/admin$/);
  await expect(page.getByText("Hello", { exact: false }).first()).toBeVisible();
});

test("signing out of the admin panel signs out this browser only, not the person's other devices", async ({ browser }) => {
  const staff = await makePerson("Two Devices Tara");
  await insertRows("staff_members", { user_id: staff.id, role: "admin" });
  await insertRows("usernames", { user_id: staff.id, username: "tara.staff" });
  const signInWithPassword = async () => {
    const page = await (await browser.newContext()).newPage();
    await openPage(page, "/admin");
    await page.getByLabel("Username, phone or email").fill("tara.staff");
    await page.getByLabel("Password").fill("web-test-password");
    await page.getByRole("button", { name: "Sign in", exact: true }).click();
    await expect(page).toHaveURL(/\/admin$/);
    return page;
  };
  const laptop = await signInWithPassword();
  await signInWithPassword();
  expect(psql(`select count(*) from auth.sessions where user_id = '${staff.id}'`)).toBe("2");

  await laptop.getByRole("button", { name: "Sign out" }).click();
  await expect(laptop).toHaveURL(/\/admin\/login$/);

  // The other browser (standing in for the person's phone) keeps its session.
  expect(psql(`select count(*) from auth.sessions where user_id = '${staff.id}'`)).toBe("1");
});

test("Google sign-in is offered, and an account Google does not know is told how to connect it", async ({ page }) => {
  await page.goto("/company/login");
  await expect(page.getByRole("button", { name: "Continue with Google" })).toBeVisible();

  // Where /auth/callback sends a Google account with no ProCap account behind it.
  await page.goto("/company/login#google-no-account");
  await expect(page.getByText("No ProCap account uses this Google account.", { exact: false })).toBeVisible();

  // Opening the return address without Google's one-time code signs nobody in.
  await page.goto("/auth/callback?next=/admin");
  await expect(page).toHaveURL(/\/admin\/login#failed$/);
  await expect(page.getByText("That did not work.", { exact: false })).toBeVisible();
});

test("after ten tries for one number, the page asks to wait", async ({ page }) => {
  await openPage(page, "/admin/login");
  for (let attempt = 1; attempt <= 10; attempt++) {
    await page.getByRole("button", { name: "Sign in with a code instead" }).click();
    await page.getByLabel("Phone number").fill("9999900003");
    await page.getByRole("button", { name: "Send code" }).click();
    await expect(page.getByLabel("Code from SMS")).toBeVisible();
    await page.reload();
  }
  await page.getByRole("button", { name: "Sign in with a code instead" }).click();
  await page.getByLabel("Phone number").fill("9999900003");
  await page.getByRole("button", { name: "Send code" }).click();
  await expect(page.getByText("Too many tries. Wait a minute and try again.")).toBeVisible();
});

test("a company owner signs in, keeps the page up to date, adds an editor, posts an offer, finds and contacts associates, and reads city insights", async ({ page }) => {
  const owner = await makePerson("Owner Priya", {}, { phone: companyOwnerPhone });
  const editor = await makePerson("Editor Kabir");
  const [company] = await insertRows<{ id: string }>("companies", { name: "Priya Developers", city: "jaipur" });
  await insertRows("company_members", { company_id: company.id, user_id: owner.id, role: "owner" });

  const problems = await signIn(page, companyOwnerPhone, "/company");

  // Her only company opens at once.
  await expect(page).toHaveURL(new RegExp(`/company/${company.id}$`));
  await expect(page.getByRole("heading", { level: 1, name: "Priya Developers" })).toBeVisible();
  await expect(page.getByText("0 / 5 steps done")).toBeVisible();
  await menuLink(page, "Company page").click();
  // Save stays off until the text changes, pops up "Saved", and turns off again once saved.
  const save = page.getByRole("button", { name: "Save" });
  await expect(save).toBeDisabled();
  await page.getByLabel("About the company").fill("Villas on Tonk Road since 2010");
  await save.click();
  await expect(page.getByText("Saved").first()).toBeVisible();
  await expect(save).toBeDisabled();
  // A project is added once: the boxes empty and "Add project" turns off until a new name is typed.
  await page.getByLabel("Project name").fill("Priya Greens");
  await page.getByRole("button", { name: "Add project" }).click();
  await expect(page.getByText("Project added").first()).toBeVisible();
  await expect(page.getByRole("listitem").filter({ hasText: "Priya Greens" })).toHaveCount(1);
  await expect(page.getByLabel("Project name")).toHaveValue("");
  await expect(page.getByRole("button", { name: "Add project" })).toBeDisabled();
  await page.locator('input[type="file"]').setInputFiles({
    name: "logo.png",
    mimeType: "image/png",
    buffer: Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=", "base64"),
  });
  await page.getByRole("button", { name: "Upload logo" }).click();
  const logo = page.locator(`img[src*="/storage/v1/object/public/company-logos/${company.id}/"]`);
  await expect(logo).toHaveCount(1);
  // A new logo replaces the old one, and the old file is deleted.
  const firstLogo = await logo.getAttribute("src");
  await page.locator('input[type="file"]').setInputFiles({
    name: "logo2.png",
    mimeType: "image/png",
    buffer: Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=", "base64"),
  });
  await page.getByRole("button", { name: "Upload logo" }).click();
  await expect(logo).not.toHaveAttribute("src", firstLogo ?? "");
  const files = await fetch(`${supabaseUrl}/storage/v1/object/list/company-logos`, {
    method: "POST",
    headers: admin,
    body: JSON.stringify({ prefix: company.id }),
  }).then((response) => response.json() as Promise<{ name: string }[]>);
  expect(files).toHaveLength(1);
  // The header name leads back to the dashboard, which now counts logo, about and project as done.
  await page.getByRole("link", { name: "ProCap for companies" }).click();
  await expect(page).toHaveURL(new RegExp(`/company/${company.id}$`));
  await expect(page.getByText("3 / 5 steps done")).toBeVisible();
  await menuLink(page, "Team").click();
  await page.getByLabel(/Their profile code/).fill(editor.shareCode);
  await page.getByRole("button", { name: "Add: Editor" }).click();
  await expect(page.getByRole("listitem").filter({ hasText: "Editor Kabir" })).toContainText("Editor");

  // Find associates: only people who let companies find them.
  const meera = await makePerson("Meera Findable", { experience_years: 7, skills: ["Plots"] });
  await insertRows("consents", { user_id: meera.id, kind: "recruiter_visibility", granted: true, notice_version: "2026-11-13" });
  await makePerson("Hidden Harsh", { experience_years: 9 });
  await menuLink(page, "Find associates").click();
  await page.getByLabel("Years of experience, at least").fill("6");
  await page.getByRole("button", { name: "Search" }).click();
  await expect(page.getByRole("listitem").filter({ hasText: "Meera Findable" })).toContainText("7 years");
  await expect(page.getByText("Hidden Harsh")).toHaveCount(0);
  // Send her a request with an offer; it waits for her answer, and counts toward the month's 30.
  await page.getByLabel("Your offer to them").fill("Join our sales team: 2% on every plot");
  await page.getByRole("button", { name: "Send request" }).click();
  await expect(page.getByText("Request sent.").first()).toBeVisible();
  await menuLink(page, "Requests sent").click();
  await expect(page.getByRole("listitem").filter({ hasText: "Meera Findable" })).toContainText("No answer yet");
  await expect(page.getByText("1 requests sent this month, out of 30")).toBeVisible();
  await menuLink(page, "Offers and targets").click();

  // An incentive running from today for ten days.
  const today = new Date().toISOString().slice(0, 10);
  const inTenDays = new Date(Date.now() + 10 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  await page.getByLabel("Title", { exact: true }).fill("Diwali bonus");
  await page.getByLabel("Starts").fill(today);
  await page.getByLabel("Starts").press("Enter");
  await page.getByLabel("Ends").fill(inTenDays);
  await page.getByLabel("Ends").press("Enter");
  await page.getByRole("button", { name: "Post" }).click();
  await expect(page.getByRole("listitem").filter({ hasText: "Incentive: Diwali bonus" })).toContainText("0 / 0 views · opted in");

  // Our associates: invite Editor Kabir by his code; Meera asked to join, and approving her lets her opt in.
  await insertRows("company_associates", { company_id: company.id, user_id: meera.id, status: "applied" });
  await menuLink(page, "Our associates").click();
  await page.getByLabel(/Their profile code/).fill(editor.shareCode);
  await page.getByRole("button", { name: "Invite" }).click();
  await expect(page.getByText("Invite sent").first()).toBeVisible();
  await expect(page.getByRole("heading", { name: "Invited, waiting for them (1)" })).toBeVisible();
  await page.getByRole("listitem").filter({ hasText: "Meera Findable" }).getByRole("button", { name: "Approve" }).click();
  // Approved, she moves from "Asked to join" to the associates.
  await expect(page.getByRole("heading", { name: "Associates (1)" })).toBeVisible();
  await expect(page.getByRole("heading", { name: /Asked to join/ })).toHaveCount(0);
  // Meera opts in from the app; the offer then shows who opted in.
  const [offer] = await fetch(`${supabaseUrl}/rest/v1/company_offers?company_id=eq.${company.id}&select=id`, {
    headers: admin,
  }).then((response) => response.json() as Promise<{ id: string }[]>);
  await insertRows("offer_opt_ins", { offer_id: offer.id, user_id: meera.id });
  await menuLink(page, "Offers and targets").click();
  await page.getByRole("link", { name: /Incentive: Diwali bonus/ }).click();
  await expect(page.getByRole("heading", { level: 1, name: "Diwali bonus" })).toBeVisible();
  await expect(page.getByRole("listitem").filter({ hasText: "Meera Findable" })).toBeVisible();

  // City insights: totals only, small numbers hidden (a row three weeks back, which the daily job leaves alone).
  const monday = new Date(Date.now() - 21 * 24 * 60 * 60 * 1000);
  monday.setUTCDate(monday.getUTCDate() - ((monday.getUTCDay() + 6) % 7));
  const week = monday.toISOString().slice(0, 10);
  await insertRows("city_insights_weekly", { week, city: "udaipur", associates: 7, joined: 2, verified: 5 });
  await menuLink(page, "City insights").click();
  const udaipur = page.getByRole("row").filter({ hasText: "Udaipur" });
  await expect(udaipur).toContainText("7");
  await expect(udaipur).toContainText("Under 5");
  await fetch(`${supabaseUrl}/rest/v1/city_insights_weekly?week=eq.${week}&city=eq.udaipur`, { method: "DELETE", headers: admin });

  // The admin panel keeps its own sign-in: an admin signing in in another tab does not sign the owner out here.
  const adminTab = await page.context().newPage();
  await signIn(adminTab, staffPhone, "/admin");
  await expect(adminTab.getByRole("heading", { level: 1 })).toBeVisible();
  await expect(adminTab.getByText("This account is not on the staff list.")).toHaveCount(0);
  await page.goto(`/company/${company.id}`);
  await page.reload();
  await expect(page.getByRole("heading", { level: 1, name: "Priya Developers" })).toBeVisible();
  await adminTab.reload();
  await expect(adminTab.getByText("This account is not on the staff list.")).toHaveCount(0);
  await adminTab.close();

  const [saved] = await fetch(`${supabaseUrl}/rest/v1/companies?id=eq.${company.id}&select=about,logo_path`, { headers: admin }).then(
    (response) => response.json() as Promise<{ about: string; logo_path: string }[]>,
  );
  expect(saved.about).toBe("Villas on Tonk Road since 2010");
  // Clean up: the logo file, then the company (its staff and projects go with it).
  await fetch(`${supabaseUrl}/storage/v1/object/company-logos`, { method: "DELETE", headers: admin, body: JSON.stringify({ prefixes: [saved.logo_path] }) });
  await fetch(`${supabaseUrl}/rest/v1/companies?id=eq.${company.id}`, { method: "DELETE", headers: admin });
  expect(problems).toEqual([]);
});

test("on a phone, the bar fits, the colour switch is in the menu, and a boosts table scrolls by itself", async ({ page }) => {
  const [{ id: ownerId }] = await fetch(`${supabaseUrl}/rest/v1/profiles?full_name=eq.Owner%20Priya&select=id&order=created_at.desc&limit=1`, {
    headers: admin,
  }).then((response) => response.json() as Promise<{ id: string }[]>);
  const [company] = await insertRows<{ id: string }>("companies", { name: "Phone Width Homes", city: "jaipur" });
  await insertRows("company_members", { company_id: company.id, user_id: ownerId, role: "owner" });
  const [post] = await insertRows<{ id: string }>("posts", { author_id: ownerId, company_id: company.id, body: "Flats near Ajmer Road" });
  const today = new Date().toISOString().slice(0, 10);
  await insertRows("boosts", { company_id: company.id, post_id: post.id, starts_on: today, ends_on: today, budget_paise: 10000 });

  const problems = await signIn(page, companyOwnerPhone, "/company");
  await expect(page).not.toHaveURL(/login/);
  await page.setViewportSize({ width: 360, height: 740 });
  await page.goto(`/company/${company.id}/ads`);
  await expect(page.getByRole("row").filter({ hasText: "Flats near Ajmer Road" })).toBeVisible();
  await expect(page.getByRole("button", { name: "Stop" })).toBeVisible();

  const name = await page.getByText("ProCap for companies").first().boundingBox();
  const signOut = await page.getByRole("button", { name: "Sign out" }).boundingBox();
  expect(name!.x + name!.width).toBeLessThanOrEqual(signOut!.x);
  // The colour switch waits in the menu instead of covering the name.
  await expect(page.getByText("Dark", { exact: true })).toBeHidden();

  // On every width, the page's own boxes end inside the screen; only the table is wider.
  for (const width of [360, 800, 1280]) {
    await page.setViewportSize({ width, height: 740 });
    const post = await page.getByRole("button", { name: "Send for review" }).boundingBox();
    expect(post!.x + post!.width).toBeLessThanOrEqual(width);
  }
  expect(problems).toEqual([]);
});
