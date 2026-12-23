import type { ExerciseEquipmentRequirement, TrainingGroup } from "./model";
import { stationLoad } from "./validation";

export interface FieldStation {
  id: string;
  name: string;
  block: string | null;
  capacity: number | null;
  supervision: "normal" | "direct" | "increased" | null;
  equipment: readonly ExerciseEquipmentRequirement[];
  obstacle: boolean;
  unresolved: boolean;
}

export interface FieldPlan {
  participants: number | null;
  organization: Pick<TrainingGroup, "organizationMode" | "teamSize" | "groupSplitCount">;
  stations: readonly FieldStation[];
  stock: Record<string, number | null>;
  manualReview: boolean;
}

// Count all planned positions, including unoccupied stations in a rotation.
// Materials can be reused between consecutive exercises or separate blocks.
export function fieldDemand(plan: FieldPlan, attendance: number) {
  const groups = new Map<string, FieldStation[]>();
  for (const station of plan.stations) {
    const key = station.block ?? station.id;
    const entries = groups.get(key) ?? [];
    entries.push(station);
    groups.set(key, entries);
  }
  const equipment = new Map<string, { name: string; required: number }>();
  const stations = [];
  let directPositions = 0;
  let unknown = !Number.isInteger(attendance) || attendance < 1 || attendance > 200 ||
    !plan.stations.length || plan.manualReview;
  for (const entries of groups.values()) {
    const batch = new Map<string, number>();
    const circuit = entries[0].block != null;
    const people = circuit ? stationLoad({ ...plan.organization, participantCount: attendance }, entries.length)
      .participantsAt({ format: "circuit" }) : attendance;
    let direct = 0;
    for (const station of entries) {
      const copies = station.capacity && station.capacity > 0 && people > 0 ? Math.ceil(people / station.capacity) : null;
      if (!copies || !station.supervision || station.unresolved) unknown = true;
      if (station.supervision === "direct") direct += copies ?? 1;
      stations.push({ ...station, copies });
      for (const need of station.equipment) {
        const id = need.equipmentId;
        if (!Number.isInteger(need.quantityPerStation) || need.quantityPerStation < 1) {
          unknown = true;
          continue;
        }
        const total = (batch.get(id) ?? 0) + need.quantityPerStation * (copies ?? 1);
        batch.set(id, total);
        equipment.set(id, { name: need.name, required: Math.max(total, equipment.get(id)?.required ?? 0) });
      }
    }
    directPositions = Math.max(directPositions, direct);
  }
  return { unknown, directPositions, stations, equipment: Array.from(equipment, ([id, item]) => ({ id, ...item })) };
}
