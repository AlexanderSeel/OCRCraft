import { planningHolds } from "../src/server/exercises/planning-release-core";
import type { DuckDBConnection } from "@duckdb/node-api";
import { runTrainingDraftCandidateQuery } from "../src/server/training/training-draft-candidate-core";
import { runTrainingEquipmentOptionsQuery, runTrainingObstacleOptionsQuery } from "../src/server/training/training-draft-catalog-core";
import { filterCandidatesForDeclaredEquipment } from "../src/server/training/training-candidate-constraints";
import { filterCandidatesForClubRules } from "../src/domain/training/club-rules";
import { DEFAULT_CLUB_TRAINING_RULES } from "../src/domain/training/validation";
import { inferTrainingPhase, type TrainingDraftExerciseCandidate } from "../src/domain/training/draft";
import { TRAINING_PHASES } from "../src/domain/training/model";

const groups = [
  { audience: "kids", minAge: 6, maxAge: 9 },
  { audience: "youth", minAge: 9, maxAge: 14 },
  { audience: "adults", minAge: 18 },
  { audience: "mixed", minAge: 6 },
  { audience: "mixed", minAge: 6, maxAge: 14 },
  { audience: "mixed", minAge: 9 },
  { audience: "kids", minAge: 5, maxAge: 5 },
] as const;

function byPhase(candidates: readonly TrainingDraftExerciseCandidate[]) {
  return Object.fromEntries(TRAINING_PHASES.map((kind) =>
    [kind, candidates.filter((item) => inferTrainingPhase(item) === kind).length]));
}

export async function auditOutdoorCoverage(connection: DuckDBConnection) {
  const holds = await planningHolds(connection);
  const equipment = await runTrainingEquipmentOptionsQuery(connection, "de");
  const stock = equipment.flatMap((item) => item.quantityAvailable == null ? [] : [
    { equipmentId: item.id, quantityAvailable: item.quantityAvailable },
  ]);
  const obstacles = new Set((await runTrainingObstacleOptionsQuery(connection, "de")).map((item) => item.id));
  const result = [];
  for (const locale of ["de", "en"] as const) {
    for (const group of groups) {
      const pool = await runTrainingDraftCandidateQuery(connection, { ...group, locale, location: "outdoor" });
      const standard = filterCandidatesForClubRules(group, pool, DEFAULT_CLUB_TRAINING_RULES);
      const potential = filterCandidatesForDeclaredEquipment(standard, stock);
      const available = potential.filter((item) => !holds.has(item.id));
      const held = potential.filter((item) => holds.has(item.id) && inferTrainingPhase(item) === "main");
      const main = available.filter((item) => inferTrainingPhase(item) === "main");
      const patterns = [...new Set(main.flatMap((item) => item.movementPatterns ?? []))].sort();
      result.push({
        ...group, locale, beforeClubRules: byPhase(pool), standard: byPhase(standard),
        withKnownStock: byPhase(available), pendingMain: held.length,
        pendingGames: held.filter((item) => item.exerciseType === "game").length,
        pendingObstacles: held.filter((item) => obstacles.has(item.id)).length, withoutObstacleStations: byPhase(available.filter((item) => !obstacles.has(item.id))),
        mainPatterns: patterns, mainGames: main.filter((item) => item.exerciseType === "game").length,
        mainObstacles: main.filter((item) => obstacles.has(item.id)).length,
        mainMissingLevels: main.filter((item) => !item.level1?.trim() || !item.level2?.trim() || !item.level3?.trim()).length,
        mainUnknownStock: main.filter((item) => item.equipmentRequirements.some((requirement) =>
          !stock.some((entry) => entry.equipmentId === requirement.equipmentId))).length,
        mainIds: main.map((item) => item.id).sort(),
      });
    }
  }
  return result;
}
