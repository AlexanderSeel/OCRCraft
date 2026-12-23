"use client";

import { useState } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass } from "@/components/ui/form";
import type { TrainingDraft } from "@/domain/training/draft";
import type { ManualOption } from "@/domain/training/manual-plan";
import type { StationChange } from "@/domain/training/station-changes";
import { normalizeTrainingDraftRequest, toDraftSelection, type QuickCreateDraftClientInput } from "./quick-create-draft-client";

const copy = {
  de: { review: "Stationswechsel prüfen", apply: "Änderungen übernehmen", cancel: "Abbrechen",
    busy: "Prüfe Alternativen …", none: "Kein passender Ersatz ohne Material. Gruppengröße oder Aufbau prüfen.",
    failed: "Prüfung fehlgeschlagen. Bitte erneut versuchen.", capacity: "Zu wenige Plätze", unavailable: "Nicht mehr in der Auswahl",
    stock: "Material fehlt oder ist ungeklärt", places: "Plätze", empty: "Ohne Material", normal: "Normale Aufsicht",
    increased: "Erhöhte Aufsicht", direct: "Direkte Aufsicht", unknown: "Ungeklärt", warnings: "Hinweise", errors: "Fehler",
    note: "Die Zeiten bleiben gleich. Prüfe Laufwege, Aufbau, Trainingsziel und Aufsicht vor Ort. Weitere Konflikte können bleiben." },
  en: { review: "Review station changes", apply: "Apply changes", cancel: "Cancel",
    busy: "Checking alternatives …", none: "No suitable equipment-free replacement. Check group size or setup.",
    failed: "Review failed. Please try again.", capacity: "Too few places", unavailable: "No longer in selection",
    stock: "Equipment missing or unconfirmed", places: "places", empty: "No equipment", normal: "Normal supervision",
    increased: "Increased supervision", direct: "Direct supervision", unknown: "Unknown", warnings: "Warnings", errors: "Errors",
    note: "Durations stay the same. Check routes, setup, training goal and supervision on site. Other conflicts may remain." },
};

function Comparison({ changes, close, apply, drafts }: {
  changes: readonly StationChange[]; close: () => void; apply: () => void; drafts?: readonly TrainingDraft[];
}) {
  const t = copy[useLocale().locale];
  function description(item: ManualOption) {
    return [item.stationCapacity + " " + t.places, item.materials?.join(", ") || item.equipment.join(", ") || t.empty,
      item.supervision ? t[item.supervision] : t.unknown].join(" · ");
  }
  return <Dialog title={t.review} onClose={close}>
    <p>{t.note}</p>
    <ul className="my-4 space-y-3">{changes.map(({ index, before, after, reason, minutes }) =>
      <li className="ui-inset text-sm" key={index}>
        <strong>{index + 1} · {minutes} min · {t[reason]}</strong>
        <p>{before.name} · {reason === "unavailable" ? t.unknown : description(before)}</p>
        <p>→ <strong>{after.name}</strong> · {description(after)}</p>
      </li>)}</ul>
    {drafts && <p className="mb-3">{(["error", "warning"] as const).map((severity) =>
      (severity === "error" ? t.errors : t.warnings) + " " + drafts.map((draft) =>
        draft.validationIssues.filter((issue) => issue.severity === severity).length).join(" → ")).join(" · ")}</p>}
    <div className="flex flex-wrap gap-2">
      <button type="button" className={buttonClass("primary", "px-4")} onClick={apply}>{t.apply}</button>
      <button type="button" className={buttonClass("secondary", "px-4")} onClick={close}>{t.cancel}</button>
    </div>
  </Dialog>;
}

export function ManualStationReview({ changes, apply }: { changes: readonly StationChange[]; apply: () => void }) {
  const [open, toggle] = useState(false);
  const t = copy[useLocale().locale];
  if (!changes.length) return null;
  return <>
    <button className={buttonClass("secondary", "px-3")} type="button" onClick={() => toggle(true)}>{t.review} ({changes.length})</button>
    {open && <Comparison changes={changes} close={() => toggle(false)} apply={() => { toggle(false); apply(); }} />}
  </>;
}

type Proposal = { changes: StationChange[]; draft: TrainingDraft };
export function DraftStationReview({ input, draft, apply, busy }: {
  input: QuickCreateDraftClientInput; draft: TrainingDraft; apply: (next: TrainingDraft) => void; busy: boolean;
}) {
  const t = copy[useLocale().locale];
  const [state, set] = useState<{ source: TrainingDraft; body: string; result: Proposal | "busy" | "none" | "failed" }>();
  if (!draft.validationIssues.some((issue) =>
    ["station-capacity", "equipment-conflict", "equipment-availability-unknown"].includes(issue.code))) return null;
  const reviewed = toDraftSelection(draft);
  const body = JSON.stringify({ request: normalizeTrainingDraftRequest(input), groupId: input.groupId, title: reviewed.title, reviewed });
  const result = state?.source === draft && state.body === body ? state.result : undefined;
  async function review() {
    set({ source: draft, body, result: "busy" });
    try {
      const response = await fetch("/api/training/draft/review?adjust=stations", {
        method: "POST", headers: { "content-type": "application/json" }, body,
      });
      if (!response.ok) throw new Error(t.failed);
      const proposal: Proposal = await response.json();
      set({ source: draft, body, result: proposal.changes.length ? proposal : "none" });
    } catch { set({ source: draft, body, result: "failed" }); }
  }
  return <div className="my-3">
    <button type="button" className={buttonClass("secondary", "px-3")} disabled={busy || result === "busy"} onClick={review}>{t.review}</button>
    {typeof result === "string" && <p role="status">{t[result]}</p>}
    {!busy && typeof result === "object" && <Comparison changes={result.changes} drafts={[draft, result.draft]}
      close={() => set(undefined)} apply={() => { set(undefined); apply(result.draft); }} />}
  </div>;
}
