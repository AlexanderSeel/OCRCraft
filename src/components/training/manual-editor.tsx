"use client";

import { suggestStationChanges } from "@/domain/training/station-changes";
import { ManualStationReview } from "./station-review";

import { AvailableExercises } from "./planning-availability";

import { postManual } from "./manual-client";
import { PhaseHeading } from "@/components/training/phase-heading";
import { useEffect, useState } from "react";
import Link from "@/components/navigation/app-link";
import { useLocale } from "@/components/i18n/locale-provider";
import { Alert } from "@/components/ui/feedback";
import { formControlClass, buttonClass } from "@/components/ui/form";
import { distributeTrainingMinutes, getTrainingPhaseBudgets, type TrainingDraft } from "@/domain/training/draft";
import { completePlan, fillEmptyPhases, limits, minutes, totalMinutes, type ManualCatalog, type ManualPlan } from "@/domain/training/manual-plan";
import { TRAINING_PHASES, type MainPartProgramming, type TrainingPhaseKind } from "@/domain/training/model";
import { manualCopy } from "@/i18n/manual";
import { StationReplacement } from "./station-replacement";
import { stationLoad } from "@/domain/training/validation";
import { MainPartProgrammingEditor } from "./main-part-programming-editor";
import { normalizeTrainingDraftRequest, type QuickCreateDraftClientInput } from "./quick-create-draft-client";

export interface ManualState {
  plan: ManualPlan;
  programming: MainPartProgramming;
  title: string;
}

export function useManualHistory(initial: ManualState, invalidate: () => void) {
  const [present, set] = useState(initial);
  const [past, setPast] = useState<ManualState[]>([]);
  const [future, setFuture] = useState<ManualState[]>([]);
  function update(value: ManualState) {
    setPast([...past.slice(-29), present]);
    set(value);
    setFuture([]);
    invalidate();
  }
  function reset(value: ManualState) {
    set(value);
    setPast([]);
    setFuture([]);
    invalidate();
  }
  function undo() {
    if (!past.length) return;
    setFuture([present, ...future]);
    set(past[past.length - 1]);
    setPast(past.slice(0, -1));
    invalidate();
  }
  function redo() {
    if (!future.length) return;
    setPast([...past, present]);
    set(future[0]);
    setFuture(future.slice(1));
    invalidate();
  }
  return { present, update, reset, undo, redo, canUndo: !!past.length, canRedo: !!future.length };
}

export function submitManual(input: QuickCreateDraftClientInput, state: ManualState, fallback: string, revision?: string, saveId?: string) {
  const request = normalizeTrainingDraftRequest({ ...input, mainPartProgramming: [state.programming] });
  return postManual<{ draft: TrainingDraft; revision: string; id?: string }>(
    JSON.stringify({ action: revision ? "save" : "review", request, plan: state.plan, title: state.title, revision, saveId }), fallback);
}

export function ManualEditor({ input, history, enabled, onReady }: {
  input: QuickCreateDraftClientInput;
  history: ReturnType<typeof useManualHistory>;
  enabled: boolean;
  onReady: (ready: boolean) => void;
}) {
  const { dictionary, locale } = useLocale();
  const copy = manualCopy[locale];
  const { present, update } = history;
  const { plan, title, programming } = present;
  const duration = input.durationMinutes;
  const budgets = getTrainingPhaseBudgets(duration);
  const [activity, filterActivity] = useState<"all" | "exercise" | "game" | "obstacle">("all");
  const [attempt, retry] = useState(0);
  const [query, search] = useState<Partial<Record<TrainingPhaseKind, string>>>({});
  const request = normalizeTrainingDraftRequest(input);
  const body = enabled ? JSON.stringify({ action: "options", request }) : "";
  const format = request.formats[0];
  const load = stationLoad(request, format === "circuit" ? plan.main.length : 0).participantsAt({ format });
  const [response, receive] = useState<{ body: string; data?: ManualCatalog; error?: string }>();
  const current = response?.body === body ? response : undefined;
  const [expanded, expand] = useState<Partial<Record<TrainingPhaseKind, boolean>>>({});
  const data = current?.data;
  const changes = data ? suggestStationChanges(plan.main.map((row) => ({ ...row, format })), data.options, request,
    request.availableEquipment, TRAINING_PHASES.flatMap((kind) => plan[kind].map((row) => row.exerciseId))) : [];
  function applyChanges() {
    const main = plan.main.map((row, index) => {
      const replacement = changes.find((entry) => entry.index === index)?.after;
      return replacement ? { ...row, exerciseId: replacement.exerciseId, name: replacement.name } : row;
    });
    update({ ...present, plan: { ...plan, main } });
  }
  useEffect(() => {
    if (!body) return;
    const controller = new AbortController();
    const timer = setTimeout(() => {
      void postManual<ManualCatalog>(body, copy.failed, controller.signal).then((data) => {
        if (!controller.signal.aborted) receive({ body, data });
      }).catch((error: unknown) => {
        if (!controller.signal.aborted) receive({ body, error: error instanceof Error ? error.message : copy.failed });
      });
    }, 240);
    return () => { clearTimeout(timer); controller.abort(); };
  }, [body, attempt, copy.failed]);
  const available = (kind: TrainingPhaseKind, id: string) => data?.options.find((o) => o.kind === kind && o.exerciseId === id);
  const ready = !!data && !!title.trim() && completePlan(plan, duration) &&
    TRAINING_PHASES.every((kind) => plan[kind].every((item) => available(kind, item.exerciseId)));
  useEffect(() => { onReady(ready); }, [ready, onReady]);
  const filled = data && fillEmptyPhases(plan, data.suggestions, duration);
  function change(kind: TrainingPhaseKind, rows: ManualPlan["main"]) {
    update({ ...present, plan: { ...plan, [kind]: rows } });
  }
  function balance() {
    const next = { ...plan };
    for (const kind of TRAINING_PHASES) {
      const times = distributeTrainingMinutes(budgets[kind], plan[kind].length);
      next[kind] = plan[kind].map((item, index) => ({ ...item, durationMinutes: times[index] }));
    }
    update({ ...present, plan: next });
  }
  const secondary = buttonClass("secondary", "px-3 disabled:opacity-50");
  return <section className="mt-6 space-y-4" aria-label={copy.name} onKeyDown={(event) => {
    if ((!event.metaKey && !event.ctrlKey) || (event.target as HTMLElement).matches("input,textarea,select")) return;
    const key = event.key.toLowerCase();
    if (key !== "z" && key !== "y") return;
    event.preventDefault();
    if (event.shiftKey || key === "y") history.redo();
    else history.undo();
  }}>
    <label className="ui-field">{copy.title}
      <input className={formControlClass} maxLength={120} value={title} onChange={(e) => update({ ...present, title: e.target.value })} />
    </label>
    <div className="flex flex-wrap gap-2">
      <button type="button" className={secondary} disabled={!history.canUndo} onClick={history.undo}>{copy.undo}</button>
      <button type="button" className={secondary} disabled={!history.canRedo} onClick={history.redo}>{copy.redo}</button>
      <button type="button" className={secondary} disabled={!filled} onClick={() => filled && update({ ...present, plan: filled })}>{copy.fill}</button>
      <button type="button" className={secondary} disabled={TRAINING_PHASES.some((kind) => !plan[kind].length || plan[kind].length > budgets[kind])} onClick={balance}>{copy.balance}</button>
    </div>
    {data && <AvailableExercises request={request} options={data.options} profileGap={data.profileGap} stations={plan.main.length} />}
    <ManualStationReview changes={changes} apply={applyChanges} />
    {body && !current ? <p role="status">{copy.loading}</p> : null}
    {current?.error ? <Alert tone="danger">{current.error} <button type="button" className={secondary} onClick={() => { receive(undefined); retry(attempt + 1); }}>{copy.retry}</button></Alert> : null}
    {TRAINING_PHASES.map((kind) => {
      const label = dictionary.trainingOverview[kind];
      const rows = plan[kind];
      const term = query[kind] ?? "";
      const matches = data?.options.filter((option) => option.kind === kind && !rows.some((row) => row.exerciseId === option.exerciseId)
        && (kind !== "main" || activity === "all" || (option.activity ?? "exercise") === activity)
        && [option.name, ...option.equipment].join(" ").toLowerCase().includes(term.trim().toLowerCase()));
      function move(index: number, offset: number) {
        const next = [...rows];
        next.splice(index + offset, 0, ...next.splice(index, 1));
        change(kind, next);
      }
      return <section aria-label={label} key={kind} className="ui-tile p-3 sm:p-4">
        <PhaseHeading as="h3" kind={kind} title={label}
          duration={<>{minutes(rows)} min · {copy.target} {budgets[kind]} min</>} />
        <ol>{rows.map((row, i) => {
          const option = available(kind, row.exerciseId);
          const name = option?.name ?? row.name;
          return <li key={row.exerciseId} className="mt-3 flex flex-wrap items-center gap-2 border-t border-[var(--border)] pt-3">
            <div className="min-w-0 flex-auto basis-48 break-words text-sm font-bold">{i + 1}. {name}
              {data && !option ? <Alert tone="danger">{copy.stale}</Alert> : null}
            </div>
            <label className="flex items-center gap-1 text-sm">
              <input aria-label={name + " (min)"} className={formControlClass + " max-w-20"} type="number" min={1} max={180}
                value={row.durationMinutes} onChange={(e) => change(kind, rows.map((r, j) => i === j
                  ? { ...r, durationMinutes: Math.max(1, Math.min(180, Math.round(Number(e.target.value)))) } : r))} /> min
            </label>
            <div className="flex flex-wrap gap-1">
              {data && kind === "main" && <StationReplacement name={name} current={option} minutes={row.durationMinutes}
                load={load} options={data.options} selected={rows.map((entry) => entry.exerciseId)}
                onReplace={(replacement) => change(kind, rows.map((item, index) => index === i
                  ? { ...item, exerciseId: replacement.exerciseId, name: replacement.name } : item))} />}
              <button type="button" className={secondary} aria-label={copy.up + " · " + name} disabled={!i} onClick={() => move(i, -1)}>↑</button>
              <button type="button" className={secondary} aria-label={copy.down + " · " + name} disabled={i === rows.length - 1} onClick={() => move(i, 1)}>↓</button>
              <button type="button" className={secondary} aria-label={copy.remove + " · " + name} onClick={() => change(kind, rows.filter((_, j) => i !== j))}>{copy.remove}</button>
            </div>
          </li>;
        })}</ol>
        {rows.length < limits[kind] ? <details className="mt-3" onToggle={(event) => {
            const open = event.currentTarget.open;
            expand((previous) => ({ ...previous, [kind]: open }));
          }}>
          <summary className="cursor-pointer py-2 text-sm font-black">+ {copy.search}</summary>
          {kind === "main" && <div className="mb-2 flex flex-wrap gap-1">
            {(["all", "exercise", "game", "obstacle"] as const).map((value) => <button key={value} type="button"
              aria-pressed={activity === value} onClick={() => filterActivity(value)}
              className={buttonClass(activity === value ? "primary" : "secondary", "px-3")}>
              {copy[value]}
            </button>)}
          </div>}
          <input className={formControlClass} type="search" aria-label={copy.search + " · " + label}
            value={term} onChange={(e) => search({ ...query, [kind]: e.target.value })} />
          <div className="mt-2 grid max-h-60 gap-1 overflow-y-auto p-1">
            {expanded[kind] && matches?.map((option) => <button key={option.exerciseId} type="button" className={secondary + " flex-wrap justify-between text-left"}
              onClick={() => change(kind, [...rows, { exerciseId: option.exerciseId, name: option.name,
                durationMinutes: Math.max(1, budgets[kind] - minutes(rows)) }])}>
              <span>{copy.add} · {option.name}</span>
              <span className="text-xs font-normal">{[...option.equipment, copy.capacity + " " + option.stationCapacity].join(" · ")}</span>
            </button>)}
            {matches?.length === 0 ? <p role="status">{copy.empty}</p> : null}
          </div>
          {kind === "main" && <Link className={buttonClass("ghost", "mt-2 px-2 text-sm")} href="/exercises?review=mixed6">{copy.review6}</Link>}
        </details> : <p className="mt-2 text-sm">{copy.limit}</p>}
        {kind === "main" ? <div className="mt-3">
          <MainPartProgrammingEditor index={0} partnerWorkout={input.formats.includes("partner")} value={programming}
            onChange={(value) => update({ ...present, programming: value })} />
          <p className="mt-1 text-sm text-[var(--muted)]">{copy.breaks}</p>
        </div> : null}
      </section>;
    })}
    <div role="status" className="text-right">
      <strong>{copy.total} · {totalMinutes(plan)} / {duration} min</strong>
      {!completePlan(plan, duration) ? <p className="text-sm text-[var(--muted)]">{copy.incomplete}</p> : null}
    </div>
  </section>;
}
