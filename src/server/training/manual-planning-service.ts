import "server-only";
import { createHash } from "node:crypto";
import { z } from "zod";
import { outsideProfile } from "@/domain/training/validation";
import { asPlanningOption, planningPool } from "./planning-options";
import { completePlan, emptyPlan, manualPlanSchema, type ManualCatalog } from "@/domain/training/manual-plan";
import { manualCopy } from "@/i18n/manual";
import { composeManualDraft, composeStructuredSportsTrainingDraft } from "./structured-sports-training-composer";
import { loadPlanningCandidates } from "./training-candidate-service";
import { trainingDraftRequestSchema, type TrainingDraftRequest } from "./training-draft-schema";
import { finalizeDraft, requestWithVenueProvenance } from "./training-draft-service";
import { persistTrainingDraft } from "./training-session-repository";

const request = trainingDraftRequestSchema.refine((value) =>
  value.builderMode === "local" && value.minAge != null && value.mainPartCount === 1 &&
  value.formats.length === 1 && !value.formats.includes("team-competition") && !value.templateKey);
const review = z.object({
  request, action: z.literal("review"), plan: manualPlanSchema, title: z.string().trim().min(1).max(120),
});
export const manualCommand = z.discriminatedUnion("action", [
  z.object({ request, action: z.literal("options") }),
  z.object({ request: trainingDraftRequestSchema.refine((value) => value.minAge != null), action: z.literal("availability") }),
  review,
  review.extend({ action: z.literal("save"), saveId: z.string().regex(/^[a-f0-9]{32}$/).optional(), revision: z.string().length(64) }),
]);

export async function planManually(input: z.infer<typeof manualCommand>) {
  const { candidates, rules } = await loadPlanningCandidates(input.request);
  if (input.action === "options" || input.action === "availability") {
    const eligible = planningPool(input.request, candidates);
    const suggestions = emptyPlan();
    if (input.action === "options" && eligible.length) {
      const proposed = composeStructuredSportsTrainingDraft(input.request, eligible);
      for (const phase of proposed.session.phases) {
        suggestions[phase.kind] = phase.items.map(({ exercise, durationMinutes }) => ({
          exerciseId: exercise.id, name: exercise.name, durationMinutes,
        }));
      }
    }
    return {
      profileGap: outsideProfile(input.request, rules),
      options: eligible.map(asPlanningOption),
      suggestions,
    } satisfies ManualCatalog;
  }
  const { plan, title } = input;
  const copy = manualCopy[input.request.locale];
  if (!completePlan(plan, input.request.durationMinutes)) throw new Error(copy.incomplete);
  const settings: TrainingDraftRequest = {
    ...input.request, warmupExerciseCount: plan.warmup.length, cooldownExerciseCount: plan.cooldown.length,
    mainExerciseCount: plan.main.length, mainPartExerciseCounts: [plan.main.length],
  };
  const selection = composeManualDraft(settings, candidates, plan);
  const draft = finalizeDraft(settings, { ...selection, session: { ...selection.session, title } }, candidates, rules);
  const revision = createHash("sha256").update(JSON.stringify({ settings, draft })).digest("hex");
  if (input.action === "review") return { draft, revision };
  if (revision !== input.revision || draft.validationIssues.some((issue) => issue.severity === "error")) throw new Error(copy.changed);
  const id = await persistTrainingDraft(draft, {
    saveId: input.saveId, notes: null, title, locale: settings.locale, groupId: settings.groupId, source: "manual",
    generation: { builderMode: "local", request: requestWithVenueProvenance(settings), trainerReviewed: true },
  });
  return { id, draft, revision };
}
