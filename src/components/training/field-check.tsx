"use client";

import { useState } from "react";
import { fieldDemand, type FieldPlan } from "@/domain/training/field-check";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { Alert } from "@/components/ui/feedback";
import { useLocale } from "@/components/i18n/locale-provider";

export function FieldCheck({ plan }: { plan: FieldPlan }) {
  const de = useLocale().locale === "de";
  const [present, attendance] = useState(String(plan.participants ?? ""));
  const [staff, setStaff] = useState("");
  const [counts, count] = useState<Record<string, string>>({});
  const [confirmed, confirm] = useState(false);
  const [site, inspect] = useState(false);
  const people = Number(present);
  const valid = Number.isInteger(people) && people >= 1 && people <= 200;
  const { equipment, stations, directPositions, unknown } = fieldDemand(plan, valid ? people : 0);
  const sufficient = equipment.every(({ id, required }) =>
    Number.isInteger(Number(counts[id])) && Number(counts[id]) >= required);
  const assigned = Number.isInteger(Number(staff)) && Number(staff) > 0;
  const recorded = valid && assigned && confirmed && site && sufficient && !unknown;
  const reset = () => { confirm(false); inspect(false); };
  const labels = de ? { normal: "Normale Aufsicht", increased: "Erhöhte Aufsicht", direct: "Direkte Aufsicht" }
    : { normal: "Normal supervision", increased: "Increased supervision", direct: "Direct supervision" };
  return <details className="ui-disclosure ui-card p-4">
    <summary className="cursor-pointer font-black">{de ? "Vor-Ort-Check" : "On-site check"} · {recorded
      ? (de ? "Angaben erfasst" : "Details recorded") : (de ? "Offen" : "Pending")}</summary>
    <div className="mt-4 grid gap-4 text-sm">
      <p>{de ? "Nur für diese Ansicht. Änderungen an den Zahlen setzen die Bestätigungen zurück. Der Check ersetzt keine Freigabe."
        : "For this view only. Changing a number clears confirmations. This check does not grant approval."}</p>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className="ui-field">{de ? "Teilnehmende heute" : "Participants today"}
          <input type="number" min={1} max={200} required className={formControlClass} value={present}
            onChange={(e) => { attendance(e.target.value); reset(); }} /></label>
        <label className="ui-field">{de ? "Aufsichtspersonen vor Ort" : "Supervisors present"}
          <input type="number" min={1} required className={formControlClass} value={staff}
            onChange={(e) => { setStaff(e.target.value); reset(); }} /></label>
      </div>
      {!valid ? <p role="status">{de ? "Bitte 1 bis 200 Teilnehmende angeben." : "Enter 1 to 200 participants."}</p> : <>
        {unknown && <Alert tone="warning">{de
          ? "Angaben fehlen oder die Fachprüfung ist offen. Originalplan, Stationen und Material einzeln prüfen."
          : "Details or content approval missing. Check the original plan, each station and its equipment."}</Alert>}
        <h2 className="text-base font-bold">{de ? "Material für alle Aufbauten" : "Equipment for all setups"}</h2>
        <p>{de ? "Alle Zirkelstationen bleiben aufgebaut. Bei aufeinanderfolgenden Übungen wird Material wiederverwendet."
          : "All circuit stations stay set up. Equipment is reused between successive exercises."}</p>
        {!equipment.length && <p>{de ? "Kein Material hinterlegt. Aufbau vor Ort abgleichen." : "No equipment listed. Verify the setup on site."}</p>}
        {equipment.map(({ id, name, required }) => <label key={id} className="ui-field">
          {name} · {de ? "Bedarf" : "Needed"} {required} · {de ? "Vereinsbestand" : "Club stock"} {plan.stock[id] ?? "?"}
          <input className={formControlClass} type="number" required min={required} value={counts[id] ?? ""}
            placeholder={de ? "Heute nutzbar" : "Available today"}
            onChange={(e) => { count({ ...counts, [id]: e.target.value }); reset(); }} />
          {counts[id] && Number(counts[id]) < required && <strong role="status">{de ? "Fehlend" : "Short by"} · {required - Number(counts[id])}</strong>}
        </label>)}
        <h2 className="text-base font-bold">{de ? "Stationen und Aufsicht" : "Stations and supervision"}</h2>
        <ul className="divide-y divide-[var(--border)]">{stations.map((station) => <li className="py-2" key={station.id}>
          <strong>{station.name}</strong> · {station.copies ?? "?"} × {de ? "Aufbau" : "setup"} · {station.supervision ? labels[station.supervision] : "?"}
          {station.obstacle && <p>{de ? "Gerätezustand und Freizone prüfen" : "Inspect equipment and clear zone"}</p>}
          {station.unresolved && <strong className="block">{de ? "Katalogeintrag und Freigabe prüfen" : "Verify catalog entry and approval"}</strong>}
        </li>)}</ul>
        <p role="status">{de ? "Aufbauten mit direkter Aufsicht je Block, maximal" : "Peak setups requiring direct supervision per block"} · {directPositions}</p>
        {Number(staff) < directPositions && <Alert tone="warning">{de
          ? "Mehr Aufbauten mit direkter Aufsicht als Personen. Belegung und Zuständigkeiten vor Ort abstimmen."
          : "More setups requiring direct supervision than staff. Check occupancy and assignments on site."}</Alert>}
        <label className="flex min-h-11 items-start gap-3 py-2"><input className="mt-1 size-5 shrink-0" type="checkbox" checked={confirmed} disabled={!assigned}
          onChange={(e) => confirm(e.target.checked)} />{de ? "Qualifikation, Sichtlinien und Zuständigkeit für jede Station geprüft."
            : "Qualifications, visibility and supervision assignments checked for each station."}</label>
        <label className="flex min-h-11 items-start gap-3 py-2"><input className="mt-1 size-5 shrink-0" type="checkbox" checked={site} onChange={(e) => inspect(e.target.checked)} />
          {de ? "Geräte, Untergrund, Wetter, freie Wege und Abstände vor Ort geprüft."
            : "Equipment, surface, weather, routes and clearances checked on site."}</label>
        <p role="status" className="font-bold">{recorded ? (de ? "Angaben für diese Ansicht erfasst" : "Details recorded for this view")
          : (de ? "Offene Punkte vor dem Start klären" : "Resolve outstanding checks before starting")}</p>
      </>}
      <button type="button" className={buttonClass("secondary","justify-self-start px-4")}
        onClick={() => { attendance(""); count({}); setStaff(""); reset(); }}>{de ? "Angaben löschen" : "Clear entries"}</button>
    </div>
  </details>;
}
