import { describe, expect, it } from "vitest";
import { aliasListLimit, exerciseSummaryLimit, formatExerciseAliases } from "@/domain/exercise/editor-fields";
import { exerciseFormSchema, toExerciseDraft } from "./exercise-validation";

const fields = {
  nameDe: "Bizepscurl", nameEn: "Biceps curl", category: "strength",
  phase: "main", riskLevel: "medium", minAge: "14",
  summaryDe: "", summaryEn: "", aliasesDe: "", aliasesEn: "",
};

describe("exercise editor after import consolidation", () => {
  it("preserves long lists, quotes, commas within names and both translations", () => {
    const de = Array.from({ length: 24 }, (_, i) => `Kurzhantelcurl (im Stand, Variante ${i})`);
    const en = ['Curl with "light" weights', "Curl (standing, arms down)"];
    const draft = toExerciseDraft(exerciseFormSchema.parse({
      ...fields, summaryEn: "A".repeat(1019),
      aliasesDe: formatExerciseAliases(de), aliasesEn: formatExerciseAliases(en),
    }));
    expect(draft.aliasesDe).toEqual(de);
    expect(draft.aliasesEn).toEqual(en);
    expect(draft.summaryEn).toHaveLength(1019);
  });

  it("still accepts ordinary comma-separated lists and removes empty or repeated aliases", () => {
    const draft = toExerciseDraft(exerciseFormSchema.parse({
      ...fields, aliasesDe: " Pendellauf, Shuttle, , Pendellauf ",
    }));
    expect(draft.aliasesDe).toEqual(["Pendellauf", "Shuttle"]);
  });

  it("keeps a bound on both text fields", () => {
    const result = exerciseFormSchema.safeParse({
      ...fields, aliasesDe: "x".repeat(aliasListLimit + 1), summaryEn: "x".repeat(exerciseSummaryLimit + 1),
    });
    expect(result.success).toBe(false);
    if (!result.success) expect(result.error.issues.map((issue) => issue.path[0]).sort()).toEqual(["aliasesDe", "summaryEn"]);
  });
});
