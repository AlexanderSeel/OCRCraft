import { z } from "zod";
import { aliasListLimit, exerciseSummaryLimit, parseExerciseAliases } from "@/domain/exercise/editor-fields";
import {
  exerciseCategories,
  exercisePhases,
  exerciseRiskLevels,
  type ExerciseDraft,
} from "@/domain/exercise/model";

const nullableAge = z
  .string()
  .trim()
  .transform((value) => (value === "" ? null : Number(value)))
  .refine((value) => value === null || (Number.isInteger(value) && value >= 4 && value <= 99), {
    message: "Bitte ein Alter zwischen 4 und 99 angeben.",
  });

export const exerciseFormSchema = z.object({
  nameDe: z.string().trim().min(2, "Der deutsche Name ist erforderlich."),
  nameEn: z.string().trim(),
  summaryDe: z.string().trim().max(exerciseSummaryLimit),
  summaryEn: z.string().trim().max(exerciseSummaryLimit),
  aliasesDe: z.string().trim().max(aliasListLimit),
  aliasesEn: z.string().trim().max(aliasListLimit),
  category: z.enum(exerciseCategories),
  phase: z.enum(exercisePhases),
  riskLevel: z.enum(exerciseRiskLevels),
  minAge: nullableAge,
});

export type ExerciseFormFields = z.infer<typeof exerciseFormSchema>;

export function toExerciseDraft(fields: ExerciseFormFields): ExerciseDraft {
  return {
    nameDe: fields.nameDe,
    nameEn: fields.nameEn || fields.nameDe,
    summaryDe: fields.summaryDe,
    summaryEn: fields.summaryEn || fields.summaryDe,
    aliasesDe: parseExerciseAliases(fields.aliasesDe),
    aliasesEn: parseExerciseAliases(fields.aliasesEn),
    category: fields.category,
    phase: fields.phase,
    riskLevel: fields.riskLevel,
    minAge: fields.minAge,
  };
}
