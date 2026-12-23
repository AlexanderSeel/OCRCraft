import { describe, expect, it } from "vitest";
import { fieldDemand, type FieldPlan, type FieldStation } from "./field-check";

function station(id: string, block: string | null, capacity = 4): FieldStation {
  return { id, name: id, block, capacity, supervision: "direct", obstacle: false, unresolved: false,
    equipment: [{ equipmentId: "cones", name: "Cones", quantityPerStation: 2 }] };
}
function plan(...stations: FieldStation[]): FieldPlan {
  return { organization: {}, participants: null, stock: {}, manualReview: false, stations };
}

describe("on-site equipment checks", () => {
  it("counts parallel setups for the largest group and reuses stock between blocks", () => {
    const data = plan(station("a", "1"), station("b", "1"), station("c", "2"), station("d", null));
    const demand = fieldDemand(data, 9);
    expect(demand.stations.map((item) => item.copies)).toEqual([2, 2, 3, 3]);
    expect(demand.equipment[0].required).toBe(8);
    expect(demand.directPositions).toBe(4);
    expect(fieldDemand(data, 8).equipment[0].required).toBe(4);
  });
  it("keeps all circuit positions set up when fewer groups rotate", () => {
    const data = plan(station("a", "1"), station("b", "1"), station("c", "1"));
    const split = fieldDemand({ ...data, organization: { groupSplitCount: 2 } }, 10);
    expect(split.directPositions).toBe(6);
    expect(split.equipment[0].required).toBe(12);
    const teams = fieldDemand({ ...data, organization: { organizationMode: "team", teamSize: 2 } }, 10);
    expect(teams.directPositions).toBe(3);
  });
  it("keeps incomplete records and unknown staffing visible", () => {
    const row = station("a", null);
    expect(fieldDemand(plan(row), 8).unknown).toBe(false);
    for (const data of [plan(), plan({ ...row, capacity: null }), plan({ ...row, supervision: null }),
      plan({ ...row, unresolved: true }), { ...plan(row), manualReview: true }]) {
      expect(fieldDemand(data, 8).unknown).toBe(true);
    }
    expect(fieldDemand(plan(row), 0).unknown).toBe(true);
  });
});
