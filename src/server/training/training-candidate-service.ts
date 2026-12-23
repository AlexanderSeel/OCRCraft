import "server-only";
import { effectiveTrainingLocation } from "@/domain/training/club-venues";
import { getDictionary } from "@/i18n/dictionaries";
import type { TrainingDraftRequest } from "./training-draft-schema";
import { filterCandidatesForDeclaredEquipment } from "./training-candidate-constraints";
import {
  assertTrainerQualificationForRules,
  filterCandidatesForClubRules,
  resolveTrainingClubRules,
} from "./training-club-rule-service";
import { listTrainingDraftCandidates } from "./training-draft-repository";

export async function loadPlanningCandidates(request: TrainingDraftRequest) {
  const rules = await resolveTrainingClubRules(request);
  await assertTrainerQualificationForRules(rules);
  const candidates = await listTrainingDraftCandidates({
    audience: request.audience,
    minAge: request.minAge,
    maxAge: request.maxAge,
    locale: request.locale,
    location: effectiveTrainingLocation(request),
    availableObstacleExerciseIds: request.availableObstacleExerciseIds,
  });
  const equipmentFiltered = filterCandidatesForDeclaredEquipment(candidates, request.availableEquipment);
  const eligible = filterCandidatesForClubRules(request, equipmentFiltered, rules);
  if (eligible.length === 0) throw new Error(getDictionary(request.locale).planningEligibility.noCandidates);
  return { candidates: eligible, rules };
}
