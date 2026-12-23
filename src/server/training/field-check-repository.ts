import { runTrainingEquipmentOptionsQuery } from "./training-draft-catalog-core";
import "server-only";
import { z } from "zod";
import { effectiveTrainingLocation, CLUB_VENUE_IDS } from "@/domain/training/club-venues";
import { TRAINING_LOCATIONS } from "@/domain/training/model";
import type { FieldPlan, FieldStation } from "@/domain/training/field-check";
import { withDuckDbConnection } from "../db/duckdb";
import { planningHolds } from "../exercises/planning-release-core";
import { readStationEquipment } from "./training-draft-candidate-core";
import type { TrainingSessionDetail } from "./training-session-repository";

const context = z.object({
  participantCount: z.number().int().min(1).max(200).optional(),
  location: z.enum(TRAINING_LOCATIONS).default("mixed"),
  venueId: z.enum(CLUB_VENUE_IDS).optional(),
});

function supervision(levels: unknown[]): FieldStation["supervision"] {
  for (const value of ["direct", "increased", "normal"] as const) if (levels.includes(value)) return value;
  return null;
}

export async function readFieldPlan(session: TrainingSessionDetail): Promise<FieldPlan> {
  const ids = [...new Set(session.phases.flatMap((phase) =>
    phase.items.flatMap((item) => item.exerciseId ? [item.exerciseId] : [])))].join(",");
  return withDuckDbConnection(async (connection) => {
    const info = await connection.runAndReadAll(`
      SELECT h.request_json::VARCHAR, p.supervision_requirement, g.youth_safety_profile_id IS NOT NULL AND p.id IS NULL
      FROM training_sessions s LEFT JOIN training_generation_history h ON h.training_session_id=s.id
      LEFT JOIN club_groups g ON g.id=s.group_id
      LEFT JOIN club_youth_safety_profiles p ON p.id=g.youth_safety_profile_id AND NOT p.archived
      WHERE s.id=$id::UUID ORDER BY h.created_at DESC LIMIT 1`, { id: session.id });
    const [json, groupRequirement, missingProfile] = info.getRows()[0] ?? [];
    let raw: unknown;
    try { raw = JSON.parse(String(json)); } catch { raw = null; }
    const settings = context.safeParse(raw).data;
    const location = settings ? effectiveTrainingLocation(settings) : "mixed";
    const requirements = await readStationEquipment(connection, ids, session.locale, location);
    const held = await planningHolds(connection);
    const rows = await connection.runAndReadAll(`
      SELECT e.id::VARCHAR, e.archived, e.exercise_type, e.station_capacity, e.supervision,
        de.station_capacity, de.supervision, en.station_capacity, en.supervision, e.max_simultaneous_participants
      FROM exercises e
      LEFT JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
      LEFT JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
      WHERE e.id::VARCHAR IN (SELECT unnest(string_split($ids, ',')))`, { ids });
    const lookup = new Map(rows.getRows().map((row) => [String(row[0]), row]));
    const stationList = session.phases.flatMap((phase) => phase.items.map((item): FieldStation => {
      const id = item.exerciseId ?? "";
      const row = lookup.get(id);
      const limits = [row?.[3], row?.[5], row?.[7], row?.[9]].filter((n) => n != null).map(Number);
      const level = supervision([row?.[4], row?.[6], row?.[8]]);
      return {
        id: item.id, name: item.exerciseName,
        block: phase.kind === "main" && item.format === "circuit" ? phase.id + ":" + (item.mainPartIndex ?? 1) : null,
        capacity: limits.length ? Math.min(...limits) : null,
        supervision: supervision([groupRequirement, level]),
        unresolved: !row || !level || Boolean(row[1]) || held.has(id),
        obstacle: row?.[2] === "obstacle", equipment: requirements.get(id) ?? [],
      };
    }));
    const used = new Set(stationList.flatMap((station) => station.equipment.map((item) => item.equipmentId)));
    const stock: FieldPlan["stock"] = {};
    const inventory = await runTrainingEquipmentOptionsQuery(connection, session.locale);
    for (const item of inventory) if (used.has(item.id)) stock[item.id] = item.quantityAvailable;
    return {
      participants: settings?.participantCount ?? null, stations: stationList, stock,
      manualReview: used.size !== Object.keys(stock).length || Boolean(missingProfile) || session.source === "imported" || !settings,
      organization: { organizationMode: session.organizationMode, teamSize: session.teamSize ?? undefined,
        groupSplitCount: session.groupSplitCount ?? undefined },
    };
  });
}
