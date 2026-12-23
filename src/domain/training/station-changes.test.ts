import { describe, expect, it } from "vitest";
import type { ManualOption } from "./manual-plan";
import { fitsStock, suggestStationChanges } from "./station-changes";

const option = (exerciseId: string, extra: Partial<ManualOption> = {}): ManualOption => ({
  exerciseId, name: exerciseId, equipment: [], kind: "main", activity: "exercise", riskLevel: "low",
  difficulty: "beginner", impactLevel: "low", supervision: "normal", stationCapacity: 20, ...extra,
});
const row = (exerciseId: string, mainPartIndex = 1) => ({
  exerciseId, name: exerciseId, format: "circuit" as const, durationMinutes: 5, mainPartIndex,
});
const group = { participantCount: 9, organizationMode: "solo" as const };
const rope = { equipment: ["rope"], equipmentRequirements: [{ equipmentId: "r", name: "rope", quantityPerStation: 1 }] };
const stock = [{ equipmentId: "r", quantityAvailable: 1 }];

describe("reviewing station changes", () => {
  it("only replaces the bottleneck and honours the largest rotation and existing selections", () => {
    const options = [option("A", { stationCapacity: 4, movementPatterns: ["jump"] }), option("B"),
      option("C", { stationCapacity: 4 }), option("D", { movementPatterns: ["jump"] }), option("E"),
      option("F", { movementPatterns: ["jump"] })];
    const rows = [row("A"), row("B")];
    const changes = suggestStationChanges(rows, options, group, [], ["D"]);
    expect(changes).toMatchObject([{ index: 0, before: { name: "A" }, after: { name: "F" }, minutes: 5, reason: "capacity" }]);
    expect(rows[0].exerciseId).toBe("A");
    expect(suggestStationChanges(rows, options, { ...group, groupSplitCount: 3 }, [], [])).toEqual([]);
  });

  it("recalculates concurrent demand after each change and keeps independent blocks", () => {
    const options = [option("A", rope), option("B", rope), option("C", rope), option("D"), option("E")];
    expect(suggestStationChanges([row("A"), row("B"), row("C", 2)], options, group, stock, []))
      .toMatchObject([{ index: 0, reason: "stock", after: { name: "D" } }]);
    expect(fitsStock(options[0], [])).toBe(false);
    expect(fitsStock(options[0], stock)).toBe(true);
    expect(fitsStock(option("unknown", { equipment: ["unknown"] }), stock)).toBe(false);
  });

  it("rejects increased requirements, unknown difficulty, other phases and duplicates", () => {
    const options = [option("A", rope), option("B", { riskLevel: "medium" }), option("C", { supervision: "direct" }),
      option("D", { difficulty: undefined }), option("E", { impactLevel: "high" }), option("F", { kind: "warmup" })];
    expect(suggestStationChanges([row("A")], options, group, [], [])).toEqual([]);
    expect(suggestStationChanges([row("X"), row("Y")], [...options, option("G")], group, [], []))
      .toMatchObject([{ index: 0, reason: "unavailable", after: { name: "G" } }]);
  });
});
