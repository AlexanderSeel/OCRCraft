import "server-only";
import { planningHolds, releasedForPlanning } from "../exercises/planning-release-core";

import type { TrainingDraftExerciseCandidate } from "@/domain/training/draft";
import type { Audience, TrainingLocation } from "@/domain/training/model";
import { ensureDatabaseReady } from "@/server/db/database-ready";
import { withDuckDbConnection } from "@/server/db/duckdb";
import { runRecentExerciseUseQuery } from "./recent-training-use-core";
import {
  runTrainingEquipmentOptionsQuery,
  runTrainingObstacleOptionsQuery,
  type TrainingEquipmentOption,
  type TrainingObstacleOption,
} from "./training-draft-catalog-core";
import { runTrainingDraftCandidateQuery } from "./training-draft-candidate-core";
export type { TrainingEquipmentOption, TrainingObstacleOption } from "./training-draft-catalog-core";

interface ListTrainingDraftCandidatesOptions {
  readonly audience: Audience;
  readonly minAge?: number;
  readonly maxAge?: number;
  readonly locale?: "de" | "en";
  readonly location?: TrainingLocation;
  /** Undefined means obstacle availability was not declared; [] explicitly means no club obstacles are available. */
  readonly availableObstacleExerciseIds?: readonly string[];
}

export type TrainingDraftCandidateWithHistory = TrainingDraftExerciseCandidate & {
  readonly recentUseCount: number;
};

export async function listTrainingEquipmentOptions(
  locale: "de" | "en" = "de",
): Promise<readonly TrainingEquipmentOption[]> {
  await ensureDatabaseReady();

  return withDuckDbConnection((connection) => runTrainingEquipmentOptionsQuery(connection, locale));
}

export async function listTrainingObstacleOptions(
  locale: "de" | "en" = "de",
): Promise<readonly TrainingObstacleOption[]> {
  await ensureDatabaseReady();
  return withDuckDbConnection(async (connection) => releasedForPlanning(connection, await runTrainingObstacleOptionsQuery(connection, locale)));
}

export async function listTrainingDraftCandidates({
  audience,
  minAge,
  maxAge,
  locale = "de",
  location = "mixed",
  availableObstacleExerciseIds,
}: ListTrainingDraftCandidatesOptions): Promise<readonly TrainingDraftCandidateWithHistory[]> {
  await ensureDatabaseReady();

  return withDuckDbConnection(async (connection) => {
    const excludedIds = await planningHolds(connection);
    const baseCandidates = await runTrainingDraftCandidateQuery(connection, {
      audience, minAge, maxAge, locale, location, excludedIds,
    });
    const candidates = availableObstacleExerciseIds == null
      ? baseCandidates
      : await filterByObstacleAvailability(connection, baseCandidates, availableObstacleExerciseIds);
    const recentUse = await runRecentExerciseUseQuery(connection);
    const recentUseByExercise = new Map(recentUse.map((item) => [item.exerciseId, item.useCount]));
    return candidates.map((candidate) => ({
      ...candidate,
      recentUseCount: recentUseByExercise.get(candidate.id) ?? 0,
    }));
  });
}

async function filterByObstacleAvailability(
  connection: Parameters<typeof runTrainingDraftCandidateQuery>[0],
  candidates: readonly TrainingDraftExerciseCandidate[],
  availableObstacleExerciseIds: readonly string[],
): Promise<readonly TrainingDraftExerciseCandidate[]> {
  if (candidates.length === 0) return candidates;
  const ids = candidates.map((candidate) => candidate.id);
  const reader = await connection.runAndReadAll(
    `
    SELECT DISTINCT exercise_id::VARCHAR
    FROM exercise_obstacle_guidance
    WHERE list_contains(string_split($exerciseIds,','),exercise_id::VARCHAR)
    `,
    { exerciseIds: ids.join(",") },
  );
  const obstacleIds = new Set(reader.getRows().map((row) => String(row[0])));
  const available = new Set(availableObstacleExerciseIds);
  return candidates.filter((candidate) => !obstacleIds.has(candidate.id) || available.has(candidate.id));
}
