"use client";

import { useState } from "react";
import type { ManualOption } from "@/domain/training/manual-plan";
import { useLocale } from "@/components/i18n/locale-provider";
import { Dialog } from "@/components/ui/dialog";
import { Alert } from "@/components/ui/feedback";
import { buttonClass, FormField, formControlClass } from "@/components/ui/form";

const copy = {
  de: { replace: "Ersetzen", before: "Bisher", after: "Vorschlag", choose: "Alternative", capacity: "Belegung",
    setup: "Aufbau", transition: "Wechsel", normal: "Normale Aufsicht", increased: "Erhöhte Aufsicht", direct: "Direkte Aufsicht",
    full: "Kapazität überschritten. Weitere Station oder kleinere Gruppen einplanen.", stale: "Nicht mehr verfügbar",
    empty: "Keine weitere passende Übung verfügbar.", apply: "Nur diese Station ersetzen", check: "Wege vor Ort und Gesamtplan anschließend prüfen." },
  en: { replace: "Replace", before: "Current", after: "Suggested", choose: "Alternative", capacity: "Load",
    setup: "Setup", transition: "Transition", normal: "Normal supervision", increased: "Increased supervision", direct: "Direct supervision",
    full: "Over capacity. Add another station or reduce group size.", stale: "No longer available",
    empty: "No other eligible exercise available.", apply: "Replace only this station", check: "Check routes on site and review the updated plan." },
};

export function StationReplacement({ name, current, minutes, load, options, selected, onReplace }: {
  name: string; current?: ManualOption; minutes: number; load: number; options: readonly ManualOption[];
  selected: readonly string[]; onReplace: (replacement: ManualOption) => void;
}) {
  const { locale } = useLocale();
  const t = copy[locale];
  const [choice, set] = useState<string | null>(null);
  const score = (item: ManualOption) => (item.stationCapacity >= load ? 4 : 0)
    + (current?.movementPatterns?.some((pattern) => item.movementPatterns?.includes(pattern)) ? 2 : 0)
    + (item.activity === current?.activity ? 1 : 0);
  const matches = choice == null ? [] : options.filter((item) => item.kind === "main" && !selected.includes(item.exerciseId))
    .sort((a,b) => score(b) - score(a));
  const next = matches.find((item) => item.exerciseId === choice) ?? matches[0];
  function summary(item: ManualOption | undefined, label: string) {
    return <div className="min-w-0 space-y-1 break-words ui-tile p-3 text-sm">
      <h3 className="text-xs font-black uppercase">{label}</h3>
      <strong>{item?.name ?? name} · {minutes} min</strong>
      {item ? <>
        <p>{t.capacity} {load} / {item.stationCapacity}</p>
        <p>{t.setup} {item.setupSeconds ?? "–"} s · {t.transition} {item.transitionSeconds ?? "–"} s</p>
        {item.supervision && <p>{t[item.supervision]}</p>}
        <p>{item.materials?.join(", ")}</p>
        {item.stationCapacity < load && <Alert tone="warning">{t.full}</Alert>}
      </> : <Alert tone="danger">{t.stale}</Alert>}
    </div>;
  }
  return <>
    <button className={buttonClass("secondary","px-3")} type="button" aria-label={t.replace + " · " + name} onClick={() => set("")}>{t.replace}</button>
    {choice !== null && <Dialog title={t.replace + " · " + name} onClose={() => set(null)}>
      {next ? <div className="space-y-3">
        <FormField label={t.choose}>
          <select className={formControlClass} value={next.exerciseId} onChange={(e) => set(e.target.value)}>
            {matches.map((item) => <option key={item.exerciseId} value={item.exerciseId}>{item.name} · {load}/{item.stationCapacity}</option>)}
          </select>
        </FormField>
        <div className="grid gap-3 sm:grid-cols-2">{summary(current, t.before)}{summary(next,t.after)}</div>
        <p className="text-sm">{t.check}</p>
        <button type="button" className={buttonClass("primary","px-4")} onClick={() => { set(null); onReplace(next); }}>{t.apply}</button>
      </div> : <Alert tone="info">{t.empty}</Alert>}
    </Dialog>}
  </>;
}
