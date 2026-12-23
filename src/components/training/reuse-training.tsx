"use client";

import { useCallback, useState, useTransition } from "react";
import { reuseTrainingAction, type ReuseState } from "@/app/training/reuse-action";
import { useLocale } from "@/components/i18n/locale-provider";
import type { TrainingDay } from "@/server/training/training-day";
import { ClubVenuePicker } from "./club-venue-picker";
import { EquipmentAvailabilityPicker } from "./equipment-availability-picker";
import { Disclosure } from "@/components/ui/disclosure";
import { TRAINING_LOCATIONS } from "@/domain/training/model";
import { Dialog } from "@/components/ui/dialog";
import { Alert } from "@/components/ui/feedback";
import { buttonClass, formControlClass, FormField } from "@/components/ui/form";
import Link from "@/components/navigation/app-link";

type Choice = { id: string; title: string; totalDurationMinutes: number; itemCount: number };

export function ReuseTraining({ id, choices }: { id: string; choices?: readonly Choice[] }) {
  const { locale, dictionary } = useLocale();
  const de = locale === "de";
  const [busy, start] = useTransition();
  const [{ preview, error }, set] = useState<ReuseState>({});
  const [second, choose] = useState("");
  const [title, rename] = useState("");
  const [day, setDay] = useState<TrainingDay>();
  // Editing creates a new immutable day. Only the exact reviewed snapshot can be saved.
  const [checked, setChecked] = useState<TrainingDay>();
  const [inventory, setInventory] = useState<NonNullable<ReuseState["preview"]>["inventory"]>([]);
  const close = useCallback(() => {
    if (!busy) { set({}); setDay(undefined); setChecked(undefined); setInventory([]); }
  }, [busy]);
  const changed = day !== checked || !preview;
  const locations = { mixed: de ? "Gemischt" : "Mixed", indoor: "Indoor", outdoor: "Outdoor" };
  function review(revision?: string) {
    start(async () => {
      try {
        const result = await reuseTrainingAction({ first: id, second: second || undefined, title, revision, day });
        set(result);
        if (result.preview) {
          const { minAge, participantCount } = result.preview.group;
          const { location, venueId, inventory } = result.preview;
          const reviewed = { minAge: minAge ?? 6, participantCount, location, venueId, quantities: day?.quantities ?? {} };
          setInventory(inventory);
          setDay(reviewed);
          setChecked(reviewed);
        }
      }
      catch { set({ error: de ? "Bitte Verbindung prüfen." : "Check your connection." }); }
    });
  }
  return <div className={choices ? "mt-5 grid gap-4" : ""}>
    {choices && <>
      <FormField label={de ? "Zweites Training" : "Second training"}>
        <select className={formControlClass} disabled={busy} value={second} onChange={(e) => choose(e.target.value)}>
          <option value="">{de ? "Training auswählen …" : "Choose a session …"}</option>
          {choices.map((item) => <option key={item.id} value={item.id}>{item.title} · {item.totalDurationMinutes} min · {item.itemCount} {de ? "Übungen" : "exercises"}</option>)}
        </select>
      </FormField>
      <FormField label={de ? "Titel des kombinierten Trainings (optional)" : "Combined session title (optional)"}>
        <input className={formControlClass} maxLength={120} disabled={busy} value={title} onChange={(e) => rename(e.target.value)} />
      </FormField>
    </>}
    <button className={buttonClass(choices ? "accent" : "secondary", "px-4")} type="button" disabled={busy || (!!choices && !second)} onClick={() => review()}>
      {busy ? (de ? "Wird geprüft …" : "Checking …") : choices ? (de ? "Kombination prüfen" : "Review combination") : (de ? "Training duplizieren" : "Duplicate training")}
    </button>
    {(preview || error) && <Dialog title={de ? "Vorgaben für den Trainingstag" : "Training day review"} onClose={close}>
      {error && <Alert tone="danger">{error}</Alert>}
      {day && <form className="my-4 grid gap-3 sm:grid-cols-2" onSubmit={(event) => {
        event.preventDefault();
        if (changed && !busy) review();
      }}>
        <FormField label={de ? "Jüngste Person (Jahre)" : "Youngest participant (years)"}>
          <input type="number" className={formControlClass} required min={3} max={99} disabled={busy}
            value={day.minAge || ""} onChange={(e) => setDay({ ...day, minAge: Number(e.target.value) })} />
        </FormField>
        <FormField label={de ? "Personen heute" : "Participants today"}>
          <input type="number" className={formControlClass} required min={1} max={200} disabled={busy}
            value={day.participantCount || ""} onChange={(e) => setDay({ ...day, participantCount: Number(e.target.value) })} />
        </FormField>
        <fieldset disabled={busy} className="min-w-0 sm:col-span-2">
          <Disclosure className="ui-inset" summaryClassName="text-sm font-bold"
            summary={(de ? "Ort und Material" : "Venue and equipment") + " · " + (day.venueId ? dictionary.venues.names[day.venueId] : locations[day.location])}>
            <div className="mt-4">
              <FormField label={de ? "Trainingsort" : "Training location"}>
                <select className={formControlClass} value={day.location} onChange={(event) => {
                  const location = TRAINING_LOCATIONS.find((value) => value === event.target.value);
                  if (location) setDay({ ...day, location, venueId: undefined });
                }}>
                  {TRAINING_LOCATIONS.map((value) => <option key={value} value={value}>{locations[value]}</option>)}
                </select>
              </FormField>
              <ClubVenuePicker value={day.venueId} onChange={(venueId) => setDay({
                ...day, venueId, location: venueId ? "outdoor" : day.location,
              })} />
              {day.venueId && <p className="my-3 text-sm">{dictionary.venues.planningWarning}</p>}
              <p className="my-3 text-sm">{de
                ? "Nur Änderungen für heute eintragen. Leer übernimmt den bisherigen Bestand. 0 bedeutet nicht verfügbar. Vorhandene Grenzen bleiben bestehen."
                : "Only enter changes for today. Leave blank to keep previous stock. Zero means unavailable. Existing limits still apply."}</p>
              <EquipmentAvailabilityPicker options={inventory}
                value={Object.fromEntries(Object.entries(day.quantities).map(([id, count]) => [id, String(count)]))}
                onChange={(id, value) => {
                  const quantities = { ...day.quantities };
                  if (value === "") delete quantities[id];
                  else quantities[id] = Number(value);
                  setDay({ ...day, quantities });
                }} />
            </div>
          </Disclosure>
        </fieldset>
        {changed && <button className={buttonClass("primary", "px-4 sm:col-span-2")} type="submit" disabled={busy}>
          {de ? "Vorgaben erneut prüfen" : "Check updated settings"}
        </button>}
      </form>}
      {preview && !changed && <div className="space-y-3 text-sm">
        <p className="font-black">{preview.group.name || dictionary.planningAge[preview.group.audience]} · {preview.group.minAge}+ · {preview.group.participantCount} {de ? "Personen" : "participants"} · {preview.total} min</p>
        <p>{de ? "Bisherige Personenzahl" : "Previous headcount"} · {preview.previousCounts.map((count) => count ?? "–").join(" / ")} · {preview.venueId ? dictionary.venues.names[preview.venueId] : locations[preview.location]}</p>
        {preview.fallback && <Alert tone="warning">{de ? "Gruppendaten fehlen. Die Prüfung verwendet Ersatzwerte. Vor der Übernahme abgleichen." : "Missing group data. Verify the assumed values before continuing."}</Alert>}
        <ol className="max-h-60 divide-y divide-[var(--border)] overflow-y-auto" tabIndex={0} aria-label={de ? "Stationen" : "Stations"}>
          {preview.rows.map((row, i) => <li className="break-words py-2" key={i}>
            <strong>{row.name}</strong> · {row.durationMinutes} min · {de ? "Plätze" : "Places"} {row.capacity}
            {row.equipment.length > 0 && " · " + row.equipment.join(", ")}
            {row.supervision === "direct" && (de ? " · Direkte Aufsicht" : " · Direct supervision")}
          </li>)}
        </ol>
        {preview.notices.map((message, index) => <Alert key={index} tone="warning">{message}</Alert>)}
        <p>{de ? "Gruppe, Material, Aufsicht und freie Wege vor der Übernahme bestätigen." : "Confirm group, equipment, supervision and open routes before continuing."}</p>
        <button type="button" disabled={busy} onClick={() => review(preview.revision)} className={buttonClass("primary","px-4")}>
          {de ? "Bestätigen und speichern" : "Confirm and save"}
        </button>
      </div>}
      <Link className={buttonClass("secondary","mt-3 px-4")} href={`/training/builder?source=${id}`}>{de ? "Im Builder anpassen" : "Adjust in builder"}</Link>
    </Dialog>}
  </div>;
}
