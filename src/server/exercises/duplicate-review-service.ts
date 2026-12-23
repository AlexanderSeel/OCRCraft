import "server-only";

import { assessExerciseDuplicate, duplicateArchiveId, shouldReviewDuplicate, type DuplicateClassification, type DuplicateExerciseRecord } from "@/domain/exercise/duplicate-detection";
import { ensureDatabaseReady } from "@/server/db/database-ready";
import { withDuckDbConnection } from "@/server/db/duckdb";
import { recordAuditEvent } from "@/server/db/audit-service";
import { safeExerciseImageUri } from "@/server/exercises/exercise-image-uri";
import type { DuckDBConnection } from "@duckdb/node-api";

export interface DuplicateReviewTask {
  readonly id: string;
  readonly leftExerciseId: string;
  readonly rightExerciseId: string;
  readonly leftName: string;
  readonly rightName: string;
  readonly score: number;
  readonly classification: DuplicateClassification;
  readonly reasons: readonly string[];
  readonly status: "open" | "merged" | "ignored";
}

export interface DuplicateComparisonRecord {
  readonly id: string;
  readonly name: string;
  readonly summary: string;
  readonly category: string;
  readonly phase: string;
  readonly riskLevel: string;
  readonly minAge: number | null;
  readonly equipment: readonly string[];
  readonly bodyRegions: readonly string[];
  readonly purpose: string;
  readonly setup: string;
  readonly safetyNotes: string;
  readonly imageUrl: string | null;
}

interface DuplicateRow extends DuplicateExerciseRecord { readonly name: string; }

async function mergeExerciseRelations(connection: DuckDBConnection, keepExerciseId: string, archivedExerciseId: string): Promise<void> {
  const statements = [
    `UPDATE exercise_translations AS target
       SET summary=CASE WHEN COALESCE(TRIM(target.summary), '')='' THEN source.summary ELSE target.summary END,
           instructions=CASE WHEN COALESCE(TRIM(target.instructions), '')='' THEN source.instructions ELSE target.instructions END,
           coaching_cues=CASE WHEN COALESCE(TRIM(target.coaching_cues), '')='' THEN source.coaching_cues ELSE target.coaching_cues END,
           common_mistakes=CASE WHEN COALESCE(TRIM(target.common_mistakes), '')='' THEN source.common_mistakes ELSE target.common_mistakes END
      FROM exercise_translations AS source
     WHERE target.exercise_id=$keep::UUID AND source.exercise_id=$archived::UUID AND target.locale=source.locale`,
    `INSERT OR IGNORE INTO exercise_translations (exercise_id,locale,name,summary,instructions,coaching_cues,common_mistakes)
     SELECT $keep::UUID,locale,name,summary,instructions,coaching_cues,common_mistakes
       FROM exercise_translations WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_aliases (exercise_id,locale,alias)
     SELECT $keep::UUID,locale,alias FROM exercise_aliases WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_body_regions (exercise_id,body_region_id,emphasis)
     SELECT $keep::UUID,body_region_id,emphasis FROM exercise_body_regions WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
     SELECT $keep::UUID,equipment_id,quantity_required FROM exercise_equipment WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_movement_patterns (exercise_id,movement_pattern_id)
     SELECT $keep::UUID,movement_pattern_id FROM exercise_movement_patterns WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_tags (exercise_id,tag_id)
     SELECT $keep::UUID,tag_id FROM exercise_tags WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_execution_steps (exercise_id,locale,step_order,instruction)
     SELECT $keep::UUID,locale,step_order,instruction FROM exercise_execution_steps WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_coaching_cues (exercise_id,locale,cue_order,cue)
     SELECT $keep::UUID,locale,cue_order,cue FROM exercise_coaching_cues WHERE exercise_id=$archived::UUID`,
    `INSERT OR IGNORE INTO exercise_common_mistakes (exercise_id,locale,mistake_order,mistake,correction)
     SELECT $keep::UUID,locale,mistake_order,mistake,correction FROM exercise_common_mistakes WHERE exercise_id=$archived::UUID`,
    `UPDATE exercise_media_assets SET exercise_id=$keep::UUID WHERE exercise_id=$archived::UUID`,
    `UPDATE exercise_source_references SET exercise_id=$keep::UUID WHERE exercise_id=$archived::UUID`,
    `UPDATE training_items SET exercise_id=$keep::UUID WHERE exercise_id=$archived::UUID`,
  ];
  for (const statement of statements) await connection.run(statement, { keep: keepExerciseId, archived: archivedExerciseId });
}

async function loadRecords(connection: DuckDBConnection): Promise<DuplicateRow[]> {
  const reader = await connection.runAndReadAll(`
    SELECT e.id::VARCHAR,
      COALESCE(string_agg(DISTINCT t.name, ' | '), ''),
      COALESCE((SELECT string_agg(DISTINCT a.alias, ' | ') FROM exercise_aliases a WHERE a.exercise_id=e.id), ''),
      COALESCE(e.category, ''),
      COALESCE((SELECT string_agg(DISTINCT eq.name_en, ' | ') FROM exercise_equipment ee JOIN equipment eq ON eq.id=ee.equipment_id WHERE ee.exercise_id=e.id), ''),
      COALESCE((SELECT string_agg(DISTINCT ebr.body_region_id, ' | ') FROM exercise_body_regions ebr WHERE ebr.exercise_id=e.id), ''),
      COALESCE((SELECT string_agg(sr.notes, ' ') FROM exercise_source_references sr WHERE sr.exercise_id=e.id), '')
    FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id
    WHERE e.archived=false GROUP BY e.id, e.category ORDER BY e.id
  `);
  return reader.getRows().map((row) => ({
    id: String(row[0]), name: String(row[1]).split(" | ")[0] ?? "",
    names: String(row[1]).split(" | ").filter(Boolean), aliases: String(row[2]).split(" | ").filter(Boolean),
    category: String(row[3]), equipment: String(row[4]).split(" | ").filter(Boolean), bodyRegions: String(row[5]).split(" | ").filter(Boolean),
    sourceRecordId: (String(row[6]).match(/source_record_id=([^;\s]+)/)?.[1] ?? null),
  }));
}

export async function refreshDuplicateReviewTasks(): Promise<number> {
  await ensureDatabaseReady();
  return withDuckDbConnection(async (connection) => {
    const records = await loadRecords(connection);
    let created = 0;
    for (let leftIndex = 0; leftIndex < records.length; leftIndex += 1) {
      for (let rightIndex = leftIndex + 1; rightIndex < records.length; rightIndex += 1) {
        const left = records[leftIndex]; const right = records[rightIndex];
        const assessment = assessExerciseDuplicate(left, right);
        if (!shouldReviewDuplicate(assessment)) continue;
        const existing = await connection.runAndReadAll(`SELECT 1 FROM exercise_duplicate_tasks WHERE
          (left_exercise_id=$left::UUID AND right_exercise_id=$right::UUID)
          OR (left_exercise_id=$right::UUID AND right_exercise_id=$left::UUID) LIMIT 1`, { left: left.id, right: right.id });
        if (existing.getRows().length) continue;
        await connection.run(`INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons) VALUES ($left::UUID,$right::UUID,$score,$classification,$reasons)`, { left: left.id, right: right.id, score: assessment.score, classification: assessment.classification, reasons: assessment.reasons.join("; ") });
        created += 1;
      }
    }
    return created;
  });
}

export async function listDuplicateReviewTasks(requestedPage = 1) {
  await ensureDatabaseReady();
  const limit = 20;
  return withDuckDbConnection(async (connection) => {
    const from = `FROM exercise_duplicate_tasks d
      JOIN exercise_translations lt ON lt.exercise_id=d.left_exercise_id AND lt.locale='de'
      JOIN exercise_translations rt ON rt.exercise_id=d.right_exercise_id AND rt.locale='de'
      JOIN exercises active_left ON active_left.id=d.left_exercise_id AND NOT active_left.archived
      JOIN exercises active_right ON active_right.id=d.right_exercise_id AND NOT active_right.archived
      WHERE d.status='open'`;
    const count = await connection.runAndReadAll("SELECT count(*) " + from);
    const total = Number(count.getRows()[0][0]);
    const pages = Math.max(1, Math.ceil(total / limit));
    const page = Number.isSafeInteger(requestedPage) ? Math.min(pages, Math.max(1, requestedPage)) : 1;
    const offset = (page - 1) * limit;
    const reader = await connection.runAndReadAll(`
      SELECT d.id::VARCHAR,d.left_exercise_id::VARCHAR,d.right_exercise_id::VARCHAR,
        COALESCE(lt.name,''),COALESCE(rt.name,''),d.similarity_score,COALESCE(d.classification,'probable_duplicate'),d.reasons,d.status
      ${from} ORDER BY starts_with(d.reasons,'Outdoor · ') DESC,d.similarity_score DESC,d.id LIMIT $limit OFFSET $offset
    `, { limit, offset });
    const tasks = reader.getRows().map((row) => ({ id: String(row[0]), leftExerciseId: String(row[1]), rightExerciseId: String(row[2]), leftName: String(row[3]), rightName: String(row[4]), score: Number(row[5]), classification: String(row[6]) as DuplicateClassification, reasons: String(row[7]).split("; "), status: String(row[8]) as DuplicateReviewTask["status"] }));
    return { page, pages, total, tasks, offset };
  });
}

export async function getDuplicateComparisonRecords(
  exerciseIds: readonly string[],
): Promise<ReadonlyMap<string, DuplicateComparisonRecord>> {
  const ids = [...new Set(exerciseIds.map((id) => id.trim()).filter(Boolean))];
  if (ids.length === 0) return new Map();
  await ensureDatabaseReady();
  return withDuckDbConnection(async (connection) => {
    const reader = await connection.runAndReadAll(`
      SELECT e.id::VARCHAR,
        COALESCE(t.name, ''), COALESCE(t.summary, ''), COALESCE(e.category, ''),
        COALESCE(e.default_phase, ''), COALESCE(e.risk_level, ''), e.min_age,
        COALESCE((SELECT string_agg(DISTINCT COALESCE(eq.name_de, eq.name_en), ' | ')
          FROM exercise_equipment ee JOIN equipment eq ON eq.id=ee.equipment_id WHERE ee.exercise_id=e.id), ''),
        COALESCE((SELECT string_agg(DISTINCT ebr.body_region_id, ' | ')
          FROM exercise_body_regions ebr WHERE ebr.exercise_id=e.id), ''),
        COALESCE(d.purpose, ''), COALESCE(d.setup, ''), COALESCE(d.safety_notes, ''),
        (SELECT m.storage_uri FROM exercise_media_assets m
          WHERE m.exercise_id=e.id AND m.generation_status='generated' AND (m.review_status IS NULL OR m.review_status<>'rejected')
            AND (m.storage_uri NOT LIKE '/generated/exercises/club-sheets/%' OR m.review_status='approved')
          ORDER BY m.created_at DESC, m.id DESC LIMIT 1)
      FROM exercises e
      LEFT JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='de'
      LEFT JOIN exercise_details d ON d.exercise_id=e.id AND d.locale='de'
      WHERE list_contains(string_split($exerciseIds, ','), e.id::VARCHAR)
    `, { exerciseIds: ids.join(",") });
    const result = new Map<string, DuplicateComparisonRecord>();
    for (const row of reader.getRows()) {
      result.set(String(row[0]), {
        id: String(row[0]), name: String(row[1]), summary: String(row[2]), category: String(row[3]),
        phase: String(row[4]), riskLevel: String(row[5]), minAge: row[6] == null ? null : Number(row[6]),
        equipment: String(row[7]).split(" | ").filter(Boolean), bodyRegions: String(row[8]).split(" | ").filter(Boolean),
        purpose: String(row[9]), setup: String(row[10]), safetyNotes: String(row[11]), imageUrl: safeExerciseImageUri(row[12]),
      });
    }
    return result;
  });
}

export async function resolveDuplicateTask(taskId: string, keepExerciseId: string, status: "merged" | "ignored" = "merged", resolutionDecision: "keep_both" | "keep_one" | "not_duplicate" = status === "ignored" ? "not_duplicate" : "keep_one"): Promise<void> {
  await ensureDatabaseReady();
  let archivedExerciseId: string | null = null;
  await withDuckDbConnection(async (connection) => {
    await connection.run("BEGIN TRANSACTION");
    try {
      const taskReader = await connection.runAndReadAll(
        `SELECT d.left_exercise_id::VARCHAR, d.right_exercise_id::VARCHAR FROM exercise_duplicate_tasks d
          JOIN exercises l ON d.left_exercise_id=l.id AND NOT l.archived
          JOIN exercises r ON d.right_exercise_id=r.id AND NOT r.archived
          WHERE d.id=$task::UUID AND d.status='open'`,
        { task: taskId },
      );
      const taskRow = taskReader.getRows()[0];
      const leftExerciseId = taskRow == null ? null : String(taskRow[0]);
      const rightExerciseId = taskRow == null ? null : String(taskRow[1]);
      if (leftExerciseId == null || rightExerciseId == null) throw new Error("duplicate-task-not-found");
      const archiveExerciseId = duplicateArchiveId(leftExerciseId, rightExerciseId, keepExerciseId);
      if (status === "merged") {
        await mergeExerciseRelations(connection, keepExerciseId, archiveExerciseId);
        await connection.run("UPDATE exercises SET archived=true, updated_at=current_timestamp WHERE id=$archive::UUID", { archive: archiveExerciseId });
        archivedExerciseId = archiveExerciseId;
      }
      await connection.run("UPDATE exercise_duplicate_tasks SET status=$status,resolution_decision=$resolutionDecision,resolved_at=current_timestamp WHERE id=$task::UUID", { task: taskId, status, resolutionDecision });
      await connection.run("COMMIT");
    } catch (error) { await connection.run("ROLLBACK"); throw error; }
  });
  await recordAuditEvent({ action: `duplicate.${resolutionDecision}`, entityType: "exercise_duplicate_task", entityId: taskId, metadata: { keepExerciseId, archivedExerciseId } });
}
