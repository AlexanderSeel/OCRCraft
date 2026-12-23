"use client";

import { useState, useTransition } from "react";
import { importTrainingExcelAction, type ImportState } from "@/app/training/excel-actions";
import { useLocale } from "@/components/i18n/locale-provider";
import { Alert } from "@/components/ui/feedback";
import { FormField, formControlClass, buttonClass } from "@/components/ui/form";
import { AUDIENCES, type TrainingLocation } from "@/domain/training/model";
import { planningAgeRanges } from "@/domain/training/planning-age";

type Group = { id: string; name: string; defaultParticipantCount: number; defaultLocation: TrainingLocation };

export function ExcelImport({ groups }: { groups: readonly Group[] }) {
  const { locale, dictionary } = useLocale();
  const de = locale === "de";
  const [busy, start] = useTransition();
  const [{ preview, error }, set] = useState<ImportState>({});
  const [group, select] = useState<Group>();
  const [count, participants] = useState("16");
  const [place, location] = useState("outdoor");
  return <form className="space-y-3 py-4" onChange={() => set({})} onSubmit={(event) => {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    if (preview) data.set("revision", preview.revision);
    start(async () => {
      try { set(await importTrainingExcelAction(data)); }
      catch { set({ error: de ? "Bitte Verbindung prüfen." : "Check your connection." }); }
    });
  }}>
    <fieldset disabled={busy} className="grid min-w-0 gap-3 sm:grid-cols-2 lg:grid-cols-3">
      <FormField label={de ? "XLSX-Datei" : "XLSX file"}><input className={formControlClass + " min-w-0 max-w-full"} name="file" required type="file" accept=".xlsx" /></FormField>
      <FormField label={de ? "Titel (optional)" : "Title (optional)"}><input className={formControlClass} name="title" maxLength={120} /></FormField>
      <FormField label={de ? "Gruppe" : "Group"}><select name="groupId" className={formControlClass} onChange={(e) => {
        const next = groups.find((item) => item.id === e.target.value);
        select(next);
        participants(String(next?.defaultParticipantCount ?? 16));
        location(next?.defaultLocation ?? "outdoor");
      }}>
        <option value="">{de ? "Ohne Vereinsprofil" : "No club profile"}</option>
        {groups.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}
      </select></FormField>
      {group ? <input type="hidden" name="age" value="mixed" /> : <FormField label={dictionary.planningAge.audience}>
        <select name="age" className={formControlClass} defaultValue="mixed">
          {AUDIENCES.map((key) => <option value={key} key={key}>{dictionary.planningAge[key]} · {planningAgeRanges[key]}</option>)}
        </select>
      </FormField>}
      <FormField label={de ? "Teilnehmende" : "Participants"}><input type="number" className={formControlClass} name="participantCount" required min={1} max={200} value={count} onChange={(e) => participants(e.target.value)} /></FormField>
      <FormField label={de ? "Ort" : "Location"}><select className={formControlClass} name="location" value={place} onChange={(e) => location(e.target.value)}>
        <option value="outdoor">Outdoor</option><option value="indoor">Indoor</option><option value="mixed">{de ? "Flexibel" : "Flexible"}</option>
      </select></FormField>
      <FormField label={de ? "Letzte Übung (Minuten)" : "Final exercise (minutes)"}>
        <input type="number" name="finalMinutes" min={1} max={180} className={formControlClass} placeholder={de ? "Aus Gesamtzeit berechnen" : "Use workbook total"} />
      </FormField>
      <label className="flex min-h-11 items-center gap-2 text-sm"><input type="checkbox" name="noObstacles" />{de ? "Keine Hindernisse verfügbar" : "No obstacle stations available"}</label>
    </fieldset>
    {error && <Alert tone="danger">{de ? "Excel-Import" : "Excel import"} · {error}</Alert>}
    {preview && <section className="space-y-2 break-words text-sm">
      <h3 className="font-black">{preview.title} · {preview.totalMinutes} min</h3>
      <p>{group?.name ?? dictionary.planningAge[preview.audience]} · {preview.participantCount} × {preview.minAge}+ · {de ? "Letzte Übung" : "Final exercise"} {preview.finalMinutes} min</p>
      {preview.blocks?.map((block, index) => <p key={index}>
        <strong>{block.title}</strong> · {block[locale]}
      </p>)}
      <ol className="divide-y divide-[var(--border)]">
        {preview.rows.map((row,i) => <li key={i} className="py-2">
          {dictionary.trainingOverview[row.phase]} · <strong>{row.name}</strong> · {row.durationMinutes} min · {de ? "Plätze" : "Capacity"} {row.capacity}
          {row.equipment.length > 0 && " · " + row.equipment.join(", ")}
        </li>)}
      </ol>
      <p>{de ? "Material, Aufsicht und freie Stationen vor Ort bestätigen. Zeitvorgaben prüfen." : "Confirm equipment, supervision and open stations on site. Check the timing."}</p>
      {!preview.blocks && <Alert tone="warning">{de ? "Die Datei enthält keine Blockplanung. Intervalle und Runden nach dem Import ergänzen." : "This workbook has no block settings. Add intervals and rounds after import."}</Alert>}
      {preview.warnings.map((message, i) => <Alert key={i} tone="warning">{message}</Alert>)}
    </section>}
    <div className="flex flex-wrap gap-2">
      <button className={buttonClass("primary","px-4")} type="submit" disabled={busy}>{busy ? (de ? "Wird verarbeitet …" : "Processing …") : preview ? (de ? "Bestätigen und speichern" : "Confirm and save") : (de ? "Import prüfen" : "Review import")}</button>
      <a className={buttonClass("ghost","px-3")} download href="/templates/Trainingsplanung_Vorlage.xlsx">{de ? "Leere Vorlage laden" : "Download template"}</a>
    </div>
  </form>;
}
