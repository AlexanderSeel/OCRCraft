import { assessPlanningMetadata } from "@/domain/training/planning-eligibility";
import { requiredAgeGroups } from "@/domain/training/planning-age";
import type { DuckDBConnection } from "@duckdb/node-api";
import type {
  ExerciseCoordinationComplexity,
  ExerciseDifficulty,
  ExerciseImpactLevel,
  ExerciseTrainingGoal,
  ExerciseType,
} from "@/domain/exercise/classification";
import type { ExerciseCategory } from "@/domain/exercise/model";
import type { TrainingDraftExerciseCandidate } from "@/domain/training/draft";
import type {
  Audience,
  ExerciseEquipmentRequirement,
  RiskLevel,
  TrainingLocation,
  TrainingPhaseKind,
} from "@/domain/training/model";

export interface TrainingDraftCandidateQueryOptions {
  readonly audience: Audience;
  readonly minAge?: number;
  readonly maxAge?: number;
  readonly locale: "de" | "en";
  readonly location?: TrainingLocation;
  /** Supply a fresh hold set for planning. Coverage audits also need the unreleased rows. */
  readonly excludedIds?: ReadonlySet<string>;
}

export async function runTrainingDraftCandidateQuery(
  connection: DuckDBConnection,
  { audience, minAge, maxAge, locale, excludedIds, location = "mixed" }: TrainingDraftCandidateQueryOptions,
): Promise<readonly TrainingDraftExerciseCandidate[]> {
  const required = requiredAgeGroups(audience, minAge, maxAge);
  const reader = await connection.runAndReadAll(
    `
    SELECT
      e.id::VARCHAR,
      t.name,
      COALESCE(e.category, 'general'),
      e.default_phase,
      e.risk_level,
      e.min_age,
      e.exercise_type,
      e.difficulty,
      e.impact_level,
      e.coordination_complexity,
      COALESCE((
        SELECT string_agg(etg.goal, ' | ' ORDER BY etg.goal)
        FROM exercise_training_goals etg
        WHERE etg.exercise_id=e.id
      ), ''),
      COALESCE((
        SELECT string_agg(ebr.body_region_id, ' | ' ORDER BY ebr.body_region_id)
        FROM exercise_body_regions ebr
        WHERE ebr.exercise_id=e.id
      ), ''),
      COALESCE((
        SELECT string_agg(et.tag_id, ' | ' ORDER BY et.tag_id)
        FROM exercise_tags et
        WHERE et.exercise_id=e.id
      ), ''),
      COALESCE((
        SELECT string_agg(emp.movement_pattern_id, ' | ' ORDER BY emp.movement_pattern_id)
        FROM exercise_movement_patterns emp
        WHERE emp.exercise_id=e.id
      ), ''),
      e.default_duration_seconds,
      trim(concat_ws(' ',
        COALESCE(d.purpose, ''),
        COALESCE(d.quality_criteria, ''),
        COALESCE((
          SELECT string_agg(s.instruction, ' ' ORDER BY s.step_order)
          FROM exercise_execution_steps s
          WHERE s.exercise_id=e.id AND s.locale=$locale
        ), ''),
        CASE WHEN $location='outdoor' THEN COALESCE(d.outdoor_variant, '') ELSE '' END
      )),
      trim(concat_ws(' ',
        COALESCE(t.summary, ''),
        COALESCE(d.purpose, ''),
        COALESCE(d.setup, ''),
        COALESCE(d.start_position, ''),
        COALESCE(d.finish_reset, ''),
        COALESCE(d.breathing_cue, ''),
        COALESCE(d.tempo_cue, ''),
        COALESCE(d.safety_notes, ''),
        COALESCE(d.quality_criteria, ''),
        COALESCE(d.beginner_prescription, ''),
        COALESCE(d.standard_prescription, ''),
        COALESCE(d.advanced_prescription, ''),
        COALESCE(d.work_rest_guidance, ''),
        COALESCE(d.level_1, ''),
        COALESCE(d.level_2, ''),
        COALESCE(d.level_3, ''),
        COALESCE(d.child_youth_variant, ''),
        COALESCE(d.prerequisites, ''),
        COALESCE(d.fallback_exercise, ''),
        CASE WHEN $location='outdoor' THEN COALESCE(d.outdoor_variant, '') ELSE '' END,
        COALESCE((
          SELECT string_agg(s.instruction, ' ' ORDER BY s.step_order)
          FROM exercise_execution_steps s
          WHERE s.exercise_id=e.id AND s.locale=$locale
        ), ''),
        COALESCE((
          SELECT string_agg(c.cue, ' ' ORDER BY c.cue_order)
          FROM exercise_coaching_cues c
          WHERE c.exercise_id=e.id AND c.locale=$locale
        ), ''),
        COALESCE((
          SELECT string_agg(concat_ws(' ', m.mistake, m.correction), ' ' ORDER BY m.mistake_order)
          FROM exercise_common_mistakes m
          WHERE m.exercise_id=e.id AND m.locale=$locale
        ), '')
      )),
      d.level_1,
      d.level_2,
      d.level_3,
      COALESCE(d.station_capacity, e.station_capacity, 1),
      d.setup_seconds,
      d.transition_seconds,
      e.suitable_for_kids,e.suitable_for_youth,e.suitable_for_adults,
      e.indoor_suitable,e.outdoor_suitable,
      COALESCE(d.station_capacity,e.station_capacity),
      CASE WHEN d.supervision='direct' OR sibling.supervision='direct' OR e.supervision='direct' THEN 'direct'
           WHEN d.supervision='increased' OR sibling.supervision='increased' OR e.supervision='increased' THEN 'increased'
           ELSE COALESCE(d.supervision,e.supervision) END,
      e.seed_key
    FROM exercises e
    JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale=$locale
    LEFT JOIN exercise_details d ON d.exercise_id=e.id AND d.locale=$locale
    LEFT JOIN exercise_details sibling ON sibling.exercise_id=e.id AND sibling.locale=IF($locale='de','en','de')
    WHERE e.archived=false
      AND e.id::VARCHAR NOT IN (SELECT unnest(string_split($excludedIds, ',')))
      AND ($minAge IS NULL OR e.min_age IS NULL OR e.min_age <= $minAge)
      AND (NOT $requireKids OR e.suitable_for_kids IS TRUE)
      AND (NOT $requireYouth OR e.suitable_for_youth IS TRUE)
      AND (NOT $requireAdults OR e.suitable_for_adults IS TRUE)
      AND (
        $location='mixed'
        OR ($location='indoor' AND e.indoor_suitable IS TRUE)
        OR ($location='outdoor' AND e.outdoor_suitable IS TRUE)
      )
    ORDER BY t.name, e.id
    `,
    {
      locale,
      location,
      excludedIds: excludedIds ? [...excludedIds].join(",") : "",
      minAge: minAge ?? null,
      requireKids: required.kids,
      requireYouth: required.youth,
      requireAdults: required.adults,
    },
  );

  const rows = reader.getRows().filter((row) => assessPlanningMetadata({
    minAge: row[5] == null ? null : Number(row[5]),
    riskLevel: row[4] == null ? null : String(row[4]),
    suitableForKids: row[23] == null ? null : Boolean(row[23]),
    suitableForYouth: row[24] == null ? null : Boolean(row[24]),
    suitableForAdults: row[25] == null ? null : Boolean(row[25]),
    indoorSuitable: row[26] == null ? null : Boolean(row[26]),
    outdoorSuitable: row[27] == null ? null : Boolean(row[27]),
    stationCapacity: row[28] == null ? null : Number(row[28]),
    trainingGoals: String(row[10] ?? "").split(" | "),
    movementPatterns: String(row[13] ?? "").split(" | "),
  }, audience, location).length === 0);
  if (rows.length === 0) return [];

  const exerciseIds = rows.map((row) => String(row[0])).join(",");
  const equipmentByExercise = await readStationEquipment(connection, exerciseIds, locale, location);

  return rows.map((row) => {
    const id = String(row[0]);
    const equipmentRequirements = equipmentByExercise.get(id) ?? [];
    return {
      id,
      name: String(row[1]),
      category: String(row[2]) as ExerciseCategory,
      defaultPhase: row[3] == null ? null : String(row[3]) as TrainingPhaseKind,
      riskLevel: String(row[4]) as RiskLevel,
      minAge: row[5] == null ? null : Number(row[5]),
      exerciseType: row[6] == null ? undefined : String(row[6]) as ExerciseType,
      difficulty: row[7] == null ? undefined : String(row[7]) as ExerciseDifficulty,
      impactLevel: row[8] == null ? undefined : String(row[8]) as ExerciseImpactLevel,
      coordinationComplexity: row[9] == null ? undefined : String(row[9]) as ExerciseCoordinationComplexity,
      trainingGoals: String(row[10] ?? "").split(" | ").filter(Boolean) as ExerciseTrainingGoal[],
      bodyRegions: String(row[11] ?? "").split(" | ").filter(Boolean),
      equipment: equipmentRequirements.map((requirement) => requirement.name),
      equipmentRequirements,
      tags: String(row[12] ?? "").split(" | ").filter(Boolean),
      movementPatterns: String(row[13] ?? "").split(" | ").filter(Boolean),
      defaultDurationSeconds: row[14] == null ? null : Number(row[14]),
      instructions: row[15] == null ? undefined : String(row[15]),
      planningText: row[16] == null ? undefined : String(row[16]),
      level1: row[17] == null ? undefined : String(row[17]),
      level2: row[18] == null ? undefined : String(row[18]),
      level3: row[19] == null ? undefined : String(row[19]),
      stationCapacity: Number(row[20]),
      seedKey: row[30] == null ? undefined : String(row[30]),
      supervision: row[29] === "direct" || row[29] === "increased" || row[29] === "normal" ? row[29] : undefined,
      setupSeconds: row[21] == null ? null : Number(row[21]),
      transitionSeconds: row[22] == null ? null : Number(row[22]),
    };
  });
}

export async function readStationEquipment(connection: DuckDBConnection, exerciseIds: string, locale: "de" | "en", location: TrainingLocation) {
  if (!exerciseIds) return new Map<string, ExerciseEquipmentRequirement[]>();
  const equipmentReader = await connection.runAndReadAll(
    `
    SELECT ee.exercise_id::VARCHAR,eq.id::VARCHAR,
      CASE WHEN $locale='de' THEN eq.name_de ELSE COALESCE(eq.name_en,eq.name_de) END,
      ee.quantity_required
    FROM exercise_equipment ee
    JOIN equipment eq ON eq.id=ee.equipment_id
    WHERE ee.exercise_id::VARCHAR IN (SELECT unnest(string_split($exerciseIds, ',')))
    ORDER BY ee.exercise_id::VARCHAR,eq.id::VARCHAR
    `,
    { locale, exerciseIds },
  );
  const equipmentByExercise = new Map<string, ExerciseEquipmentRequirement[]>();
  for (const row of equipmentReader.getRows()) {
    const exerciseId = String(row[0]);
    const requirements = equipmentByExercise.get(exerciseId) ?? [];
    requirements.push({
      equipmentId: String(row[1]),
      name: String(row[2]),
      quantityPerStation: Number(row[3]),
    });
    equipmentByExercise.set(exerciseId, requirements);
  }

  // A reviewed/enriched outdoor variant has its own equipment requirements.
  // For outdoor planning those requirements replace the original gym equipment;
  // for indoor/mixed planning the canonical exercise equipment stays unchanged.
  if (location === "outdoor") {
    const outdoorEquipmentReader = await connection.runAndReadAll(
      `
      SELECT ove.exercise_id::VARCHAR,eq.id::VARCHAR,
        CASE WHEN $locale='de' THEN eq.name_de ELSE COALESCE(eq.name_en,eq.name_de) END,
        ove.quantity_required
      FROM exercise_outdoor_variant_equipment ove
      JOIN equipment eq ON eq.id=ove.equipment_id
      WHERE ove.exercise_id::VARCHAR IN (SELECT unnest(string_split($exerciseIds, ',')))
      ORDER BY ove.exercise_id::VARCHAR,eq.id::VARCHAR
      `,
      { locale, exerciseIds },
    );
    const outdoorByExercise = new Map<string, ExerciseEquipmentRequirement[]>();
    for (const row of outdoorEquipmentReader.getRows()) {
      const exerciseId = String(row[0]);
      const requirements = outdoorByExercise.get(exerciseId) ?? [];
      requirements.push({
        equipmentId: String(row[1]),
        name: String(row[2]),
        quantityPerStation: Number(row[3]),
      });
      outdoorByExercise.set(exerciseId, requirements);
    }
    for (const [exerciseId, requirements] of outdoorByExercise) {
      equipmentByExercise.set(exerciseId, requirements);
    }
  }

  return equipmentByExercise;
}
