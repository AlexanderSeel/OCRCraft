import { toDraftSelection } from "../src/components/training/quick-create-draft-client";
import type { TrainingDraft } from "../src/domain/training/draft";
import { expect, test } from "@playwright/test";

test("media notes survive collapsing and muscle diagrams only mount on demand", async ({ page }) => {
  await page.goto("/media?review=pending&source=ai_generated");
  const card = page.locator("article.catalog-card").first();
  const review = card.locator("summary").filter({ hasText: "Prüfen und verwalten" });
  const note = card.locator("textarea[name=reviewNotes]");
  await expect(review).toBeVisible();
  await expect(note).toHaveCount(0);
  await review.click();
  await note.fill("Test draft");
  await review.click();
  await expect(note).toBeHidden();
  await review.click();
  await expect(note).toHaveValue("Test draft");
  await page.goto("/exercises");
  const muscles = page.locator("article.catalog-card").filter({ hasText: "Muskelkarte" }).first();
  await expect(muscles).toBeVisible();
  await expect(page.locator(".muscle-figure")).toHaveCount(0);
  await muscles.getByText("Muskelkarte", { exact: true }).click();
  await expect(muscles.locator(".muscle-figure").first()).toBeVisible();
});

test("phase availability is searchable and keeps the planner on the page", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  for (const suffix of ["", "?planner=manual", "?planner=detailed"]) {
    await page.goto("/training/builder" + suffix);
    const selection = page.locator("details").filter({ has: page.locator("summary").filter({ hasText: "Passend für Gruppe" }) }).last();
    await selection.locator("summary").first().click();
    const search = selection.getByRole("searchbox", { name: "Übungen durchsuchen" });
    await expect(search).toBeVisible();
    await expect(selection.locator("h4")).toHaveCount(3);
    await search.fill("zz-unknown-zz");
    await expect(selection.locator("li")).toHaveCount(0);
    await search.clear();
    await expect(selection.locator("li").first()).toBeVisible();
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  }
});

test("a station proposal preserves the other phases, duration and review contract", async ({ page }) => {
  const loaded = page.waitForResponse("**/api/training/draft/manual");
  await page.goto("/training/builder?planner=detailed");
  const response = await loaded;
  const { request } = response.request().postDataJSON();
  const { options } = await response.json();
  const balance = options.find((item: { name: string }) => item.name === "Einbeinstand");
  const settings = { ...request, preferredExerciseIds: [balance.exerciseId], mainExerciseCount: 1,
    mainPartExerciseCounts: [1], participantCount: 8, groupSplitCount: undefined, formats: ["circuit"] };
  const generated = await page.request.post("/api/training/draft", { data: settings });
  expect(generated.ok()).toBe(true);
  const draft: TrainingDraft = await generated.json();
  const reviewed = toDraftSelection(draft);
  expect(reviewed.phases[1].items[0].exerciseId).toBe(balance.exerciseId);
  const data = { request: settings, title: reviewed.title, reviewed };
  const proposal = await page.request.post("/api/training/draft/review?adjust=stations", { data });
  expect(proposal.ok()).toBe(true);
  const result = await proposal.json();
  expect(result.changes).toHaveLength(1);
  const next = toDraftSelection(result.draft);
  expect(next.phases[0]).toEqual(reviewed.phases[0]);
  expect(next.phases[2]).toEqual(reviewed.phases[2]);
  expect(next.phases[1].items[0].exerciseId).not.toEqual(balance.exerciseId);
  expect(next.phases[1].items[0].durationMinutes).toBe(reviewed.phases[1].items[0].durationMinutes);
  const verified = await page.request.post("/api/training/draft/review", { data: { ...data, reviewed: next } });
  expect(verified.ok()).toBe(true);
});

test("admin distinguishes fields from trainer and image approval", async ({ page }) => {
  await page.goto("/admin?tab=overview&reports=1");
  await expect(page.getByText("Aktiv mit aktueller Trainerfreigabe")).toBeVisible();
  await expect(page.getByText("Aktiv mit freigegebenem Bild")).toBeVisible();
});

test("manual changes require confirmation and undo as a single edit", async ({ page }) => {
  await page.goto("/training/builder?planner=manual");
  await page.getByRole("spinbutton", { name: "Teilnehmer", exact: true }).fill("8");
  await page.getByText("+ Übung suchen", { exact: true }).nth(1).click();
  await page.getByRole("button", { name: /^Hinzufügen · Einbeinstand/ }).click();
  const review = page.getByRole("button", { name: /^Stationswechsel prüfen/ });
  await review.click();
  const dialog = page.getByRole("dialog");
  await expect(dialog).toContainText("Run-Walk-Intervalle");
  await dialog.getByRole("button", { name: "Abbrechen" }).click();
  const original = page.getByRole("button", { name: /^Ersetzen · Einbeinstand/ });
  await expect(original).toBeVisible();
  await review.click();
  await dialog.getByRole("button", { name: "Änderungen übernehmen" }).click();
  await expect(page.getByRole("button", { name: /^Ersetzen · Run-Walk-Intervalle/ })).toBeVisible();
  await page.getByRole("button", { name: "Rückgängig", exact: true }).click();
  await expect(original).toBeVisible();
});
