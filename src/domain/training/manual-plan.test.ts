import { randomUUID } from "node:crypto";
import { describe, expect, it } from "vitest";
import { completePlan, emptyPlan, fillEmptyPhases, manualPlanSchema, totalMinutes } from "./manual-plan";

const item = (durationMinutes: number) => ({ exerciseId: randomUUID(), durationMinutes, name: "Roll" });
const suggestions = { warmup: [item(5), item(4)], main: [item(40)], cooldown: [item(6)] };

describe("manual planning", () => {
  it("distributes only the remaining minutes across empty phases", () => {
    const plan = { ...emptyPlan(), main: [item(11), item(14)] };
    const filled = fillEmptyPhases(plan, suggestions, 47)!;
    expect(filled.main).toBe(plan.main);
    expect(totalMinutes(filled)).toBe(47);
    expect(completePlan(filled, 47)).toBe(true);
    expect(completePlan(filled, 48)).toBe(false);
    expect(fillEmptyPhases(filled, suggestions, 47)).toBeNull();
  });
  it("requires all three phases and positive whole minutes, including with a short remaining budget", () => {
    const plan = { ...emptyPlan(), main: [item(28)] };
    expect(completePlan(plan, 28)).toBe(false);
    expect(fillEmptyPhases(plan, suggestions, 29)).toBeNull();
    const filled = fillEmptyPhases(plan, suggestions, 30)!;
    expect(filled.warmup).toHaveLength(1);
    expect(manualPlanSchema.safeParse(filled).success).toBe(true);
    for (const invalid of [item(0), item(1.5), item(181), plan.main[0]]) {
      expect(manualPlanSchema.safeParse({ ...filled, warmup: [invalid] }).success).toBe(false);
    }
  });
  it("respects phase limits and unavailable suggestions", () => {
    expect(manualPlanSchema.safeParse({ ...suggestions, main: Array.from({ length: 9 }, () => item(2)) }).success).toBe(false);
    expect(fillEmptyPhases(emptyPlan(), emptyPlan(), 60)).toBeNull();
  });
});
