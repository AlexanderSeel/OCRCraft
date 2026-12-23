"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { WorkspacePanel } from "@/components/ui/workspace";

import { useActionState } from "react";
import type { ExerciseFormState } from "@/app/exercises/actions";
import {
  FormActions,
  FormField,
  FormMessage,
  PrimaryFormButton,
  formControlClass,
} from "@/components/ui/form";
import type { ExerciseType } from "@/domain/exercise/classification";
import { aliasListLimit, exerciseSummaryLimit, formatExerciseAliases } from "@/domain/exercise/editor-fields";
import {
  exerciseCategories,
  exerciseCategoryLabels,
  exercisePhases,
  exerciseRiskLevels,
} from "@/domain/exercise/model";
import type { ExerciseEditorRecord } from "@/server/exercises/exercise-repository";

export interface ExerciseFormProps {
  readonly action: (
    state: ExerciseFormState,
    formData: FormData,
  ) => Promise<ExerciseFormState>;
  readonly exercise?: ExerciseEditorRecord;
  readonly initialExerciseType?: ExerciseType;
  readonly submitLabel: string;
}

const initialState: ExerciseFormState = {};

export function ExerciseForm({ action, exercise, initialExerciseType, submitLabel }: ExerciseFormProps) {
  const ui = useScreenCopy();
  const [state, formAction, pending] = useActionState(action, initialState);

  return (
    <form action={formAction} className="space-y-4">
      {initialExerciseType ? <input name="initialExerciseType" type="hidden" value={initialExerciseType} /> : null}
      {state.message ? <FormMessage tone="warning">{state.message}</FormMessage> : null}

      <WorkspacePanel icon="manual" title={ui.t("Bezeichnung & Suche")}
        description={ui.t("Gib den deutschen Namen ein. Fehlt die englische Übersetzung, übernimmt OCRCraft den deutschen Text.")}>
        <div className="grid gap-4 md:grid-cols-2">
          <FormField error={state.errors?.nameDe?.[0]} label="Name (DE)" required>
            <input aria-invalid={Boolean(state.errors?.nameDe?.[0])} className={formControlClass} defaultValue={exercise?.nameDe} name="nameDe" required />
          </FormField>
          <FormField error={state.errors?.nameEn?.[0]} label="Name (EN)">
            <input aria-invalid={Boolean(state.errors?.nameEn?.[0])} className={formControlClass} defaultValue={exercise?.nameEn} name="nameEn" />
          </FormField>
          <FormField error={state.errors?.aliasesDe?.[0]} hint={ui.t("Kommagetrennt, z. B. Pendellauf, Shuttle")} label={ui.t("Aliase (DE)")}>
            <input aria-invalid={Boolean(state.errors?.aliasesDe?.[0])} className={formControlClass} defaultValue={formatExerciseAliases(exercise?.aliasesDe ?? [])} maxLength={aliasListLimit} name="aliasesDe" />
          </FormField>
          <FormField error={state.errors?.aliasesEn?.[0]} hint={ui.t("Kommagetrennt, z. B. Pendellauf, Shuttle")} label={ui.t("Aliase (EN)")}>
            <input aria-invalid={Boolean(state.errors?.aliasesEn?.[0])} className={formControlClass} defaultValue={formatExerciseAliases(exercise?.aliasesEn ?? [])} maxLength={aliasListLimit} name="aliasesEn" />
          </FormField>
        </div>
      </WorkspacePanel>

      <WorkspacePanel icon="shield" title={ui.t("Trainingsklassifikation")}>
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <FormField error={state.errors?.category?.[0]} label={ui.t("Bereich")}>
            <select aria-invalid={Boolean(state.errors?.category?.[0])} className={formControlClass} defaultValue={exercise?.category ?? "general"} name="category">
              {exerciseCategories.map((category) => (
                <option key={category} value={category}>{ui.label(exerciseCategoryLabels[category])}</option>
              ))}
            </select>
          </FormField>
          <FormField error={state.errors?.phase?.[0]} label={ui.t("Standardphase")}>
            <select aria-invalid={Boolean(state.errors?.phase?.[0])} className={formControlClass} defaultValue={exercise?.phase ?? "main"} name="phase">
              {exercisePhases.map((phase) => (
                <option key={phase} value={phase}>{phase === "warmup" ? ui.t("Aufwärmen") : phase === "main" ? ui.t("Hauptteil") : "Cooldown"}</option>
              ))}
            </select>
          </FormField>
          <FormField error={state.errors?.riskLevel?.[0]} label={ui.t("Risiko")}>
            <select aria-invalid={Boolean(state.errors?.riskLevel?.[0])} className={formControlClass} defaultValue={exercise?.riskLevel ?? "low"} name="riskLevel">
              {exerciseRiskLevels.map((risk) => <option key={risk} value={risk}>{risk === "low" ? ui.t("Niedrig") : risk === "medium" ? ui.t("Mittel") : ui.t("Hoch")}</option>)}
            </select>
          </FormField>
          <FormField error={state.errors?.minAge?.[0]} label={ui.t("Mindestalter")}>
            <input aria-invalid={Boolean(state.errors?.minAge?.[0])} className={formControlClass} defaultValue={exercise?.minAge ?? ""} max={99} min={4} name="minAge" type="number" />
          </FormField>
        </div>
      </WorkspacePanel>

      <WorkspacePanel icon="list" title={ui.t("Kurzbeschreibung")}>
        <div className="grid gap-4 md:grid-cols-2">
          <FormField error={state.errors?.summaryDe?.[0]} label={ui.t("Beschreibung (DE)")}>
            <textarea aria-invalid={Boolean(state.errors?.summaryDe?.[0])} className={`${formControlClass} min-h-32 py-3 leading-6`} defaultValue={exercise?.summaryDe} maxLength={exerciseSummaryLimit} name="summaryDe" />
          </FormField>
          <FormField error={state.errors?.summaryEn?.[0]} label={ui.t("Beschreibung (EN)")}>
            <textarea aria-invalid={Boolean(state.errors?.summaryEn?.[0])} className={`${formControlClass} min-h-32 py-3 leading-6`} defaultValue={exercise?.summaryEn} maxLength={exerciseSummaryLimit} name="summaryEn" />
          </FormField>
        </div>
      </WorkspacePanel>

      <div data-tour="exercise-save">
        <FormActions>
          <PrimaryFormButton disabled={pending}>
            {pending ? ui.t("Speichert …") : ui.label(submitLabel)}
          </PrimaryFormButton>
        </FormActions>
      </div>
    </form>
  );
}
