import type { DuckDBConnection } from "@duckdb/node-api";
import { AUDIENCES } from "@/domain/training/model";
import { stationRestrictions } from "@/domain/training/planning-age";
import type { StationReview } from "@/domain/training/session-sheet";
import { planningHolds } from "../exercises/planning-release-core";

// Evaluate the same current group and catalog in the preview and immediately before release.
// An unlinked time block (e.g. a break) does not require an exercise record.
export async function reviewSheetStations(db: DuckDBConnection, id: string): Promise<StationReview[]> {
  const result = await db.runAndReadAll(`
    SELECT coalesce(c.exercise_id,i.exercise_id)::VARCHAR, i.id::VARCHAR, c.position,
      coalesce(c.title,i.title_override,e.canonical_name,'?'), e.min_age,e.archived,
      e.suitable_for_kids,e.suitable_for_youth,e.suitable_for_adults,
      g.audience,g.min_age,g.max_age
    FROM training_sheet_sources src JOIN training_sessions s ON s.id=src.session_id
    LEFT JOIN club_groups g ON g.id=s.group_id AND g.archived=false
    JOIN training_phases p ON p.training_session_id=s.id
    JOIN training_items i ON i.training_phase_id=p.id
    LEFT JOIN training_station_cards c ON c.item_id=i.id AND c.item_exercise_id IS NOT DISTINCT FROM i.exercise_id
    LEFT JOIN exercises e ON e.id=coalesce(c.exercise_id,i.exercise_id)
    WHERE s.id=$id::UUID AND coalesce(c.exercise_id,i.exercise_id) IS NOT NULL
    ORDER BY p.sort_order,i.sort_order,c.position`, { id });
  const rows = result.getRows();
  if (!rows.length) return [];
  const held = await planningHolds(db);
  return rows.map(([key,item,position,title,age,archived,kids,youth,adults,group,youngest,oldest]) => {
    const minAge = age == null ? undefined : Number(age);
    const exerciseId = String(key);
    const restrictions = stationRestrictions({
      audience: AUDIENCES.find((name) => name === group),
      minAge: youngest == null ? undefined : Number(youngest),
      maxAge: oldest == null ? undefined : Number(oldest),
    }, {
      minAge, archived: archived !== false, held: held.has(exerciseId),
      kids: kids === true, youth: youth === true, adults: adults === true,
    });
    return { exerciseId, itemId: String(item), position: position == null ? null : Number(position),
      title: String(title), minAge, restrictions };
  });
}
