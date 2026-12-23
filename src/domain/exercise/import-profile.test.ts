import { describe, expect, it } from "vitest";
import { suggestImportProfile } from "./import-profile";

describe("Import profiles", () => {
  it("keeps stretches separate from resisted movement and mobility drills", () => {
    expect(suggestImportProfile("calf stretch", "calves", ["soleus", "ankles"])).toMatchObject({
      type: "mobility", patterns: ["stretch"], phase: "cooldown",
      primary: "calves", secondary: ["ankles-feet"],
    });
    expect(suggestImportProfile("stretched full planche push-up", "pectorals", []).type).toBe("strength");
    expect(suggestImportProfile("pelvic tilt", "abs", []).patterns).toEqual(["mobility"]);
  });

  it("classifies the actual movement when provider names are misleading", () => {
    expect(suggestImportProfile("wheel run", "cardiovascular system", [])).toMatchObject({
      category: "core", primary: "abs", patterns: ["brace"],
    });
    expect(suggestImportProfile("quads", "quads", []).patterns).toEqual(["squat"]);
    expect(suggestImportProfile("chest dip (on dip-pull-up cage)", "pectorals", []).patterns).toEqual(["push"]);
    expect(suggestImportProfile("roller reverse crunch", "abs", []).goals).toEqual(["strength"]);
  });

  it("distinguishes supporting regions and keeps age decisions out of suggestions", () => {
    const profile = suggestImportProfile("pull-up", "lats", ["latissimus dorsi", "biceps", "hands", "grip muscles"]);
    expect(profile).toMatchObject({
      goals: ["strength", "grip"], primary: "lats", secondary: ["biceps", "forearms-grip"],
      patterns: ["pull", "hang"],
    });
    expect(profile).not.toHaveProperty("minAge");
    expect(suggestImportProfile("bear crawl", "cardiovascular system", []).patterns).toEqual(["crawl"]);
  });
});
