import { expect, test } from "@playwright/test";

test("muscle filters support search, cancel, keyboard selection and removal", async ({ page }) => {
  await page.goto("/exercises");
  const trigger = page.getByRole("button", { name: /^Muskelgruppen/ });
  const dialog = page.getByRole("dialog", { name: "Muskelgruppen" });
  const values = page.locator('input[type="hidden"][name=muscle]');
  await trigger.click();
  await dialog.getByRole("button", { name: "Detailbereiche" }).click();
  await dialog.getByRole("searchbox").fill("Bizeps");
  const biceps = dialog.getByRole("checkbox", { name: "Bizeps", exact: true });
  await biceps.press("Space");
  await expect(biceps).toBeChecked();
  await dialog.getByRole("button", { name: "Abbrechen" }).click();
  await expect(values).toHaveCount(0);
  await trigger.click();
  await biceps.check();
  await page.setViewportSize({ width: 375, height: 812 });
  await expect(dialog.getByRole("button", { name: "Fertig (1)" })).toBeInViewport({ ratio: 1 });
  await dialog.getByRole("button", { name: "Karte", exact: true }).click();
  await expect(dialog.locator(".muscle-figure")).toBeVisible();
  await dialog.getByRole("button", { name: "Fertig (1)" }).click();
  await expect(values).toHaveCount(1);
  await expect(values).toHaveValue("biceps");
  await page.setViewportSize({ width: 1280, height: 900 });
  await trigger.click();
  await dialog.getByRole("button", { name: "Auswahl löschen" }).click();
  await dialog.getByRole("button", { name: "Fertig (0)" }).click();
  await expect(values).toHaveCount(0);
});

test("activity sections keep key facts visible at narrow widths", async ({ page }) => {
  await page.goto("/exercises?focus=stretch");
  await page.locator(".entry-title a").first().click();
  await page.setViewportSize({ width: 360, height: 800 });
  const buttons = page.locator(".detail-switcher button");
  await expect(buttons).toHaveCount(5);
  for (const button of await buttons.all()) {
    await button.click();
    await expect(button).toHaveAttribute("aria-pressed", "true");
    await expect(page.locator(".detail-section:visible")).toHaveCount(1);
    await expect(page.locator(".detail-facts")).toContainText("Risiko");
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  }
  await page.getByRole("button", { name: "Muskelgruppen", exact: true }).click();
  await expect(page.locator(".region-readonly")).toBeVisible();
  await expect(page.locator(".region-picker")).toHaveCount(0);
});
