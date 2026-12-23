import { expect, it } from "vitest";
import { requiredAgeGroups, stationRestrictions } from "./planning-age";

const entry = { minAge: 9, kids: true, youth: true, adults: true, archived: false, held: false };
const group = { minAge: 9, audience: "youth" as const };

it("checks both permissions at the shared boundary and keeps the catalogue minimum", () => {
  expect(stationRestrictions(group, entry)).toEqual([]);
  expect(stationRestrictions(group, { ...entry, kids: false })).toEqual(["audience"]);
  expect(stationRestrictions(group, { ...entry, youth: false })).toEqual(["audience"]);
  expect(stationRestrictions(group, { ...entry, minAge: 10, held: true })).toEqual(["too-young", "review"]);
  expect(stationRestrictions({ audience: "kids", minAge: 6, maxAge: 9 }, entry)).toEqual(["too-young"]);
  expect(stationRestrictions({ audience: "youth", minAge: 10 }, { ...entry, kids: false })).toEqual([]);
});

it("does not mistake absent data or archived stations for clearance", () => {
  expect(stationRestrictions({}, { ...entry, minAge: undefined })).toEqual(["group", "age-unknown"]);
  expect(stationRestrictions(group, { ...entry, archived: true })).toEqual(["archived"]);
  expect(stationRestrictions(group, { ...entry, minAge: 0 })).toEqual(["age-unknown"]);
  expect(stationRestrictions({ ...group, maxAge: 8 }, entry)).toEqual(["group"]);
});

it("requires every represented age group for mixed sessions", () => {
  expect(requiredAgeGroups("mixed", 6)).toEqual({ kids:true, youth:true, adults:true });
  expect(requiredAgeGroups("mixed", 10, 17)).toEqual({ kids:false, youth:true, adults:false });
  expect(requiredAgeGroups("mixed", 18)).toEqual({ kids:false, youth:false, adults:true });
});
