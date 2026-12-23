import { getScreenCopy } from "@/i18n/server-copy";
import { CheckOption, FieldGrid } from "@/components/ui/editor";
import {
  exerciseCoordinationComplexities,
  exerciseCoordinationComplexityLabels,
  exerciseDifficulties,
  exerciseDifficultyLabels,
  exerciseImpactLevels,
  exerciseImpactLevelLabels,
  exerciseLateralities,
  exerciseLateralityLabels,
  exerciseMovementPlanes,
  exerciseMovementPlaneLabels,
  exerciseTrainingGoalLabels,
  exerciseTrainingGoals,
  exerciseTypeLabels,
  exerciseTypes,
} from "@/domain/exercise/classification";
import type { ExerciseClassificationEditorData } from "@/server/exercises/exercise-classification-repository";
import { formControlClass, buttonClass } from "@/components/ui/form";

interface ExerciseClassificationEditorProps {
  readonly action: (formData: FormData) => void | Promise<void>;
  readonly data: ExerciseClassificationEditorData;
  readonly disabled?: boolean;
}

export async function ExerciseClassificationEditor({ action, data, disabled = false }: ExerciseClassificationEditorProps) {
  const ui = await getScreenCopy();
  const selectedGoals = new Set(data.trainingGoals);

  return (
    <form action={action} className="space-y-5">
      <section>
        <div>
          <p className="mt-1 max-w-4xl text-sm leading-6 text-[var(--muted)]">
            {ui.t("Diese Angaben bestimmen, wann die Übung in der Suche und der Trainingsplanung erscheint.")}
          </p>
        </div>

        <FieldGrid className="mt-5">
          <SelectField disabled={disabled} label={ui.t("Übungstyp")} name="exerciseType" value={data.exerciseType}>
            {exerciseTypes.map((value) => <option key={value} value={value}>{ui.label(exerciseTypeLabels[value])}</option>)}
          </SelectField>
          <SelectField disabled={disabled} label={ui.t("Schwierigkeit")} name="difficulty" value={data.difficulty}>
            {exerciseDifficulties.map((value) => <option key={value} value={value}>{ui.label(exerciseDifficultyLabels[value])}</option>)}
          </SelectField>
          <SelectField disabled={disabled} label="Impact" name="impactLevel" value={data.impactLevel}>
            {exerciseImpactLevels.map((value) => <option key={value} value={value}>{ui.label(exerciseImpactLevelLabels[value])}</option>)}
          </SelectField>
          <SelectField disabled={disabled} label={ui.t("Koordinative Komplexität")} name="coordinationComplexity" value={data.coordinationComplexity}>
            {exerciseCoordinationComplexities.map((value) => <option key={value} value={value}>{ui.label(exerciseCoordinationComplexityLabels[value])}</option>)}
          </SelectField>
          <SelectField disabled={disabled} label={ui.t("Seitigkeit")} name="laterality" value={data.laterality}>
            {exerciseLateralities.map((value) => <option key={value} value={value}>{ui.label(exerciseLateralityLabels[value])}</option>)}
          </SelectField>
          <SelectField disabled={disabled} label={ui.t("Bewegungsebene")} name="movementPlane" value={data.movementPlane}>
            {exerciseMovementPlanes.map((value) => <option key={value} value={value}>{ui.label(exerciseMovementPlaneLabels[value])}</option>)}
          </SelectField>
        </FieldGrid>

        <div className="mt-5">
          <div className="text-sm font-black">{ui.t("Trainingsziele")}</div>
          <FieldGrid className="mt-2" density="compact">
            {exerciseTrainingGoals.map((goal) => (
              <CheckOption defaultChecked={selectedGoals.has(goal)} disabled={disabled} key={goal} name="trainingGoals" value={goal}>
                <span>{exerciseTrainingGoalLabels[goal][ui.locale]}<small className="block font-normal text-[var(--muted)]">{exerciseTrainingGoalLabels[goal][ui.locale === "de" ? "en" : "de"]}</small></span>
              </CheckOption>
            ))}
          </FieldGrid>
          <p className="mt-2 text-xs text-[var(--muted)]">{ui.t("Mindestens ein Trainingsziel ist erforderlich.")}</p>
        </div>

        <div className="mt-5">
          <CheckOption defaultChecked={data.progressionRequired} disabled={disabled} name="progressionRequired"><span>{ui.t("Progression erforderlich")}<small className="block font-normal">{ui.t("Level 1–3 bzw. Regression/Progression sollte gepflegt sein.")}</small></span></CheckOption>
        </div>
      </section>

      <section>
        <h2 className="text-lg font-black">{ui.t("Zielgruppe & Umgebung")}</h2>
        <FieldGrid className="mt-4" density="compact">
          <CheckOption defaultChecked={data.suitableForKids} disabled={disabled} name="suitableForKids">{ui.t("Kinder")}</CheckOption>
          <CheckOption defaultChecked={data.suitableForYouth} disabled={disabled} name="suitableForYouth">{ui.t("Jugend")}</CheckOption>
          <CheckOption defaultChecked={data.suitableForAdults} disabled={disabled} name="suitableForAdults">{ui.t("Erwachsene")}</CheckOption>
          <CheckOption defaultChecked={data.indoorSuitable} disabled={disabled} name="indoorSuitable">Indoor</CheckOption>
          <CheckOption defaultChecked={data.outdoorSuitable} disabled={disabled} name="outdoorSuitable">Outdoor</CheckOption>
        </FieldGrid>
      </section>

      <section>
        <h2 className="text-lg font-black">{ui.t("Unterstützte Dosierung")}</h2>
        <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Nur Einheiten aktivieren, die für diese Übung sinnvoll programmiert werden können.")}</p>
        <FieldGrid className="mt-4" density="compact">
          <CheckOption defaultChecked={data.supportsReps} disabled={disabled} name="supportsReps">{ui.t("Wiederholungen")}</CheckOption>
          <CheckOption defaultChecked={data.supportsSeconds} disabled={disabled} name="supportsSeconds">{ui.t("Sekunden")}</CheckOption>
          <CheckOption defaultChecked={data.supportsMinutes} disabled={disabled} name="supportsMinutes">{ui.t("Minuten")}</CheckOption>
          <CheckOption defaultChecked={data.supportsMetres} disabled={disabled} name="supportsMetres">{ui.t("Meter")}</CheckOption>
          <CheckOption defaultChecked={data.supportsRounds} disabled={disabled} name="supportsRounds">{ui.t("Runden")}</CheckOption>
          <CheckOption defaultChecked={data.supportsAttempts} disabled={disabled} name="supportsAttempts">{ui.t("Versuche")}</CheckOption>
        </FieldGrid>
      </section>

      <div className="flex justify-end">
        <button
          className={buttonClass("primary", "px-5 text-sm disabled:cursor-not-allowed disabled:opacity-40")}
          disabled={disabled}
          type="submit"
        >
          {ui.t("Klassifikation speichern")}
        </button>
      </div>
    </form>
  );
}

function SelectField({
  label,
  name,
  value,
  disabled,
  children,
}: {
  readonly label: string;
  readonly name: string;
  readonly value: string;
  readonly disabled: boolean;
  readonly children: React.ReactNode;
}) {
  return (
    <label className="grid gap-2 text-sm font-bold">
      {label}
      <select
        className={formControlClass}
        defaultValue={value}
        disabled={disabled}
        name={name}
      >
        {children}
      </select>
    </label>
  );
}
