import type { DuckDBConnection } from "@duckdb/node-api";
import { reviewStatus } from "@/domain/exercise/content-review";
import { readExerciseReviews } from "./content-review-core";

// Imported records and new proposals require current trainer approval.
// A dataset reference on an existing seeded exercise is only provenance.
export async function planningHolds(connection: DuckDBConnection) {
  return (await planningReviewSummary(connection)).held;
}

export async function planningReviewSummary(connection: DuckDBConnection) {
  const governed = await connection.runAndReadAll(`
    SELECT id, archived, reviewed, imported AND min_age IS NULL FROM (SELECT e.id::VARCHAR AS id, e.archived, e.min_age,
      EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise'
        AND a.entity_id=e.id::VARCHAR AND a.action='exercise.content-review') AS reviewed, e.seed_key,
      e.seed_key IS NULL AND EXISTS (SELECT 1 FROM exercise_source_references r
        WHERE r.exercise_id=e.id AND r.source_type='dataset') AS imported
    FROM exercises e) WHERE starts_with(seed_key,'mixed6-') OR starts_with(seed_key,'circuit-')
      OR starts_with(seed_key,'club-sheet-') OR imported OR reviewed
  `);
  const rows = governed.getRows();
  const states = await readExerciseReviews(connection, rows.filter(([, archived, reviewed]) => !archived && reviewed)
    .map(([id]) => String(id)));
  const held = new Set<string>();
  for (const [id, , , missingAge] of rows) {
    const state = states.get(String(id));
    if (missingAge || !state || reviewStatus(state) !== "approved") held.add(String(id));
  }
  const approved = rows.filter(([id, archived, reviewed]) => reviewed && !archived && !held.has(String(id))).length;
  return { held, approved };
}

export async function releasedForPlanning<T extends { readonly id: string }>(
  connection: DuckDBConnection, options: readonly T[],
) {
  const held = await planningHolds(connection);
  return options.filter(({ id }) => !held.has(id));
}

// Called inside the same transaction that writes the items, including spreadsheet imports and copies.
export async function checkSessionCatalog(connection: DuckDBConnection, sessionId: string) {
  const held = await planningHolds(connection);
  const items = await connection.runAndReadAll(`
    SELECT i.exercise_id::VARCHAR, e.archived, coalesce(t.name,e.canonical_name,i.title_override,'?')
    FROM training_items i JOIN training_phases p ON p.id=i.training_phase_id
    LEFT JOIN exercises e ON e.id=i.exercise_id
    LEFT JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='de'
    WHERE p.training_session_id=$sessionId::UUID
  `, { sessionId });
  const blocked = items.getRows().filter(([id, archived]) => archived !== false || held.has(String(id)));
  if (blocked.length) throw new Error("Katalogeintrag gesperrt oder Fachprüfung offen · " +
    blocked.map(([, , name]) => String(name)).join(", "));
}
