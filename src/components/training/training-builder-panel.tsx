"use client";

import { DraftStationReview } from "./station-review";

import { PlanningAvailability } from "./planning-availability";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { SectionTitle } from "@/components/ui/workspace";

import { PlanningSizeFields, validPlanningSize, PlanningCountField as NumberField } from "./planning-size-fields";

import { PlanningTransfer, equipmentFields, type GroupProfile } from "./planning-transfer";

import { SourceList } from "./builder-sources";
import { PlanningSaveButton } from "./planning-save-button";
import { SavedTrainingNotice } from "./saved-training-notice";
import { PlanningGroupFields } from "./planning-age-field";
import { ClubVenuePicker } from "./club-venue-picker";
import type { ClubVenueId } from "@/domain/training/club-venues";

import { PlanningEligibilityNotice } from "./planning-eligibility-notice";

import { usePlanningRecovery } from "./use-planning-recovery";
import { PlanningRecoveryNotice } from "./planning-recovery-notice";
import { builderRecoverySchema, builderRecoveryKey } from "./builder-recovery";


import Link from "@/components/navigation/app-link";
import { useMemo, useState } from "react";
import type { TrainingDraft } from "@/domain/training/draft";
import { CompetitionStylePicker } from "./competition-style-picker";
import { getTeamCompetitionStyle } from "@/domain/training/team-competition-catalog";
import {
  exerciseTrainingGoalLabels,
  exerciseTrainingGoals,
  exerciseTypeLabels,
  exerciseTypes,
} from "@/domain/exercise/classification";
import {
  TRAINING_FORMATS,
  type MainPartProgramming,
  type TrainingPhaseKind,
} from "@/domain/training/model";
import { BodyFocusSelector } from "./body-focus-selector";
import {
  EquipmentAvailabilityPicker,
  type EquipmentAvailabilityOption,
} from "./equipment-availability-picker";
import {
  ExerciseAutocompletePicker,
  type SelectedExerciseReference,
} from "./exercise-autocomplete-picker";
import { MainPartProgrammingEditor } from "./main-part-programming-editor";
import { formatLabels } from "./format-labels";
import { EditorSection } from "@/components/ui/editor";
import { Disclosure } from "@/components/ui/disclosure";
import { Choice } from "@/components/ui/choice";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { useLocale } from "@/components/i18n/locale-provider";
import { useToast } from "@/components/ui/toast";
import { ObstacleAvailabilityPicker } from "./obstacle-availability-picker";
import type { TrainingObstacleOption } from "@/server/training/training-draft-catalog-core";
import {
  allowedFocusRegions,
  canSaveDraft,
  formatAgeRange,
  hasPlanningAge,
  planningDefaults,
  persistTrainingDraft,
  regenerateTrainingDraftPhase,
  replaceTrainingDraftExercise,
  requestTrainingDraft,
  type DraftAlternativeMode,
  type QuickCreateBuilderMode,
  type QuickCreateDraftClientInput,
} from "./quick-create-draft-client";
import { TrainingDraftPreview } from "./training-draft-preview";

export interface TrainingBuilderInitialState {
  readonly sourceTrainingId: string;
  readonly sourceTitle: string;
  readonly competitionStyleKey?: string;
  readonly groupId?: string;
  readonly builderMode: QuickCreateBuilderMode;
  readonly audience: string;
  readonly minAge?: number;
  readonly maxAge?: number;
  readonly participantCount: number;
  readonly durationMinutes: number;
  readonly goals: readonly string[];
  readonly bodyRegions: readonly string[];
  readonly avoidBodyRegions: readonly string[];
  readonly exerciseTypes: readonly string[];
  readonly formats: readonly string[];
  readonly location: string;
  readonly venueId?: ClubVenueId;
  readonly intensity: string;
  readonly warmupExerciseCount?: number;
  readonly mainExerciseCount?: number;
  readonly mainPartExerciseCounts?: readonly number[];
  readonly mainPartProgramming?: readonly MainPartProgramming[];
  readonly cooldownExerciseCount?: number;
  readonly mainPartCount?: number;
  readonly organizationMode?: "solo" | "team";
  readonly teamSize?: number;
  readonly groupSplitCount?: number;
  readonly sourceTrainingIds?: readonly string[];
  readonly preferredExercises: readonly SelectedExerciseReference[];
  readonly availableEquipment: readonly {
    readonly equipmentId: string;
    readonly quantityAvailable: number;
  }[];
  readonly availableObstacleExerciseIds?: readonly string[];
}

interface TrainingBuilderPanelProps {
  readonly groups?: readonly GroupProfile[];
  readonly equipmentOptions: readonly EquipmentAvailabilityOption[];
  readonly obstacleOptions?: readonly TrainingObstacleOption[];
  readonly initialState?: TrainingBuilderInitialState;
  readonly initialBuilderMode?: QuickCreateBuilderMode;
}

function toggle(values: readonly string[], value: string): string[] {
  return values.includes(value) ? values.filter((entry) => entry !== value) : [...values, value];
}

function clampInteger(value: number, min: number, max: number): number {
  if (!Number.isFinite(value)) return min;
  return Math.max(min, Math.min(max, Math.trunc(value)));
}

function initialMainPartCounts(initialState?: TrainingBuilderInitialState): readonly number[] {
  const count = clampInteger(initialState?.mainPartCount ?? 1, 1, 4);
  const fallback = clampInteger(initialState?.mainExerciseCount ?? 4, 1, 8);
  if (initialState?.mainPartExerciseCounts?.length === count) {
    return initialState.mainPartExerciseCounts.map((value) => clampInteger(value, 1, 8));
  }
  return Array.from({ length: count }, () => fallback);
}

function initialMainPartProgramming(initialState?: TrainingBuilderInitialState): readonly MainPartProgramming[] {
  const count = clampInteger(initialState?.mainPartCount ?? 1, 1, 4);
  if (initialState?.mainPartProgramming?.length === count) return initialState.mainPartProgramming;
  return Array.from({ length: count }, () => ({ mode: "standard" as const }));
}

export function TrainingBuilderPanel({
  equipmentOptions,
  obstacleOptions = [],
  groups = [],
  initialState,
  initialBuilderMode = "local",
}: TrainingBuilderPanelProps) {
  const ui = useScreenCopy();
  const { dictionary, locale } = useLocale();
  const { pushToast, updateToast } = useToast();
  const [builderMode, setBuilderMode] = useState<QuickCreateBuilderMode>(initialState?.builderMode ?? initialBuilderMode);
  const [groupId, setGroupId] = useState(initialState?.groupId);
  const [audience, setAudience] = useState(initialState?.audience ?? planningDefaults.audience);
  const [ageRange, setAgeRange] = useState(
    initialState ? formatAgeRange(initialState.minAge, initialState.maxAge) : planningDefaults.ageRange,
  );
  const [participants, setParticipants] = useState(initialState?.participantCount ?? planningDefaults.participants);
  const [duration, setDuration] = useState(initialState?.durationMinutes ?? planningDefaults.duration);
  const [goals, setGoals] = useState<readonly string[]>(initialState?.goals ?? ["OCR-Technik", "Kraftausdauer"]);
  const [bodyRegions, setBodyRegions] = useState<readonly string[]>(initialState?.bodyRegions ?? ["forearms-grip", "core"]);
  const [avoidBodyRegions, setAvoidBodyRegions] = useState<readonly string[]>(initialState?.avoidBodyRegions ?? []);
  const [selectedTypes, setSelectedTypes] = useState<readonly string[]>(initialState?.exerciseTypes ?? ["skill", "strength"]);
  const [sourceTrainingIds, setSourceTrainingIds] = useState<readonly string[]>(initialState?.sourceTrainingIds ?? []);
  const [preferredExercises, setPreferredExercises] = useState<readonly SelectedExerciseReference[]>(initialState?.preferredExercises ?? []);
  const [formats, setFormats] = useState<readonly string[]>(initialState?.formats ?? ["circuit"]);
  const [competitionStyleKey, setCompetitionStyleKey] = useState(initialState?.competitionStyleKey ?? "");
  const [venueId, setVenueId] = useState<ClubVenueId | undefined>(initialState?.venueId);
  const [location, setLocation] = useState(initialState?.location ?? "mixed");
  const [intensity, setIntensity] = useState(initialState?.intensity ?? "balanced");
  const [warmupExerciseCount, setWarmupExerciseCount] = useState(initialState?.warmupExerciseCount ?? 2);
  const [mainPartExerciseCounts, setMainPartExerciseCounts] = useState<readonly number[]>(() => initialMainPartCounts(initialState));
  const [mainPartProgramming, setMainPartProgramming] = useState<readonly MainPartProgramming[]>(() => initialMainPartProgramming(initialState));
  const [cooldownExerciseCount, setCooldownExerciseCount] = useState(initialState?.cooldownExerciseCount ?? 2);
  const [mainPartCount, setMainPartCountState] = useState(initialState?.mainPartCount ?? 1);
  const [organizationMode, setOrganizationMode] = useState<"solo" | "team">(initialState?.organizationMode ?? "solo");
  const [teamSize, setTeamSize] = useState(initialState?.teamSize ?? 4);
  const [groupSplitCount, setGroupSplitCount] = useState<number | undefined>(initialState?.groupSplitCount);
  const [availableEquipment, setAvailableEquipment] = useState<Readonly<Record<string, string>>>(() =>
    initialState
      ? Object.fromEntries(initialState.availableEquipment.map((item) => [item.equipmentId, String(item.quantityAvailable)]))
      : Object.fromEntries(equipmentOptions.flatMap((option) =>
          option.quantityAvailable == null ? [] : [[option.id, String(option.quantityAvailable)]]
        )),
  );
  const [obstacleInventoryDeclared, setObstacleInventoryDeclared] = useState(initialState?.availableObstacleExerciseIds != null);
  const [availableObstacleExerciseIds, setAvailableObstacleExerciseIds] = useState<readonly string[]>(() =>
    initialState?.availableObstacleExerciseIds ?? obstacleOptions.map((option) => option.id),
  );
  const [draft, setDraft] = useState<TrainingDraft | null>(null);
  const [undoDrafts, setUndoDrafts] = useState<readonly TrainingDraft[]>([]);
  const [redoDrafts, setRedoDrafts] = useState<readonly TrainingDraft[]>([]);
  const [title, setTitle] = useState(initialState ? `${initialState.sourceTitle} – angepasst` : "");
  const [error, setError] = useState<string | null>(null);
  const [savedId, setSavedId] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [pending, setPending] = useState(false);
  const [regeneratingPhase, setRegeneratingPhase] = useState<TrainingPhaseKind | null>(null);
  const [replacingExerciseId, setReplacingExerciseId] = useState<string | null>(null);


  const recovery = usePlanningRecovery(builderRecoveryKey(initialState?.sourceTrainingId, initialState?.builderMode ?? initialBuilderMode), builderRecoverySchema, { groupId, builderMode, audience, ageRange, participants, duration, goals, bodyRegions, avoidBodyRegions, selectedTypes, sourceTrainingIds, preferredExercises, formats, competitionStyleKey, location, venueId, intensity, warmupExerciseCount, mainPartExerciseCounts, mainPartProgramming, cooldownExerciseCount, mainPartCount, organizationMode, teamSize, groupSplitCount, availableEquipment, obstacleInventoryDeclared, availableObstacleExerciseIds, title }, (restored) => {
    setBuilderMode(restored.builderMode);
    setGroupId(restored.groupId ?? initialState?.groupId);
    setAudience(restored.audience);
    setAgeRange(restored.ageRange);
    setParticipants(restored.participants);
    setDuration(restored.duration);
    setGoals(restored.goals);
    setBodyRegions(restored.bodyRegions);
    setAvoidBodyRegions(restored.avoidBodyRegions);
    setSelectedTypes(restored.selectedTypes);
    setSourceTrainingIds(restored.sourceTrainingIds);
    setPreferredExercises(restored.preferredExercises);
    setFormats(restored.formats);
    setCompetitionStyleKey(restored.competitionStyleKey);
    setLocation(restored.venueId ? "outdoor" : restored.location);
    setVenueId(restored.venueId);
    setIntensity(restored.intensity);
    setWarmupExerciseCount(restored.warmupExerciseCount);
    setMainPartExerciseCounts(restored.mainPartExerciseCounts);
    setMainPartProgramming(restored.mainPartProgramming);
    setCooldownExerciseCount(restored.cooldownExerciseCount);
    setMainPartCountState(restored.mainPartCount);
    setOrganizationMode(restored.organizationMode);
    setTeamSize(restored.teamSize);
    setGroupSplitCount(restored.groupSplitCount);
    setAvailableEquipment(restored.availableEquipment);
    setObstacleInventoryDeclared(restored.obstacleInventoryDeclared);
    setAvailableObstacleExerciseIds(restored.availableObstacleExerciseIds);
    setTitle(restored.title);
    invalidate();
  }, { draft, savedId, input, onReviewed: setDraft });

  const validSize = validPlanningSize(participants, duration);
  const canGenerate = validSize && hasPlanningAge(ageRange) && goals.length > 0
    && formats.length > 0
    && (!formats.includes("team-competition") || competitionStyleKey.length > 0);
  const selectedGoalLabels = useMemo(() => new Set(goals), [goals]);
  const partnerWorkout = formats.includes("partner");
  const effectiveOrganizationMode: "solo" | "team" = partnerWorkout ? "team" : organizationMode;
  const effectiveTeamSize = partnerWorkout
    ? 2
    : effectiveOrganizationMode === "team"
      ? clampInteger(teamSize, 2, Math.min(20, Math.max(2, participants)))
      : undefined;
  const effectiveGroupSplitCount = effectiveOrganizationMode === "solo" && groupSplitCount != null
    ? clampInteger(groupSplitCount, 1, Math.min(20, Math.max(1, participants)))
    : undefined;
  const totalRequestedExercises = warmupExerciseCount
    + cooldownExerciseCount
    + mainPartExerciseCounts.reduce((sum, count) => sum + count, 0);

  function invalidate() {
    setDraft(null);
    setUndoDrafts([]);
    setRedoDrafts([]);
    setSavedId(null);
    setError(null);
  }

  function commitDraft(nextDraft: TrainingDraft) {
    setSavedId(null);
    if (draft) setUndoDrafts((current) => [...current, draft].slice(-20));
    setRedoDrafts([]);
    setDraft(nextDraft);
  }

  function undoDraft() {
    if (!draft || undoDrafts.length === 0) return;
    const previous = undoDrafts[undoDrafts.length - 1];
    setUndoDrafts((current) => current.slice(0, -1));
    setRedoDrafts((current) => [...current, draft].slice(-20));
    setDraft(previous);
    setSavedId(null);
    pushToast({ tone: "info", title: ui.t("Änderung rückgängig gemacht") });
  }

  function redoDraft() {
    if (!draft || redoDrafts.length === 0) return;
    const next = redoDrafts[redoDrafts.length - 1];
    setRedoDrafts((current) => current.slice(0, -1));
    setUndoDrafts((current) => [...current, draft].slice(-20));
    setDraft(next);
    setSavedId(null);
    pushToast({ tone: "info", title: ui.t("Änderung wiederhergestellt") });
  }

  function updateMainPartCount(value: number) {
    const nextCount = clampInteger(value, 1, 4);
    setMainPartCountState(nextCount);
    setMainPartExerciseCounts((current) => Array.from(
      { length: nextCount },
      (_, index) => current[index] ?? current.at(-1) ?? 4,
    ));
    setMainPartProgramming((current) => Array.from(
      { length: nextCount },
      (_, index) => current[index] ?? { mode: "standard" },
    ));
    invalidate();
  }

  function updateMainPartExerciseCount(index: number, value: number) {
    setMainPartExerciseCounts((current) => current.map((count, candidateIndex) =>
      candidateIndex === index ? clampInteger(value, 1, 8) : count
    ));
    invalidate();
  }

  function updateMainPartProgramming(index: number, value: MainPartProgramming) {
    setMainPartProgramming((current) => current.map((programming, candidateIndex) =>
      candidateIndex === index ? value : programming
    ));
    invalidate();
  }

  function toggleSourceTraining(id: string) {
    setSourceTrainingIds((current) => {
      if (current.includes(id)) return current.filter((entry) => entry !== id);
      if (current.length >= 6) return current;
      return [...current, id];
    });
    invalidate();
  }

  function applyCompetitionStyle(key: string) {
    setCompetitionStyleKey(key);
    const style = getTeamCompetitionStyle(key);
    if (!style) {
      invalidate();
      return;
    }
    setFormats(style.formats);
    setGoals(style.goals);
    setIntensity(style.intensity);
    setOrganizationMode("team");
    setTeamSize(style.teamSize);
    setGroupSplitCount(undefined);
    setMainPartCountState(style.mainPartTitlesDe.length);
    setMainPartExerciseCounts(style.mainPartExerciseCounts);
    setMainPartProgramming(style.mainPartProgramming);
    invalidate();
  }

  function input(): QuickCreateDraftClientInput {
    return {
      groupId,
      competitionStyleKey: formats.includes("team-competition") ? competitionStyleKey || undefined : undefined,
      groupType: audience,
      ageRange,
      locale,
      participantCount: participants,
      durationMinutes: duration,
      goals,
      bodyRegions,
      avoidBodyRegions,
      exerciseTypes: selectedTypes,
      formats,
      location,
      venueId,
      intensity,
      builderMode,
      warmupExerciseCount,
      mainExerciseCount: mainPartExerciseCounts[0] ?? 4,
      mainPartExerciseCounts,
      mainPartProgramming,
      cooldownExerciseCount,
      mainPartCount,
      organizationMode: effectiveOrganizationMode,
      teamSize: effectiveTeamSize,
      groupSplitCount: effectiveGroupSplitCount,
      sourceTrainingIds: builderMode === "ai" ? sourceTrainingIds : [],
      preferredExerciseIds: preferredExercises.map((exercise) => exercise.id),
      availableEquipment: Object.entries(availableEquipment).flatMap(([equipmentId, quantity]) =>
        quantity.trim() === "" ? [] : [{ equipmentId, quantityAvailable: Number(quantity) }]
      ),
      availableObstacleExerciseIds: obstacleInventoryDeclared ? availableObstacleExerciseIds : undefined,
    };
  }

  async function generate() {
    const toastId = pushToast({ tone: "loading", title: ui.t("Training wird geplant") });
    setPending(true);
    setError(null);
    try {
      const nextDraft = await requestTrainingDraft(input());
      commitDraft(nextDraft);
      updateToast(toastId, { tone: "info", title: dictionary.trainingValidation.created, message: dictionary.trainingValidation.review });
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : ui.t("Trainingsentwurf konnte nicht erstellt werden.");
      setError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Planung fehlgeschlagen"), message });
    } finally {
      setPending(false);
    }
  }

  async function regeneratePhase(phase: TrainingPhaseKind) {
    if (!draft) return;
    const toastId = pushToast({ tone: "loading", title: ui.t("Phase wird neu geplant") });
    setRegeneratingPhase(phase);
    setError(null);
    try {
      const nextDraft = await regenerateTrainingDraftPhase(input(), draft, phase);
      commitDraft(nextDraft);
      updateToast(toastId, { tone: "success", title: ui.t("Phase aktualisiert") });
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : ui.t("Phase konnte nicht neu geplant werden.");
      setError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Neuplanung fehlgeschlagen"), message });
    } finally {
      setRegeneratingPhase(null);
    }
  }

  async function replaceExercise(exerciseId: string, mode: DraftAlternativeMode) {
    if (!draft) return;
    const toastId = pushToast({ tone: "loading", title: ui.t("Alternative wird gesucht") });
    setReplacingExerciseId(exerciseId);
    setError(null);
    try {
      const nextDraft = await replaceTrainingDraftExercise(input(), draft, exerciseId, mode);
      commitDraft(nextDraft);
      updateToast(toastId, { tone: "success", title: ui.t("Übung ersetzt") });
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : ui.t("Keine passende Übungsalternative gefunden.");
      setError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Keine Alternative angewendet"), message });
    } finally {
      setReplacingExerciseId(null);
    }
  }

  async function save() {
    if (savedId || busy || recovery.checking || !canSaveDraft(draft)) return;
    const toastId = pushToast({ tone: "loading", title: ui.t("Training wird gespeichert") });
    setSaving(true);
    setError(null);
    try {
      const result = await persistTrainingDraft(input(), title, draft, recovery.saveId());
      setDraft(result.draft);
      setSavedId(result.id);
      recovery.saved();
      updateToast(toastId, { tone: "success", title: ui.t("Training gespeichert") });
    } catch (cause) {
      const message = cause instanceof Error ? cause.message : ui.t("Training konnte nicht gespeichert werden.");
      setError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Speichern fehlgeschlagen"), message });
    } finally {
      setSaving(false);
    }
  }

  const busy = saving || pending || regeneratingPhase != null || replacingExerciseId != null;

  return (
    <div className="space-y-5">
      <fieldset className="min-w-0 space-y-5" aria-busy={!recovery.initialized} disabled={!recovery.initialized || busy || recovery.checking}>
        <PlanningRecoveryNotice {...recovery} pending={Boolean(recovery.pending)} testId="builder-recovery" />
      <PlanningTransfer planner="detailed" input={input()} groups={groups} busy={busy || recovery.checking}
        equipment={equipmentOptions} obstacles={obstacleOptions} pending={Boolean(recovery.pending)} onApply={(values) => {
          setGroupId(values.groupId);
          setAudience(values.audience);
          setParticipants(values.participantCount);
          setOrganizationMode(values.organizationMode);
          setTeamSize(values.teamSize ?? 4);
          setAgeRange(values.ageRange);
          setDuration(values.durationMinutes);
          setLocation(values.location);
          setVenueId(values.venueId);
          setGroupSplitCount(values.groupSplitCount);
          setAvoidBodyRegions(values.avoidBodyRegions);
          setBodyRegions(allowedFocusRegions(bodyRegions, values.avoidBodyRegions));
          setAvailableEquipment(equipmentFields(values));
          setObstacleInventoryDeclared(values.availableObstacleExerciseIds != null);
          setAvailableObstacleExerciseIds(values.availableObstacleExerciseIds ?? obstacleOptions.map((option) => option.id));
          invalidate();
        }} />
      <PlanningEligibilityNotice />
        {initialState ? (
          <section className="rounded-2xl border border-[var(--accent-strong)] bg-[var(--accent-soft)] p-5">
            <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{locale === "de" ? "Neuplanung" : "Replan"}</div>
            <div className="mt-1 flex flex-wrap items-baseline justify-between gap-2">
              <div>
                <h2 className="text-lg font-black">{ui.t("Basis:")} {initialState.sourceTitle}</h2>
                <p className="mt-1 text-sm leading-6 text-[var(--muted)]">
                  {locale === "de"
                    ? "Prüfe die übernommenen Vorgaben. Die Planung wählt Übungen und Zeiten neu. Für eine unveränderte Reihenfolge und Dauer kannst du das Ursprungstraining duplizieren."
                    : "Review the settings below. Replanning selects exercises and timings again. Duplicate the original session to keep its exact order and duration."}
                </p>
              </div>
              <p className="text-sm font-bold">
                {formatAgeRange(initialState.minAge, initialState.maxAge)} · {initialState.participantCount} {locale === "de" ? "Personen" : "participants"} · {initialState.durationMinutes} min · {initialState.venueId ? dictionary.venues.names[initialState.venueId] : initialState.location === "mixed" ? ui.t("Gemischt") : initialState.location} · {initialState.goals.map(ui.label).join(" / ")}
              </p>
              <Link className="text-sm font-black underline underline-offset-4" href={`/training/${initialState.sourceTrainingId}`}>
                {ui.t("Ursprung öffnen")}
              </Link>
            </div>
          </section>
        ) : null}

        <section className="ui-card p-5" data-tour="builder-setup">
          <SectionTitle icon="settings" title={dictionary.builderEntry.method} />
          <div className="mt-4 grid gap-3 sm:grid-cols-2">
            {([
              ["local", dictionary.builderEntry.local, dictionary.builderEntry.localHelp],
              ["ai", dictionary.builderEntry.ai, dictionary.builderEntry.aiHelp],
            ] as const).map(([id, label, description]) => (
              <Choice selected={builderMode === id} key={id} description={description}
                onSelect={() => { setBuilderMode(id); invalidate(); }}>
                {label}
              </Choice>
            ))}
          </div>
          {builderMode === "ai" ? (
            <div className="mt-3 space-y-3">
              <p className="ui-inset p-3 text-xs leading-5 text-[var(--muted)]">
                {dictionary.builderEntry.aiNotice}
              </p>
              <SourceList summary={`${dictionary.builderEntry.context} (${sourceTrainingIds.length}/6)`}>{(sourceTrainingOptions) => (
                <>
                  <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
                    {dictionary.builderEntry.contextHelp}
                  </p>
                  <div className="mt-3 grid gap-2 sm:grid-cols-2">
                    {sourceTrainingOptions.map((option) => {
                      const active = sourceTrainingIds.includes(option.id);
                      const disabled = !active && sourceTrainingIds.length >= 6;
                      return (
                        <label className={`flex gap-3 rounded-lg border p-3 text-sm ${active ? "border-[var(--accent-strong)] bg-[var(--accent-soft)]" : "border-[var(--border)] bg-[var(--surface)]"} ${disabled ? "opacity-45" : ""}`} key={option.id}>
                          <input checked={active} disabled={disabled} onChange={() => toggleSourceTraining(option.id)} type="checkbox" />
                          <span>
                            <span className="block font-black">{option.title}</span>
                            <span className="mt-0.5 block text-xs text-[var(--muted)]">{option.totalDurationMinutes} {dictionary.trainingOverview.minutes} · {option.itemCount} {dictionary.builderEntry.exercises}</span>
                          </span>
                        </label>
                      );
                    })}
                  </div>
                </>
              )}</SourceList>
            </div>
          ) : null}
        </section>

        <section className="ui-card p-5">
          <SectionTitle icon="team" title={ui.t("Gruppe & Rahmen")} />
          <PlanningGroupFields audience={audience} ageRange={ageRange} onChange={(next, ages) => { setAudience(next); setAgeRange(ages); invalidate(); }} />
          <div className="mt-4 grid gap-4 sm:grid-cols-3">
            {!validSize && <p className="text-sm text-[var(--danger)]" role="alert">{dictionary.planningGroup.limits}</p>}
            <PlanningSizeFields participants={participants} duration={duration}
            onParticipants={(value) => { setParticipants(value); invalidate(); }}
            onDuration={(value) => { setDuration(value); invalidate(); }} />
            <Field label={ui.t("Ort")}>
              <select className={formControlClass} onChange={(event) => { setLocation(event.target.value); setVenueId(undefined); invalidate(); }} value={location}>
                <option value="mixed">{ui.t("Flexibel")}</option><option value="indoor">Indoor</option><option value="outdoor">Outdoor</option>
              </select>
            </Field>
          </div>
          <ClubVenuePicker value={venueId} onChange={(value) => { setVenueId(value); if (value) setLocation("outdoor"); invalidate(); }} />
        </section>

        <section className="ui-card p-5" data-tour="builder-structure">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div>
              <SectionTitle icon="plan" title={ui.t("Trainingsstruktur & Organisation")} />
              <p className="mt-1 text-sm leading-6 text-[var(--muted)]">
                {ui.t("Steuert die exakte Anzahl der Übungen, Rotationsgruppen und die konkrete Programmierung je Hauptteil. Mehrere Hauptteile werden als getrennte Blöcke geplant und gespeichert.")}
              </p>
            </div>
            <span className="rounded-full border border-[var(--border)] bg-[var(--surface-subtle)] px-3 py-1.5 text-xs font-black">
              {totalRequestedExercises} {ui.t("Übungen gesamt")}
            </span>
          </div>

          <div className="mt-4 grid gap-4 sm:grid-cols-3">
            <NumberField label={ui.t("Warm-up Übungen")} value={warmupExerciseCount} min={1} max={6} onChange={(value) => { setWarmupExerciseCount(value); invalidate(); }} />
            <NumberField label={ui.t("Hauptteile")} value={mainPartCount} min={1} max={4} onChange={updateMainPartCount} />
            <NumberField label={ui.t("Cooldown Übungen")} value={cooldownExerciseCount} min={1} max={6} onChange={(value) => { setCooldownExerciseCount(value); invalidate(); }} />
          </div>

          <div className={`mt-4 grid gap-3 ${mainPartCount === 1 ? "sm:max-w-xs" : "sm:grid-cols-2 lg:grid-cols-4"}`}>
            {mainPartExerciseCounts.map((count, index) => (
              <NumberField
                key={index}
                label={mainPartCount === 1 ? ui.t("Übungen Hauptteil") : `Übungen Hauptteil ${index + 1}`}
                value={count}
                min={1}
                max={8}
                onChange={(value) => updateMainPartExerciseCount(index, value)}
              />
            ))}
          </div>

          <EditorSection className="mt-5" open={mainPartProgramming.some((item) => item.mode !== "standard")} icon="clock" title={ui.t("Programmierung je Hauptteil")}>
            <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
              {ui.t("Optional. Intervall, feste Runden, Ladder, Pyramide, Chipper und Every-X werden als strukturierte Prescription gespeichert und bleiben bei AI-Neuplanung oder Übungsersatz erhalten.")}
            </p>
            <div className="mt-4 grid gap-3 lg:grid-cols-2">
              {mainPartProgramming.map((programming, index) => (
                <MainPartProgrammingEditor
                  index={index}
                  key={index}
                  onChange={(value) => updateMainPartProgramming(index, value)}
                  partnerWorkout={partnerWorkout}
                  value={programming}
                />
              ))}
            </div>
          </EditorSection>

          <div className="mt-5 grid gap-4 border-t border-[var(--border)] pt-4 sm:grid-cols-2">
            <Field label={ui.t("Organisation im Hauptteil")}>
              <select
                className={formControlClass}
                onChange={(event) => { setOrganizationMode(event.target.value === "team" ? "team" : "solo"); invalidate(); }}
                value={organizationMode}
              >
                <option value="solo">{ui.t("Alleine / individuelle Rotation")}</option>
                <option value="team">Teams</option>
              </select>
            </Field>
            {organizationMode === "team" ? (
              <NumberField
                label={ui.t("Teamgröße")}
                value={effectiveTeamSize ?? 2}
                min={2}
                max={Math.min(20, Math.max(2, participants))}
                onChange={(value) => { setTeamSize(value); invalidate(); }}
              />
            ) : (
              <Field label={ui.t("Rotationsgruppen (optional)")}>
                <input
                  className={`${formControlClass} font-normal`}
                  max={Math.min(20, Math.max(1, participants))}
                  min={1}
                  onChange={(event) => {
                    setGroupSplitCount(event.target.value === "" ? undefined : clampInteger(Number(event.target.value), 1, Math.min(20, Math.max(1, participants))));
                    invalidate();
                  }}
                  placeholder={ui.t("Automatisch")}
                  type="number"
                  value={groupSplitCount ?? ""}
                />
              </Field>
            )}
          </div>
          {organizationMode === "team" ? (
            <p className="mt-3 text-xs leading-5 text-[var(--muted)]">
              {ui.t("Der lokale Planer bevorzugt bei Teamtraining Teamwork-/Drill-Übungen und berücksichtigt die Teamgröße bei Stationskapazität und gleichzeitigem Equipmentbedarf. Die AI erhält dieselben Werte als verbindliche Strukturvorgabe.")}
            </p>
          ) : (
            <p className="mt-3 text-xs leading-5 text-[var(--muted)]">
              {ui.t("Leer = automatische Verteilung über die aktiven Stationen. Mit einer festen Zahl, z. B. 4 Gruppen bei 20 Personen, prüft OCRCraft mit bis zu 5 Personen je Rotationsgruppe und berechnet parallelen Equipmentbedarf entsprechend.")}
            </p>
          )}
        </section>

        <section className="ui-card p-5" data-tour="builder-goals">
          <SectionTitle icon="run" title={ui.t("Ziele & Übungstypen")} />
          <div className="mt-4 flex flex-wrap gap-2">
            {exerciseTrainingGoals.map((goal) => {
              const label = exerciseTrainingGoalLabels[goal].de;
              return <Toggle key={goal} active={selectedGoalLabels.has(label)} onClick={() => { setGoals(toggle(goals, label)); invalidate(); }}>{exerciseTrainingGoalLabels[goal][locale]}</Toggle>;
            })}
          </div>
          <div className="mt-5 border-t border-[var(--border)] pt-4">
            <div className="text-sm font-black">{ui.t("Bevorzugte Übungstypen")}</div>
            <div className="mt-2 flex flex-wrap gap-2">
              {exerciseTypes.map((type) => <Toggle key={type} active={selectedTypes.includes(type)} onClick={() => { setSelectedTypes(toggle(selectedTypes, type)); invalidate(); }}>{ui.label(exerciseTypeLabels[type])}</Toggle>)}
            </div>
            <p className="mt-2 text-xs text-[var(--muted)]">{ui.t("Typen sind eine starke Präferenz; wenn der freigegebene Pool keine sinnvolle Kombination erlaubt, erzeugt die Engine eine Warnung statt Sicherheitsregeln zu brechen.")}</p>
          </div>
        </section>

        <section className="ui-card p-5">
          <BodyFocusSelector selected={bodyRegions} onToggle={(id) => { setBodyRegions(toggle(bodyRegions, id)); setAvoidBodyRegions((current) => current.filter((entry) => entry !== id)); invalidate(); }} />
          <EditorSection className="mt-4" icon="shield" title={`Nicht belasten / vermeiden (${avoidBodyRegions.length})`}>
            <div className="mt-4">
              <BodyFocusSelector description={ui.t("Übungen, die diese Bereiche belasten, werden ausgeschlossen.")} onToggle={(id) => { setAvoidBodyRegions(toggle(avoidBodyRegions, id)); setBodyRegions((current) => current.filter((entry) => entry !== id)); invalidate(); }} selected={avoidBodyRegions} title={ui.t("Ausgeschlossene Bereiche")} visualCompact />
            </div>
          </EditorSection>
        </section>

        <section className="ui-card p-5">
          <SectionTitle icon="wall" title={ui.t("Wunschübungen & Hindernisse")} />
          <p className="mt-1 text-sm leading-6 text-[var(--muted)]">{ui.t("Optional als starke Trainerpräferenz. Beide Engines versuchen diese Übungen einzubauen, solange Phase, Alter, Ausschlüsse, Hindernisbestand und Sicherheitsregeln passen.")}</p>
          <div className="mt-4">
            <ExerciseAutocompletePicker description={ui.t("Durchsucht den freigegebenen Übungspool nach Namen, Aliasen und strukturierten Metadaten.")} label={ui.t("Bevorzugte Übungen")} maxItems={8} onChange={(items) => { setPreferredExercises(items); invalidate(); }} selected={preferredExercises} />
          </div>
        </section>

        <section className="ui-card p-5" data-tour="builder-format">
          <SectionTitle icon="clock" title={ui.t("Format & Belastung")} />
          <div className="mt-3 flex flex-wrap gap-2">{TRAINING_FORMATS.filter((format) => format !== "free").map((format) => <Toggle key={format} active={formats.includes(format)} onClick={() => {
            const selecting = !formats.includes(format);
            setFormats(toggle(formats, format));
            if (format === "partner" && selecting) {
              setOrganizationMode("team");
              setTeamSize(2);
              setGroupSplitCount(undefined);
            }
            if (format === "team-competition" && !selecting) setCompetitionStyleKey("");
            invalidate();
          }}>{ui.label(formatLabels[format])}</Toggle>)}</div>
          {formats.includes("team-competition") ? (
            <CompetitionStylePicker detailed value={competitionStyleKey} onChange={applyCompetitionStyle} />
          ) : null}
          <div className="mt-5 grid gap-3 sm:grid-cols-3">{([ ["technique", ui.t("Technik")], ["balanced", ui.t("Ausgewogen")], ["conditioning", "Conditioning"] ] as const).map(([id, label]) => <Toggle key={id} active={intensity === id} onClick={() => { setIntensity(id); invalidate(); }}>{label}</Toggle>)}</div>
          <EditorSection className="mt-5" icon="settings" title={ui.t("Equipment-Bestand")}>
            <div className="mt-4"><EquipmentAvailabilityPicker defaultPortableOnly={location === "outdoor"} key={location === "outdoor" ? "outdoor-equipment" : "all-equipment"} onChange={(id, value) => { setAvailableEquipment((current) => ({ ...current, [id]: value })); invalidate(); }} options={equipmentOptions} value={availableEquipment} /></div>
          </EditorSection>
          <EditorSection className="mt-4" open={obstacleInventoryDeclared} icon="wall" title={ui.t("OCR-Hindernisbestand")}>
            <p className="mt-2 text-xs leading-5 text-[var(--muted)]">{ui.t("Wenn der Vereinsbestand aktiviert ist, werden nicht markierte Hindernisstationen hart aus lokaler und AI-Planung sowie aus späteren Übungsalternativen ausgeschlossen.")}</p>
            <div className="mt-4">
              <ObstacleAvailabilityPicker
                declared={obstacleInventoryDeclared}
                onDeclaredChange={(declared) => { setObstacleInventoryDeclared(declared); invalidate(); }}
                onSelectionChange={(ids) => { setAvailableObstacleExerciseIds(ids); invalidate(); }}
                options={obstacleOptions}
                selectedIds={availableObstacleExerciseIds}
              />
            </div>
          </EditorSection>
        </section>

        <section className="ui-card p-5">
          {canGenerate && !savedId && <PlanningAvailability input={input()} />}
          <div className="flex flex-wrap items-end gap-3" data-tour="training-save">
            <label className="grid min-w-64 flex-1 gap-2 text-sm font-bold">{ui.t("Trainingstitel")}<input className={`${formControlClass} font-normal`} maxLength={120} readOnly={Boolean(savedId)} onChange={(event) => setTitle(event.target.value)} placeholder="Optional" value={title} /></label>
            <button className={buttonClass("primary", "px-5")} disabled={!canGenerate || busy} onClick={() => void generate()} type="button">{pending ? ui.t("Plane …") : builderMode === "ai" ? ui.t("AI-Vorschlag erzeugen") : ui.t("Lokal planen")}</button>
            <PlanningSaveButton draft={draft} savedId={savedId} saving={saving} onSave={save} />
          </div>
          {error ? <div className="mt-4 rounded-xl border border-[var(--danger)] bg-[var(--danger-bg)] p-4 text-sm text-[var(--danger)]">{error}</div> : null}
          {savedId ? <SavedTrainingNotice id={savedId} /> : null}
          {draft ? (
            <>
              <div className="mt-4 flex flex-wrap items-center justify-between gap-2 ui-inset p-3">
                <span className="text-xs font-semibold text-[var(--muted)]">
                  {ui.t("Entwurfshistorie · bis zu 20 Neuplanungen und Ersetzungen")}
                </span>
                <div className="flex gap-2">
                  <button
                    className={buttonClass("secondary", "min-h-9 px-3 text-xs")}
                    disabled={undoDrafts.length === 0 || busy}
                    onClick={undoDraft}
                    type="button"
                  >
                    {ui.t("Rückgängig")}
                  </button>
                  <button
                    className={buttonClass("secondary", "min-h-9 px-3 text-xs")}
                    disabled={redoDrafts.length === 0 || busy}
                    onClick={redoDraft}
                    type="button"
                  >
                    {ui.t("Wiederholen")}
                  </button>
                </div>
              </div>
              {!savedId && <DraftStationReview draft={draft} input={input()} apply={commitDraft} busy={busy || recovery.checking} />}
              <TrainingDraftPreview
                saved={Boolean(savedId)}
                draft={draft}
                onRegeneratePhase={(phase) => void regeneratePhase(phase)}
                onReplaceExercise={(exerciseId, mode) => void replaceExercise(exerciseId, mode)}
                regeneratingPhase={regeneratingPhase}
                replacingExerciseId={replacingExerciseId}
              />
            </>
          ) : null}
        </section>
      </fieldset>

      <aside className="ui-tile">
        <Disclosure summary={dictionary.builderEntry.logic}>
        <ul className="mt-3 list-disc space-y-2 pl-5 text-sm leading-6 text-[var(--muted)]">
          <li>{ui.t("Warm-up, ein bis vier Hauptteile und Cooldown mit exakter Zeit- und Übungsanzahl.")}</li>
          <li>{ui.t("Jeder Hauptteil kann unabhängig als Intervall, Rundenblock, Ladder/Pyramide, Chipper oder Every-X programmiert werden.")}</li>
          <li>{ui.t("Bei mehreren Hauptteilen werden Übungen blockübergreifend variiert und nicht unnötig wiederholt.")}</li>
          <li>{ui.t("Teamgröße oder explizite Rotationsgruppen fließen in Stationskapazität und gleichzeitigen Equipmentbedarf ein.")}</li>
          <li>{ui.t("Technik und Koordination vor unnötiger Ermüdung; Conditioning danach, wenn gewählt.")}</li>
          <li>{ui.t("Abdeckung gewünschter Muskeln plus typische Gegenmuskeln und Gegenbewegungen.")}</li>
          <li>{ui.t("Push/Pull, Squat/Hinge und Rumpfrotation/Stabilisation werden für eine ausgewogene Einheit bevorzugt ergänzt.")}</li>
          <li>{ui.t("Hohe Stoßbelastungen und hohe Risiken werden nicht unnötig direkt hintereinander geplant.")}</li>
          <li>{ui.t("Drei direkt aufeinanderfolgende Übungen mit derselben lokalen Muskel-/Körperregion werden im Qualitätscheck beanstandet.")}</li>
          <li>{ui.t("Übungen aus den letzten Trainings erhalten einen weichen Wiederholungs-Malus; Trainer-Wunschübungen können ihn bewusst überstimmen.")}</li>
          <li>{ui.t("Alter, Ort, Ausschlussbereiche, Risiko, Equipment, Hindernisbestand und Stationskapazität bleiben harte Grenzen.")}</li>
          <li>{ui.t("Outdoor-Varianten verwenden bei Outdoor-Planung ihr eigenes geprüftes Ersatz-Equipment statt Studio-Geräten.")}</li>
          <li>{ui.t("Level-Varianten stammen aus dem freigegebenen Übungskatalog statt aus erfundenen Übungen.")}</li>
          <li>{locale === "en" ? "Replan a phase or replace an exercise with an easier, harder or lower-equipment option." : "Phasen und einzelne Übungen können separat neu geplant bzw. leichter/schwerer/materialärmer ersetzt werden."}</li>
          <li>{ui.t("AI kann bis zu sechs ausgewählte frühere Trainings als Rekompositions-Kontext erhalten, aber nur aktuell freigegebene Übungen auswählen.")}</li>
          <li>{ui.t("AI darf auswählen und begründen, aber niemals die deterministische Sicherheitsprüfung umgehen.")}</li>
        </ul>
        </Disclosure>
      </aside>
    </div>
  );
}

function Field({ label, children }: { readonly label: string; readonly children: React.ReactNode }) {
  return <label className="ui-field">{label}{children}</label>;
}

function Toggle({ active, onClick, children }: { readonly active: boolean; readonly onClick: () => void; readonly children: React.ReactNode }) {
  return <Choice selected={active} onSelect={onClick}>{children}</Choice>;
}
