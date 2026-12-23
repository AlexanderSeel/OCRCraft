import { runTrainingEquipmentOptionsQuery } from "../training/training-draft-catalog-core";
import { readStationEquipment } from "../training/training-draft-candidate-core";
import "server-only";
import { getOptionalCurrentActor, requireTrainer } from "@/server/auth/identity-service";
import { withDuckDbConnection } from "@/server/db/duckdb";
import { ensureDatabaseReady } from "../db/database-ready";
import { reviewStatus, reviewSubmission } from "@/domain/exercise/content-review";
import { appendExerciseReview, readExerciseReview, readExerciseReviews } from "./content-review-core";

export async function getExerciseReview(id: string) {
  if (!await getOptionalCurrentActor()) return null;
  return withDuckDbConnection((connection) => readExerciseReview(connection, id));
}

export async function saveExerciseReview(value: unknown) {
  const actor = await requireTrainer();
  const input = reviewSubmission.parse(value);
  return withDuckDbConnection((connection) => appendExerciseReview(connection, input, actor));
}

export async function listMixedGroupReviews(queue: "mixed6" | "imports" | "club", filter: {
  query: string; page: number; status: string; locale: "de" | "en";
}) {
  await ensureDatabaseReady();
  if (!await getOptionalCurrentActor()) return null;
  return withDuckDbConnection(async (connection) => {
    const result = await connection.runAndReadAll(`
      SELECT e.id::VARCHAR, de.name, en.name, e.exercise_type, e.station_capacity,
        e.supervision, e.archived, e.min_age,
        EXISTS(SELECT 1 FROM audit_events a WHERE a.entity_type='exercise'
          AND a.entity_id=e.id::VARCHAR AND a.action='exercise.content-review'),
        EXISTS(SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id
          AND m.media_type IN ('image','illustration') AND m.review_status='approved'
          AND m.generation_status='generated' AND trim(coalesce(m.storage_uri,'')) <> '')
      FROM exercises e
      JOIN exercise_translations de ON de.exercise_id=e.id AND de.locale='de'
      JOIN exercise_translations en ON en.exercise_id=e.id AND en.locale='en'
      WHERE ($queue='imports' AND e.seed_key IS NULL AND EXISTS (
        SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.provider='OCRCraft'
          AND r.source_url='/exercises/'||e.id::VARCHAR||'#outdoor-import'))
        OR ($queue='club' AND starts_with(e.seed_key,'club-sheet-'))
        OR ($queue='mixed6' AND (starts_with(e.seed_key,'mixed6-') OR starts_with(e.seed_key,'circuit-')))
      ORDER BY e.min_age, de.name, e.id
    `, { queue });
    const rows = result.getRows();
    // Only records with review evidence need the full content hash and revision check.
    const states = await readExerciseReviews(connection, rows.filter((row) => row[8]).map(([id]) => String(id)));
    const equipment = await readStationEquipment(connection, rows.map(([id]) => String(id)).join(","), filter.locale, "outdoor");
    const stock = new Map((await runTrainingEquipmentOptionsQuery(connection, filter.locale))
      .map((item) => [item.id, item.quantityAvailable]));
    const all = rows.map(([key, de, en, kind, capacity, supervision, archived, age, , imageApproved]) => {
      const id = String(key);
      const review = states.get(id);
      return {
        id, age: age == null ? null : Number(age), de: String(de), en: String(en), kind: String(kind),
        capacity: capacity == null ? null : Number(capacity), supervision: String(supervision),
        equipment: (equipment.get(id) ?? []).map((need) => ({
          ...need, stock: stock.get(need.equipmentId) ?? null, archived: !stock.has(need.equipmentId),
        })),
        imageApproved: Boolean(imageApproved), archived: Boolean(archived), status: review ? reviewStatus(review) : "pending",
      } as const;
    });
    const active = all.filter((item) => !item.archived);
    const released = active.filter((item) => item.status === "approved").length;
    const matches = all.filter((item) => {
      if (!(item.de + " " + item.en).toLowerCase().includes(filter.query.toLowerCase())) return false;
      switch (filter.status) {
        case "all": return true;
        case "stock": return !item.archived && item.equipment.some((need) => need.stock == null || need.stock < need.quantityPerStation);
        case "image": return !item.archived && !item.imageApproved;
        case "approved": return !item.archived && item.status === "approved";
        case "changed": return !item.archived && (item.status === "changed" || item.status === "needs-work");
        default: return !item.archived && item.status !== "approved";
      }
    });
    const pages = Math.max(1, Math.ceil(matches.length / 24));
    const page = Math.min(pages, Math.max(1, Math.floor(filter.page) || 1));
    const visible = matches.slice((page - 1) * 24, page * 24);
    return { released, active: active.length, page, pages, total: matches.length,
      items: visible };
  });
}
