import { expect, test } from "@playwright/test";
import type { TrainingDraft } from "../src/domain/training/draft";

test("club age presets and editable mixed ranges work in all three planners", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  for (const path of ["/quick-create", "/training/builder", "/training/builder?planner=detailed"]) {
    await page.goto(path);
    const age = page.getByRole("textbox", { name: /^Alter/ });
    await expect(age).toHaveValue("6+");
    for (const [id, label, range] of [
      ["kids", "Kids", "6–9"], ["youth", "Jugend", "9–14"], ["adults", "Erwachsene", "18+"], ["mixed", "Gemischt", "6+"],
    ]) {
      if (path === "/quick-create") await page.getByRole("button", { name: new RegExp("^" + label + " ·") }).click();
      else await page.getByRole("combobox", { name: "Zielgruppe" }).selectOption(id);
      await expect(age).toHaveValue(range);
    }
    await expect(page.getByRole("button", { name: /Beide Kindergruppen/ })).toBeHidden();
    await page.getByText("Altersbereich auswählen", { exact: true }).click();
    await page.getByRole("button", { name: /Beide Kindergruppen/ }).click();
    await expect(age).toHaveValue("6–14");
    await page.getByRole("button", { name: /Jugend und Erwachsene/ }).click();
    await expect(age).toHaveValue("9+");
    await age.fill("7–13");
    await expect(age).toHaveValue("7–13");
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    if (path === "/quick-create") {
      await age.scrollIntoViewIfNeeded();
      await page.screenshot({ path: "artifacts/ui-ux-review/age-ranges.png" });
    }
  }
});

test("offline replacement survives undo, redo, save and reopening", async ({ page }) => {
  await page.goto("/training/builder?planner=detailed");
  const generated = page.waitForResponse("**/api/training/draft");
  await page.getByRole("button", { name: "Lokal planen", exact: true }).click();
  const original: TrainingDraft = await (await generated).json();
  const updated = page.waitForResponse("**/api/training/draft/replace-item");
  await page.getByRole("button", { name: "Leichter", exact: true }).first().click();
  const replacement = await updated;
  expect(replacement.ok()).toBe(true);
  const preview: TrainingDraft = await replacement.json();
  const firstItem = preview.session.phases[0].items[0];
  expect(firstItem.exercise.id).not.toEqual(original.session.phases[0].items[0].exercise.id);
  await page.getByRole("button", { name: "Rückgängig", exact: true }).click();
  await page.getByRole("button", { name: "Wiederholen", exact: true }).click();
  const saved = page.waitForResponse("**/api/training/draft/persist");
  await page.getByRole("button", { name: "Training speichern", exact: true }).click();
  const response = await saved;
  expect(response.ok()).toBe(true);
  const { id, draft }: { id: string; draft: TrainingDraft } = await response.json();
  const selection = (value: TrainingDraft) => value.session.phases.map((phase) =>
    phase.items.map(({ exercise, durationMinutes, format, levelLabel, programming }) =>
      [exercise.id, durationMinutes, format, levelLabel, programming]));
  expect(selection(draft)).toEqual(selection(preview));
  const tampered = response.request().postDataJSON();
  tampered.reviewed.phases[0].items[0].instructions = "unreviewed";
  expect((await page.request.post("/api/training/draft/persist", { data: tampered })).status()).toBe(422);
  await page.goto(`/training/${id}/trainer`);
  await expect(page.getByRole("main")).toContainText(firstItem.exercise.name);
});

test("planning and recent sessions precede statistics on mobile", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/");
  const starts = page.getByRole("region", { name: "Schnellaktionen" });
  await expect(starts.getByRole("link")).toHaveCount(3);
  for (const [index, href] of ["/quick-create", "/training/templates", "/training/builder?planner=manual"].entries()) {
    await expect(starts.getByRole("link").nth(index)).toHaveAttribute("href", href);
  }
  const recent = page.getByRole("heading", { name: "Letzte Trainings" });
  await expect(recent).toBeInViewport();
  const stats = page.getByRole("region", { name: "Dashboard Kennzahlen" });
  expect((await recent.boundingBox())!.y).toBeLessThan((await stats.boundingBox())!.y);
  await page.screenshot({ path: "artifacts/ui-ux-review/dashboard-start.png" });
});

test("Excel import stays compact, reopens on error and redirects to the imported session", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/training");
  const file = page.getByLabel("XLSX-Datei");
  await expect(file).toBeHidden();
  await page.getByText("Training aus Excel importieren", { exact: true }).click();
  await file.setInputFiles({ name: "invalid.xlsx", mimeType: "application/octet-stream", buffer: Buffer.from("invalid") });
  await page.getByRole("button", { name: "Import prüfen", exact: true }).click();
  await expect(page.getByRole("alert").filter({ hasText: "Excel-Import" })).toBeVisible();
  await expect(file).toBeVisible();

  await page.goto("/quick-create");
  for (let i = 0; i < 4; i++) await page.getByRole("button", { name: "Weiter", exact: true }).click();
  await page.getByRole("button", { name: "Trainingsentwurf erstellen", exact: true }).click();
  const saved = page.waitForResponse("**/api/training/draft/persist");
  await page.getByRole("button", { name: "Training speichern", exact: true }).click();
  const { id } = await (await saved).json();
  const exported = await page.request.get(`/api/training/${id}/excel`);
  expect(exported.ok()).toBe(true);
  await page.goto("/training");
  await page.screenshot({ path: "artifacts/ui-ux-review/training-start.png" });
  await page.getByText("Training aus Excel importieren", { exact: true }).click();
  await file.setInputFiles({ name: "training.xlsx", mimeType: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", buffer: await exported.body() });
  await page.getByRole("button", { name: "Import prüfen", exact: true }).click();
  await expect(page.getByText(/Letzte Übung \d+ min/)).toBeVisible();
  await page.getByRole("button", { name: "Bestätigen und speichern", exact: true }).click();
  await expect(page).toHaveURL(/\/training\/[\da-f-]+\?saved=excel-import/);
  expect(page.url()).not.toContain(id);
});
