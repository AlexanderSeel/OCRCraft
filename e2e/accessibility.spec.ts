import { expect, test, type Page } from "@playwright/test";

const AUDIT_ROUTES = [
  "/",
  "/training",
  "/training/templates",
  "/exercises",
  "/exercises/new",
  "/exercises/ai-drafts",
  "/games",
  "/obstacles",
  "/groups",
  "/groups/safety-profiles",
  "/media",
  "/quick-create",
  "/training/builder",
  "/training/builder?planner=manual",
  "/admin/outdoor-variants",
  "/admin?tab=overview",
  "/admin?tab=settings",
  "/help",
] as const;

async function collectBasicAccessibilityIssues(page: Page): Promise<readonly string[]> {
  return page.evaluate(() => {
    const issues: string[] = [];
    const describe = (element: Element) => {
      const id = element.id ? `#${element.id}` : "";
      return `${element.tagName.toLowerCase()}${id}`;
    };
    const hasAccessibleName = (element: Element) => {
      const ariaLabel = element.getAttribute("aria-label")?.trim();
      if (ariaLabel) return true;
      const labelledBy = element.getAttribute("aria-labelledby");
      if (labelledBy?.split(/\s+/).some((id) => document.getElementById(id)?.textContent?.trim())) return true;
      if (element instanceof HTMLInputElement || element instanceof HTMLSelectElement || element instanceof HTMLTextAreaElement) {
        if (element.labels && element.labels.length > 0) return true;
        if (element instanceof HTMLInputElement && ["hidden", "submit", "button"].includes(element.type)) return true;
        if (element.getAttribute("placeholder")?.trim()) return true;
      }
      return Boolean(element.textContent?.trim());
    };

    if (document.querySelectorAll("main").length !== 1) issues.push("page must expose exactly one main landmark");
    if (document.querySelectorAll("h1").length !== 1) issues.push("page must expose exactly one h1");

    const ids = new Set<string>();
    for (const element of document.querySelectorAll("[id]")) {
      if (ids.has(element.id)) issues.push(`duplicate id: ${element.id}`);
      ids.add(element.id);
    }

    for (const image of document.querySelectorAll("img")) {
      if (!image.hasAttribute("alt")) issues.push(`${describe(image)} has no alt attribute`);
    }

    for (const element of document.querySelectorAll("input:not([type='hidden']), select, textarea, button, a[href]")) {
      if (!hasAccessibleName(element)) issues.push(`${describe(element)} has no accessible name`);
      const tabindex = element.getAttribute("tabindex");
      if (tabindex && Number(tabindex) > 0) issues.push(`${describe(element)} uses positive tabindex`);
    }

    return issues;
  });
}

for (const route of AUDIT_ROUTES) {
  test(`basic accessibility contract: ${route}`, async ({ page }) => {
    await page.goto(route, { waitUntil: "domcontentloaded" });
    await expect(page.locator("main")).toBeVisible();
    expect(await collectBasicAccessibilityIssues(page)).toEqual([]);
  });
}

test("skip link is the first keyboard stop and moves focus to main", async ({ page }) => {
  await page.goto("/exercises", { waitUntil: "domcontentloaded" });
  await page.keyboard.press("Tab");
  const skipLink = page.getByRole("link", { name: "Zum Hauptinhalt springen" });
  await expect(skipLink).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(page.locator("#main-content")).toBeFocused();
});

test("quick create audience selection works with keyboard only", async ({ page }) => {
  await page.goto("/quick-create", { waitUntil: "domcontentloaded" });
  const kids = page.getByRole("button", { name: /^Kids/ });
  const youth = page.getByRole("button", { name: /^Jugend/ });
  await kids.waitFor();

  const choiceLayout = await kids.evaluate((element) => {
    const [title, description] = element.querySelectorAll("span");
    return { titleBottom: title.getBoundingClientRect().bottom, descriptionTop: description.getBoundingClientRect().top };
  });
  expect(choiceLayout.descriptionTop).toBeGreaterThanOrEqual(choiceLayout.titleBottom);
  await kids.focus();
  await page.keyboard.press("Enter");
  await expect(kids).toHaveAttribute("aria-pressed", "true");

  await page.keyboard.press("Tab");
  await expect(youth).toBeFocused();
  await page.keyboard.press("Space");
  await expect(youth).toHaveAttribute("aria-pressed", "true");
});

test("theme can be changed by keyboard and persists after reload", async ({ page }) => {
  await page.goto("/admin?tab=settings", { waitUntil: "domcontentloaded" });
  const theme = page.getByRole("combobox", { name: "Darstellung" });
  await theme.waitFor();
  await page.waitForFunction(() => document.documentElement.dataset.themePreference !== undefined);
  await theme.focus();

  await page.keyboard.press("End");
  await page.keyboard.press("Enter");
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
  await expect(page.locator("html")).toHaveAttribute("data-theme-preference", "dark");

  await page.reload();
  await expect(page.locator("html")).toHaveAttribute("data-theme", "dark");
});

test("exercise filter dialog closes with Escape and returns focus to its trigger", async ({ page }) => {
  await page.goto("/exercises", { waitUntil: "domcontentloaded" });
  const trigger = page.getByRole("button", { name: /^Muskelgruppen/ });
  await trigger.click();

  const dialog = page.getByRole("dialog", { name: "Muskelgruppen" });
  await expect(dialog).toBeVisible();
  await expect(dialog.getByRole("button", { name: "Dialog schließen" })).toBeVisible();

  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  await expect(trigger).toBeFocused();
});

test("language switcher changes global navigation and persists after reload", async ({ page }) => {
  await page.goto("/training", { waitUntil: "domcontentloaded" });
  const language = page.getByRole("combobox", { name: "Sprache" });
  await language.selectOption("en");
  await expect(page.locator("html")).toHaveAttribute("lang", "en");
  await expect(page.getByRole("link", { name: "Dashboard" }).first()).toBeVisible();
  await expect(page.getByRole("link", { name: "Exercises" }).first()).toBeVisible();

  await page.reload();
  await expect(page.locator("html")).toHaveAttribute("lang", "en");
  await expect(page.getByRole("combobox", { name: "Language" })).toHaveValue("en");
});

async function openTutorial(page: Page, route: string, title: string) {
  await page.goto(route, { waitUntil: "domcontentloaded" });
  const trigger = page.locator("[data-tour-trigger='guided-help']");
  await expect(trigger).toBeVisible();
  await expect(trigger).toHaveAttribute("data-tour-ready", "true");
  await trigger.click();
  const dialog = page.getByRole("dialog", { name: title });
  await expect(dialog).toBeVisible();
  return { dialog, trigger };
}

test("exercise-create tutorial advances, focuses targets and restores focus after Escape", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog, trigger } = await openTutorial(page, "/exercises/new", "Übung erstellen");
  await expect(dialog.getByText("Grunddaten")).toBeVisible();
  await expect(page.locator("[data-tour='exercise-identity'][data-tour-active='true']")).toBeVisible();

  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(dialog.getByText("Vollständiger Editor")).toBeVisible();
  await expect(page.locator("main[data-tour-active='true']")).toBeVisible();

  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(dialog.getByText("Speichern und prüfen")).toBeVisible();
  await expect(page.locator("[data-tour='exercise-save'][data-tour-active='true']")).toBeVisible();

  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  await expect(page.locator("[data-tour-active='true']")).toHaveCount(0);
  await expect(trigger).toBeFocused();
});

test("obstacle tutorial reaches navigation, workspace and assignment target", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/obstacles", "Hindernis erstellen / zuordnen");

  await expect(dialog.getByText("Bestehende Übung verwenden")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(dialog.getByText("Kandidaten eingrenzen")).toBeVisible();

  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(dialog.getByText("Kandidat prüfen")).toBeVisible();
});

test("critical action popover receives focus and returns it after Escape", async ({ page }) => {
  await page.goto("/media", { waitUntil: "domcontentloaded" });
  await page.locator("summary").filter({ hasText: "Mehrere Bilder bearbeiten" }).click();

  const trigger = page.getByRole("button", { name: "Alle passenden Medien freigeben" });
  await trigger.click();
  const dialog = page.getByRole("dialog", { name: "Alle passenden Medien freigeben?" });
  await expect(dialog).toBeVisible();
  await expect(dialog.getByRole("button", { name: "Abbrechen" })).toBeFocused();

  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  await expect(trigger).toBeFocused();
});

test("training tutorials work in Quick Create and Builder", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const first = await openTutorial(page, "/quick-create", "Quick Create Training");
  await expect(first.dialog.getByText("Gruppe, Alter und Dauer")).toBeVisible();
  await first.dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(first.dialog.getByText("Ziele und Körperregionen")).toBeVisible();
  await page.keyboard.press("Escape");

  await page.goto("/training/builder", { waitUntil: "domcontentloaded" });
  const trigger = page.locator("[data-tour-trigger='guided-help']");
  await expect(trigger).toHaveAttribute("data-tour-ready", "true");
  await trigger.click();
  const builder = page.getByRole("dialog", { name: "Training Builder" });
  await expect(builder.getByText("Planungsweg wählen")).toBeVisible();
});

test("tutorial supports English, reduced motion and mobile viewport", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.setViewportSize({ width: 390, height: 844 });
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "en"));

  const { dialog, trigger } = await openTutorial(page, "/exercises/new", "Create an exercise");
  await expect(dialog.getByText("Core data")).toBeVisible();
  await expect(page.locator("[data-tour='exercise-identity'][data-tour-active='true']")).toBeVisible();
  await expect(dialog).toBeInViewport();

  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  await expect(trigger).toBeFocused();
});

test("help center tutorial explains its workspace and glossary sections", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/help", "Hilfezentrum");

  await expect(page.locator("[data-tour='help-reopen'][data-tour-active='true']")).toBeVisible();
  await expect(dialog.getByRole("button", { name: "Zum Element springen" })).toBeEnabled();
  await dialog.getByRole("button", { name: "Zum Element springen" }).click();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='help-workspaces'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='help-glossary'][data-tour-active='true']")).toBeVisible();
});

test("media tutorial covers filters, batch actions and review cards", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/media", "Medienreview");

  await expect(page.locator("[data-tour='media-filters'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='media-batch'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='media-review'][data-tour-active='true']")).toBeVisible();
});

test("outdoor tutorial covers audit, enrichment and candidate review", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/admin/outdoor-variants", "Outdoor-Varianten");

  await expect(page.locator("[data-tour='outdoor-audit'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='outdoor-enrichment'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='outdoor-candidates'][data-tour-active='true']")).toBeVisible();
});

test("AI draft tutorial separates proposal, review and approval", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/exercises/ai-drafts", "AI-Entwürfe prüfen");
  await expect(page.getByRole("button", { name: /Alle freigeben|Mehrere auswählen/ })).toHaveCount(0);

  await expect(page.locator("[data-tour='ai-draft-create'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='ai-draft-review'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='ai-draft-filters'][data-tour-active='true']")).toBeVisible();
});

test("groups tutorial covers creation, filtering and defaults", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/groups", "Gruppen");

  await expect(page.locator("[data-tour='group-create'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='group-filters'][data-tour-active='true']")).toBeVisible();
  await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='group-results'][data-tour-active='true']")).toBeVisible();
});


test("mobile navigation exposes 44px touch targets on every primary destination", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/exercises", { waitUntil: "domcontentloaded" });
  const links = page.locator("nav[aria-label='Hauptnavigation mobil'] a");
  await expect(links).toHaveCount(11);
  const boxes = await links.evaluateAll((elements) => elements.map((element) => {
    const box = element.getBoundingClientRect();
    return { width: box.width, height: box.height, text: element.textContent?.trim() ?? "" };
  }));
  for (const box of boxes) {
    expect(box.height, `${box.text} touch target height`).toBeGreaterThanOrEqual(44);
    expect(box.width, `${box.text} touch target width`).toBeGreaterThanOrEqual(44);
  }
});

test("reduced-motion preference suppresses long transitions and animations", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/exercises", { waitUntil: "domcontentloaded" });
  const timings = await page.evaluate(() => {
    const element = document.querySelector("main");
    if (!element) return null;
    const style = getComputedStyle(element);
    return {
      transition: style.transitionDuration,
      animation: style.animationDuration,
    };
  });
  expect(timings).not.toBeNull();
  const durationMs = (value: string | undefined) => (value ?? "")
    .split(",")
    .map((entry) => entry.trim())
    .filter(Boolean)
    .map((entry) => entry.endsWith("ms") ? Number.parseFloat(entry) : Number.parseFloat(entry) * 1000);
  expect(durationMs(timings?.transition).every((value) => value <= 0.011)).toBe(true);
  expect(durationMs(timings?.animation).every((value) => value <= 0.011)).toBe(true);
});

test("core semantic color pairs meet normal-text contrast in light and dark themes", async ({ page }) => {
  await page.goto("/admin?tab=settings", { waitUntil: "domcontentloaded" });
  for (const theme of ["light", "dark"] as const) {
    const select = page.getByRole("combobox", { name: /Darstellung|Appearance/ });
    await select.selectOption(theme);
    const ratios = await page.evaluate(() => {
      const style = getComputedStyle(document.documentElement);
      const parse = (value: string) => {
        const raw = value.trim();
        const shortHex = raw.match(/^#([0-9a-f]{3})$/i);
        if (shortHex) {
          return shortHex[1].split("").map((part) => Number.parseInt(part + part, 16) / 255);
        }
        const longHex = raw.match(/^#([0-9a-f]{6})$/i);
        if (longHex) {
          const hex = longHex[1];
          return [0, 2, 4].map((index) => Number.parseInt(hex.slice(index, index + 2), 16) / 255);
        }
        const rgb = raw.match(/^rgba?\((\d+(?:\.\d+)?)[, ]+(\d+(?:\.\d+)?)[, ]+(\d+(?:\.\d+)?)/i);
        if (rgb) return [Number(rgb[1]), Number(rgb[2]), Number(rgb[3])].map((channel) => channel / 255);
        throw new Error(`Unsupported color value: ${value}`);
      };
      const luminance = (value: string) => {
        const [r, g, b] = parse(value).map((channel) => channel <= 0.03928 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4);
        return 0.2126 * r + 0.7152 * g + 0.0722 * b;
      };
      const contrast = (foreground: string, background: string) => {
        const a = luminance(style.getPropertyValue(foreground));
        const b = luminance(style.getPropertyValue(background));
        return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
      };
      return {
        body: contrast("--foreground", "--background"),
        muted: contrast("--muted", "--surface"),
        strongControl: contrast("--control-strong-foreground", "--control-strong"),
        primary: contrast("--brand-foreground", "--brand"),
        primaryHover: contrast("--brand-foreground", "--brand-strong"),
        accent: contrast("--accent-foreground", "--accent"),
        danger: contrast("--danger", "--danger-bg"),
        warning: contrast("--warning", "--warning-bg"),
      };
    });
    expect(ratios.body).toBeGreaterThanOrEqual(4.5);
    expect(ratios.muted).toBeGreaterThanOrEqual(4.5);
    expect(ratios.strongControl).toBeGreaterThanOrEqual(4.5);
    expect(ratios.primary).toBeGreaterThanOrEqual(4.5);
    expect(ratios.primaryHover).toBeGreaterThanOrEqual(4.5);
    expect(ratios.accent).toBeGreaterThanOrEqual(4.5);
    expect(ratios.danger).toBeGreaterThanOrEqual(4.5);
    expect(ratios.warning).toBeGreaterThanOrEqual(4.5);
  }
});

test("native required-field errors stay attached to the invalid field", async ({ page }) => {
  await page.goto("/exercises/new", { waitUntil: "domcontentloaded" });
  const required = page.locator("input:required, select:required, textarea:required").first();
  await expect(required).toBeVisible();
  await required.evaluate((element: HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement) => {
    element.value = "";
    element.dispatchEvent(new Event("input", { bubbles: true }));
    element.dispatchEvent(new Event("invalid", { bubbles: false, cancelable: true }));
  });
  await expect(required).toHaveAttribute("aria-invalid", "true");
  const describedBy = await required.getAttribute("aria-describedby");
  expect(describedBy).toBeTruthy();
  await expect(page.locator(`#${describedBy?.split(" ").at(-1)}`)).toHaveAttribute("role", "alert");
});


test("media tutorial reaches explicit approval action", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/media", "Medienreview");
  for (let index = 0; index < 3; index += 1) await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='media-approval-action'][data-tour-active='true']").first()).toBeVisible();
});

test("outdoor tutorial reaches deterministic approval action", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/admin/outdoor-variants", "Outdoor-Varianten");
  for (let index = 0; index < 3; index += 1) await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='outdoor-approval-action'][data-tour-active='true']")).toBeVisible();
});

test("AI draft tutorial reaches approval action even with an empty review queue", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/exercises/ai-drafts", "AI-Entwürfe prüfen");
  for (let index = 0; index < 3; index += 1) await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='ai-draft-approval-action'][data-tour-active='true']")).toBeVisible();
});

test("groups tutorial reaches the safeguarding rule input", async ({ page }) => {
  await page.addInitScript(() => window.localStorage.setItem("ocrcraft-locale", "de"));
  const { dialog } = await openTutorial(page, "/groups", "Gruppen");
  for (let index = 0; index < 3; index += 1) await dialog.getByRole("button", { name: "Weiter" }).click();
  await expect(page.locator("[data-tour='group-safety-rule'][data-tour-active='true']").first()).toBeVisible();
});


test("shared primary actions have a visible keyboard focus outline", async ({ page }) => {
  await page.goto("/training", { waitUntil: "domcontentloaded" });
  const action = page.getByRole("link", { name: "+ Quick Create", exact: true });
  await page.keyboard.press("Tab");
  await action.focus();
  await expect(action).toHaveCSS("font-weight", "900");
  await expect(action).toHaveCSS("font-size", "14px");
  const outline = await action.evaluate((element) => {
    const style = getComputedStyle(element);
    return { style: style.outlineStyle, width: Number.parseFloat(style.outlineWidth), offset: Number.parseFloat(style.outlineOffset) };
  });
  expect(outline.style).toBe("solid");
  expect(outline.width).toBeGreaterThanOrEqual(2);
  expect(outline.offset).toBeGreaterThanOrEqual(2);
});

test("shared dialog close action follows the selected language", async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem("ocrcraft-locale", "en"));
  await page.goto("/exercises", { waitUntil: "domcontentloaded" });
  await page.getByRole("button", { name: /^Muscle groups/ }).click();
  const close = page.getByRole("dialog").getByRole("button", { name: "Close dialog", exact: true });
  await expect(close).toBeFocused();
  await expect(close).toHaveText("Close");
  await close.click();
  await expect(page.getByRole("dialog")).toBeHidden();
});

for (const width of [390, 768, 1440]) {
  test(`UI review: all workspaces at ${width}px`, async ({ page }, testInfo) => {
    test.setTimeout(180_000);
    await page.setViewportSize({ width, height: 900 });
    for (const route of AUDIT_ROUTES) {
      await page.goto(route, { waitUntil: "domcontentloaded" });
      await expect(page.locator("main")).toBeVisible();
      const sizes = await page.evaluate(() => ({ viewport: innerWidth, content: document.documentElement.scrollWidth }));
      expect(sizes.content, `${route} at ${width}px overflows`).toBeLessThanOrEqual(sizes.viewport + 1);
      await page.screenshot({ path: testInfo.outputPath(`${route.replace(/[^a-z0-9]/gi, "_") || "dashboard"}.png`), fullPage: true });
    }
  });
}
