import { getScreenCopy } from "@/i18n/server-copy";
import { NumberField } from "@/components/ui/form";
import type { TrainingExerciseGuidance } from "@/server/training/training-exercise-guidance-repository";
import { EditorSection } from "@/components/ui/editor";
import { formControlClass, buttonClass } from "@/components/ui/form";

interface ExerciseDetailEditorProps {
  readonly locale: "de" | "en";
  readonly guidance?: TrainingExerciseGuidance;
  readonly action: (formData: FormData) => void | Promise<void>;
  readonly disabled?: boolean;
}

export async function ExerciseDetailEditor({
  locale,
  guidance,
  action,
  disabled = false,
}: ExerciseDetailEditorProps) {
  const ui = await getScreenCopy();
  const languageLabel = locale === "de" ? "Deutsch" : "English";

  return (
    <form action={action} className="ui-inset">
      <input name="locale" type="hidden" value={locale} />
      <div className="mb-4">
        <div className="text-xs font-black uppercase tracking-[0.14em] text-[var(--muted)]">{languageLabel}</div>
        <h3 className="mt-1 text-lg font-black">{ui.t("Planung, Sicherheit & Skalierung")}</h3>
      </div>

      <EditorSection className="mt-3" icon="run" title={ui.t("Zweck & Bewegungsrahmen")} open>
        <div className="editor-stack">
          <TextArea disabled={disabled} label={ui.t("Trainingszweck")} name="purpose" value={guidance?.purpose} />
          <TextArea disabled={disabled} label={ui.t("Aufbau / Setup")} name="setup" value={guidance?.setup} />
          <div className="grid gap-3 lg:grid-cols-2">
            <TextArea disabled={disabled} label={ui.t("Startposition")} name="startPosition" value={guidance?.startPosition} />
            <TextArea disabled={disabled} label={ui.t("Abschluss / Reset")} name="finishReset" value={guidance?.finishReset} />
          </div>
        </div>
      </EditorSection>

      <EditorSection className="mt-3" icon="shield" title={ui.t("Qualität & Sicherheit")}>
        <div className="editor-stack">
          <div className="grid gap-3 lg:grid-cols-2">
            <TextArea disabled={disabled} label={ui.t("Atmungs-Cue")} name="breathingCue" value={guidance?.breathingCue} />
            <TextArea disabled={disabled} label={ui.t("Tempo-Cue")} name="tempoCue" value={guidance?.tempoCue} />
          </div>
          <TextArea disabled={disabled} label={ui.t("Qualitätskriterien")} name="qualityCriteria" value={guidance?.qualityCriteria} />
          <TextArea disabled={disabled} label={ui.t("Sicherheitshinweise")} name="safetyNotes" value={guidance?.safetyNotes} />
          <div className="grid gap-3 lg:grid-cols-2">
            <TextArea disabled={disabled} label={ui.t("Voraussetzungen")} name="prerequisites" value={guidance?.prerequisites} />
            <TextArea disabled={disabled} label="Fallback / Regression" name="fallbackExercise" value={guidance?.fallbackExercise} />
          </div>
        </div>
      </EditorSection>

      <EditorSection className="mt-3" icon="clock" title={ui.t("Dosierung & Programmierung")}>
        <div className="editor-stack">
          <TextArea disabled={disabled} label={ui.t("Einsteiger-Dosierung")} name="beginnerPrescription" value={guidance?.beginnerPrescription} />
          <TextArea disabled={disabled} label={ui.t("Standard-Dosierung")} name="standardPrescription" value={guidance?.standardPrescription} />
          <TextArea disabled={disabled} label={ui.t("Fortgeschrittenen-Dosierung")} name="advancedPrescription" value={guidance?.advancedPrescription} />
          <TextArea disabled={disabled} label={ui.t("Belastung / Pause")} name="workRestGuidance" value={guidance?.workRestGuidance} />
          <div className="grid gap-3 lg:grid-cols-2">
            <TextArea disabled={disabled} label={ui.t("Pace / Tempoleitlinie")} name="paceGuidance" value={guidance?.paceGuidance} />
            <TextArea disabled={disabled} label={ui.t("Herzfrequenz-Zone (Orientierung)")} name="heartRateZone" value={guidance?.heartRateZone} />
          </div>
        </div>
      </EditorSection>

      <EditorSection className="mt-3" icon="team" title={ui.t("Level & Zielgruppen-Varianten")}>
        <div className="editor-stack">
          <div className="grid gap-3 lg:grid-cols-3">
            <TextArea disabled={disabled} label="Level 1" name="level1" value={guidance?.level1} />
            <TextArea disabled={disabled} label="Level 2" name="level2" value={guidance?.level2} />
            <TextArea disabled={disabled} label="Level 3" name="level3" value={guidance?.level3} />
          </div>
          <TextArea disabled={disabled} label={ui.t("Kinder-/Jugendvariante")} name="childYouthVariant" value={guidance?.childYouthVariant} />
        </div>
      </EditorSection>

      <div className="mt-4 flex justify-end border-t border-[var(--border)] pt-4">
        <button
          className={buttonClass("primary", "px-5 text-sm disabled:cursor-not-allowed disabled:opacity-40")}
          disabled={disabled}
          type="submit"
        >
          {languageLabel} {ui.t("Details speichern")}
        </button>
      </div>
    </form>
  );
}

interface ExerciseLogisticsEditorProps {
  readonly guidance?: TrainingExerciseGuidance;
  readonly action: (formData: FormData) => void | Promise<void>;
  readonly disabled?: boolean;
}

export async function ExerciseLogisticsEditor({
  guidance,
  action,
  disabled = false,
}: ExerciseLogisticsEditorProps) {
  const ui = await getScreenCopy();
  return (
    <form action={action} className="grid gap-4 ui-inset md:grid-cols-2 xl:grid-cols-3">
      <label className="grid gap-2 text-sm font-bold">
        {ui.t("Schwierigkeit")}
        <select
          className={formControlClass}
          defaultValue={guidance?.difficulty ?? "beginner"}
          disabled={disabled}
          name="difficulty"
        >
          <option value="beginner">{ui.t("Einsteiger")}</option>
          <option value="intermediate">{ui.t("Mittel")}</option>
          <option value="advanced">{ui.t("Fortgeschritten")}</option>
        </select>
      </label>
      <label className="grid gap-2 text-sm font-bold">
        {ui.t("Aufsicht")}
        <select
          className={formControlClass}
          defaultValue={guidance?.supervision ?? "normal"}
          disabled={disabled}
          name="supervision"
        >
          <option value="normal">Normal</option>
          <option value="increased">{ui.t("Erhöht")}</option>
          <option value="direct">{ui.t("Direkt")}</option>
        </select>
      </label>
      <label className="grid gap-2 text-sm font-bold">
        {ui.t("Platzbedarf")}
        <input
          className={formControlClass}
          defaultValue={guidance?.spaceRequirement ?? "medium"}
          disabled={disabled}
          maxLength={120}
          name="spaceRequirement"
          required
        />
      </label>
      <NumberField disabled={disabled} label={ui.t("Aufbauzeit (Sek.)")} max={3600} min={0} name="setupSeconds" value={guidance?.setupSeconds ?? 60} />
      <NumberField disabled={disabled} label={ui.t("Wechselzeit (Sek.)")} max={1800} min={0} name="transitionSeconds" value={guidance?.transitionSeconds ?? 20} />
      <NumberField disabled={disabled} label={ui.t("Stationskapazität")} max={100} min={1} name="stationCapacity" value={guidance?.stationCapacity ?? 1} />
      <NumberField disabled={disabled} label={ui.t("Max. gleichzeitig")} max={1000} min={1} name="maxSimultaneousParticipants" value={guidance?.maxSimultaneousParticipants ?? guidance?.stationCapacity ?? 1} />
      <TextField disabled={disabled} label={ui.t("Untergrund")} name="surfaceRequirements" value={guidance?.surfaceRequirements} />
      <TextField disabled={disabled} label={ui.t("Wetter / Gelände")} name="weatherTerrain" value={guidance?.weatherTerrain} />
      <TextField disabled={disabled} label={ui.t("Hindernis-Konfiguration")} name="obstacleConfiguration" value={guidance?.obstacleConfiguration} />
      <NumberField optional disabled={disabled} label={ui.t("Vereinsmaß Höhe (cm)")} max={1000} min={0.1} name="clubObstacleHeightCm" value={guidance?.clubObstacleHeightCm ?? undefined} />
      <NumberField optional disabled={disabled} label={ui.t("Vereinsmaß Spannweite (cm)")} max={1000} min={0.1} name="clubObstacleSpanCm" value={guidance?.clubObstacleSpanCm ?? undefined} />
      <NumberField optional disabled={disabled} label={ui.t("Vereinsmaß Reichweite (cm)")} max={1000} min={0.1} name="clubObstacleReachCm" value={guidance?.clubObstacleReachCm ?? undefined} />
      <div className="flex items-end justify-end md:col-span-2 xl:col-span-3">
        <button
          className={buttonClass("primary", "px-5 text-sm disabled:cursor-not-allowed disabled:opacity-40")}
          disabled={disabled}
          type="submit"
        >
          {ui.t("Logistik speichern")}
        </button>
      </div>
    </form>
  );
}

function TextArea({
  label,
  name,
  value,
  disabled,
}: {
  readonly label: string;
  readonly name: string;
  readonly value?: string | null;
  readonly disabled: boolean;
}) {
  return (
    <label className="grid gap-2 text-sm font-bold">
      {label}
      <textarea
        className="ui-control min-h-24 leading-6"
        defaultValue={value ?? ""}
        disabled={disabled}
        maxLength={4000}
        name={name}
      />
    </label>
  );
}


function TextField({ label, name, value, disabled }: { readonly label: string; readonly name: string; readonly value?: string | null; readonly disabled: boolean }) {
  return <label className="grid gap-2 text-sm font-bold">{label}<input className={formControlClass} defaultValue={value ?? ""} disabled={disabled} maxLength={1000} name={name} required={name !== "obstacleConfiguration"} /></label>;
}
