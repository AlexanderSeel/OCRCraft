import type { Audience } from "./model";

/** Club planning presets. They do not change catalog age limits or saved profiles. */
export const planningAgeRanges = {
  kids: "6–9",
  youth: "9–14",
  adults: "18+",
  mixed: "6+",
} as const satisfies Record<Audience, string>;

export function includesYoungChildren(audience: Audience, minAge?: number): boolean {
  return audience === "kids" || (minAge != null && minAge <= 9);
}

export function requiredAgeGroups(audience: Audience, minAge?: number, maxAge?: number) {
  const mixed = audience === "mixed" && minAge != null;
  return {
    kids: includesYoungChildren(audience, minAge),
    youth: audience === "youth" || (mixed && minAge < 18 && (maxAge == null || maxAge >= 9)),
    adults: audience === "adults" || (mixed && (maxAge == null || maxAge >= 18)),
  };
}

export type StationRestriction = "group" | "age-unknown" | "too-young" | "audience" | "archived" | "review";

export function stationRestrictions(group: { audience?: Audience; minAge?: number; maxAge?: number },
  exercise: { minAge?: number; kids: boolean; youth: boolean; adults: boolean; archived: boolean; held: boolean },
): StationRestriction[] {
  const issues: StationRestriction[] = [];
  if (!group.audience || group.minAge == null || (group.maxAge != null && group.maxAge < group.minAge)) {
    issues.push("group");
  } else {
    const required = requiredAgeGroups(group.audience, group.minAge, group.maxAge);
    if ((required.kids && !exercise.kids) || (required.youth && !exercise.youth) || (required.adults && !exercise.adults)) {
      issues.push("audience");
    }
  }
  if (exercise.minAge == null || !Number.isInteger(exercise.minAge) || exercise.minAge < 4 || exercise.minAge > 99) {
    issues.push("age-unknown");
  } else if (group.minAge != null && exercise.minAge > group.minAge) issues.push("too-young");
  if (exercise.archived) issues.push("archived");
  else if (exercise.held) issues.push("review");
  return issues;
}
