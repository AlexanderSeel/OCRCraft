import { expect, it } from "vitest";
import { applyDayQuantities, trainingDaySchema } from "./training-day";

it("keeps all source limits and allows a smaller or previously unknown inventory", () => {
  const limits = new Map([["cones", 10], ["balls", 2]]);
  const items = [{ id: "cones" }, { id: "rope" }];
  expect(applyDayQuantities(limits, items, { cones: 0, rope: 3 })).toEqual(
    new Map([["cones", 0], ["balls", 2], ["rope", 3]]),
  );
  expect(applyDayQuantities(limits, items, { cones: 11 })).toBeNull();
  expect(applyDayQuantities(limits, items, { unknown: 0 })).toBeNull();
  expect(limits.get("cones")).toBe(10);
});

it("validates the venue, headcount and inventory at the action boundary", () => {
  const day = { participantCount: 14, minAge: 6, location: "outdoor", venueId: "large-field", quantities: { cones: 0 } };
  expect(trainingDaySchema.safeParse(day).success).toBe(true);
  for (const patch of [{ location: "indoor" }, { venueId: "unspecified" }, { participantCount: 0 }, { quantities: { cones: -1 } }, { quantities: { cones: 1.5 } }]) {
    expect(trainingDaySchema.safeParse({ ...day, ...patch }).success).toBe(false);
  }
});
