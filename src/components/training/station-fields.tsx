"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import type { PersistedTrainingItem } from "@/server/training/training-session-repository";
import { TRAINING_FORMATS, type TrainingPhaseKind } from "@/domain/training/model";
import { EditorSection, FieldGrid } from "@/components/ui/editor";
import { InputField, formControlClass } from "@/components/ui/form";
import { formatLabels } from "./format-labels";

type StationValues = Pick<PersistedTrainingItem,
  "durationMinutes" | "format" | "instructions" | "levelLabel" | "mainPartIndex" | "mainPartTitle">;

export function StationFields({ phase, item }: { phase: TrainingPhaseKind; item?: StationValues }) {
  const ui = useScreenCopy();
  const block = item?.mainPartIndex ?? 1;
  return <>
    <FieldGrid>
      <InputField label={ui.t("Dauer (Minuten)")} type="number" defaultValue={item?.durationMinutes ?? 5}
        min={1} max={240} name="durationMinutes" required/>
      <label className="ui-field">Format
        <select className={formControlClass} name="format" defaultValue={item?.format ?? ""}>
          <option value="">{ui.t("Kein spezielles Format")}</option>
          {TRAINING_FORMATS.map(format => <option key={format} value={format}>{ui.label(formatLabels[format])}</option>)}
        </select>
      </label>
      <InputField label={ui.t("Level / Variante")} defaultValue={item?.levelLabel ?? ""} name="levelLabel" maxLength={120} placeholder={ui.t("z. B. Level 2")}/>
    </FieldGrid>
    {phase === "main" && <EditorSection icon="list" title={ui.t("Hauptteil-Zuordnung")} open={Boolean(item)}>
      {!item && <p className="mb-3 text-sm text-[var(--muted)]">{ui.t("Ohne Angabe wird der letzte Hauptteil verwendet.")}</p>}
      <FieldGrid>
        <InputField label={ui.t("Hauptteil Nr.")} name="mainPartIndex" type="number" min={1} max={12} defaultValue={item ? block : ""} placeholder={ui.t("z. B. 2")}/>
        <InputField label={ui.t("Hauptteil-Bezeichnung")} name="mainPartTitle" maxLength={120}
          defaultValue={item ? item.mainPartTitle ?? "Hauptteil " + block : ""} placeholder={ui.t("z. B. Griff und Balance")}/>
      </FieldGrid>
    </EditorSection>}
    <label className="ui-field">{ui.t("Trainingshinweis")}
      <textarea className={formControlClass} defaultValue={item?.instructions ?? ""} maxLength={4000}
        name="instructions" placeholder={ui.t("Optionaler Hinweis für diese Einheit")}/>
    </label>
  </>;
}
