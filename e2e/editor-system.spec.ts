import { expect, test } from "@playwright/test";
import { createInactiveLocalProvider } from "./local-ai-provider";

test("provider editor keeps typed text, focus and unsaved state across a nested confirmation", async ({ page }) => {
  const name = "Dialog regression " + Date.now();
  await createInactiveLocalProvider(page, name);
  await page.getByRole("row").filter({ hasText: name }).getByRole("button", { name: "Bearbeiten" }).click();
  const panel = page.getByRole("dialog", { name: name + " bearbeiten" });
  const url = panel.getByRole("textbox", { name: "Base URL" });
  await url.fill("http://127.0.0.1:1234/v1");
  await expect(url).toBeFocused();
  const remove = panel.getByRole("button", { name: "AI entfernen" });
  await remove.click();
  const confirmation = page.getByRole("dialog", { name: "AI-Instanz entfernen?" });
  await expect(confirmation.getByRole("button", { name: "Abbrechen" })).toBeFocused();
  await page.keyboard.press("Escape");
  await expect(confirmation).toBeHidden();
  await expect(remove).toBeFocused();
  await expect(url).toHaveValue("http://127.0.0.1:1234/v1");
  await page.keyboard.press("Escape");
  await expect(panel).toBeHidden();
});

test("role permissions fit a phone and confirmations submit only the intended action", async ({ page }) => {
  const key = "test_" + Date.now();
  await page.setViewportSize({ width: 320, height: 800 });
  await page.goto("/admin?tab=roles");
  await page.locator("summary").filter({ hasText: "Rolle anlegen" }).click();
  await page.getByRole("textbox", { name: "Schlüssel", exact: true }).fill(key);
  await page.getByRole("textbox", { name: "Name", exact: true }).first().fill(key);
  const grant = page.getByRole("checkbox", { name: "Trainings: Lesen" });
  await grant.check();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(320);
  await page.getByRole("button", { name: "Rolle anlegen", exact: true }).click();
  await expect(page).toHaveURL(/roleSaved=1/);
  const editor = page.locator(".editor-section").filter({ has: page.locator("summary").filter({ hasText: key }) });
  await editor.locator("summary").click();
  await expect(editor.getByRole("checkbox", { name: "Trainings: Lesen" })).toBeChecked();
  await editor.getByRole("button", { name: "Rolle löschen" }).click();
  await page.getByRole("dialog").getByRole("button", { name: "Bestätigen" }).click();
  await expect(page).toHaveURL(/roleSaved=deleted/);
  await expect(editor).toHaveCount(0);
});

test("media inventory runs on demand and retains the gallery filters", async ({ page }) => {
  await page.goto("/media?review=pending&size=24");
  const inventory = page.locator("#media-inventory");
  await inventory.locator("summary").click();
  await expect(inventory.locator("dl")).toHaveCount(0);
  await inventory.getByRole("link", { name: "Speicher prüfen" }).click();
  await expect(page).toHaveURL(/inventory=1/);
  await expect(page).toHaveURL(/review=pending/);
  await expect(page).toHaveURL(/size=24/);
  await expect(inventory.locator("dl")).toBeVisible();
});

test("exercise editor fits small phones with advanced sections expanded", async ({ page }) => {
  await page.goto("/exercises");
  const href = await page.locator("main a[href$='/edit']").first().getAttribute("href");
  await page.setViewportSize({ width: 320, height: 800 });
  await page.goto(href!);
  for (const section of await page.locator("main .editor-section").all()) {
    if (await section.isVisible() && await section.getAttribute("open") === null) await section.locator(":scope > summary").click();
  }
  await expect(page.getByText("Gegenmuskeln / Antagonisten")).toBeVisible();
  const tree = page.locator("main .muscle-tree").first();
  if (await tree.getAttribute("open") === null) await tree.locator(":scope > summary").click();
  await tree.getByRole("button", { name: "Alle öffnen" }).click();
  const region = tree.locator("details input[type=checkbox]:enabled").first();
  await region.check();
  const emphasis = tree.locator(".muscle-emphasis").first();
  await emphasis.getByRole("button", { name: /als Sekundärmuskel/ }).click();
  await expect(emphasis.getByRole("button", { name: /als Sekundärmuskel/ })).toHaveAttribute("aria-pressed", "true");
  await page.getByRole("combobox", { name: "Sprache", exact: true }).selectOption("en");
  await expect(emphasis.getByRole("button", { name: /Mark as secondary/ })).toHaveAttribute("aria-pressed", "true");
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(320);
});


test("database reset keeps the confirmation phrase mandatory and cancels without submitting", async ({ page }) => {
  await page.goto("/admin?tab=database");
  const trigger = page.getByRole("button", { name: "Datenbank zurücksetzen" });
  await trigger.click();
  const dialog = page.getByRole("dialog", { name: "Alle gespeicherten Daten löschen?" });
  const phrase = dialog.getByRole("textbox");
  await expect(phrase).toHaveAttribute("required", "");
  await expect(phrase).toHaveAttribute("pattern", "OCRCRAFT ZURÜCKSETZEN");
  await phrase.fill("invalid");
  expect(await phrase.evaluate((input: HTMLInputElement) => input.validity.patternMismatch)).toBe(true);
  await page.keyboard.press("Escape");
  await expect(trigger).toBeFocused();
  await expect(page).toHaveURL(/tab=database$/);
});
