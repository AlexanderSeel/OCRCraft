import { expect, it } from "vitest";
import { sessionTimes } from "./session-sheet";

const phases = [
  { kind: "warmup", items: [{ id: "warm", durationMinutes: 25 }] },
  { kind: "main", items: [{ id: "parallel", durationMinutes: 20 }] },
  { kind: "cooldown", items: [{ id: "game", durationMinutes: 10 }, { id: "end", durationMinutes: 5 }] },
] as const;

it("times each block once, including simultaneous circuits", () => {
  const result = sessionTimes(phases, "17:00");
  expect(result.total).toBe(60);
  expect(result.items.get("parallel")).toBe("17:25–17:45");
  expect(result.items.get("end")).toBe("17:55–18:00");
  expect(sessionTimes(phases, "23:30").items.get("parallel")).toBe("23:55–00:15");
});

it("uses elapsed minutes when no valid clock time was supplied", () => {
  for (const start of [undefined, null, "25:90"]) {
    const result = sessionTimes(phases, start);
    expect(result.clock).toBe(false);
    expect(result.items.get("end")).toBe("55–60");
  }
});
