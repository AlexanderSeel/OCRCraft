import { getScreenCopy } from "@/i18n/server-copy";
import { NumberField, buttonClass } from "@/components/ui/form";
import type { ObstacleGuidanceEditorData } from "@/server/obstacles/obstacle-editor-repository";

interface ExerciseObstacleGuidanceEditorProps {
  readonly data: ObstacleGuidanceEditorData;
  readonly action: (formData: FormData) => void | Promise<void>;
  readonly disabled?: boolean;
}

export async function ExerciseObstacleGuidanceEditor({
  data,
  action,
  disabled = false,
}: ExerciseObstacleGuidanceEditorProps) {
  const ui = await getScreenCopy();
  return (
    <form action={action} className="space-y-4">
      <div className="grid gap-3 sm:grid-cols-2">
        <NumberField
          disabled={disabled}
          label={ui.t("Stationskapazität")}
          max={100}
          min={1}
          name="stationCapacity"
          step="1"
          value={data.stationCapacity}
        />
        <NumberField
          disabled={disabled}
          label={ui.t("Freie Sicherheitszone (m)")}
          max={50}
          min={0.1}
          name="clearZoneMetres"
          step="0.1"
          value={data.clearZoneMetres}
        />
      </div>

      <div className="grid gap-4 xl:grid-cols-2">
        <LocalizedObstacleFields
          disabled={disabled}
          locale="de"
          title={ui.t("Deutsch")}
          value={data.de}
        />
        <LocalizedObstacleFields
          disabled={disabled}
          locale="en"
          title="English"
          value={data.en}
        />
      </div>

      <div className="flex justify-end border-t border-[var(--border)] pt-4">
        <button
          className={buttonClass("primary", "px-5 disabled:cursor-not-allowed disabled:opacity-40")}
          disabled={disabled}
          type="submit"
        >
          {ui.t("Hindernis-Guidance speichern")}
        </button>
      </div>
    </form>
  );
}

async function LocalizedObstacleFields({
  locale,
  title,
  value,
  disabled,
}: {
  readonly locale: "de" | "en";
  readonly title: string;
  readonly value: ObstacleGuidanceEditorData["de"];
  readonly disabled: boolean;
}) {
  const ui = await getScreenCopy();
  return (
    <section className="ui-inset">
      <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{title}</div>
      <div className="mt-3 grid gap-3">
        <TextArea
          disabled={disabled}
          label={ui.t("Geräte-/Hindernisaufbau")}
          name={`${locale}EquipmentConfiguration`}
          value={value.equipmentConfiguration}
        />
        <TextArea
          disabled={disabled}
          label={ui.t("Voraussetzungen")}
          name={`${locale}Prerequisites`}
          value={value.prerequisites}
        />
        <TextArea
          disabled={disabled}
          label={ui.t("Annäherung")}
          name={`${locale}Approach`}
          value={value.approach}
        />
        <TextArea
          disabled={disabled}
          label={ui.t("Ausführung")}
          name={`${locale}Execution`}
          value={value.execution}
        />
        <TextArea
          disabled={disabled}
          label={ui.t("Ausstieg / Reset")}
          name={`${locale}ExitReset`}
          value={value.exitReset}
        />
        <TextArea
          disabled={disabled}
          label="Fallback / Regression"
          name={`${locale}FallbackExercise`}
          value={value.fallbackExercise}
        />
      </div>
    </section>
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
  readonly value: string;
  readonly disabled: boolean;
}) {
  return (
    <label className="ui-field">
      {label}
      <textarea
        className="ui-control min-h-24 leading-6"
        defaultValue={value}
        disabled={disabled}
        maxLength={4000}
        name={name}
        required
      />
    </label>
  );
}
