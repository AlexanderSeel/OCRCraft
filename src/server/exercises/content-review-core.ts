import { createHash } from "node:crypto";
import type { DuckDBConnection } from "@duckdb/node-api";
import { reviewDecision, type ExerciseReview, type ReviewSubmission } from "@/domain/exercise/content-review";

// Only the exercise and its instructional data are in scope. Media has a separate review process.
const sections = [
  "translations", "body_regions", "equipment", "aliases", "movement_patterns", "tags", "details",
  "execution_steps", "coaching_cues", "common_mistakes", "running_guidance", "obstacle_guidance",
  "carry_guidance", "training_phases", "training_goals", "muscle_oppositions", "source_references",
  "outdoor_variant_equipment", "progression_relations", "environment_reviews", "ocr_skills",
] as const;

const contentRows = [
  "SELECT id AS subject, 'base' AS section, to_json(e)::VARCHAR AS content FROM exercises e WHERE id IN (SELECT id FROM subjects)",
  ...sections.map((section) => `SELECT s.id, '${section}', to_json(t)::VARCHAR FROM exercise_${section} t
    JOIN subjects s ON t.exercise_id=s.id${section === "progression_relations" ? " OR t.related_exercise_id=s.id" : ""}`),
].join(" UNION ALL ");

function parseEvidence(revision: string, lastEvent: string, metadata: string, createdAt: string): ExerciseReview {
  try {
    const data = JSON.parse(metadata);
    const parsed = reviewDecision.safeParse(data);
    if (parsed.success && typeof data.reviewer === "string" && data.reviewer.trim()) {
      return { revision, lastEvent, latest: { ...parsed.data, reviewer: data.reviewer, createdAt } };
    }
  } catch { /* Invalid evidence can never establish approval. */ }
  return { revision, lastEvent };
}

// Preserve the original single-entry hash. Fetch all related rows in one pass for a review queue.
export async function readExerciseReviews(connection: DuckDBConnection, ids: readonly string[]) {
  const states = new Map<string, ExerciseReview>();
  if (!ids.length) return states;
  const args = { ids: ids.join(",") };
  const snapshot = await connection.runAndReadAll(`
    WITH subjects AS (SELECT unnest(string_split($ids, ','))::UUID AS id)
    SELECT subject::VARCHAR, section, content FROM (${contentRows})
    ORDER BY subject, section, content`, args);
  const groups = new Map<string, string[][]>();
  for (const [subject, section, content] of snapshot.getRows()) {
    const key = String(subject);
    const rows = groups.get(key) ?? [];
    rows.push([String(section), String(content)]);
    groups.set(key, rows);
  }
  for (const [key, rows] of groups) {
    if (!rows.some(([section]) => section === "base")) continue;
    const revision = createHash("sha256").update(JSON.stringify(rows)).digest("hex");
    states.set(key, { revision, lastEvent: "" });
  }
  const history = await connection.runAndReadAll(`
    SELECT entity_id, id::VARCHAR, metadata_json, created_at::VARCHAR
    FROM audit_events WHERE entity_type='exercise' AND action='exercise.content-review'
      AND list_contains(string_split($ids, ','),entity_id)
    QUALIFY row_number() OVER (PARTITION BY entity_id ORDER BY created_at DESC, id DESC)=1`, args);
  for (const [key, event, metadata, at] of history.getRows()) {
    const state = states.get(String(key));
    if (state) states.set(String(key), parseEvidence(state.revision, String(event), String(metadata), String(at)));
  }
  // A club-sheet heading never establishes a measured obstacle setup.
  const unmeasured = await connection.runAndReadAll(`
    SELECT e.id::VARCHAR FROM exercises e
    WHERE e.id IN (SELECT unnest(string_split($ids, ','))::UUID)
      AND starts_with(e.seed_key,'club-sheet-') AND e.exercise_type='obstacle'
      AND (e.min_age IS NULL OR coalesce(e.club_obstacle_height_cm,0)<=0
        OR coalesce(e.club_obstacle_span_cm,0)<=0
        OR ((e.category='grip-rig' OR e.seed_key IN ('club-sheet-peg','club-sheet-ladder')) AND coalesce(e.club_obstacle_reach_cm,0)<=0)
        OR NOT EXISTS (
          SELECT 1 FROM exercise_obstacle_guidance g WHERE g.exercise_id=e.id
          GROUP BY exercise_id HAVING count(clear_zone_metres)=2 AND min(clear_zone_metres)=max(clear_zone_metres)
        ))
  `, args);
  for (const [id] of unmeasured.getRows()) {
    const state = states.get(String(id));
    if (state) states.set(String(id), { ...state, missingObstacleSetup: true });
  }
  return states;
}

export async function readExerciseReview(connection: DuckDBConnection, id: string): Promise<ExerciseReview | null> {
  return (await readExerciseReviews(connection, [id])).get(id.toLowerCase()) ?? null;
}

export async function appendExerciseReview(connection: DuckDBConnection, input: ReviewSubmission, actor: { id: string; displayName: string }) {
  await connection.run("BEGIN TRANSACTION");
  try {
    const current = await readExerciseReview(connection, input.exerciseId);
    if (!current || (current.missingObstacleSetup && input.review.decision === "approved") || current.revision !== input.review.revision || input.lastEvent !== current.lastEvent) {
      await connection.run("ROLLBACK");
      return false;
    }
    await connection.run(`INSERT INTO audit_events (actor_type, actor_id, action, entity_type, entity_id, metadata_json)
      VALUES ('user', $actor, 'exercise.content-review', 'exercise', $id, $metadata)`, {
      actor: actor.id, id: input.exerciseId.toLowerCase(), metadata: JSON.stringify({ ...input.review, reviewer: actor.displayName }),
    });
    await connection.run("COMMIT");
    return true;
  } catch (error) {
    await connection.run("ROLLBACK");
    throw error;
  }
}
