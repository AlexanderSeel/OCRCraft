import { expect, test } from "@playwright/test";
import { createInactiveLocalProvider } from "./local-ai-provider";

test("advanced filters survive dialog dismissal, URL navigation and removal", async ({ page }) => {
  await page.goto("/exercises");
  const filters = page.getByTestId("filter-side-panel");
  const dialog = page.getByRole("dialog");
  for (const [label, name] of [["Muskelgruppen", "muscle"], ["Trainingsfacetten", "facet"]]) {
    const trigger = filters.getByRole("button", { name: new RegExp("^" + label) });
    await trigger.click();
    if (name === "muscle") {
      const tree = dialog.locator(".muscle-tree");
      if (await tree.getAttribute("open") === null) await tree.locator(":scope > summary").click();
      await tree.getByRole("button", { name: "Alle öffnen" }).click();
    }
    const box = name === "muscle" ? dialog.locator('input[type="checkbox"][aria-label]').first() : dialog.getByRole("checkbox").first();
    await box.check();
    await dialog.getByRole("button", { name: /^Fertig/ }).click();
    await expect(trigger).toBeFocused();
    await expect(filters.locator('input[name="' + name + '"]')).toHaveCount(1);
  }
  await filters.getByRole("button", { name: "Filtern", exact: true }).click();
  await expect(page).toHaveURL(/muscle=/);
  await expect(page).toHaveURL(/facet=/);
  await page.reload();
  await expect(filters.getByRole("button", { name: / entfernen$/ })).toHaveCount(2);
  await filters.getByRole("button", { name: / entfernen$/ }).first().click();
  await filters.getByRole("button", { name: "Filtern", exact: true }).click();
  await expect(page).not.toHaveURL(/muscle=/);
  await expect(page).toHaveURL(/facet=/);
});

test("catalogue toolbar stays with the results and the filter bar uses the available width", async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  for (const route of ["/exercises", "/games", "/training", "/groups", "/media", "/obstacles", "/training/templates"]) {
    await page.goto(route);
    const filters = page.getByTestId("filter-side-panel");
    await expect(filters.getByRole("combobox", { name: "Pro Seite" })).toBeVisible();
    await expect(page.locator(".result-toolbar").getByRole("group", { name: "Übersichtsdarstellung" })).toBeVisible();
    const width = await page.locator(".catalog-workspace").first().evaluate(element => element.clientWidth);
    expect(await filters.evaluate(element => element.clientWidth)).toBeGreaterThan(width * .95);
  }
});

test("provider edit buttons remain reachable without horizontal scrolling", async ({ page }) => {
  const name = `Layout regression ${Date.now()}`;
  await createInactiveLocalProvider(page, name);
  const table = page.getByRole("table", { name: "AI-Instanzen" });
  await expect(table).toBeVisible();
  for (const width of [320, 390, 768, 1440, 1920]) {
    await page.setViewportSize({ width, height: 900 });
    const edit = table.getByRole("row").filter({ hasText: name }).getByRole("button", { name: "Bearbeiten", exact: true });
    await expect(edit).toBeVisible();
    expect(await edit.evaluate(button => button.getBoundingClientRect().right <= innerWidth)).toBe(true);
    expect(await table.evaluate(element => element.scrollWidth <= element.parentElement!.clientWidth + 1)).toBe(true);
  }
});
