import { expect, it } from "vitest";
import { workbookDurations } from "./workbook-timing";

const rows = [0, 10, 65].map((startMinute, index) => ({ rowNumber: index + 2, startMinute, total: 75 }));
it("keeps the final cooldown and honours an explicit adjustment", () => {
  expect(workbookDurations(rows)).toEqual([10,55,10]);
  expect(workbookDurations(rows, 5)).toEqual([10,55,5]);
  expect(workbookDurations(rows.map((row) => ({ ...row, total: null })), 8)).toEqual([10,55,8]);
});
it("rejects inconsistent totals, unknown, repeated and out-of-order start times", () => {
  for (const startMinute of [null, 0, 10.1, 65, 70]) {
    expect(workbookDurations([rows[0], { ...rows[1], startMinute }, rows[2]])).toBeNull();
  }
  expect(workbookDurations([{ ...rows[0], total: 80 }, rows[1]])).toBeNull();
  expect(workbookDurations([{ ...rows[0], total: null }])).toBeNull();
});
