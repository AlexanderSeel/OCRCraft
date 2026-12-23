"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";
import { FormField, formControlClass } from "@/components/ui/form";
import { getTeamCompetitionStyle, TEAM_COMPETITION_STYLES } from "@/domain/training/team-competition-catalog";

export function CompetitionStylePicker({ value, onChange, detailed = false }: {
  value: string;
  onChange: (key: string) => void;
  detailed?: boolean;
}) {
  const ui = useScreenCopy();
  const en = ui.locale === "en";
  const selected = getTeamCompetitionStyle(value);
  return (
    <div className="mt-4 ui-inset">
      <FormField label={ui.t("Teamwettkampfstil")}>
        <select className={formControlClass} value={value} onChange={(event) => onChange(event.target.value)}>
          <option value="">{ui.t("Wettkampfstil auswählen")}</option>
          {TEAM_COMPETITION_STYLES.map((style) => (
            <option key={style.key} value={style.key}>
              {en ? style.titleEn : style.titleDe} · {style.teamSize}{ui.t("er-Team")} · {style.minimumAge}+
            </option>
          ))}
        </select>
      </FormField>
      <div className="mt-3 space-y-2 text-sm text-[var(--muted)]" aria-live="polite">
        {selected ? <>
          <p>{en ? selected.descriptionEn : selected.descriptionDe}</p>
          <p className="font-bold text-[var(--foreground)]">{(en ? selected.mainPartTitlesEn : selected.mainPartTitlesDe).join(" → ")}</p>
          {detailed && <p>{ui.t("Nach dem Übernehmen bleiben Hauptteile, Runden und Belastungsparameter vollständig editierbar.")}</p>}
        </> : <p>{ui.t("Aktiviert automatisch Teamgröße, Komplexe und Standardrunden. Im Training Builder können die Runden anschließend weiter angepasst werden.")}</p>}
      </div>
    </div>
  );
}
