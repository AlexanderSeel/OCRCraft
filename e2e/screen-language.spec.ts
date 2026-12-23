import { expect, test } from "@playwright/test";

test("language changes update server views without losing unsaved planner inputs", async ({ page }) => {
  await page.goto("/quick-create");
  const participants = page.getByRole("spinbutton", { name: "Teilnehmer", exact: true });
  await participants.fill("19");
  await page.getByRole("combobox", { name: "Sprache", exact: true }).selectOption("en");
  await expect(page.getByRole("option", { name: /OCR Base Engine/ })).toHaveCount(1);
  await expect(page.getByRole("spinbutton", { name: "Participants", exact: true })).toHaveValue("19");
  await page.getByRole("button", { name: "Next", exact: true }).click();
  await expect(page.getByRole("button", { name: "Full body", exact: true }).first()).toHaveAttribute("aria-pressed", "true");
  await page.goto("/exercises");
  await expect(page.getByRole("heading", { name: "Exercise library", level: 1 })).toBeVisible();
  await expect(page.getByRole("button", { name: "Apply filters" })).toBeVisible();
  await page.getByRole("combobox", { name: "Language", exact: true }).selectOption("de");
  await expect(page.getByRole("heading", { name: "Übungsbibliothek", level: 1 })).toBeVisible();
  await page.reload();
  await expect(page.locator("html")).toHaveAttribute("lang", "de");
});

test("English workspaces support small screens, keyboard and both colour schemes", async ({ page }) => {
  test.setTimeout(150_000);
  await page.addInitScript(() => localStorage.setItem("ocrcraft-locale", "en"));
  await page.goto("/");
  await expect(page.getByRole("heading", { name: "Recent sessions" })).toBeVisible();
  for (const width of [320, 390, 768, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    await page.emulateMedia({ colorScheme: width === 320 || width === 768 ? "dark" : "light" });
    for (const [path, title] of [
      ["/training", "Training sessions"], ["/training/builder", "Training Builder"],
      ["/quick-create", "Quick Create"], ["/games", "Games"], ["/groups", "Groups"],
      ["/obstacles", "Obstacle library"], ["/exercises/new", "New exercise"],
      ["/media", "Media library"], ["/admin?tab=roles", "Administration"],
    ]) {
      await page.goto(path, { waitUntil: "domcontentloaded" });
      await expect(page.getByRole("heading", { level: 1, name: title, exact: true })).toBeVisible();
      if (path.includes("roles")) {
        const role = page.locator("summary").filter({ hasText: "Create role" }).first();
        await role.focus();
        await page.keyboard.press("Enter");
        await expect(page.getByRole("checkbox", { name: "Sessions: Read", exact: true }).first()).toBeVisible();
      }
      expect.soft(await page.evaluate(() => document.documentElement.scrollWidth), path + " at " + width).toBeLessThanOrEqual(width + 1);
    }
  }
});

test("large streamed pages keep gzip compression enabled", async ({ page }) => {
  for (const path of ["/media?size=48", "/exercises?size=80"]) {
    const response = await page.goto(path, { waitUntil: "domcontentloaded" });
    expect(response?.status()).toBe(200);
    expect(response?.headers()["content-encoding"]).toBe("gzip");
    await expect(page.locator("main h1")).toBeVisible();
    const [wire, decoded] = await page.evaluate(() => {
      const [entry] = performance.getEntriesByType("navigation") as PerformanceNavigationTiming[];
      return [entry.encodedBodySize, entry.decodedBodySize];
    });
    expect(wire).toBeGreaterThan(0);
    expect(decoded).toBeGreaterThan(wire);
    console.log(path, { wire, decoded });
  }
});


test("queue counts survive internal navigation and task details load only on demand", async ({ page }) => {
  const calls: string[] = [];
  await page.route("**/api/queue/status*", async (route) => {
    const query = new URL(route.request().url()).search;
    calls.push(query);
    const issues = [{ id: "1", status: "failed", title: "Testaufgabe", source: "task", progress: 10, createdAt: "12:00" }];
    await route.fulfill({ json: { failed: 1, queued: 0, running: 0, issues: query ? undefined : issues } });
  });
  await page.goto("/");
  const button = page.getByRole("button", { name: "Hintergrundaufgaben anzeigen" });
  await expect(button).toContainText("1 Fehler");
  await page.locator('.rail-nav a[href="/groups"]').click();
  await expect(page.getByRole("heading", { name: "Gruppen", level: 1 })).toBeVisible();
  await expect(button).toContainText("1 Fehler");
  await button.click();
  const dialog = page.getByRole("dialog", { name: "Hintergrundaufgaben" });
  await expect(dialog).toContainText("Testaufgabe");
  await expect(dialog).toContainText("Fehlgeschlagen");
  expect(calls).toEqual(["?summary=1", ""]);
  await page.keyboard.press("Escape");
  await expect(button).toBeFocused();
});

test("login supports a language switch at phone width without clearing the identity", async ({ page }) => {
  await page.context().clearCookies();
  await page.setViewportSize({ width: 320, height: 800 });
  await page.goto("/login?loggedOut=1");
  const input = page.locator("#identity");
  await input.fill("example");
  await page.getByRole("combobox", { name: "Sprache" }).selectOption("en");
  await expect(page.getByRole("heading", { level: 1, name: "Sign in" })).toBeVisible();
  await expect(input).toHaveValue("example");
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(320);
});
