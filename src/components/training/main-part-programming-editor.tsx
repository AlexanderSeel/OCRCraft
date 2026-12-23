"use client";

import { PlanningCountField } from "./planning-size-fields";
import { useScreenCopy } from "@/components/i18n/locale-provider";
import { formControlClass } from "@/components/ui/form";
import {
  MAIN_PART_EVERY_UNITS,
  MAIN_PART_PROGRAMMING_MODES,
  PARTNER_WORK_MODES,
  type MainPartEveryUnit,
  type MainPartProgramming,
  type MainPartProgrammingMode,
  type MainPartScoreMode,
  type PartnerWorkMode,
} from "@/domain/training/model";

interface MainPartProgrammingEditorProps {
  readonly index: number;
  readonly value: MainPartProgramming;
  readonly onChange: (value: MainPartProgramming) => void;
  readonly partnerWorkout?: boolean;
}

const partnerModeLabels: Readonly<Record<PartnerWorkMode, string>> = {
  "you-go-i-go": "You-go-I-go",
  synchronized: "Synchron",
  alternating: "Alternierend",
  "shared-target": "Gemeinsames Ziel",
};

const modeLabels: Readonly<Record<MainPartProgrammingMode, string>> = {
  standard: "Standard / frei",
  interval: "Intervall Arbeit / Pause",
  rounds: "Feste Runden",
  ladder: "Ladder",
  "reverse-ladder": "Reverse Ladder",
  pyramid: "Pyramide",
  chipper: "Chipper",
  every: "Every X / Checkpoint",
};

export function MainPartProgrammingEditor({ index, value, onChange, partnerWorkout }: MainPartProgrammingEditorProps) {
  const ui = useScreenCopy();
  return (
    <article className="ui-inset">
      <div className="mb-2 text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{ui.t("Hauptteil")} {index + 1}</div>
      <ProgrammingFields value={value} onChange={onChange} partnerWorkout={partnerWorkout} />
      {partnerWorkout && <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
        {ui.t("You-go-I-go wechselt nach einer Aufgabe; synchron arbeitet gleichzeitig; alternierend wechselt nach Zeit; gemeinsames Ziel teilt Wiederholungen oder Strecke im Paar.")}
      </p>}
    </article>
  );
}

export function ProgrammingFields({
  value: programming, onChange: setProgramming, partnerWorkout, persisted = false,
}: Omit<MainPartProgrammingEditorProps, "index"> & { persisted?: boolean }) {
  const ui = useScreenCopy();
  // Keep the existing saved-session defaults for older entries without a unit.
  const everyDefaults = persisted
    ? { everyValue: 500, everyUnit: "metres" as const }
    : { everyValue: 1, everyUnit: "checkpoint" as const };

  function setMode(mode: MainPartProgrammingMode) {
    const partner = {
      partnerMode: programming.partnerMode,
      partnerSwitchSeconds: programming.partnerMode === "alternating"
        ? programming.partnerSwitchSeconds ?? 30
        : undefined,
    };
    if (mode === "interval") return setProgramming({ mode, workSeconds: 40, restSeconds: 20, ...partner });
    if (mode === "rounds") return setProgramming({ mode, rounds: 3, scoreMode: "quality", roundRestSeconds: 0, ...partner });
    if (mode === "ladder") return setProgramming({ mode, ladderStart: 2, ladderEnd: 10, ladderStep: 2, ...partner });
    if (mode === "reverse-ladder") return setProgramming({ mode, ladderStart: 10, ladderEnd: 2, ladderStep: 2, ...partner });
    if (mode === "pyramid") return setProgramming({ mode, ladderStart: 2, ladderEnd: 10, ladderStep: 2, ...partner });
    if (mode === "chipper") return setProgramming({ mode, chipperRepsPerExercise: 20, ...partner });
    if (mode === "every") return setProgramming({ mode, ...everyDefaults, everyWorkSeconds: 40, everyRestSeconds: 20, ...partner });
    setProgramming({ mode, ...partner });
  }

  return (
    <div className="grid gap-3">
      <label className="ui-field">
        {ui.t("Programmierung")}
        <select
          className={formControlClass}
          name={persisted ? "mode" : undefined}
          onChange={(event) => setMode(event.target.value as MainPartProgrammingMode)}
          value={programming.mode}
        >
          {MAIN_PART_PROGRAMMING_MODES.map((mode) => <option key={mode} value={mode}>{ui.label(modeLabels[mode])}</option>)}
        </select>
      </label>

      {programming.mode === "interval" ? (
        <div className="grid gap-3 sm:grid-cols-2">
          <PlanningCountField label={ui.t("Arbeit (Sek.)")} max={3600} min={5} name={persisted ? "workSeconds" : undefined} onChange={(workSeconds) => setProgramming({ ...programming, workSeconds })} value={programming.workSeconds ?? 40} />
          <PlanningCountField label={ui.t("Pause (Sek.)")} max={1800} min={0} name={persisted ? "restSeconds" : undefined} onChange={(restSeconds) => setProgramming({ ...programming, restSeconds })} value={programming.restSeconds ?? 20} />
          {programming.rounds != null && <PlanningCountField label={ui.t("Runden")} max={50} min={1} name={persisted ? "rounds" : undefined} onChange={(rounds) => setProgramming({ ...programming, rounds })} value={programming.rounds} />}
        </div>
      ) : null}

      {programming.mode === "rounds" ? (
        <div className="grid gap-3 sm:grid-cols-2">
          <PlanningCountField label={ui.t("Runden")} max={50} min={1} name={persisted ? "rounds" : undefined} onChange={(rounds) => setProgramming({ ...programming, rounds })} value={programming.rounds ?? 3} />
          <label className="ui-field">
            {ui.t("Ziel")}
            <select
              className={formControlClass}
              name={persisted ? "scoreMode" : undefined}
              onChange={(event) => setProgramming({ ...programming, scoreMode: event.target.value as MainPartScoreMode })}
              value={programming.scoreMode ?? "quality"}
            >
              <option value="quality">{ui.t("Qualität")}</option>
              <option value="time">{ui.t("Zeit")}</option>
            </select>
          </label>
          <div className="sm:col-span-2">
            <PlanningCountField label={ui.t("Pause zwischen Runden (Sek.)")} max={600} min={0} name={persisted ? "roundRestSeconds" : undefined} onChange={(roundRestSeconds) => setProgramming({ ...programming, roundRestSeconds })} value={programming.roundRestSeconds ?? 0} />
          </div>
        </div>
      ) : null}

      {["ladder", "reverse-ladder", "pyramid"].includes(programming.mode) ? (
        <div className="grid gap-3 sm:grid-cols-3">
          <PlanningCountField label={ui.t("Start")} max={200} min={1} name={persisted ? "ladderStart" : undefined} onChange={(ladderStart) => setProgramming({ ...programming, ladderStart })} value={programming.ladderStart ?? 2} />
          <PlanningCountField label={ui.t("Ziel")} max={200} min={1} name={persisted ? "ladderEnd" : undefined} onChange={(ladderEnd) => setProgramming({ ...programming, ladderEnd })} value={programming.ladderEnd ?? 10} />
          <PlanningCountField label={ui.t("Schritt")} max={50} min={1} name={persisted ? "ladderStep" : undefined} onChange={(ladderStep) => setProgramming({ ...programming, ladderStep })} value={programming.ladderStep ?? 2} />
        </div>
      ) : null}

      {programming.mode === "every" ? (
        <div className="grid gap-3 sm:grid-cols-2">
          <PlanningCountField label={ui.t("Alle / jeder")} max={10000} min={1} name={persisted ? "everyValue" : undefined} onChange={(everyValue) => setProgramming({ ...programming, everyValue })} value={programming.everyValue ?? everyDefaults.everyValue} />
          <label className="ui-field">
            {ui.t("Einheit")}
            <select
              className={formControlClass}
              name={persisted ? "everyUnit" : undefined}
              onChange={(event) => setProgramming({ ...programming, everyUnit: event.target.value as MainPartEveryUnit })}
              value={programming.everyUnit ?? everyDefaults.everyUnit}
            >
              {MAIN_PART_EVERY_UNITS.map((unit) => (
                <option key={unit} value={unit}>{unit === "metres" ? ui.t("Meter") : unit === "minutes" ? ui.t("Minuten") : "Checkpoint"}</option>
              ))}
            </select>
          </label>
          <PlanningCountField label={ui.t("Arbeit am Trigger (Sek.)")} max={1800} min={5} name={persisted ? "everyWorkSeconds" : undefined} onChange={(everyWorkSeconds) => setProgramming({ ...programming, everyWorkSeconds })} value={programming.everyWorkSeconds ?? 40} />
          <PlanningCountField label={ui.t("Reset/Pause (Sek.)")} max={1800} min={0} name={persisted ? "everyRestSeconds" : undefined} onChange={(everyRestSeconds) => setProgramming({ ...programming, everyRestSeconds })} value={programming.everyRestSeconds ?? 20} />
        </div>
      ) : null}

      {programming.mode === "chipper" ? (
        <div className="grid gap-2">
          <div className="max-w-48">
            <PlanningCountField label={ui.t("Wdh. pro Übung")} max={500} min={1} name={persisted ? "chipperRepsPerExercise" : undefined} onChange={(chipperRepsPerExercise) => setProgramming({ ...programming, chipperRepsPerExercise })} value={programming.chipperRepsPerExercise ?? 20} />
          </div>
          <p className="text-xs leading-5 text-[var(--muted)]">{ui.t("Die Übungen dieses Hauptteils werden mit der Zielmenge nacheinander vollständig abgearbeitet.")}</p>
        </div>
      ) : null}

      {partnerWorkout ? (
        <div className="grid gap-3 border-t border-[var(--border)] pt-3 sm:grid-cols-2">
          <label className="ui-field">
            {ui.t("Partner-Arbeitsweise")}
            <select
              className={formControlClass}
              name={persisted ? "partnerMode" : undefined}
              onChange={(event) => {
                const partnerMode = event.target.value as PartnerWorkMode;
                setProgramming({
                  ...programming,
                  partnerMode,
                  partnerSwitchSeconds: partnerMode === "alternating" ? programming.partnerSwitchSeconds ?? 30 : undefined,
                });
              }}
              value={programming.partnerMode ?? "you-go-i-go"}
            >
              {PARTNER_WORK_MODES.map((mode) => <option key={mode} value={mode}>{ui.label(partnerModeLabels[mode])}</option>)}
            </select>
          </label>
          {programming.partnerMode === "alternating" ? (
            <PlanningCountField
              label={ui.t("Wechsel alle (Sek.)")}
              max={1800}
              min={5}
              name={persisted ? "partnerSwitchSeconds" : undefined}
              onChange={(partnerSwitchSeconds) => setProgramming({ ...programming, partnerMode: "alternating", partnerSwitchSeconds })}
              value={programming.partnerSwitchSeconds ?? 30}
            />
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
