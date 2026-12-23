import { expect, test } from "@playwright/test";

test.use({ storageState: { cookies: [], origins: [] } });

test("personal sign-in keeps the identity and never asks for a club code", async ({ page }) => {
  await page.goto("/login");
  const identity = page.getByLabel("E-Mail oder Benutzername");
  const password = page.getByLabel("Passwort");
  const signIn = page.getByRole("button", { name: "Anmelden", exact: true });
  await expect(page.locator("input[name=code]")).toHaveCount(0);
  await identity.fill("test.login");
  await password.fill("wrong-password");
  await signIn.click();
  const error = page.locator("form").getByRole("alert");
  await expect(error).toContainText("Passwort");
  await expect(error).not.toContainText("Vereinscode");
  await expect(identity).toHaveValue("test.login");
  await password.fill("test-only-e2e-password");
  await signIn.click();
  await expect(page).toHaveURL("/");
  await expect(identity).toHaveCount(0);
  await page.goto("/exercises");
  await expect(page).toHaveURL("/exercises");
});

test("club sign-in is an explicit alternative with only one credential field", async ({ page }) => {
  await page.goto("/");
  await page.getByLabel("E-Mail oder Benutzername").fill("e2e@ocrcraft.local");
  await page.getByRole("button", { name: "Mit Vereinscode anmelden" }).click();
  await expect(page.locator("input[name=password]")).toHaveCount(0);
  await page.getByLabel("Vereinscode").fill("ocrcraft-e2e-access");
  await page.getByRole("button", { name: "Anmelden", exact: true }).click();
  await expect(page.locator("input[name=identity]")).toHaveCount(0);
  await page.goto("/exercises");
  await expect(page).toHaveURL("/exercises");
});
