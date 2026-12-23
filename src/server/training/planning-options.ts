import { activeWorkout } from "./structured-sports-training-composer";
import { bodyRegionsOverlap } from "@/domain/body-regions";
import { inferTrainingPhase, type TrainingDraftExerciseCandidate } from "@/domain/training/draft";
import type { ManualOption } from "@/domain/training/manual-plan";
import type { TrainingDraftRequest } from "./training-draft-schema";

export function planningPool(request: TrainingDraftRequest, candidates: readonly TrainingDraftExerciseCandidate[]) {
  const workout = activeWorkout(request);
  return candidates.filter((candidate) =>
    candidate.minAge != null && request.minAge != null && candidate.minAge <= request.minAge &&
    (!workout || inferTrainingPhase(candidate) !== "main" || (candidate.riskLevel === "low" && candidate.exerciseType !== "game" && candidate.exerciseType !== "obstacle")) &&
    !bodyRegionsOverlap(request.avoidBodyRegions, candidate.bodyRegions));
}

export function asPlanningOption(candidate: TrainingDraftExerciseCandidate): ManualOption {
  return {
    equipmentRequirements: candidate.equipmentRequirements, riskLevel: candidate.riskLevel,
    difficulty: candidate.difficulty, impactLevel: candidate.impactLevel,
    exerciseId: candidate.id, name: candidate.name, equipment: candidate.equipment,
    stationCapacity: candidate.stationCapacity, kind: inferTrainingPhase(candidate),
    materials: candidate.equipmentRequirements.map((r) => r.quantityPerStation + " × " + r.name),
    supervision: candidate.supervision, setupSeconds: candidate.setupSeconds, transitionSeconds: candidate.transitionSeconds,
    movementPatterns: candidate.movementPatterns,
    activity: candidate.exerciseType === "game" || candidate.exerciseType === "obstacle" ? candidate.exerciseType : "exercise",
  };
}
