"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { useState } from "react";
import { addTrainingItemAction } from "@/app/training/[id]/actions";
import { EditorSection } from "@/components/ui/editor";
import { StationFields } from "./station-fields";
import type { TrainingPhaseKind } from "@/domain/training/model";
import {
  FormActions,
  PrimaryFormButton,
} from "@/components/ui/form";
import {
  ExerciseAutocompletePicker,
  type SelectedExerciseReference,
} from "./exercise-autocomplete-picker";

interface AddTrainingItemFormProps {
  readonly sessionId: string;
  readonly phase: TrainingPhaseKind;
  readonly phaseId: string;
}

export function AddTrainingItemForm({ sessionId, phaseId, phase }: AddTrainingItemFormProps) {
  const ui = useScreenCopy();
  const [selected, setSelected] = useState<readonly SelectedExerciseReference[]>([]);

  return (
    <EditorSection className="mt-4" title={ui.t("+ Übung hinzufügen")} icon="add">
      <form action={addTrainingItemAction} className="editor-stack">
        <input name="sessionId" type="hidden" value={sessionId} />
        <input name="phaseId" type="hidden" value={phaseId} />
        <input name="exerciseId" type="hidden" value={selected[0]?.id ?? ""} />

        <ExerciseAutocompletePicker
          description={ui.t("Durchsucht Namen, Aliase, Kategorien, Tags, Equipment, Bewegungsmuster und Körperregionen.")}
          label={ui.t("Übung / Hindernis")}
          maxItems={1}
          onChange={setSelected}
          selected={selected}
        />

        <StationFields phase={phase}/>

        <FormActions>
          <PrimaryFormButton disabled={selected.length !== 1}>{ui.t("Zur Phase hinzufügen")}</PrimaryFormButton>
        </FormActions>
      </form>
    </EditorSection>
  );
}
