import type { ManualOption } from "./manual-plan";
import type { TrainingEquipmentAvailability, TrainingItem } from "./model";
import { stationIssues } from "./validation";

type Group = Parameters<typeof stationIssues>[0];
type Stock = readonly TrainingEquipmentAvailability[];
type Row = Pick<TrainingItem, "durationMinutes" | "format" | "mainPartIndex"> & { exerciseId: string; name: string };
export interface StationChange {
  index: number;
  before: ManualOption;
  after: ManualOption;
  minutes: number;
  reason: "capacity" | "stock" | "unavailable";
}

export function fitsStock(option: ManualOption, stock: Stock) {
  if (!option.equipmentRequirements?.length) return !option.equipment.length;
  return option.equipmentRequirements.every((need) =>
    stock.some((item) => item.equipmentId === need.equipmentId && item.quantityAvailable >= need.quantityPerStation));
}

function noIncrease(from: ManualOption, to: ManualOption) {
  const ranks = { low: 0, medium: 1, high: 2, moderate: 1, beginner: 0, intermediate: 1, advanced: 2 };
  return to.riskLevel != null && to.riskLevel !== "high" && ranks[to.riskLevel] <= ranks[from.riskLevel ?? "low"] &&
    to.supervision === "normal" && to.difficulty != null && to.impactLevel != null &&
    ranks[to.difficulty] <= ranks[from.difficulty ?? "beginner"] && ranks[to.impactLevel] <= ranks[from.impactLevel ?? "low"];
}

function similarity(a: ManualOption, b: ManualOption) {
  return (a.movementPatterns?.some((pattern) => b.movementPatterns?.includes(pattern)) ? 4 : 0) +
    (a.activity === b.activity ? 2 : 0) + (b.equipment.length ? 0 : 1);
}

// Keep the original slot, format and block. Material-free alternatives cannot
// introduce a new stock conflict or consume another station's allocation.
export function suggestStationChanges(rows: readonly Row[], options: readonly ManualOption[], group: Group,
  stock: Stock, selected: readonly string[]) {
  const used = new Set([...selected, ...rows.map((row) => row.exerciseId)]);
  const lookup = new Map(options.map((option) => [option.exerciseId, option]));
  const pool = options.filter((option) => option.kind === "main" && option.stationCapacity > 0 && !option.equipment.length && !option.equipmentRequirements?.length);
  const items = rows.map((row, i): TrainingItem => {
    const source = lookup.get(row.exerciseId);
    return { id: String(i), durationMinutes: row.durationMinutes, format: row.format, mainPartIndex: row.mainPartIndex,
      exercise: { id: row.exerciseId, name: row.name, bodyRegions: [], equipment: source?.equipment ?? [],
        riskLevel: source?.riskLevel ?? "low", equipmentRequirements: source?.equipmentRequirements, stationCapacity: source?.stationCapacity } };
  });
  const changes: StationChange[] = [];
  let issues = stationIssues(group, items, stock);
  // Address narrow stations first, as this may also resolve shared shortages.
  for (const pass of ["capacity", "stock"] as const) {
    for (const [index, row] of rows.entries()) {
      if (items[index].exercise.id !== row.exerciseId) continue;
      const source = lookup.get(row.exerciseId);
      const prefix = "phases.main.mainPart." + (row.mainPartIndex ?? 1);
      const capacity = issues.some((issue) => issue.path === prefix + ".items." + index);
      const shortage = row.format === "circuit" && source?.equipmentRequirements?.some((need) =>
        issues.some((issue) => issue.path === prefix + ".equipment." + need.equipmentId));
      if (pass === "capacity" ? source && !capacity : !source || (!shortage && fitsStock(source, stock))) continue;
      const before: ManualOption = source ?? { ...row, kind: "main", stationCapacity: 0, equipment: [] };
      const candidates = pool.filter((candidate) => !used.has(candidate.exerciseId) && noIncrease(before, candidate))
        .sort((a, b) => similarity(before, b) - similarity(before, a));
      for (const after of candidates) {
        const previous = items[index];
        items[index] = { ...previous, exercise: { id: after.exerciseId, name: after.name, bodyRegions: [],
          equipment: [], riskLevel: after.riskLevel ?? "low", stationCapacity: after.stationCapacity } };
        const next = stationIssues(group, items, stock);
        if (next.some((issue) => issue.path === prefix + ".items." + index)) {
          items[index] = previous;
          continue;
        }
        issues = next;
        used.add(after.exerciseId);
        changes.push({ index, before, after, minutes: row.durationMinutes, reason: !source ? "unavailable" : capacity ? "capacity" : "stock" });
        break;
      }
    }
  }
  return changes;
}
