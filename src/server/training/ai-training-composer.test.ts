import { describe, expect, it } from "vitest";
import type { TrainingDraftExerciseCandidate } from "../../domain/training/draft";
import { getTrainingPhaseBudgets } from "../../domain/training/draft";
import { composeAiTrainingDraft, composeReviewedAiTrainingDraft } from "./ai-training-composer";
import { trainingDraftRequestSchema } from "./training-draft-schema";

function candidate(
  id: string,
  phase: "warmup" | "main" | "cooldown",
  bodyRegions: readonly string[] = ["full-body"],
): TrainingDraftExerciseCandidate {
  return {
    id,
    name: id,
    category: phase === "warmup" ? "warmup" : phase === "cooldown" ? "cooldown" : "strength",
    defaultPhase: phase,
    riskLevel: "low",
    minAge: null,
    bodyRegions,
    equipment: [],
    equipmentRequirements: [],
    stationCapacity: 20,
    tags: [],
    movementPatterns: [],
    exerciseType: phase === "main" ? "strength" : "drill",
    difficulty: "beginner",
    impactLevel: "low",
    coordinationComplexity: "simple",
    trainingGoals: phase === "main" ? ["strength"] : [],
    defaultDurationSeconds: 180,
    instructions: `${id} instructions`,
    level1: `${id} easy`,
    level2: `${id} standard`,
    level3: `${id} hard`,
  };
}

const request = trainingDraftRequestSchema.parse({
  audience: "adults",
  participantCount: 12,
  durationMinutes: 60,
  goals: ["Kraft"],
  bodyRegions: ["core"],
  avoidBodyRegions: [],
  exerciseTypes: ["strength"],
  formats: ["circuit"],
  location: "indoor",
  intensity: "balanced",
  builderMode: "ai",
  warmupExerciseCount: 1,
  mainExerciseCount: 1,
  cooldownExerciseCount: 1,
  mainPartCount: 1,
  organizationMode: "solo",
  preferredExerciseIds: [],
  availableEquipment: [],
  locale: "de",
});

const approved = [
  candidate("warm", "warmup", ["core"]),
  candidate("main-a", "main", ["core"]),
  candidate("main-b", "main", ["quadriceps"]),
  candidate("cool", "cooldown", ["core"]),
];

function proposal(mainId = "main-a") {
  return {
    title: "AI Test",
    rationale: "Technik und Kraft sinnvoll verteilt.",
    phases: [
      { kind: "warmup", items: [{ exerciseId: "warm" }] },
      { kind: "main", items: [{ exerciseId: mainId, format: "circuit", level: "level2" }] },
      { kind: "cooldown", items: [{ exerciseId: "cool" }] },
    ],
  };
}

describe("AI training composer", () => {
  it("rejects a proposal with cooldown before warm-up", () => {
    const reordered = proposal();
    reordered.phases.reverse();
    expect(() => composeAiTrainingDraft({
      request, approvedExercises: approved, providerId: "test-provider", proposal: reordered,
    })).toThrow(/Reihenfolge/);
  });

  it("rehydrates approved exercises and assigns exact phase budgets", () => {
    const draft = composeAiTrainingDraft({
      proposal: proposal(),
      request,
      approvedExercises: approved,
      providerId: "test-provider",
    });

    expect(draft.source).toBe("ai");
    expect(draft.session.phases.flatMap((phase) => phase.items).map((item) => item.exercise.id)).toEqual([
      "warm", "main-a", "cool",
    ]);
    const budgets = getTrainingPhaseBudgets(60);
    expect(draft.session.phases.map((phase) => [phase.kind, phase.items.reduce((sum, item) => sum + item.durationMinutes, 0)])).toEqual([
      ["warmup", budgets.warmup],
      ["main", budgets.main],
      ["cooldown", budgets.cooldown],
    ]);
    expect(draft.session.phases[1]?.items[0]?.levelLabel).toBe("main-a standard");
    expect(draft.warnings.join(" ")).toContain("test-provider");
  });

  it("rehydrates catalog levels and supervision without trusting an injected label", () => {
    const pool = approved.map((item) => ({ ...item, supervision: "direct" as const }));
    const preview = composeAiTrainingDraft({ proposal: proposal(), request, approvedExercises: pool, providerId: "test" });
    const phases = preview.session.phases.map((phase) => ({
      kind: phase.kind,
      items: phase.items.map((item) => ({ exerciseId: item.exercise.id, durationMinutes: item.durationMinutes, levelLabel: "invented" })),
    }));
    const result = composeReviewedAiTrainingDraft({ request, title: "Test", reviewed: { phases } }, pool);
    const main = result.session.phases[1].items[0];
    expect(main.levelLabel).toBe("main-a standard");
    expect(main.exercise.supervision).toBe("direct");
    expect(main.exercise.catalogLevels?.beginner).toBe("main-a easy");
  });

  it("rejects exercises outside the approved pool", () => {
    expect(() => composeAiTrainingDraft({
      proposal: proposal("invented-exercise"), request, approvedExercises: approved, providerId: "test",
    })).toThrow(/#\d+ .*nicht freigegebene Übung/);
  });

  it("rejects exercises that conflict with an avoided muscle region", () => {
    const avoidCore = trainingDraftRequestSchema.parse({
      ...request,
      bodyRegions: [],
      avoidBodyRegions: ["core"],
    });
    expect(() => composeAiTrainingDraft({
      proposal: proposal(), request: avoidCore, approvedExercises: approved, providerId: "test",
    })).toThrow(/ausgeschlossener Körperregion/);
  });

  it("rejects a provider assigning a main exercise to warm-up", () => {
    const invalid = {
      ...proposal(),
      phases: [
        { kind: "warmup", items: [{ exerciseId: "main-a" }] },
        { kind: "main", items: [{ exerciseId: "warm" }] },
        { kind: "cooldown", items: [{ exerciseId: "cool" }] },
      ],
    };
    expect(() => composeAiTrainingDraft({
      proposal: invalid, request, approvedExercises: approved, providerId: "test",
    })).toThrow(/unpassenden Phase/);
  });

  it("rejects a provider format that the trainer did not select", () => {
    const invalid = {
      ...proposal(),
      phases: [
        { kind: "warmup", items: [{ exerciseId: "warm" }] },
        { kind: "main", items: [{ exerciseId: "main-a", format: "amrap", level: "level2" }] },
        { kind: "cooldown", items: [{ exerciseId: "cool" }] },
      ],
    };
    expect(() => composeAiTrainingDraft({
      proposal: invalid, request, approvedExercises: approved, providerId: "test",
    })).toThrow(/nicht gewählte Trainingsformat amrap/);
  });

  it("cannot escalate a Kids proposal beyond the stored Level 1 variant", () => {
    const kidsRequest = trainingDraftRequestSchema.parse({
      ...request,
      audience: "kids",
      minAge: 10,
    });
    const aggressive = {
      ...proposal(),
      phases: [
        { kind: "warmup", items: [{ exerciseId: "warm" }] },
        { kind: "main", items: [{ exerciseId: "main-a", format: "circuit", level: "level3" }] },
        { kind: "cooldown", items: [{ exerciseId: "cool" }] },
      ],
    };
    const draft = composeAiTrainingDraft({
      proposal: aggressive,
      request: kidsRequest,
      approvedExercises: approved,
      providerId: "test",
    });
    expect(draft.session.phases[1]?.items[0]?.levelLabel).toBe("main-a easy");
  });
});
