import { expect, type Page } from "@playwright/test";

export async function createInactiveLocalProvider(page: Page, name: string) {
  // Local adapter needs no secret and this test never contacts a provider.
  await page.goto("/admin?tab=settings");
  await page.getByRole("button", { name: "+ AI hinzufügen", exact: true }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByRole("combobox", { name: "Provider", exact: true }).selectOption("openai-compatible");
  await dialog.getByRole("textbox", { name: "Anzeigename", exact: true }).fill(name);
  await dialog.getByRole("textbox", { name: "Base URL", exact: true }).fill("http://127.0.0.1:11434/v1");
  await dialog.getByLabel(/^Textmodell/).fill("test-model");
  await dialog.getByRole("checkbox", { name: "Trainingsgenerierung", exact: true }).check();
  await dialog.getByRole("checkbox", { name: "AI-Instanz aktivieren", exact: true }).uncheck();
  await dialog.getByRole("button", { name: "Speichern", exact: true }).click();
  await expect(page).toHaveURL(/aiSaved=/);
  await expect(dialog).toBeHidden();
  await page.reload();
}
