import { z } from "zod";
import { distributeTrainingMinutes, getTrainingPhaseBudgets } from "./draft";
import { TRAINING_PHASES, type ExerciseReference, type TrainingPhaseKind } from "./model";

const row = z.object({
  exerciseId: z.string().uuid(),
  name: z.string().min(1).max(300),
  durationMinutes: z.number().int().min(1).max(180),
});
export const limits = { warmup: 6, main: 8, cooldown: 6 } as const;
export const manualPlanSchema = z.object({
  warmup: z.array(row).max(limits.warmup),
  main: z.array(row).max(limits.main),
  cooldown: z.array(row).max(limits.cooldown),
}).refine((plan) => {
  const ids = TRAINING_PHASES.flatMap((kind) => plan[kind].map((item) => item.exerciseId));
  return new Set(ids).size === ids.length;
});

export type ManualPlan = z.infer<typeof manualPlanSchema>;
export interface ManualOption {
  readonly exerciseId: string;
  readonly name: string;
  readonly kind: TrainingPhaseKind;
  readonly activity?: "exercise" | "game" | "obstacle";
  readonly equipment: readonly string[];
  readonly equipmentRequirements?: ExerciseReference["equipmentRequirements"];
  readonly riskLevel?: ExerciseReference["riskLevel"];
  readonly difficulty?: ExerciseReference["difficulty"];
  readonly impactLevel?: ExerciseReference["impactLevel"];
  readonly stationCapacity: number;
  readonly supervision?: "normal" | "increased" | "direct";
  readonly setupSeconds?: number | null;
  readonly transitionSeconds?: number | null;
  readonly materials?: readonly string[];
  readonly movementPatterns?: readonly string[];
}
export interface ManualCatalog {
  readonly profileGap?: boolean;
  readonly options: readonly ManualOption[];
  readonly suggestions: ManualPlan;
}

export const emptyPlan = (): ManualPlan => ({ warmup: [], main: [], cooldown: [] });
export const minutes = (rows: ManualPlan["main"]) => rows.reduce((sum, item) => sum + item.durationMinutes, 0);
export const totalMinutes = (plan: ManualPlan) => TRAINING_PHASES.reduce((sum, kind) => sum + minutes(plan[kind]), 0);
export function completePlan(plan: ManualPlan, duration: number) {
  return TRAINING_PHASES.every((kind) => plan[kind].length > 0) && totalMinutes(plan) === duration;
}

// Only distribute unassigned minutes. Never shorten work the trainer already planned.
export function fillEmptyPhases(plan: ManualPlan, suggestions: ManualPlan, duration: number): ManualPlan | null {
  const empty = TRAINING_PHASES.filter((kind) => !plan[kind].length && suggestions[kind].length);
  let remaining = duration - totalMinutes(plan);
  if (!empty.length || remaining < empty.length) return null;
  const budgets = getTrainingPhaseBudgets(duration);
  let weight = empty.reduce((sum, kind) => sum + budgets[kind], 0);
  const next = { ...plan };
  empty.forEach((kind, index) => {
    const target = Math.round(remaining * budgets[kind] / weight);
    const allocation = Math.max(1, Math.min(target, remaining - empty.length + index + 1));
    const selected = suggestions[kind].slice(0, allocation);
    const times = distributeTrainingMinutes(allocation, selected.length);
    next[kind] = selected.map((item, i) => ({ ...item, durationMinutes: times[i] }));
    remaining -= allocation;
    weight -= budgets[kind];
  });
  return next;
}
