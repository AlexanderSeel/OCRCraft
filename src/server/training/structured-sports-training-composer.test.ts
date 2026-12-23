import { describe, expect, it } from "vitest";
import type { TrainingDraftExerciseCandidate } from "@/domain/training/draft";
import { composeManualDraft, composeReviewedLocalDraft, composeStructuredSportsTrainingDraft } from "./structured-sports-training-composer";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { trainingDraftPersistenceSchema } from "./training-draft-persistence-schema";

function candidate(
  id: string,
  phase: "warmup" | "main" | "cooldown",
  overrides: Partial<TrainingDraftExerciseCandidate> = {},
): TrainingDraftExerciseCandidate {
  return {
    id,
    name: id,
    category: phase === "warmup" ? "warmup" : phase === "cooldown" ? "cooldown" : "general",
    defaultPhase: phase,
    riskLevel: "low",
    minAge: null,
    bodyRegions: ["full-body"],
    equipment: [],
    equipmentRequirements: [],
    stationCapacity: 12,
    tags: [],
    movementPatterns: phase === "main" ? ["brace"] : ["mobility"],
    exerciseType: phase === "main" ? "strength" : phase === "warmup" ? "mobility" : "recovery",
    difficulty: "beginner",
    impactLevel: "low",
    coordinationComplexity: "simple",
    trainingGoals: phase === "cooldown" ? ["recovery"] : ["strength"],
    planningText: "",
    defaultDurationSeconds: 180,
    level1: "Leicht",
    level2: "Standard",
    level3: "Fortgeschritten",
    ...overrides,
  };
}

describe("reviewed local selection", () => {
  const request = trainingDraftRequestSchema.parse({
    audience: "mixed", minAge: 10, participantCount: 12, durationMinutes: 60,
    goals: ["Kraft"], bodyRegions: [], formats: ["circuit"], intensity: "balanced",
    preferredExerciseIds: [], warmupExerciseCount: 1, mainPartCount: 2,
    mainPartExerciseCounts: [1, 1], cooldownExerciseCount: 1,
  });
  const pool = [
    candidate("warm", "warmup"), candidate("cool", "cooldown"),
    candidate("a", "main"), candidate("b", "main"),
  ];
  it("checks manual rows against current eligibility and restores catalog content with trainer timing", () => {
    const settings = { ...request, mainPartCount: 1, mainPartExerciseCounts: [2] };
    const row = (name: string, durationMinutes: number) => ({ exerciseId: name, name, durationMinutes });
    const plan = { warmup: [row("warm", 12)], main: [row("b", 20), row("a", 19)], cooldown: [row("cool", 9)] };
    const result = composeManualDraft(settings, pool, plan);
    expect(result.session.phases[1].items.map((item) => [item.exercise.id, item.durationMinutes])).toEqual([["b", 20], ["a", 19]]);
    expect(() => composeManualDraft(settings, pool.slice(1), plan)).toThrow(/#1/);
    expect(() => composeManualDraft(settings, pool, { ...plan, main: [row("warm", 39)] })).toThrow(/#1/);
    const changed = pool.map((item) => item.id === "a" ? { ...item, minAge: 11 } : item);
    expect(() => composeManualDraft(settings, changed, plan)).toThrow(/#2/);
    expect(() => composeManualDraft({ ...settings, avoidBodyRegions: ["full-body"] }, pool, plan)).toThrow(/#1/);
  });
  const original = composeStructuredSportsTrainingDraft(request, pool);
  const reviewed = {
    title: original.session.title,
    phases: original.session.phases.map((phase) => ({
      kind: phase.kind,
      items: phase.items.map(({ exercise, ...item }) => ({
        ...item, exerciseId: exercise.id === "a" ? "b" : exercise.id === "b" ? "a" : exercise.id,
      })),
    })),
  };
  it("retains the reviewed order and budgets across two blocks", () => {
    const saved = composeReviewedLocalDraft(request, pool, reviewed);
    expect(saved.session.phases[1].items.map((item) => item.exercise.id))
      .toEqual(reviewed.phases[1].items.map((item) => item.exerciseId));
    expect(saved.session.phases[1].items.map((item) => item.mainPartIndex)).toEqual([1, 2]);
    expect(saved.session.phases[1].items.map((item) => item.durationMinutes))
      .toEqual(original.session.phases[1].items.map((item) => item.durationMinutes));
  });
  it("rejects a removed exercise, a raised minimum age and altered duration", () => {
    expect(() => composeReviewedLocalDraft(request, pool.slice(1), reviewed)).toThrow(/Vorschau/);
    const restricted = pool.map((item) => item.id === "a" ? { ...item, minAge: 11 } : item);
    expect(() => composeReviewedLocalDraft(request, restricted, reviewed)).toThrow(/Vorschau/);
    const changed = structuredClone(reviewed);
    changed.phases[0].items[0].durationMinutes++;
    expect(() => composeReviewedLocalDraft(request, pool, changed)).toThrow(/Vorschau/);
  });
  it("rejects duplicate IDs, missing phases and AI requests at the local boundary", () => {
    expect(trainingDraftPersistenceSchema.safeParse({ request, reviewed }).success).toBe(true);
    const duplicate = structuredClone(reviewed);
    duplicate.phases[1].items[0].exerciseId = duplicate.phases[1].items[1].exerciseId;
    expect(trainingDraftPersistenceSchema.safeParse({ request, reviewed: duplicate }).success).toBe(false);
    expect(trainingDraftPersistenceSchema.safeParse({ request, reviewed: { ...reviewed, phases: [] } }).success).toBe(false);
    expect(trainingDraftPersistenceSchema.safeParse({ request: { ...request, builderMode: "ai" }, reviewed }).success).toBe(false);
  });
});

describe("structured partner workout", () => {
  it("prefers teamwork candidates and persists the partner format", () => {
    const draft = composeStructuredSportsTrainingDraft({
      audience: "adults",
      participantCount: 12,
      durationMinutes: 45,
      goals: ["Teamwork"],
      bodyRegions: [],
      avoidBodyRegions: [],
      exerciseTypes: [],
      formats: ["partner"],
      intensity: "balanced",
      preferredExerciseIds: [],
      availableEquipment: [],
      minAge: 18,
      warmupExerciseCount: 1,
      mainExerciseCount: 1,
      mainPartExerciseCounts: [1],
      cooldownExerciseCount: 1,
      mainPartCount: 1,
      organizationMode: "team",
      teamSize: 2,
    }, [
      candidate("warm", "warmup"),
      candidate("cool", "cooldown"),
      candidate("solo-strength", "main", {
        trainingGoals: ["strength"],
        planningText: "Individuelle Kraftübung.",
      }),
      candidate("partner-drill", "main", {
        exerciseType: "drill",
        trainingGoals: ["teamwork"],
        tags: ["partner", "team"],
        planningText: "Partnerweise mit klaren Rollen arbeiten.",
        stationCapacity: 2,
      }),
    ]);

    const main = draft.session.phases.find((phase) => phase.kind === "main");
    expect(main?.items).toHaveLength(1);
    expect(main?.items[0]?.exercise.id).toBe("partner-drill");
    expect(main?.items[0]?.format).toBe("partner");
    expect(draft.session.group.organizationMode).toBe("team");
    expect(draft.session.group.teamSize).toBe(2);
  });
});
