import { expect, test } from "@playwright/test";

test("training detail leads with a sticky phase overview and keeps management secondary", async ({ page }, testInfo) => {
  await page.goto("/quick-create", { waitUntil: "domcontentloaded" });
  for (let step = 0; step < 4; step++) await page.getByRole("button", { name: "Weiter", exact: true }).click();
  await page.getByRole("button", { name: "Trainingsentwurf erstellen", exact: true }).click();
  await expect(page.getByRole("button", { name: "Training speichern", exact: true })).toBeEnabled();
  const persisted = page.waitForResponse((response) => response.url().endsWith("/api/training/draft/persist") && response.request().method() === "POST");
  await page.getByRole("button", { name: "Training speichern", exact: true }).click();
  const { id } = await (await persisted).json() as { id: string };
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/training/" + id + "/trainer");
  await page.getByText("Vor-Ort-Check", { exact: false }).first().click();
  const people = page.getByRole("spinbutton", { name: "Teilnehmende heute" });
  await expect(people).toHaveValue("16");
  await page.getByRole("spinbutton", { name: "Aufsichtspersonen vor Ort" }).fill("2");
  const site = page.getByRole("checkbox", { name: /Geräte, Untergrund/ });
  await site.check();
  await people.fill("12");
  await expect(site).not.toBeChecked();
  await page.getByRole("button", { name: "Angaben löschen" }).click();
  await expect(people).toHaveValue("");
  await page.goto("/training/" + id, { waitUntil: "domcontentloaded" });
  for (const width of [390, 768, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    const overview = page.getByTestId("training-session-overview");
    await overview.scrollIntoViewIfNeeded();
    await expect(overview).toBeInViewport();
    await expect(overview).toContainText("Geplant:");
    await expect(overview).toContainText("Zielgruppe:");
    await expect(overview).toContainText("Alter:");
    await expect(overview.locator("nav").getByRole("link")).toHaveCount(3);
    const trainer = page.getByRole("link", { name: "Trainermodus", exact: true });
    await expect(trainer).toHaveCount(1);
    await expect(trainer).toHaveAttribute("href", "/training/" + id + "/trainer");
    if (width < 768) await expect(overview.getByRole("link", { name: "Trainermodus" })).toBeVisible();
    await expect(page.getByRole("button", { name: "Snapshot erstellen", exact: true })).toBeHidden();
    await expect(page.getByRole("button", { name: "Vorlage speichern", exact: true })).toBeHidden();
    await overview.getByRole("link", { name: /Cooldown/ }).click();
    await expect(page.locator('article[id^="phase-"]').last()).toBeInViewport();
    await expect(overview).toBeInViewport();
    const positions = await page.evaluate(() => ({
      header: document.querySelector(".app-header")!.getBoundingClientRect().bottom,
      overview: document.querySelector('[data-testid="training-session-overview"]')!.getBoundingClientRect().toJSON(),
      phase: document.querySelector('article[id^="phase-"]:last-child')!.getBoundingClientRect().toJSON(),
      width: document.documentElement.scrollWidth,
    }));
    expect(positions.overview.top).toBeGreaterThanOrEqual(positions.header - 1);
    expect(positions.phase.top).toBeGreaterThanOrEqual(positions.overview.bottom - 1);
    expect(positions.width).toBeLessThanOrEqual(width + 1);
    await page.screenshot({ path: testInfo.outputPath(`phase-overview-${width}.png`) });
  }
  const main = page.locator('article.session-phase[data-phase="main"]');
  const edit = main.locator("summary").filter({ hasText: /^Eintrag bearbeiten$/ }).first();
  for (const format of ["partner", "team-competition"]) {
    if (await edit.locator("..").getAttribute("open") === null) await edit.click();
    const form = edit.locator("..").locator("form");
    await form.getByRole("combobox", { name: "Format" }).selectOption(format);
    await form.getByRole("button", { name: "Eintrag speichern" }).click();
    await expect(page).toHaveURL(/saved=item/);
    await page.goto("/training/" + id);
    await edit.click();
    await expect(form.getByRole("combobox", { name: "Format" })).toHaveValue(format);
    await edit.click();
  }
  await page.locator("summary").filter({ hasText: /^Versionen$/ }).click();
  await expect(page.getByRole("button", { name: "Snapshot erstellen", exact: true })).toBeVisible();
  await page.locator("summary").filter({ hasText: /^Als Vereinsvorlage speichern$/ }).click();
  await expect(page.getByRole("textbox", { name: /^Vorlagenname/ })).toBeVisible();
});
