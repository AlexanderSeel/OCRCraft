"use client";

import { trainingFormatLabel } from "@/components/training/format-labels";
import { useScreenCopy } from "@/components/i18n/locale-provider";

import { PhaseHeading } from "@/components/training/phase-heading";
import { useLocale } from "@/components/i18n/locale-provider";
import { TrainingValidationSummary } from "./training-validation-summary";
import type { TrainingDraft } from "@/domain/training/draft";
import type { MainPartProgramming, TrainingItem, TrainingPhase, TrainingPhaseKind } from "@/domain/training/model";
import { mainPartProgrammingLabel } from "@/server/training/main-part-programming";
import { StationGuidance } from "./station-guidance";
import { stationLoad } from "@/domain/training/validation";
import { analyzeMainPartProgramming } from "@/domain/training/programming-math";
import { buttonClass } from "@/components/ui/form";

export type DraftPreviewAlternativeMode = "easier" | "harder" | "equipment";

interface TrainingDraftPreviewProps {
  readonly draft: TrainingDraft;
  readonly saved: boolean;
  readonly onRegeneratePhase?: (phase: TrainingPhaseKind) => void;
  readonly regeneratingPhase?: TrainingPhaseKind | null;
  readonly onReplaceExercise?: (exerciseId: string, mode: DraftPreviewAlternativeMode) => void;
  readonly replacingExerciseId?: string | null;
}

interface MainPartBlock {
  readonly index: number;
  readonly title: string;
  readonly items: readonly TrainingItem[];
  readonly programming?: MainPartProgramming;
}

export function TrainingDraftPreview({
  draft,
  saved,
  onRegeneratePhase,
  regeneratingPhase = null,
  onReplaceExercise,
  replacingExerciseId = null,
}: TrainingDraftPreviewProps) {
  const ui = useScreenCopy();
  const { dictionary } = useLocale();
  const mainPartCount = Math.max(
    1,
    ...draft.session.phases
      .filter((phase) => phase.kind === "main")
      .flatMap((phase) => phase.items.map((item) => item.mainPartIndex ?? 1)),
  );
  const teamMode = draft.session.group.organizationMode === "team";
  const teamSize = teamMode ? Math.max(2, draft.session.group.teamSize ?? 2) : null;
  const teamCount = teamSize == null ? null : Math.ceil(draft.session.group.participantCount / teamSize);

  return (
    <div className="mt-6 space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <div className="text-xs font-bold uppercase tracking-[0.14em] text-[var(--muted)]">
            {saved ? dictionary.planningSave.saved : draft.source === "ai" ? dictionary.trainingCopy.aiLabel : dictionary.trainingCopy.localLabel}
          </div>
          <h4 className="mt-1 text-lg font-black">
            {draft.session.totalDurationMinutes} {ui.t("Minuten · Warm-up +")} {mainPartCount} {mainPartCount === 1 ? ui.t("Hauptteil") : ui.t("Hauptteile")} + Cooldown
          </h4>
          <p className="mt-1 text-xs leading-5 text-[var(--muted)]">
            {teamMode && teamSize != null
              ? `Teamorganisation · Zielgröße ${teamSize} · ca. ${teamCount} Teams bei ${draft.session.group.participantCount} Teilnehmenden`
              : `Individuell / freie Rotation · ${draft.session.group.participantCount} Teilnehmende`}
          </p>
        </div>

      </div>

      <TrainingValidationSummary issues={draft.validationIssues} warnings={draft.warnings} />

      <div className="grid gap-3 lg:grid-cols-3">
        {draft.session.phases.map((phase) => (
          <PhasePreview
            draft={draft}
            key={phase.id}
            onRegeneratePhase={onRegeneratePhase}
            onReplaceExercise={onReplaceExercise}
            phase={phase}
            regeneratingPhase={regeneratingPhase}
            replacingExerciseId={replacingExerciseId}
          />
        ))}
      </div>

      {!saved ? <p className="text-xs leading-5 text-[var(--muted)]">{dictionary.trainingCopy.review}</p> : null}
    </div>
  );
}

function PhasePreview({
  draft,
  phase,
  onRegeneratePhase,
  regeneratingPhase,
  onReplaceExercise,
  replacingExerciseId,
}: {
  readonly draft: TrainingDraft;
  readonly phase: TrainingPhase;
  readonly onRegeneratePhase?: (phase: TrainingPhaseKind) => void;
  readonly regeneratingPhase: TrainingPhaseKind | null;
  readonly onReplaceExercise?: (exerciseId: string, mode: DraftPreviewAlternativeMode) => void;
  readonly replacingExerciseId: string | null;
}) {
  const ui = useScreenCopy();
  const mainBlocks = phase.kind === "main" ? groupMainParts(phase.items) : [];

  return (
    <section className="ui-inset">
      <PhaseHeading as="h5" kind={phase.kind} title={phase.title}
        duration={phase.items.reduce((sum, item) => sum + item.durationMinutes, 0) + " Min." +
          (phase.kind === "main" && mainBlocks.length > 1 ? " · " + mainBlocks.length + " Blöcke" : "")}
        actions={onRegeneratePhase ? (
          <button
            className={buttonClass("secondary", "min-h-9 px-2.5 py-1.5 text-[11px] disabled:cursor-not-allowed disabled:opacity-50")}
            disabled={regeneratingPhase != null || replacingExerciseId != null}
            onClick={() => onRegeneratePhase(phase.kind)}
            type="button"
          >
            {regeneratingPhase === phase.kind ? ui.t("Plane …") : ui.t("Neu planen")}
          </button>
        ) : null} />

      {phase.kind === "main" ? (
        <div className="mt-3 space-y-3">
          {mainBlocks.map((block) => {
            const analysis = block.programming
              ? analyzeMainPartProgramming(
                  block.programming,
                  block.items.reduce((sum, item) => sum + item.durationMinutes * 60, 0),
                  block.items.length, ui.locale,
                )
              : null;
            return (
            <div className="ui-tile p-3" key={block.index}>
              <div className="flex items-center justify-between gap-2 border-b border-[var(--border)] pb-2">
                <span className="text-xs font-black uppercase tracking-[0.08em]">{block.title}</span>
                <span className="text-[11px] font-bold text-[var(--muted)]">
                  {block.items.reduce((sum, item) => sum + item.durationMinutes, 0)} {ui.t("Min. ·")} {block.items.length} {ui.t("Übungen")}
                </span>
              </div>
              {block.programming && (block.programming.mode !== "standard" || block.programming.partnerMode) ? (
                <div className="mt-2 rounded-lg border border-[var(--accent-strong)] bg-[var(--accent-soft)] px-3 py-2 text-xs">
                  <div className="font-black">{ui.label(mainPartProgrammingLabel(block.programming, ui.locale))}</div>
                  {analysis?.summary ? <div className="mt-1 font-semibold opacity-80">{analysis.summary}</div> : null}
                </div>
              ) : null}
              <ol className="mt-2 space-y-2">
                {block.items.map((item) => (
                  <TrainingItemPreview
                    blockItems={block.items}
                    draft={draft}
                    item={item}
                    key={item.id}
                    onReplaceExercise={onReplaceExercise}
                    regeneratingPhase={regeneratingPhase}
                    replacingExerciseId={replacingExerciseId}
                  />
                ))}
              </ol>
            </div>
            );
          })}
        </div>
      ) : (
        <ol className="mt-3 space-y-2">
          {phase.items.map((item) => (
            <TrainingItemPreview
              blockItems={phase.items}
              draft={draft}
              item={item}
              key={item.id}
              onReplaceExercise={onReplaceExercise}
              regeneratingPhase={regeneratingPhase}
              replacingExerciseId={replacingExerciseId}
            />
          ))}
        </ol>
      )}
    </section>
  );
}

function TrainingItemPreview({
  draft,
  item,
  blockItems,
  onReplaceExercise,
  replacingExerciseId,
  regeneratingPhase,
}: {
  readonly draft: TrainingDraft;
  readonly item: TrainingItem;
  readonly blockItems: readonly TrainingItem[];
  readonly onReplaceExercise?: (exerciseId: string, mode: DraftPreviewAlternativeMode) => void;
  readonly replacingExerciseId: string | null;
  readonly regeneratingPhase: TrainingPhaseKind | null;
}) {
  const ui = useScreenCopy();
  const circuitCount = blockItems.filter((candidate) => candidate.format === "circuit").length;
  const participantsAtExercise = stationLoad(draft.session.group, circuitCount).participantsAt(item);
  const capacityExceeded = item.exercise.stationCapacity != null
    && item.exercise.stationCapacity > 0
    && participantsAtExercise > item.exercise.stationCapacity;
  const replacing = replacingExerciseId === item.exercise.id;

  return (
    <li
      className="ui-tile p-3"
      data-exercise-min-age={item.exercise.minimumAge ?? ""}
      data-exercise-name={item.exercise.name}
    >
      <div className="flex items-start justify-between gap-2">
        <span className="text-sm font-black">{item.exercise.name}</span>
        <span className="shrink-0 text-xs font-bold text-[var(--muted)]">{item.durationMinutes} {ui.t("Min.")}</span>
      </div>
      <div className="mt-1 text-xs text-[var(--muted)]">
        {ui.label(trainingFormatLabel(item.format ?? "free"))}
        {item.exercise.equipment.length ? ` · ${item.exercise.equipment.join(", ")}` : ""}
      </div>
      {item.exercise.stationCapacity != null && item.exercise.stationCapacity > 0 ? (
        <p
          className={`mt-2 rounded-lg px-2.5 py-1.5 text-xs font-semibold ${capacityExceeded
            ? "bg-[var(--warning-bg)] text-[var(--warning)]"
            : "bg-[var(--surface-subtle)] text-[var(--muted)]"
          }`}
          role={capacityExceeded ? "note" : undefined}
        >
          Max. {item.exercise.stationCapacity} {ui.t("gleichzeitig pro Station · geplant bis zu")} {participantsAtExercise}
          {capacityExceeded ? " · Rotation, parallele Stationen oder kleinere Teams einplanen" : ""}
        </p>
      ) : null}
      {item.levelLabel ? (
        <p className="mt-2 line-clamp-2 text-xs leading-5 text-[var(--muted)]">{item.levelLabel}</p>
      ) : null}
      <StationGuidance item={item} />
      {onReplaceExercise ? (
        <div className="mt-3 flex flex-wrap gap-1.5 border-t border-[var(--border)] pt-2">
          <span className="mr-1 self-center text-[10px] font-black uppercase tracking-[0.08em] text-[var(--muted)]">
            Alternative
          </span>
          {([
            ["easier", ui.t("Leichter")],
            ["harder", ui.t("Schwerer")],
            ["equipment", ui.t("Weniger Equipment")],
          ] as const).map(([mode, label]) => (
            <button
              className={buttonClass("secondary", "min-h-8 bg-[var(--surface-subtle)] px-2 py-1 text-[10px] disabled:cursor-not-allowed disabled:opacity-50")}
              disabled={replacingExerciseId != null || regeneratingPhase != null}
              key={mode}
              onClick={() => onReplaceExercise(item.exercise.id, mode)}
              type="button"
            >
              {replacing ? ui.t("Suche …") : label}
            </button>
          ))}
        </div>
      ) : null}
    </li>
  );
}

function groupMainParts(items: readonly TrainingItem[]): readonly MainPartBlock[] {
  const groups = new Map<number, TrainingItem[]>();
  const titles = new Map<number, string>();
  for (const item of items) {
    const index = Number.isInteger(item.mainPartIndex) && (item.mainPartIndex ?? 0) > 0
      ? item.mainPartIndex as number
      : 1;
    const entries = groups.get(index) ?? [];
    entries.push(item);
    groups.set(index, entries);
    if (!titles.has(index)) titles.set(index, item.mainPartTitle?.trim() || `Hauptteil ${index}`);
  }
  return [...groups.entries()]
    .sort(([left], [right]) => left - right)
    .map(([index, blockItems]) => ({
      index,
      title: titles.get(index) ?? `Hauptteil ${index}`,
      items: blockItems,
      programming: blockItems[0]?.programming,
    }));
}
