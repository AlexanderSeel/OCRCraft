import { describe, expect, it } from "vitest";
import { getDictionaryCompletenessReport } from "./dictionary-completeness";
import { englishCopy, screenCopy } from "./screen-copy";

describe("dictionary completeness", () => {
  it("keeps every supported locale structurally aligned", () => {
    const report = getDictionaryCompletenessReport();
    expect(report.locales).toEqual(["de", "en"]);
    expect(report.keys).toBeGreaterThan(Object.keys(englishCopy).length);
    expect(report.complete).toBe(true);
    expect(report.missingByLocale.de).toEqual([]);
    expect(report.missingByLocale.en).toEqual([]);
  });
  it("translates known interface strings and leaves unknown labels untouched", () => {
    expect(screenCopy("de").t("Neue Übung")).toBe("Neue Übung");
    expect(screenCopy("en").t("Neue Übung")).toBe("New exercise");
    for (const label of ["Custom OCR", "constructor", "__proto__"]) {
      expect(screenCopy("en").label(label)).toBe(label);
    }
  });
});
