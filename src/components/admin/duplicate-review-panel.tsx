"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { FieldGrid } from "@/components/ui/editor";
import { useState } from "react";
import { Dialog } from "../ui/dialog";
import { ImageLightbox } from "../ui/image-lightbox";
import { ConfirmPopoverForm } from "../ui/confirm-popover-form";
import { buttonClass } from "../ui/form";

interface DuplicateReviewTask {
  readonly id: string;
  readonly leftExerciseId: string;
  readonly rightExerciseId: string;
  readonly leftName: string;
  readonly rightName: string;
  readonly score: number;
  readonly classification: "same" | "new" | "probable_duplicate" | "conflict";
  readonly reasons: readonly string[];
}

interface DuplicateComparisonRecord {
  readonly id: string;
  readonly name: string;
  readonly summary: string;
  readonly category: string;
  readonly phase: string;
  readonly riskLevel: string;
  readonly minAge: number | null;
  readonly equipment: readonly string[];
  readonly bodyRegions: readonly string[];
  readonly purpose: string;
  readonly setup: string;
  readonly safetyNotes: string;
  readonly imageUrl: string | null;
}

interface DuplicateReviewPanelProps {
  readonly page: number;
  readonly tasks: readonly DuplicateReviewTask[];
  readonly comparisonRecords: Readonly<Record<string, DuplicateComparisonRecord>>;
  readonly resolveAction: (formData: FormData) => Promise<void>;
  readonly bulkAction: (formData: FormData) => Promise<void>;
}

export function DuplicateReviewPanel({ page, tasks, comparisonRecords, resolveAction, bulkAction }: DuplicateReviewPanelProps) {
  const ui = useScreenCopy();
  const [selected, setSelected] = useState<ReadonlySet<string>>(new Set());
  const [comparison, setComparison] = useState<DuplicateReviewTask | null>(null);

  function toggle(taskId: string) {
    setSelected((current) => {
      const next = new Set(current);
      if (next.has(taskId)) next.delete(taskId);
      else next.add(taskId);
      return next;
    });
  }

  function toggleAll() {
    setSelected((current) => current.size === tasks.length ? new Set() : new Set(tasks.map((task) => task.id)));
  }

  const selectedTasks = tasks.filter((task) => selected.has(task.id));

  return (
    <>
      {tasks.length > 0 ? (
        <div className="mt-4 flex flex-wrap items-center justify-between gap-3 ui-inset p-3">
          <label className="flex items-center gap-2 text-sm font-bold">
            <input checked={selected.size === tasks.length} onChange={toggleAll} type="checkbox" />
            {ui.t("Alle auf dieser Seite auswählen")}
          </label>
          <span className="text-xs font-semibold text-[var(--muted)]">{selected.size} {ui.t("ausgewählt")}</span>
          {selectedTasks.length > 0 ? (
            <ConfirmPopoverForm action={bulkAction} description={`Die ausgewählten ${selectedTasks.length} Dublettenentscheidungen werden gesammelt angewendet. Zusammenführungen archivieren einen Datensatz.`} title={ui.t("Dublettenentscheidungen anwenden?")} confirmLabel={ui.t("Entscheidungen anwenden")} triggerClassName={buttonClass("primary")} triggerLabel={ui.t("Ausführen")}>
              <input type="hidden" name="duplicates" value={page} />
              {selectedTasks.map((task) => <input key={task.id} name="selection" type="hidden" value={`${task.id}:${task.leftExerciseId}:${task.rightExerciseId}`} />)}
              <label className="sr-only" htmlFor="bulk-duplicate-decision">{ui.t("Aktion")}</label>
              <select className="ui-control min-h-9 text-xs font-bold" defaultValue="left" id="bulk-duplicate-decision" name="decision">
                <option value="left">{ui.t("Linke übernehmen")}</option>
                <option value="right">{ui.t("Rechte übernehmen")}</option>
                <option value="both">{ui.t("Beide behalten")}</option>
                <option value="ignored">{ui.t("Ignorieren")}</option>
              </select>
            </ConfirmPopoverForm>
          ) : null}
        </div>
      ) : null}
      <div className="mt-4 grid gap-3">
        {tasks.map((task) => (
          <article
            aria-pressed={selected.has(task.id)}
            className={`cursor-pointer rounded-xl border p-3 transition-colors ${selected.has(task.id) ? "border-[var(--control-strong)] bg-[var(--surface)]" : "border-[var(--border)] bg-[var(--surface-subtle)]"}`}
            key={task.id}
            onClick={(event) => { if (!(event.target instanceof HTMLElement) || !event.target.closest("button,input,form,a")) toggle(task.id); }}
            onKeyDown={(event) => { if ((event.key === "Enter" || event.key === " ") && event.target === event.currentTarget) { event.preventDefault(); toggle(task.id); } }}
            role="button"
            tabIndex={0}
          >
            <div className="flex items-start gap-3">
              <input aria-label={`${task.leftName} und ${task.rightName} auswählen`} checked={selected.has(task.id)} className="mt-1" onChange={() => toggle(task.id)} onClick={(event) => event.stopPropagation()} type="checkbox" />
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <button className={buttonClass("ghost", "h-auto justify-start px-0 text-left underline-offset-2 hover:underline")} onClick={() => setComparison(task)} type="button">{task.leftName} ↔ {task.rightName}</button>
                  <span className="flex flex-wrap items-center gap-2"><span className="rounded-full bg-[var(--surface)] px-2.5 py-1 text-xs font-black">{ui.label(classificationLabel(task.classification))}</span><span className="rounded-full bg-[var(--surface)] px-2.5 py-1 text-xs font-black">{task.reasons[0]?.startsWith("Outdoor · ") ? "Outdoor" : Math.round(task.score * 100) + " %"}</span></span>
                </div>
                <p className="mt-1 text-sm text-[var(--muted)]">{ui.locale === "en" && task.reasons[0]?.startsWith("Outdoor · ")
                  ? "Compare the movement, equipment and age limits before merging." : task.reasons.join(" · ")}</p>
                <button className={buttonClass("secondary", "mt-2 px-3 py-1.5 text-xs")} onClick={() => setComparison(task)} type="button">{ui.t("Side-by-Side vergleichen")}</button>
              </div>
            </div>
          </article>
        ))}
      </div>
      {comparison ? (
        <Dialog eyebrow={ui.t("Dublettenprüfung")} onClose={() => setComparison(null)} size="wide" title={ui.t("Side-by-Side-Vergleich")}>
            <FieldGrid>
              {[{ name: comparison.leftName, id: comparison.leftExerciseId, primary: true }, { name: comparison.rightName, id: comparison.rightExerciseId, primary: false }].map((side) => (
                <section className="ui-inset" key={side.id}>
                  {(() => {
                    const record = comparisonRecords[side.id];
                    return <>
                  <h4 className="text-lg font-black">{record?.name ?? side.name}</h4>
                  <p className="mt-1 break-all text-xs text-[var(--muted)]">ID: {side.id}</p>
                  {record?.imageUrl ? <ImageLightbox alt={`Vorschau: ${record.name}`} className="h-32 w-full object-contain" containerClassName="relative mt-3 overflow-hidden rounded-lg border border-[var(--border)] bg-[var(--surface-elevated)]" src={record.imageUrl} /> : <div className="mt-3 rounded-lg border border-dashed border-[var(--border)] p-3 text-xs text-[var(--muted)]">{ui.t("Kein verwendbares Bild hinterlegt.")}</div>}
                  {record ? (
                    <div className="mt-4 space-y-3 text-sm">
                      <p className="text-[var(--muted)]">{record.summary || ui.t("Keine Kurzbeschreibung hinterlegt.")}</p>
                      <dl className="grid grid-cols-2 gap-2 text-xs"><div><dt className="text-[var(--muted)]">{ui.t("Bereich")}</dt><dd className="font-bold">{record.category}</dd></div><div><dt className="text-[var(--muted)]">Phase</dt><dd className="font-bold">{record.phase}</dd></div><div><dt className="text-[var(--muted)]">{ui.t("Risiko")}</dt><dd className="font-bold">{record.riskLevel}</dd></div><div><dt className="text-[var(--muted)]">{ui.t("Mindestalter")}</dt><dd className="font-bold">{record.minAge == null ? "–" : `${record.minAge} Jahre`}</dd></div></dl>
                      <Info label="Equipment" value={record.equipment.join(" · ") || ui.t("Keines hinterlegt")} />
                      <Info label={ui.t("Körperregionen")} value={record.bodyRegions.join(" · ") || ui.t("Keine hinterlegt")} />
                      <Info label={ui.t("Zweck")} value={record.purpose || ui.t("Nicht hinterlegt")} />
                      <Info label="Setup" value={record.setup || ui.t("Nicht hinterlegt")} />
                      <Info label={ui.t("Sicherheit")} value={record.safetyNotes || ui.t("Nicht hinterlegt")} />
                    </div>
                  ) : <p className="mt-4 text-sm text-[var(--muted)]">{ui.t("Inhalte konnten nicht geladen werden.")}</p>}
                  <ConfirmPopoverForm action={resolveAction} description={`„${side.name}“ bleibt erhalten; der andere Datensatz wird bei einer Zusammenführung archiviert.`} title={`${side.name} behalten?`} confirmLabel={side.primary ? ui.t("Linke behalten") : ui.t("Rechte behalten")} triggerClassName={buttonClass(side.primary ? "primary" : "secondary")} triggerLabel={side.primary ? ui.t("Linke behalten") : ui.t("Rechte behalten")}>
                    <input type="hidden" name="duplicates" value={page} /><input name="taskId" type="hidden" value={comparison.id} />
                    <input name="keepExerciseId" type="hidden" value={side.id} />
                    <input name="leftExerciseId" type="hidden" value={comparison.leftExerciseId} />
                    <input name="rightExerciseId" type="hidden" value={comparison.rightExerciseId} />
                  </ConfirmPopoverForm>
                    </>;
                  })()}
                </section>
              ))}
            </FieldGrid>
            <ConfirmPopoverForm action={resolveAction} description={ui.t("Die beiden Übungen bleiben getrennt und der Treffer wird als keine Dublette markiert.")} title={ui.t("Treffer ignorieren?")} triggerLabel={ui.t("Keine Dublette – ignorieren")}>
              <input type="hidden" name="duplicates" value={page} /><input name="taskId" type="hidden" value={comparison.id} /><input name="keepExerciseId" type="hidden" value={comparison.leftExerciseId} /><input name="leftExerciseId" type="hidden" value={comparison.leftExerciseId} /><input name="rightExerciseId" type="hidden" value={comparison.rightExerciseId} /><input name="status" type="hidden" value="ignored" />
              <input name="resolutionDecision" type="hidden" value="not_duplicate" />
            </ConfirmPopoverForm>
            <div className="mt-2">
            <ConfirmPopoverForm action={resolveAction} description={ui.t("Beide Datensätze bleiben aktiv und der Treffer wird als echte Variante markiert.")} title={ui.t("Beide Übungen behalten?")} triggerLabel={ui.t("Beide behalten – echte Variante")} triggerClassName="ui-button ui-secondary">
              <input type="hidden" name="duplicates" value={page} /><input name="taskId" type="hidden" value={comparison.id} />
              <input name="keepExerciseId" type="hidden" value={comparison.leftExerciseId} />
              <input name="leftExerciseId" type="hidden" value={comparison.leftExerciseId} />
              <input name="rightExerciseId" type="hidden" value={comparison.rightExerciseId} />
              <input name="status" type="hidden" value="ignored" />
              <input name="resolutionDecision" type="hidden" value="keep_both" />
            </ConfirmPopoverForm>
            </div>
        </Dialog>
      ) : null}
    </>
  );
}

function classificationLabel(value: DuplicateReviewTask["classification"]): string {
  return value === "same" ? "Gleich" : value === "probable_duplicate" ? "Wahrscheinliche Dublette" : value === "conflict" ? "Konflikt" : "Neu";
}

function Info({ label, value }: { readonly label: string; readonly value: string }) {
  return <div><div className="text-[11px] font-black uppercase tracking-wide text-[var(--muted)]">{label}</div><p className="mt-0.5 leading-5">{value}</p></div>;
}
