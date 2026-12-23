import "server-only";
import { getClubVenue } from "@/domain/training/club-venues";

import type { TrainingDraft, TrainingDraftExerciseCandidate } from "@/domain/training/draft";
import { getTrainingTemplateByKey } from "@/domain/training/training-template-catalog";
import { validateTrainingSession } from "@/domain/training/validation";
import { composeAiTrainingDraft, composeReviewedAiTrainingDraft } from "./ai-training-composer";
import { getConfiguredAiTrainingProvider } from "./ai-training-provider";
import { loadAiTrainingSourceSessions } from "./ai-training-source-context";
import { applyMainPartProgramming } from "./main-part-programming";
import { composeReviewedLocalDraft, composeStructuredSportsTrainingDraft } from "./structured-sports-training-composer";
import { loadPlanningCandidates } from "./training-candidate-service";
import type { ClubTrainingRules } from "@/domain/training/validation";
import type { TrainingDraftPersistenceRequest } from "./training-draft-persistence-schema";
import type { ReviewedAiTrainingPersistence } from "./reviewed-training-draft-schema";
import type { TrainingDraftRequest } from "./training-draft-schema";
import { assessStructuredTrainingGoalCoverage } from "./training-goal-coverage";
import { assessTrainingSportsQuality } from "./training-sports-quality";
import { persistTrainingDraft } from "./training-session-repository";

function applySportsQualityAudit(request: TrainingDraftRequest, draft: TrainingDraft, candidates: readonly TrainingDraftExerciseCandidate[]): TrainingDraft {
  const quality = assessTrainingSportsQuality(request, draft, candidates);
  const goalWarnings = assessStructuredTrainingGoalCoverage(request, draft, candidates);
  return { ...draft, warnings: [...draft.warnings, ...quality.warnings, ...goalWarnings] };
}

function assertAiDraftHasNoBlockingIssues(draft: TrainingDraft): void {
  const blocking = draft.validationIssues.filter((issue) => issue.severity === "error");
  if (blocking.length === 0) return;
  throw new Error(
    "AI-Entwurf wurde durch OCRCraft-Sicherheitsregeln blockiert: "
      + blocking.map((issue) => issue.message).join(" | "),
  );
}

export function finalizeDraft(
  request: TrainingDraftRequest,
  draft: TrainingDraft,
  candidates: readonly TrainingDraftExerciseCandidate[],
  rules: ClubTrainingRules,
): TrainingDraft {
  const withRotationGroups: TrainingDraft = {
    ...draft,
    session: {
      ...draft.session,
      group: {
        ...draft.session.group,
        groupSplitCount: request.organizationMode === "solo" ? request.groupSplitCount : undefined,
      },
    },
  };
  const programmed = applyMainPartProgramming(request, withRotationGroups);
  const revalidated: TrainingDraft = {
    ...programmed,
    validationIssues: validateTrainingSession(programmed.session, rules, request.availableEquipment),
  };
  return applySportsQualityAudit(request, revalidated, candidates);
}

export function aiSafetyConstraints(request: TrainingDraftRequest, rules: ClubTrainingRules) {
  const effectiveAudience = rules.safetyProfileAudience ?? request.audience;
  return rules.safetyProfileName ? {
    profileName: rules.safetyProfileName,
    audience: effectiveAudience,
    minimumAge: request.minAge == null ? rules.safetyMinimumAge ?? null : Math.min(request.minAge, rules.safetyMinimumAge ?? request.minAge),
    maximumAge: request.maxAge == null ? rules.safetyMaximumAge ?? null : Math.min(request.maxAge, rules.safetyMaximumAge ?? request.maxAge),
    maximumRiskLevel: rules.maximumRiskLevel ?? null,
    maximumImpactLevel: rules.audienceSafety?.[effectiveAudience]?.maximumImpactLevel ?? null,
    requiredSupervision: rules.requiredSupervision ?? "normal",
    restrictedExerciseIds: rules.restrictedExerciseIds ?? [],
    requiredTrainerQualification: rules.requiredTrainerQualification ?? "none",
  } : undefined;
}

export async function createTrainingDraft(request: TrainingDraftRequest): Promise<TrainingDraft> {
  const { candidates, rules } = await loadPlanningCandidates(request);
  if (request.builderMode === "ai") {
    const provider = await getConfiguredAiTrainingProvider();
    if (!provider) throw new Error("AI Training Builder ist nicht konfiguriert. Nutze den lokalen Sportalgorithmus oder setze OCRCRAFT_AI_BASE_URL und OCRCRAFT_AI_MODEL.");
    const sourceSessions = await loadAiTrainingSourceSessions(request.sourceTrainingIds, candidates);
    const proposal = await provider.generateTrainingPlan({ request, approvedExercises: candidates, sourceSessions, hardSafetyConstraints: aiSafetyConstraints(request, rules) });
    const draft = composeAiTrainingDraft({ proposal, request, approvedExercises: candidates, providerId: provider.id });
    const recompositionWarnings = sourceSessions.length > 0
      ? [`AI-Rekomposition verwendet ${sourceSessions.length} ausgewählte Quelltrainings als Kontext; aktuelle Trainer-Randbedingungen und der freigegebene Übungspool bleiben maßgeblich.`]
      : [];
    const finalized = finalizeDraft(
      request,
      { ...draft, warnings: [...draft.warnings, ...recompositionWarnings] },
      candidates,
      rules,
    );
    assertAiDraftHasNoBlockingIssues(finalized);
    return finalized;
  }

  const draft = composeStructuredSportsTrainingDraft(request, candidates);
  return finalizeDraft(request, draft, candidates, rules);
}

export async function createDeterministicTrainingDraft(request: TrainingDraftRequest): Promise<TrainingDraft> {
  return createTrainingDraft({ ...request, builderMode: "local" });
}

export async function reviewLocalSelection(input: TrainingDraftPersistenceRequest): Promise<TrainingDraft> {
  if (!input.reviewed) throw new Error("Die Übungsauswahl fehlt.");
  const { candidates, rules } = await loadPlanningCandidates(input.request);
  const selection = composeReviewedLocalDraft(input.request, candidates, input.reviewed);
  return finalizeDraft(input.request, selection, candidates, rules);
}

export async function createAndPersistDeterministicTrainingDraft(input: TrainingDraftPersistenceRequest): Promise<{ readonly id: string; readonly draft: TrainingDraft }> {
  const templateDefinition = input.request.templateKey ? getTrainingTemplateByKey(input.request.templateKey) : undefined;
  if (input.request.templateKey && !templateDefinition) {
    throw new Error("Die gewählte Trainingsvorlage ist nicht mehr im versionierten OCRCraft-Katalog vorhanden.");
  }

  let draft: TrainingDraft;
  if (input.reviewed) {
    draft = await reviewLocalSelection(input);
  } else {
    // Older clients can still request a fresh deterministic session.
    draft = await createDeterministicTrainingDraft(input.request);
  }
  const generationRequest = templateDefinition
    ? {
        ...input.request,
        templateProvenance: {
          key: templateDefinition.key,
          titleDe: templateDefinition.titleDe,
          focus: templateDefinition.focus,
          provenance: templateDefinition.provenance,
        },
      }
    : input.request;
  const id = await persistTrainingDraft(draft, {
    saveId: input.saveId,
    title: input.title,
    locale: input.request.locale,
    groupId: input.groupId,
    source: templateDefinition ? "template" : "manual",
    notes: templateDefinition
      ? `OCRCraft Trainingsvorlage · ${templateDefinition.key} · Strukturreferenz: ${templateDefinition.provenance.referenceUrl}`
      : undefined,
    generation: { builderMode: "local", request: requestWithVenueProvenance(generationRequest), trainerReviewed: true },
  });
  return { id, draft };
}

export async function reviewAiSelection(input: ReviewedAiTrainingPersistence): Promise<TrainingDraft> {
  const { candidates, rules } = await loadPlanningCandidates(input.request);
  const reviewedDraft = composeReviewedAiTrainingDraft(input, candidates);
  return finalizeDraft(input.request, reviewedDraft, candidates, rules);
}

export async function persistReviewedAiTrainingDraft(input: ReviewedAiTrainingPersistence): Promise<{ readonly id: string; readonly draft: TrainingDraft }> {
  const draft = await reviewAiSelection(input);
  assertAiDraftHasNoBlockingIssues(draft);
  const provider = await getConfiguredAiTrainingProvider();
  const id = await persistTrainingDraft(draft, {
    saveId: input.saveId,
    title: input.title,
    locale: input.request.locale,
    groupId: input.groupId,
    source: "ai",
    notes: "Quick Create · reviewed AI proposal · deterministic OCRCraft revalidation",
    generation: {
      builderMode: "ai",
      providerId: provider?.id ?? null,
      providerModel: provider?.modelId ?? null,
      request: requestWithVenueProvenance(input.request),
      trainerReviewed: true,
    },
  });
  return { id, draft };
}

export function requestWithVenueProvenance(request: TrainingDraftRequest) {
  const venue = getClubVenue(request.venueId);
  return venue ? { ...request, venueContext: venue } : request;
}
