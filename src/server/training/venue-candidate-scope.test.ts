import { beforeEach, expect, it, vi } from "vitest";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { trainingPhaseRegenerationSchema } from "./training-phase-regeneration-schema";
import { draftItemReplacementSchema } from "./draft-item-replacement-schema";

const repository = vi.hoisted(() => ({ list: vi.fn(async () => { throw new Error("repository boundary reached"); }) }));
vi.mock("server-only", () => ({}));
vi.mock("./training-draft-repository", () => ({ listTrainingDraftCandidates: repository.list }));
vi.mock("./training-club-rule-service", () => ({
  resolveTrainingClubRules: async () => ({}), assertTrainerQualificationForRules: async () => undefined,
  filterCandidatesForClubRules: vi.fn(),
}));
import { aiSafetyConstraints, createTrainingDraft } from "./training-draft-service";
import { regenerateTrainingDraftPhase } from "./training-phase-regeneration";
import { replaceDraftExerciseWithAlternative } from "./draft-item-replacement";

beforeEach(() => { repository.list.mockClear(); });

it.each(["local", "ai"] as const)("keeps every %s candidate lookup outdoor for a selected venue", async (builderMode) => {
  const request = trainingDraftRequestSchema.parse({ audience: "adults", participantCount: 8, durationMinutes: 60,
    goals: ["OCR-Technik"], bodyRegions: [], formats: ["circuit"], intensity: "balanced", preferredExerciseIds: [],
    venueId: "synthetic-court", location: "mixed", builderMode });
  const current = { title: "Test", phases: [
    { kind: "warmup", items: [{ exerciseId: "warmup", durationMinutes: 9 }] },
    { kind: "main", items: [{ exerciseId: "main", durationMinutes: 45 }] },
    { kind: "cooldown", items: [{ exerciseId: "cooldown", durationMinutes: 6 }] },
  ] };
  await expect(createTrainingDraft(request)).rejects.toThrow("repository boundary reached");
  await expect(regenerateTrainingDraftPhase(trainingPhaseRegenerationSchema.parse({ request, phase: "main", current }))).rejects.toThrow("repository boundary reached");
  await expect(replaceDraftExerciseWithAlternative(draftItemReplacementSchema.parse({ request, current, exerciseId: "main", mode: "easier" }))).rejects.toThrow("repository boundary reached");
  expect(repository.list).toHaveBeenCalledTimes(3);
  for (let call = 1; call <= 3; call += 1) expect(repository.list).toHaveBeenNthCalledWith(call, expect.objectContaining({ location: "outdoor" }));
});

it("keeps the youngest participant and the stricter profile limit in the AI context", () => {
  const request = trainingDraftRequestSchema.parse({ audience: "mixed", minAge: 6, maxAge: 14,
    participantCount: 8, durationMinutes: 60, goals: ["OCR-Technik"], bodyRegions: [],
    formats: ["circuit"], intensity: "balanced", preferredExerciseIds: [], location: "outdoor", builderMode: "ai" });
  const rules = { requiredPhases: [], durationToleranceMinutes: 0, safetyProfileName: "7–11",
    safetyMinimumAge: 7, safetyMaximumAge: 11 };
  expect(aiSafetyConstraints(request, rules)).toMatchObject({ minimumAge: 6, maximumAge: 11 });
  expect(aiSafetyConstraints({ ...request, maxAge: 9 }, rules)).toMatchObject({ minimumAge: 6, maximumAge: 9 });
  expect(aiSafetyConstraints({ ...request, maxAge: undefined }, rules)).toMatchObject({ minimumAge: 6, maximumAge: 11 });
});
