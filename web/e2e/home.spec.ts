import { expect, test } from "@playwright/test";

test("home page shows ProCap with no console errors", async ({ page }) => {
  const consoleErrors: string[] = [];
  page.on("console", (message) => {
    if (message.type() === "error") consoleErrors.push(message.text());
  });

  await page.goto("/");

  await expect(page.getByRole("heading", { level: 1, name: "ProCap" })).toBeVisible();
  expect(consoleErrors).toEqual([]);
});

test("follows the device's light and dark mode", async ({ browser }) => {
  // The colour behind the heading: its nearest ancestor with a painted background.
  const visibleColours = async (colorScheme: "light" | "dark") => {
    const page = await browser.newPage({ colorScheme });
    await page.goto("/");
    return page.locator("h1").evaluate((heading) => {
      let element: Element | null = heading;
      while (element && getComputedStyle(element).backgroundColor === "rgba(0, 0, 0, 0)") {
        element = element.parentElement;
      }
      return {
        background: element ? getComputedStyle(element).backgroundColor : "none",
        text: getComputedStyle(heading).color,
      };
    });
  };

  const light = await visibleColours("light");
  const dark = await visibleColours("dark");

  expect(light.background).not.toEqual("none");
  expect(dark.background).not.toEqual(light.background);
  expect(dark.text).not.toEqual(light.text);
});

test("no other site can show ProCap's admin or company pages in a frame", async ({ request }) => {
  for (const path of ["/admin/login", "/company/login"]) {
    const response = await request.get(path);
    expect(response.headers()["content-security-policy"]).toContain("frame-ancestors 'none'");
    expect(response.headers()["x-frame-options"]).toBe("DENY");
  }
});
