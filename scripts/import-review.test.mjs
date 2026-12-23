import { expect, it } from "vitest";
import { ageReview, muscleCheck, unlistedEquipment, sourceInstructionKey, variantKey } from "./import-review.mjs";

it("matches imported step lists to source text while retaining movement and equipment differences", () => {
  const en = "Stand hip-width on level ground with hands relaxed. Step forward with your right foot, pause and return to the start.";
  const exported = ["Step:1 Stand hip-width on level ground with hands relaxed.",
    "Step:2 Step forward with your right foot, pause and return to the start."];
  const base = sourceInstructionKey({ en });
  expect(base).toBeTruthy();
  for (const suffix of ["", " Maintain elevated form throughout.", " Emphasize bent control."]) {
    expect(sourceInstructionKey([exported[0], exported[1] + suffix])).toBe(base);
  }
  expect(sourceInstructionKey({ en: en.replace("forward", "back") })).not.toBe(base);
  expect(sourceInstructionKey([...exported, "Step:3 Carry a sandbag."])).not.toBe(base);
  expect(sourceInstructionKey(["Step:1 Repeat."])).toBe("");
  expect(sourceInstructionKey(undefined)).toBe("");
});

it("flags camera variants without treating a different grip or equipment as the same name", () => {
  expect(variantKey("Pull-up (side pov)")).toBe(variantKey("pull up v. 2"));
  expect(variantKey("Pull-up (neutral grip)")).not.toBe(variantKey("pull up"));
  expect(variantKey("Band assisted pull-up")).not.toBe(variantKey("pull up"));
});

it("flags missing targets separately from differences between the sources and the club", () => {
  expect(muscleCheck(["quads"], ["quadriceps"])).toBe("primary");
  expect(muscleCheck(["quads", "glutes"], ["quadriceps"], ["glutes"])).toBe("includes secondary");
  expect(muscleCheck(["delts", "upper back"], ["shoulders"], null)).toBe("compare source");
  expect(muscleCheck(["cardiovascular system"], ["full-body"])).toBe("non-muscular target");
  expect(muscleCheck([], ["glutes"])).toBe("check source");
  expect(muscleCheck(["glutes"], null)).toBe("missing primary");
});

it("prioritizes audience inconsistencies and advanced skills without assigning ages", () => {
  const unknown = { min_age: null, difficulty: "advanced" };
  expect(ageReview(unknown, "4 · Load or substitution")).toContain("direct supervision");
  expect(ageReview({ ...unknown, suitable_for_kids: true }, "1 · Common bodyweight")).toBe("check audience flag");
  expect(ageReview({ min_age: 6, import_proposal: true }, "")).toBe("club proposal");
  expect(unknown.min_age).toBeNull();
});

it("detects unlisted equipment in both languages even for a bodyweight import", () => {
  expect(unlistedEquipment("Hold a dumbbell and lean on a bench.", ["external-body-weight"])).toEqual(["dumbbell", "bench"]);
  expect(unlistedEquipment("Mit der Kurzhantel an der Schrägbank", ["external-dumbbell"])).toEqual(["bench"]);
  expect(unlistedEquipment("Sit on the decline bench", ["external-decline-bench"])).toEqual([]);
  expect(unlistedEquipment("Ein Handtuch halten", ["hand-towel"])).toEqual([]);
  expect(unlistedEquipment("Hold a towel", ["resistance-band"])).toEqual(["towel"]);
  expect(unlistedEquipment("Band unter beiden Füßen", ["resistance-band"])).toEqual([]);
  expect(unlistedEquipment("Stand with hands on a wall", null)).toEqual(["wall"]);
  expect(unlistedEquipment("Handstand und Bankstütz", [])).toEqual([]);
});

it("flags supports hidden by the bodyweight label", () => {
  expect(unlistedEquipment("Place your hands on the wheel", ["external-body-weight"])).toEqual(["wheel-roller"]);
  expect(unlistedEquipment("Place your hands on the wheel", ["external-wheel-roller"])).toEqual([]);
  expect(unlistedEquipment("Sit on a chair. Grasp the bar or handles.", [])).toEqual(["chair","bar-or-handles"]);
  expect(unlistedEquipment("Auf das langsam laufende Band treten. Das Band anhalten.", ["external-treadmill"])).toEqual([]);
  expect(unlistedEquipment("Am Laufband ein Widerstandsband nutzen.", ["external-treadmill"])).toEqual(["resistance-band"]);
  expect(unlistedEquipment("Turn the steering wheel", [])).toEqual([]);
});
