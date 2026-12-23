import { expect, test } from "@playwright/test";

test("catalogue switches density without losing cards, primary actions or focus", async ({ page }) => {
  for (const route of ["games", "exercises", "obstacles", "training/templates"]) {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto("/" + route);
    const cards = page.locator(".catalog-items > article");
    const count = await cards.count();
    expect(count).toBeGreaterThan(1);
    const primary = cards.first().locator(".entry-actions a").first();
    const href = await primary.getAttribute("href");
    for (const view of ["Klein", "Liste", "Groß", "Detail"]) {
      const button = page.getByRole("button", { name: view, exact: true });
      await button.focus();
      await button.press("Enter");
      await expect(button).toBeFocused();
      await expect(button).toHaveAttribute("aria-pressed", "true");
      await expect(cards).toHaveCount(count);
      await expect(primary).toBeVisible();
      await expect(primary).toHaveAttribute("href", href!);
      const sameRow = await cards.evaluateAll(([a,b]) => a.getBoundingClientRect().top === b.getBoundingClientRect().top);
      expect(sameRow).toBe(view === "Klein" || view === "Groß");
    }
    await page.getByRole("button", { name: "Liste", exact: true }).click();
    for (const width of [320,390,768]) {
      await page.setViewportSize({ width, height: 860 });
      await expect(primary).toBeVisible();
      expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    }
  }
});
