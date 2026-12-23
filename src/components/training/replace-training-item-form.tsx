"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { useState } from "react";
import { replaceTrainingItemExerciseAction } from "@/app/training/[id]/replace-action";
import { Disclosure } from "@/components/ui/disclosure";
import { buttonClass } from "@/components/ui/form";
import {
  ExerciseAutocompletePicker,
  type SelectedExerciseReference,
} from "./exercise-autocomplete-picker";

interface ReplaceTrainingItemFormProps {
  readonly sessionId: string;
  readonly itemId: string;
  readonly currentExerciseName: string;
}

export function ReplaceTrainingItemForm({
  sessionId,
  itemId,
  currentExerciseName,
}: ReplaceTrainingItemFormProps) {
  const ui = useScreenCopy();
  const [selected, setSelected] = useState<readonly SelectedExerciseReference[]>([]);

  return (
    <Disclosure className="shrink-0" summaryClassName={buttonClass("secondary", "justify-start px-3 py-2 text-xs")} summary={ui.t("Übung ersetzen")}>
      <form action={replaceTrainingItemExerciseAction} className="grid gap-3 border-t border-[var(--border)] p-3">
        <input name="sessionId" type="hidden" value={sessionId} />
        <input name="itemId" type="hidden" value={itemId} />
        <input name="exerciseId" type="hidden" value={selected[0]?.id ?? ""} />
        <ExerciseAutocompletePicker
          description={`Aktuell: ${currentExerciseName}. Wähle genau eine andere Bibliotheksübung.`}
          label={ui.t("Neue Übung / neues Hindernis")}
          maxItems={1}
          onChange={setSelected}
          selected={selected}
        />
        <div className="flex justify-end">
          <button
            className={buttonClass("primary", "px-4 py-2 text-xs disabled:cursor-not-allowed disabled:opacity-45")}
            disabled={selected.length !== 1}
            type="submit"
          >
            {ui.t("Übung ersetzen")}
          </button>
        </div>
      </form>
    </Disclosure>
  );
}
