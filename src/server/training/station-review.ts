import "server-only";
import { suggestStationChanges } from "@/domain/training/station-changes";
import { loadPlanningCandidates } from "./training-candidate-service";
import { asPlanningOption, planningPool } from "./planning-options";
import { levelFor } from "./structured-sports-training-composer";
import type { TrainingDraftPersistenceRequest } from "./training-draft-persistence-schema";
import type { ReviewedAiTrainingPersistence } from "./reviewed-training-draft-schema";

export async function proposeStationChanges(input: TrainingDraftPersistenceRequest | ReviewedAiTrainingPersistence) {
  const { request, reviewed } = input;
  if (!reviewed || request.minAge == null) return;
  const { candidates } = await loadPlanningCandidates(request);
  const pool = planningPool(request, candidates);
  const lookup = new Map(pool.map((candidate) => [candidate.id, candidate]));
  const main = reviewed.phases.find((phase) => phase.kind === "main");
  if (!main || main.items.some((row) => !lookup.has(row.exerciseId))) return;
  const rows = main.items.map((row) => ({ ...row, name: lookup.get(row.exerciseId)!.name }));
  const changes = suggestStationChanges(rows, pool.map(asPlanningOption), request, request.availableEquipment,
    reviewed.phases.flatMap((phase) => phase.items.map((row) => row.exerciseId)));
  if (!changes.length) return;
  const items = main.items.map((row, index) => {
    const change = changes.find((entry) => entry.index === index);
    if (!change) return row;
    const candidate = lookup.get(change.after.exerciseId)!;
    return { ...row, exerciseId: candidate.id, instructions: candidate.instructions, levelLabel: levelFor(candidate, "main", request) };
  });
  const phases = reviewed.phases.map((phase) => phase.kind === "main" ? { ...phase, items } : phase);
  return { changes, input: { ...input, reviewed: { ...reviewed, phases } } };
}
