import { test, expect } from "@playwright/test";
import { writeFile } from "node:fs/promises";

test("measure navigation and next usable action", async ({ page }, testInfo) => {
  test.skip(process.env.OCRCRAFT_BENCHMARK !== "1", "Opt-in performance sample");
  test.setTimeout(240_000);
  await page.setViewportSize({ width: 1440, height: 950 });
  await page.goto("/");
  const rows = [];
  for (const pause of [0, 400, 2700, 400]) {
    for (const path of ["/training", "/groups", "/exercises", "/games", "/obstacles", "/media", "/"]) {
      // Model a trainer pausing to read the page before navigating.
      await page.waitForTimeout(pause);
      const old = await page.locator("h1").first().textContent();
      const start = Date.now();
      await page.locator('.rail-nav a[href="' + path + '"]').click({ timeout: 8000 });
      await page.waitForFunction(([target, previous]) =>
        location.pathname === target && document.querySelector("h1")?.textContent !== previous &&
        document.querySelector(".rail-nav a[aria-current=page]")?.getAttribute("href") === target,
      [path, old], { timeout: 15000 });
      const ready = Date.now() - start;
      let input = 0;
      if (path !== "/") {
        const choices = page.locator(".catalog-views button");
        await choices.first().click({ timeout: 6000 });
        await expect(choices.first()).toHaveAttribute("aria-pressed", "true", { timeout: 4000 });
        input = Date.now() - start - ready;
        await choices.nth(1).click({ timeout: 6000 });
      }
      const request = await page.evaluate(target => {
        const entry = (performance.getEntriesByType("resource") as PerformanceResourceTiming[])
          .filter(e => e.name.includes("_rsc") && new URL(e.name).pathname === target).at(-1);
        return entry && [Math.round(entry.duration), entry.encodedBodySize, entry.decodedBodySize];
      }, path);
      rows.push({ start, path, pause, ready, input, request });
      console.log(path, pause, ready, input);
    }
  }
  await writeFile(testInfo.outputPath("navigation.json"), JSON.stringify(rows));
});
