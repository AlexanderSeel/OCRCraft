"use client";

import { useEffect, useState } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import { formControlClass } from "@/components/ui/form";
import type { ManualCatalog, ManualOption } from "@/domain/training/manual-plan";
import { TRAINING_PHASES } from "@/domain/training/model";
import { stationLoad } from "@/domain/training/validation";
import { fitsStock } from "@/domain/training/station-changes";
import { postManual } from "./manual-client";
import { normalizeTrainingDraftRequest, type NormalizedTrainingDraftRequest, type QuickCreateDraftClientInput } from "./quick-create-draft-client";

export function PlanningAvailability({ input }: { input: QuickCreateDraftClientInput }) {
  const request = normalizeTrainingDraftRequest(input);
  const body = JSON.stringify({ action: "availability", request });
  const [result, receive] = useState<{ body: string; profileGap?: boolean; options?: readonly ManualOption[] }>();
  const [attempt, retry] = useState(0);
  const de = useLocale().locale === "de";
  useEffect(() => {
    const controller = new AbortController();
    const timer = setTimeout(() => {
      void postManual<ManualCatalog>(body, "", controller.signal).then(({ options, profileGap }) => {
        if (!controller.signal.aborted) receive({ body, options, profileGap });
      }).catch(() => { if (!controller.signal.aborted) receive({ body }); });
    }, 350);
    return () => { clearTimeout(timer); controller.abort(); };
  }, [body, attempt]);
  if (result?.body !== body) return <p role="status">{de ? "Prüfe Katalog …" : "Checking catalog …"}</p>;
  if (!result.options) return <p role="status">{de ? "Auswahl nicht verfügbar. Eingaben prüfen." : "Selection unavailable. Check your settings."}{" "}
    <button className="underline" type="button" onClick={() => { receive(undefined); retry(attempt + 1); }}>{de ? "Erneut versuchen" : "Try again"}</button></p>;
  return <AvailableExercises request={request} options={result.options} profileGap={result.profileGap} />;
}

export function AvailableExercises({ request, options, stations, profileGap }: {
  request: NormalizedTrainingDraftRequest; options: readonly ManualOption[]; stations?: number; profileGap?: boolean;
}) {
  const { dictionary, locale } = useLocale();
  const de = locale === "de";
  const [open, toggle] = useState(false);
  const [onlyMatches, restrict] = useState(false);
  const [query, search] = useState("");
  const count = stations ?? Math.min(...request.mainPartExerciseCounts);
  const circuit = request.formats[0] === "circuit" && !request.formats.includes("partner") &&
    !request.formats.includes("team-competition") && !(request.organizationMode === "team" && request.formats.includes("relay"));
  const load = stationLoad(request, circuit ? Math.max(1, count) : 0);
  const available = options.filter((option) => fitsStock(option, request.availableEquipment));
  function setups(option: ManualOption) {
    const people = option.kind === "main" ? load.participantsAt({ format: circuit ? "circuit" : "free" }) : request.participantCount;
    return option.stationCapacity > 0 ? Math.ceil(people / option.stationCapacity) : Infinity;
  }
  const usable = available.filter((item) => setups(item) === 1);
  const ready = new Set(usable);
  const phases = TRAINING_PHASES.map((kind) => ({ kind, items: usable.filter((item) => item.kind === kind) }));
  const guidance = de ? "Je ein Aufbau. Gemeinsamen Materialbedarf, Laufwege und Aufsicht im Entwurf prüfen."
    : "One setup each. Check shared equipment, routes and supervision in the draft.";
  return <>
  {profileGap && <p role="status" className="my-2 text-sm font-bold text-[var(--warning)]">{de
    ? "Schutzprofil deckt die Altersgruppe nicht vollständig ab. Alter und Aufsicht prüfen."
    : "Safety profile does not cover the full group. Check ages and supervision."}</p>}
  <details className="ui-inset my-3 text-sm" onToggle={(event) => toggle(event.currentTarget.open)}>
    <summary className="cursor-pointer font-bold">{de ? "Passend für Gruppe und Bestand · ein Aufbau" : "Group and stock matches · one setup"}
      <span className="mt-1 flex flex-wrap gap-x-4 gap-y-1 font-normal">
        {phases.map(({ kind, items }) => <span key={kind}>{dictionary.trainingOverview[kind]} <strong>{items.length}</strong></span>)}
      </span>
    </summary>
    {open && <div className="mt-3 grid gap-2">
      <p>{guidance}</p>
      {circuit && <p>{de ? "Hauptteil pro Station" : "Main part per station"} · {load.participantsAt({ format: "circuit" })} {de ? "Personen" : "people"}</p>}
      <p>{de ? "Bestand offen oder zu knapp" : "Stock unknown or insufficient"} · {options.length - available.length}
        {" · "}{de ? "Zu wenig Plätze" : "Insufficient capacity"} · {available.length - usable.length}</p>
      <label>{de ? "Übungen durchsuchen" : "Search exercises"}<input className={formControlClass} type="search" value={query} onChange={(event) => search(event.target.value)} /></label>
      <label className="flex items-center gap-2"><input type="checkbox" checked={onlyMatches} onChange={(event) => restrict(event.target.checked)} />
        {de ? "Nur Treffer mit einem Aufbau" : "Only single-setup matches"}</label>
      <div className="max-h-72 overflow-auto">
        {phases.map(({ kind }) => {
          const matches = (onlyMatches ? usable : options).filter((item) => item.kind === kind && item.name.toLowerCase().includes(query.trim().toLowerCase()))
            .sort((a, b) => Number(ready.has(b)) - Number(ready.has(a)) || setups(a) - setups(b));
          return <section key={kind}><h4 className="mt-2 font-bold">{dictionary.trainingOverview[kind]} · {matches.length}</h4>
            <ul>{matches.map((item) => <li key={item.exerciseId} className="border-b border-[var(--border)] py-2">
              {item.name} · {item.stationCapacity} {de ? "Plätze" : "places"} {item.materials?.join(", ")}
              {setups(item) > 1 && <strong className="block">{Number.isFinite(setups(item))
                ? setups(item) + (de ? " parallele Aufbauten erforderlich" : " parallel setups needed")
                : (de ? "Kapazität prüfen" : "Check capacity")}</strong>}
              {!fitsStock(item, request.availableEquipment) && <strong className="block">{de ? "Material prüfen" : "Check stock"}</strong>}
              {item.supervision !== "normal" && <strong> · {item.supervision === "direct" ? (de ? "Direkte Aufsicht" : "Direct supervision") :
                (de ? "Aufsicht prüfen" : "Check supervision")}</strong>}
            </li>)}</ul></section>;
        })}
      </div>
    </div>}
  </details>
  </>;
}
