import "server-only";

import { toExerciseReference, getTrainingPhaseBudgets, type TrainingDraft, type TrainingDraftExerciseCandidate } from "../../domain/training/draft";
import { TRAINING_PHASE_LABELS, type TrainingPhase, type TrainingSession } from "../../domain/training/model";
import { composeAiTrainingDraft } from "./ai-training-composer";
import { getConfiguredAiTrainingProvider } from "./ai-training-provider";
import { aiSafetyConstraints, finalizeDraft } from "./training-draft-service";
import { composeStructuredSportsTrainingDraft } from "./structured-sports-training-composer";
import { loadPlanningCandidates } from "./training-candidate-service";
import type { TrainingPhaseRegenerationRequest } from "./training-phase-regeneration-schema";

export async function regenerateTrainingDraftPhase(input: TrainingPhaseRegenerationRequest): Promise<TrainingDraft> {
  const { request, phase: targetKind, current } = input;
  const { candidates, rules } = await loadPlanningCandidates(request);
  const candidateById = new Map(candidates.map((candidate) => [candidate.id, candidate]));
  const budgets = getTrainingPhaseBudgets(request.durationMinutes);

  for (const phase of current.phases) {
    if (phase.kind === targetKind) continue;
    const minutes = phase.items.reduce((sum, item) => sum + item.durationMinutes, 0);
    if (minutes !== budgets[phase.kind]) {
      throw new Error(`Die bestehende Phase ${phase.kind} hat ${minutes} statt ${budgets[phase.kind]} Minuten und kann nicht sicher unverändert übernommen werden.`);
    }
  }

  const preservedIds = new Set(current.phases.filter((phase) => phase.kind !== targetKind).flatMap((phase) => phase.items.map((item) => item.exerciseId)));
  const replacementPool = candidates.filter((candidate) => !preservedIds.has(candidate.id));
  const replacementDraft = await generateReplacementDraft(request, replacementPool, aiSafetyConstraints(request, rules));
  const replacement = replacementDraft.session.phases.find((phase) => phase.kind === targetKind);
  if (!replacement || replacement.items.length === 0) throw new Error(`Für ${TRAINING_PHASE_LABELS[targetKind]} konnte keine neue Phase erzeugt werden.`);

  const phases: TrainingPhase[] = current.phases.map((phase) => phase.kind === targetKind
    ? { ...replacement, id: `regenerated-${targetKind}`, title: TRAINING_PHASE_LABELS[targetKind] }
    : rehydratePreservedPhase(phase, candidateById));

  const session: TrainingSession = {
    id: "regenerated-training-draft",
    title: current.title,
    group: {
      id: "regenerated-training-group",
      name: request.builderMode === "ai" ? "AI Training Builder" : "Lokaler Sportalgorithmus",
      audience: request.audience,
      minAge: request.minAge,
      maxAge: request.maxAge,
      participantCount: request.participantCount,
      organizationMode: request.organizationMode,
      teamSize: request.organizationMode === "team" ? request.teamSize : undefined,
      groupSplitCount: request.organizationMode === "solo" ? request.groupSplitCount : undefined,
    },
    totalDurationMinutes: request.durationMinutes,
    focus: request.goals,
    phases,
  };

  return finalizeDraft(request, {
    source: request.builderMode === "ai" ? "ai" : "deterministic",
    session,
    validationIssues: [],
    warnings: [...replacementDraft.warnings, `${TRAINING_PHASE_LABELS[targetKind]} wurde neu erzeugt; die beiden anderen Phasen wurden unverändert aus der geprüften Auswahl übernommen.`],
  }, candidates, rules);
}

async function generateReplacementDraft(request: TrainingPhaseRegenerationRequest["request"], candidates: readonly TrainingDraftExerciseCandidate[], hardSafetyConstraints: ReturnType<typeof aiSafetyConstraints>): Promise<TrainingDraft> {
  if (request.builderMode === "ai") {
    const provider = await getConfiguredAiTrainingProvider();
    if (!provider) throw new Error("AI Training Builder ist nicht konfiguriert. Nutze den lokalen Sportalgorithmus oder konfiguriere OCRCRAFT_AI_BASE_URL und OCRCRAFT_AI_MODEL.");
    const proposal = await provider.generateTrainingPlan({ request, approvedExercises: candidates, hardSafetyConstraints });
    return composeAiTrainingDraft({ proposal, request, approvedExercises: candidates, providerId: provider.id });
  }

  return composeStructuredSportsTrainingDraft({
    ...request,
    preferredExerciseIds: request.preferredExerciseIds.filter((id) => candidates.some((candidate) => candidate.id === id)),
  }, candidates);
}

function rehydratePreservedPhase(phase: TrainingPhaseRegenerationRequest["current"]["phases"][number], candidateById: ReadonlyMap<string, TrainingDraftExerciseCandidate>): TrainingPhase {
  return {
    id: `preserved-${phase.kind}`,
    kind: phase.kind,
    title: TRAINING_PHASE_LABELS[phase.kind],
    items: phase.items.map((item) => {
      const candidate = candidateById.get(item.exerciseId);
      if (!candidate) throw new Error(`Die beizubehaltende Übung ${item.exerciseId} ist nicht mehr im freigegebenen Übungspool oder passt nicht zu den deklarierten Equipment-/Hindernisbedingungen.`);
      return {
        id: `preserved-${phase.kind}-${candidate.id}`,
        exercise: toExerciseReference(candidate),
        durationMinutes: item.durationMinutes,
        format: item.format,
        instructions: item.instructions || candidate.instructions,
        levelLabel: item.levelLabel || candidate.level2,
        ...(phase.kind === "main" ? { mainPartIndex: item.mainPartIndex ?? 1, mainPartTitle: item.mainPartTitle || `Hauptteil ${item.mainPartIndex ?? 1}` } : {}),
      };
    }),
  };
}
