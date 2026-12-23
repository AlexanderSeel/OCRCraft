import { expect, test } from "@playwright/test";
import { createInactiveLocalProvider } from "./local-ai-provider";

test("AI instance can be saved, activated and deactivated with its assignments intact", async ({ page }) => {
  const name = `Activation regression ${Date.now()}`;
  await createInactiveLocalProvider(page, name);
  const dialog = page.getByRole("dialog");
  const row = page.getByRole("row").filter({ hasText: name });
  await expect(row).toContainText("Inaktiv");
  await expect(row).toContainText("Trainingsgenerierung");
  for (const enabled of [true, false, true, false]) {
    await row.getByRole("button", { name: "Bearbeiten", exact: true }).click();
    await dialog.getByRole("checkbox", { name: "AI-Instanz aktivieren", exact: true }).setChecked(enabled);
    await dialog.getByRole("button", { name: "Speichern", exact: true }).click();
    await expect(dialog).toBeHidden();
    await expect(page.getByText("AI-Konfiguration wurde gespeichert.", { exact: true })).toBeVisible();
    await expect(row).toContainText(enabled ? "Bereit" : "Inaktiv");
    await expect(page).not.toHaveURL(/aiError=/);
    await page.reload();
    await expect(row).toContainText(enabled ? "Bereit" : "Inaktiv");
    await expect(row).toContainText("Trainingsgenerierung");
    await expect(row).toContainText("test-model");
  }
  await row.getByRole("button", { name: "Bearbeiten", exact: true }).click();
  await dialog.getByRole("checkbox", { name: "AI-Instanz aktivieren", exact: true }).check();
  await dialog.getByLabel(/^Textmodell/).fill("");
  await dialog.getByRole("button", { name: "Speichern", exact: true }).click();
  await expect(page).toHaveURL(/aiError=/);
  await page.reload();
  await expect(row).toContainText("Inaktiv");
  await expect(row).toContainText("test-model");
  await expect(row).toContainText("Trainingsgenerierung");
});
