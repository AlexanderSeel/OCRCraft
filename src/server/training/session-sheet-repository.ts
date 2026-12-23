import "server-only";
import type { SessionSheet } from "@/domain/training/session-sheet";
import type { TrainingSessionDetail } from "./training-session-repository";
import { withDuckDbConnection } from "../db/duckdb";
import { reviewSheetStations } from "./station-review-core";
import { safeExerciseImageUri } from "../exercises/exercise-image-uri";

function localImage(uri: unknown) {
  const safe = safeExerciseImageUri(uri);
  return safe?.startsWith("/generated/exercises/") ? safe : null;
}

// A pending source illustration belongs only to its own annotated club draft.
// Other printouts use reviewed local media and never load external tracking URLs.
export async function readSessionSheet(session: TrainingSessionDetail): Promise<SessionSheet> {
  const sheet: SessionSheet = { cards: {}, illustrations: {} };
  return withDuckDbConnection(async (db) => {
    const params = { id: session.id };
    if (session.source === "imported") {
      const source = (await db.runAndReadAll(`
        SELECT strftime(session_date,'%d.%m.%Y'),left(starts_at::VARCHAR,5),focus,equipment,review_note
        FROM training_sheet_sources WHERE session_id=$id::UUID`, params)).getRows()[0];
      if (source) {
        sheet.source = { date: String(source[0]), start: source[1] == null ? null : String(source[1]),
          focus: String(source[2]), equipment: String(source[3]), review: String(source[4]) };
        const reviews = await reviewSheetStations(db, session.id);
        const byItem = new Map(reviews.map((r) => [r.itemId + "/" + r.position, r]));
        sheet.reviews = reviews;
        const cards = await db.runAndReadAll(`
          SELECT i.id::VARCHAR,c.exercise_id::VARCHAR,c.title,c.purpose,c.instructions,c.equipment,c.safety,
            m.storage_uri,m.review_status,c.position,
            (m.text_match_review='needs_changes' OR m.biomechanics_review='needs_changes'),
            (SELECT string_agg(m2.storage_uri, '|' ORDER BY m2.created_at,m2.id) FROM exercise_media_assets m2
              WHERE m2.exercise_id=c.exercise_id AND m2.source_reference=m.source_reference AND m2.id<>m.id
              AND m2.source_type='club_created' AND m2.review_status=m.review_status AND m2.rights_status=m.rights_status
              AND m2.text_match_review<>'needs_changes' AND m2.biomechanics_review<>'needs_changes'
              AND m2.generation_status='generated' AND (NOT m2.consent_required OR m2.consent_confirmed))::VARCHAR
          FROM training_phases p JOIN training_items i ON i.training_phase_id=p.id
          JOIN training_station_cards c ON c.item_id=i.id AND c.item_exercise_id IS NOT DISTINCT FROM i.exercise_id
          LEFT JOIN exercise_media_assets m ON m.id=c.media_id AND m.exercise_id=c.exercise_id
            AND m.generation_status='generated' AND m.review_status IN ('pending','approved')
            AND m.source_type='club_created' AND (m.rights_status='approved'
              OR (m.review_status='pending' AND m.rights_status='unreviewed'))
            AND (NOT m.consent_required OR m.consent_confirmed)
          WHERE p.training_session_id=$id::UUID ORDER BY p.sort_order,i.sort_order,c.position`, params);
        for (const row of cards.getRows()) {
          const key = String(row[0]), exerciseId = String(row[1]);
          const review = byItem.get(key + "/" + row[9]);
          const imageCorrection = row[10] === true;
          const image = imageCorrection ? null : localImage(row[7]);
          const pending = row[8] === "pending";
          const extra = String(row[11] ?? "").split("|").map(localImage).filter((src): src is string => !!src);
          (sheet.cards[key] ??= []).push({
            exerciseId, title: String(row[2]), purpose: String(row[3]), instructions: String(row[4]),
            equipment: String(row[5]), safety: String(row[6]),
            images: image && (!pending || session.status === "draft") ? [image, ...extra] : [], pending,
            minAge: review?.minAge, restrictions: review?.restrictions ?? ["review"], imageCorrection,
          });
        }
      }
    }
    const assets = await db.runAndReadAll(`
      WITH selected AS (
        SELECT DISTINCT i.exercise_id AS id FROM training_items i JOIN training_phases p ON p.id=i.training_phase_id
        WHERE p.training_session_id=$id::UUID AND i.exercise_id IS NOT NULL
      )
      SELECT e.id::VARCHAR, (
        SELECT m.storage_uri FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.generation_status='generated'
        AND m.review_status='approved' AND m.media_type IN ('image','illustration')
        AND m.source_type<>'external_reference' AND (NOT m.consent_required OR m.consent_confirmed)
        AND m.rights_status='approved' AND coalesce(m.text_match_review,'')<>'needs_changes'
        AND coalesce(m.biomechanics_review,'')<>'needs_changes' ORDER BY m.is_primary DESC, m.created_at DESC, m.id LIMIT 1
      ), (SELECT string_agg(IF($english,eq.name_en,eq.name_de),', ' ORDER BY eq.name_de)
          FROM exercise_equipment ee JOIN equipment eq ON eq.id=ee.equipment_id WHERE ee.exercise_id=e.id)
      FROM selected e`, { ...params, english: session.locale === "en" });
    for (const [id, uri, equipment] of assets.getRows()) {
      sheet.illustrations[String(id)] = { src: localImage(uri) ?? "", equipment: String(equipment ?? "") };
    }
    return sheet;
  });
}
