import { expect, test } from "@playwright/test";
import type { TrainingDraft } from "../src/domain/training/draft";

test("direct club start retains group values across template changes and rejects missing groups", async ({ page }) => {
  await page.goto("/groups?preset=kids");
  const form = page.locator('[data-tour="group-create"] form');
  await form.locator('[name="name"]').fill("Mittwochstraining");
  await form.locator('[name="defaultParticipantCount"]').fill("11");
  await form.getByRole("button", { name: "Gruppe anlegen", exact: true }).click();
  await expect(page).toHaveURL(/saved=created/);
  await page.getByRole("button", { name: "Liste", exact: true }).click();
  await expect(page.getByTestId("overview-layout")).toHaveAttribute("data-view", "list");
  const start = page.locator('[data-tour="group-cards"]').getByRole("link", { name: "Training planen" }).first();
  await expect(start).toBeVisible();
  const href = await start.getAttribute("href");
  await start.click();
  await expect(page).toHaveURL(/quick-create\?group=/);
  await expect(page.getByText(/80 \/ 20 \/ 0 %/)).toBeVisible();
  await page.getByRole("combobox", { name: /Trainingsvorlage auswählen/ }).selectOption({ index: 1 });
  await expect(page.getByRole("dialog")).toContainText("6–9");
  await page.getByRole("button", { name: "Vorlage übernehmen" }).click();
  await expect(page.getByRole("textbox", { name: "Alter / Bereich" })).toHaveValue("6–9");
  const participants = page.getByRole("spinbutton", { name: "Teilnehmer" });
  await expect(participants).toHaveValue("11");
  await participants.fill("205");
  const next = page.getByRole("button", { name: "Weiter", exact: true });
  await expect(next).toBeDisabled();
  await participants.fill("10");
  for (let i = 0; i < 4; i++) await next.click();
  const request = page.waitForRequest("**/api/training/draft");
  await page.getByRole("button", { name: "Trainingsentwurf erstellen", exact: true }).click();
  expect((await request).postDataJSON()).toMatchObject({
    groupId: new URL(href!, page.url()).searchParams.get("group"),
    audience: "kids", minAge: 6, maxAge: 9, participantCount: 10, durationMinutes: 60, groupSplitCount: 3,
  });
  await page.goto("/quick-create");
  await expect(page.getByTestId("quick-create-recovery")).toBeHidden();
  await page.goto("/quick-create?group=unknown");
  await expect(page.getByText(/Diese Gruppe ist nicht verfügbar/)).toBeVisible();
  await expect(page.getByRole("button", { name: "Weiter", exact: true })).toHaveCount(0);
});

test("edited selection is checked after reload and only one save is offered", async ({ page }) => {
  await page.goto("/training/builder?planner=detailed");
  await page.getByRole("button", { name: "Lokal planen", exact: true }).click();
  const replacement = page.waitForResponse("**/api/training/draft/replace-item");
  await page.getByRole("button", { name: "Leichter", exact: true }).first().click();
  const edited: TrainingDraft = await (await replacement).json();
  const notice = page.getByTestId("builder-recovery");
  await expect(notice).toContainText("Planung auf diesem Gerät gesichert");
  await page.reload();
  const save = page.getByRole("button", { name: "Training speichern", exact: true });
  await expect(save).toBeDisabled();
  const review = page.waitForResponse("**/api/training/draft/review");
  let saves = 0;
  page.on("request", (request) => { if (request.url().endsWith("/draft/persist")) saves++; });
  await notice.getByRole("button", { name: "Planung wiederherstellen" }).click();
  const response = await review;
  expect(response.ok()).toBe(true);
  const reviewed: TrainingDraft = await response.json();
  // Phase and row IDs belong to the preview. Exercise IDs and all coaching data must survive.
  const content = (draft: TrainingDraft) => draft.session.phases.map(({ kind, title, items }) => ({
    kind, title, items: items.map(({ exercise, durationMinutes, format, levelLabel, instructions, programming, mainPartIndex, mainPartTitle }) =>
      ({ exercise, durationMinutes, format, levelLabel, instructions, programming, mainPartIndex, mainPartTitle })),
  }));
  expect(content(reviewed)).toEqual(content(edited));
  // A stored AI selection can be checked without contacting an external provider.
  const ai = response.request().postDataJSON();
  ai.request.builderMode = "ai";
  const aiReview = await page.request.post("/api/training/draft/review", { data: ai });
  expect(aiReview.ok()).toBe(true);
  expect((await aiReview.json()).source).toBe("ai");
  ai.reviewed.phases[1].items[0].durationMinutes++;
  expect((await page.request.post("/api/training/draft/review", { data: ai })).status()).toBe(422);
  await expect(save).toBeEnabled();
  expect(saves).toBe(0);
  await save.click();
  await expect(page.getByRole("button", { name: "Training gespeichert", exact: true })).toBeDisabled();
  expect(saves).toBe(1);
  await expect(page.getByText(/Dieser Entwurf ist noch nicht gespeichert/)).toHaveCount(0);
  await expect(notice).toBeHidden();
});

test("compact planning blocks in-flight edits and rejects a stale exercise on recovery", async ({ page }) => {
  await page.goto("/training/builder");
  const count = page.getByRole("spinbutton", { name: "Teilnehmer", exact: true });
  let release!: () => void;
  const blocked = new Promise<void>((resolve) => { release = resolve; });
  await page.route("**/api/training/draft", async (route) => {
    await blocked;
    await route.continue();
  });
  await page.getByRole("button", { name: "Quickplan erstellen" }).click();
  await expect(count).toBeDisabled();
  release();
  await expect(page.getByRole("button", { name: "Training speichern" })).toBeEnabled();
  const notice = page.getByTestId("quick-planner-recovery");
  await expect(notice).toContainText("Planung auf diesem Gerät gesichert");
  await page.evaluate(() => {
    const key = "ocrcraft-quick-planner-recovery-v1";
    const raw = JSON.parse(localStorage.getItem(key)!);
    raw.value.selection.phases[0].items[0].exerciseId = "removed-exercise";
    raw.value.trainerReviewed = true;
    localStorage.setItem(key, JSON.stringify(raw));
  });
  await page.reload();
  await notice.getByRole("button", { name: "Planung wiederherstellen" }).click();
  await expect(notice.getByRole("alert")).toContainText(/Aufwärmen · #1.*Vorschau/);
  await expect(page.getByRole("button", { name: "Training speichern" })).toHaveCount(0);
  await expect(count).toBeEditable();
});

test("guided planner preserves the draft across Back and a temporary review outage", async ({ page }) => {
  await page.goto("/quick-create");
  const next = page.getByRole("button", { name: "Weiter", exact: true });
  for (let step = 0; step < 4; step++) await next.click();
  await page.getByRole("button", { name: "Trainingsentwurf erstellen", exact: true }).click();
  const save = page.getByRole("button", { name: "Training speichern", exact: true });
  await expect(save).toBeEnabled();
  await page.getByRole("button", { name: "Zurück", exact: true }).click();
  await next.click();
  await expect(save).toBeEnabled();
  const notice = page.getByTestId("quick-create-recovery");
  await expect(notice).toContainText("Planung auf diesem Gerät gesichert");
  await page.reload();
  await page.route("**/api/training/draft/review", (route) => route.abort(), { times: 1 });
  await notice.getByRole("button", { name: "Planung wiederherstellen" }).click();
  await expect(notice.getByRole("alert")).toContainText("lokal gesichert");
  await expect(save).toBeDisabled();
  await notice.getByRole("button", { name: "Auswahl erneut prüfen" }).click();
  await expect(save).toBeEnabled();
  await expect(notice.getByRole("alert")).toHaveCount(0);
});

test("applying a template preserves a trainer's existing exclusions", async ({ page }) => {
  await page.goto("/quick-create");
  const count = page.getByRole("spinbutton", { name: "Teilnehmer" });
  await count.fill("13");
  const notice = page.getByTestId("quick-create-recovery");
  await expect(notice).toContainText("Planung auf diesem Gerät gesichert");
  await page.evaluate(() => {
    const key = "ocrcraft-quick-create-recovery-v1";
    const snapshot = JSON.parse(localStorage.getItem(key)!);
    snapshot.value.avoidBodyRegions = ["calves"];
    localStorage.setItem(key, JSON.stringify(snapshot));
  });
  await page.reload();
  await notice.getByRole("button", { name: "Planung wiederherstellen" }).click();
  await page.getByRole("combobox", { name: /Trainingsvorlage auswählen/ }).selectOption("adult-ocr-base-engine");
  await page.getByRole("button", { name: "Vorlage übernehmen" }).click();
  for (let i = 0; i < 4; i++) await page.getByRole("button", { name: "Weiter", exact: true }).click();
  const request = page.waitForRequest("**/api/training/draft");
  await page.getByRole("button", { name: "Trainingsentwurf erstellen", exact: true }).click();
  const input = (await request).postDataJSON();
  expect(input.avoidBodyRegions).toEqual(["calves"]);
  expect(input.bodyRegions).not.toContain("calves");
});
