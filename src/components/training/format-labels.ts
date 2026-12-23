import type { TrainingFormat } from "@/domain/training/model";

export const formatLabels: Readonly<Record<TrainingFormat, string>> = {
  free: "Frei",
  circuit: "Zirkel",
  tabata: "Tabata Style",
  amrap: "AMRAP",
  emom: "EMOM",
  "rig-run": "Rig & Run",
  "run-exercise": "Run + Exercise",
  technique: "Technik",
  relay: "Team / Relay",
  partner: "Partner Workout",
  "team-competition": "Teamwettkampf",
};

export function trainingFormatLabel(value: string) {
  return Object.hasOwn(formatLabels, value) ? formatLabels[value as TrainingFormat] : value;
}
