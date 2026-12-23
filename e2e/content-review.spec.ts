import { expect, test } from "@playwright/test";

test("trainer reviews are explicit, scoped, translated and protected against concurrent decisions", async ({ page, context }) => {
  await page.setViewportSize({ width: 320, height: 780 });
  await page.goto("/exercises");
  const href = await page.locator("main a[href]").evaluateAll((links) => links.map((link) => link.getAttribute("href"))
    .find((url) => /^\/exercises\/[0-9a-f-]+$/.test(url ?? "")));
  expect(href).toBeTruthy();
  await page.goto(href!);
  const old = await context.newPage();
  await old.goto(href!);
  for (const tab of [page, old]) {
    await tab.getByText("Fachprüfung · Offen", { exact: true }).click();
    await tab.getByRole("checkbox", { name: /Alter, Voraussetzungen/ }).check();
    await tab.getByRole("combobox", { name: "Entscheidung", exact: true }).selectOption("needs-work");
    await tab.getByRole("textbox", { name: "Begründung", exact: true }).fill("Testfall · Aufbau prüfen");
  }
  const decision = page.getByRole("combobox", { name: "Entscheidung", exact: true });
  const submit = page.getByRole("button", { name: "Prüfung dokumentieren" });
  await decision.selectOption("approved");
  await submit.click();
  await expect(page.getByText(/Eine Freigabe erfordert alle vier Bereiche/)).toBeVisible();
  await expect(page.getByRole("textbox", { name: "Begründung", exact: true })).toHaveValue("Testfall · Aufbau prüfen");
  await expect(page.getByRole("checkbox", { name: /Alter, Voraussetzungen/ })).toBeChecked();
  await expect(decision).toHaveValue("approved");
  await decision.selectOption("needs-work");
  await submit.click();
  await expect(page.getByText("Fachprüfung · Nacharbeit nötig", { exact: true })).toBeVisible();
  await expect(page.getByText("Testfall · Aufbau prüfen", { exact: true })).toBeVisible();
  await expect(page.getByRole("textbox", { name: "Begründung", exact: true })).toHaveValue("");
  await old.getByRole("button", { name: "Prüfung dokumentieren" }).click();
  await expect(old.getByText(/Eintrag oder Prüfung wurde geändert/)).toBeVisible();
  await page.getByRole("combobox", { name: "Sprache", exact: true }).selectOption("en");
  await expect(page.getByText("Content review · Needs work", { exact: true })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
});

test("Outdoor 6+ releases a reviewed game to the mixed manual planner", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 800 });
  await page.goto("/exercises");
  await page.getByRole("link", { name: "Outdoor 6+ · Fachprüfung" }).click();
  const queue = page.getByRole("region", { name: "Outdoor 6+ · Fachprüfung" });
  await expect(queue.getByRole("link", { name: /Offen/ })).toHaveCount(16);
  await expect(queue.getByText("Hindernisse", { exact: true })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await queue.getByRole("link", { name: /Ampelteam/ }).click();
  await page.getByText("Fachprüfung · Offen", { exact: true }).click();
  for (const box of await page.locator("#content-review").getByRole("checkbox").all()) await box.check();
  await page.getByRole("combobox", { name: "Entscheidung", exact: true }).selectOption("approved");
  await page.getByRole("textbox", { name: "Begründung", exact: true }).fill("Simulierte Prüfung in isolierter Testdatenbank");
  await page.getByRole("button", { name: "Prüfung dokumentieren" }).click();
  await expect(page.getByText("Fachprüfung · Fachlich freigegeben", { exact: true })).toBeVisible();
  await page.goto("/exercises?review=mixed6");
  await expect(queue.getByText("1 / 16 freigegeben")).toBeVisible();
  await page.goto("/training/builder?planner=manual");
  await page.getByText("+ Übung suchen", { exact: true }).nth(1).click();
  await page.getByRole("button", { name: "Spiele", exact: true }).click();
  await expect(page.getByRole("button", { name: /Hinzufügen · Ampelteam/ })).toBeVisible();
  await expect(page.getByRole("button", { name: /Hinzufügen · Stadionwelle/ })).toHaveCount(0);
  await page.getByRole("button", { name: /Hinzufügen · Ampelteam/ }).click();
  await expect(page.getByRole("spinbutton", { name: /Ampelteam/ })).toBeVisible();
});

test("outdoor imports show individual minimum ages and link to review on narrow screens", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 780 });
  await page.goto("/exercises");
  await page.getByRole("link", { name: "Outdoor-Importe prüfen" }).click();
  const panel = page.getByRole("region", { name: "Outdoor-Importe prüfen" });
  await expect(panel.getByRole("heading", { name: "6–9" })).toBeVisible();
  await expect(panel.getByText("694 Treffer")).toBeVisible();
  await expect(panel.locator('a[href$="#content-review"]')).toHaveCount(24);
  await page.locator("[data-catalog-pagination]").getByRole("link", { name: "Weiter" }).click();
  await expect(page).toHaveURL(/page=2/);
  await page.goto("/exercises?review=imports&page=29");
  await expect(panel.getByRole("heading", { name: "14+" })).toBeVisible();
  await expect(panel.locator('a[href$="#content-review"]')).toHaveCount(22);
  await page.goto("/exercises?review=imports");
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await panel.getByRole("link", { name: /6\+/ }).first().click();
  await expect(page.locator("#content-review")).toBeVisible();
});

test("find stretches by goal and see muscle emphasis", async ({ page }) => {
  await page.goto("/exercises?focus=stretch");
  await expect(page.locator('[name="focus"]').first()).toHaveValue("stretch");
  await expect(page.locator("article .entry-category").first()).toContainText("Dehnen");
  await expect(page.getByText("Hauptbelastung", { exact: true }).first()).toBeVisible();
  await expect(page.getByText("Mitbeteiligt", { exact: true }).first()).toBeVisible();
});

test("gym originals have a separate library view and never appear as outdoor alternatives", async ({ page }) => {
  await page.goto("/exercises?setting=gym&q=Multipresse");
  const cards = page.locator("article .entry-category");
  await expect(cards.first()).toContainText("Nur Fitnessstudio");
  await expect(page.locator("select[name=setting]").first()).toHaveValue("gym");
  await page.goto("/exercises?setting=outdoor&q=Multipresse");
  await expect(cards).toHaveCount(0);
  await page.goto("/exercises?setting=review");
  await expect(page.locator("select[name=setting]").first()).toHaveValue("review");
  await expect(page.getByRole("heading", { name: "Keine Übungen gefunden" })).toBeVisible();
  await expect(cards).toHaveCount(0);
});

test("outdoor audit distinguishes current equipment from the old conversion", async ({ page }) => {
  await page.goto("/admin/outdoor-variants");
  const reviews = page.locator("details").filter({ hasText: "Einzelprüfungen anzeigen" });
  await reviews.locator("summary").click();
  await expect(reviews.getByText("Material der Outdoor-Variante", { exact: true }).first()).toBeVisible();
  await expect(reviews.getByText("Ohne Geräte", { exact: false }).first()).toBeVisible();
});

test("consolidated aliases survive saving a translated exercise", async ({ page }) => {
  // The consolidated half sit-up has over 500 characters of German aliases in the seed.
  const path = "/exercises/4125cea1-1d38-4927-a6ff-cb1d36b2bf5c/edit";
  await page.goto(path);
  await page.getByText("Stammdaten bearbeiten", { exact: true }).click();
  const field = page.locator('input[name="aliasesDe"]');
  const before = await field.inputValue();
  expect(before.length).toBeGreaterThan(500);
  await field.fill(before + ', "Curl (sitzend, langsam)"');
  await page.locator('[data-tour="exercise-save"] button[type="submit"]').click();
  await expect(page).toHaveURL(/edit\?saved=1/);
  await page.reload();
  await expect(field).toHaveValue(/"Curl \(sitzend, langsam\)"/);
  expect((await field.inputValue()).length).toBeGreaterThan(before.length);
});

test("review stock and image filters keep pending decisions separate", async ({ page }) => {
  await page.goto("/exercises?review=mixed6&status=stock");
  const queue = page.getByRole("region", { name: "Outdoor 6+ · Fachprüfung" });
  await expect(queue.getByText("2 Treffer")).toBeVisible();
  await expect(queue.getByText(/Hütchen · Bestand/).first()).toBeVisible();
  await queue.getByRole("combobox").selectOption("image");
  await queue.getByRole("button", { name: "Filtern" }).click();
  await expect(queue.getByText("16 Treffer")).toBeVisible();
  await queue.getByRole("searchbox").fill("Ampelteam");
  await queue.getByRole("button", { name: "Filtern" }).click();
  await expect(queue.getByText("1 Treffer")).toBeVisible();
  await page.goto("/exercises?review=club");
  await expect(page.getByRole("heading", { name: "Vereinspläne prüfen" })).toBeVisible();
});
