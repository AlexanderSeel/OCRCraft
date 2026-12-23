"use client";

import { DraftStationReview } from "./station-review";

import { PlanningAvailability } from "./planning-availability";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { PlanningSizeFields, validPlanningSize, PlanningCountField as NumberField } from "./planning-size-fields";

import { PlanningTransfer, equipmentFields, type GroupProfile } from "./planning-transfer";

import { ManualEditor, submitManual, useManualHistory } from "./manual-editor";
import { emptyPlan } from "@/domain/training/manual-plan";
import { manualCopy } from "@/i18n/manual";
import { EquipmentAvailabilityPicker } from "./equipment-availability-picker";
import { Alert } from "@/components/ui/feedback";
import { allowedFocusRegions, canSaveDraft, hasPlanningAge, planningDefaults, requestTrainingDraft, persistTrainingDraft, type QuickCreateDraftClientInput } from "./quick-create-draft-client";
import { PlanningSaveButton } from "./planning-save-button";
import { SavedTrainingNotice } from "./saved-training-notice";
import { PlanningGroupFields } from "./planning-age-field";
import { ClubVenuePicker } from "./club-venue-picker";
import type { ClubVenueId } from "@/domain/training/club-venues";

import { PlanningEligibilityNotice } from "./planning-eligibility-notice";

import { usePlanningRecovery } from "./use-planning-recovery";
import { PlanningRecoveryNotice } from "./planning-recovery-notice";
import { quickPlannerRecoverySchema, QUICK_PLANNER_RECOVERY_KEY } from "./builder-recovery";


import { useMemo, useState } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import type { TrainingDraft } from "@/domain/training/draft";
import { BODY_REGION_OPTIONS, COARSE_BODY_REGION_IDS } from "@/domain/body-regions";
import type { EquipmentAvailabilityOption } from "./equipment-availability-picker";
import type { TrainingObstacleOption } from "@/server/training/training-draft-catalog-core";
import { ObstacleAvailabilityPicker } from "./obstacle-availability-picker";
import { TrainingDraftPreview } from "./training-draft-preview";
import { WorkspacePanel } from "@/components/ui/workspace";
import { formControlClass, buttonClass } from "@/components/ui/form";

const goals = ["Ganzkörper", "OCR-Technik", "Grip", "Kraftausdauer", "Laufen", "Core", "Balance", "Koordination"] as const;
const formats = [
  ["circuit", "Zirkel"],
  ["rig-run", "Rig & Run"],
  ["technique", "Technik"],
  ["relay", "Team / Staffel"],
  ["partner", "Partner Workout"],
  ["run-exercise", "Run + Exercise"],
  ["amrap", "AMRAP"],
] as const;
const locations = [["mixed", "Flexibel"], ["indoor", "Indoor"], ["outdoor", "Outdoor"]] as const;

interface TrainingQuickPlannerProps {
  readonly manual?: boolean;
  readonly groups?: readonly GroupProfile[];
  readonly equipmentOptions?: readonly EquipmentAvailabilityOption[];
  readonly obstacleOptions?: readonly TrainingObstacleOption[];
}

export function TrainingQuickPlanner({
  manual = false,
  equipmentOptions = [],
  obstacleOptions = [],
  groups = [],
}: TrainingQuickPlannerProps) {
  const ui = useScreenCopy();
  const { dictionary, locale } = useLocale();
  const copy = manualCopy[locale];
  const [groupId, setGroupId] = useState<string>();
  const [avoidBodyRegions, setAvoidBodyRegions] = useState<readonly string[]>([]);
  const [equipment, setEquipment] = useState<Readonly<Record<string, string>>>();
  const [ready, setReady] = useState(false);
  const [revision, setRevision] = useState<{ value: string; locale: string }>();
  const history = useManualHistory({ plan: emptyPlan(), title: copy.defaultTitle, programming: { mode: "standard" } }, invalidateDraft);
  const [audience, setAudience] = useState<string>(planningDefaults.audience);
  const [ageRange, setAgeRange] = useState<string>(planningDefaults.ageRange);
  const [participants, setParticipants] = useState(planningDefaults.participants);
  const [duration, setDuration] = useState(planningDefaults.duration);
  const validSize = validPlanningSize(participants, duration);
  const [goal, setGoal] = useState("Ganzkörper");
  const [bodyRegion, setBodyRegion] = useState("full-body");
  const [format, setFormat] = useState("circuit");
  const [venueId, setVenueId] = useState<ClubVenueId | undefined>();
  const [location, setLocation] = useState("mixed");
  const [warmupCount, setWarmupCount] = useState(2);
  const [mainPartCounts, setMainPartCounts] = useState<readonly number[]>([4]);
  const [cooldownCount, setCooldownCount] = useState(2);
  const [mainPartCount, setMainPartCountState] = useState(1);
  const [organizationMode, setOrganizationMode] = useState<"solo" | "team">("solo");
  const [teamSize, setTeamSize] = useState(4);
  const [groupSplitCount, setGroupSplitCount] = useState<number | undefined>();
  const [obstacleInventoryDeclared, setObstacleInventoryDeclared] = useState(false);
  const [availableObstacleExerciseIds, setAvailableObstacleExerciseIds] = useState<readonly string[]>(() =>
    obstacleOptions.map((option) => option.id),
  );
  const [draft, setDraft] = useState<TrainingDraft | null>(null);
  const [busy, setBusy] = useState(false);
  const [saving, setSaving] = useState(false);
  const [savedId, setSavedId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);


  const recovery = usePlanningRecovery(manual ? "ocrcraft-manual-recovery-v1" : QUICK_PLANNER_RECOVERY_KEY, quickPlannerRecoverySchema, { groupId, equipment, avoidBodyRegions, manualState: manual ? history.present : undefined, audience, ageRange, participants, duration, goal, bodyRegion, format, location, venueId, warmupCount, mainPartCounts, cooldownCount, mainPartCount, organizationMode, teamSize, groupSplitCount, obstacleInventoryDeclared, availableObstacleExerciseIds }, (restored) => {
    setGroupId(restored.groupId);
    setAvoidBodyRegions(restored.avoidBodyRegions ?? []);
    setEquipment(restored.equipment);
    if (manual && restored.manualState) history.reset(restored.manualState);
    setAudience(restored.audience);
    setAgeRange(restored.ageRange ?? "");
    setParticipants(restored.participants);
    setDuration(restored.duration);
    setGoal(restored.goal);
    setBodyRegion(restored.bodyRegion);
    setFormat(restored.format);
    setLocation(restored.venueId ? "outdoor" : restored.location);
    setVenueId(restored.venueId);
    setWarmupCount(restored.warmupCount);
    setMainPartCounts(restored.mainPartCounts);
    setCooldownCount(restored.cooldownCount);
    setMainPartCountState(restored.mainPartCount);
    setOrganizationMode(restored.organizationMode);
    setTeamSize(restored.teamSize);
    setGroupSplitCount(restored.groupSplitCount);
    setObstacleInventoryDeclared(restored.obstacleInventoryDeclared);
    setAvailableObstacleExerciseIds(restored.availableObstacleExerciseIds);
    invalidateDraft();
  }, { draft: manual ? null : draft, savedId, input: requestBody, onReviewed: manual ? () => {} : setDraft });

  const coarseOptions = useMemo(() => BODY_REGION_OPTIONS.filter((option) =>
    (COARSE_BODY_REGION_IDS as readonly string[]).includes(option.id)
  ), []);
  const automaticEquipment = useMemo(() => equipmentOptions.flatMap((option) =>
    option.quantityAvailable == null
      ? []
      : [{ equipmentId: option.id, quantityAvailable: option.quantityAvailable }]
  ), [equipmentOptions]);

  const quantities = equipment ?? Object.fromEntries(automaticEquipment.map((item) => [item.equipmentId, String(item.quantityAvailable)]));
  const inventory = Object.entries(quantities).flatMap(([equipmentId, quantity]) =>
    quantity.trim() ? [{ equipmentId, quantityAvailable: Number(quantity) }] : []);

  function setMainPartCount(value: number) {
    const nextCount = Math.max(1, Math.min(4, value));
    setMainPartCountState(nextCount);
    setMainPartCounts((current) => Array.from({ length: nextCount }, (_, index) => current[index] ?? current.at(-1) ?? 4));
    invalidateDraft();
  }

  function setMainPartExerciseCount(index: number, value: number) {
    setMainPartCounts((current) => current.map((count, candidateIndex) => candidateIndex === index ? value : count));
    invalidateDraft();
  }

  function invalidateDraft() {
    setRevision(undefined);
    setDraft(null);
    setSavedId(null);
    setError(null);
  }

  function requestBody(): QuickCreateDraftClientInput {
    return {
      groupId,
      groupType: audience,
      ageRange,
      participantCount: participants,
      durationMinutes: duration,
      goals: [goal],
      bodyRegions: bodyRegion === "full-body" ? [] : [bodyRegion],
      avoidBodyRegions,
      exerciseTypes: [],
      formats: [format],
      location,
      venueId,
      intensity: format === "technique" ? "technique" : "balanced",
      builderMode: "local",
      warmupExerciseCount: warmupCount,
      mainExerciseCount: mainPartCounts[0] ?? 4,
      mainPartExerciseCounts: mainPartCounts,
      cooldownExerciseCount: cooldownCount,
      mainPartCount,
      organizationMode: format === "partner" ? "team" : organizationMode,
      teamSize: format === "partner" ? 2 : organizationMode === "team" ? Math.min(teamSize, participants) : undefined,
      groupSplitCount: format !== "partner" && organizationMode === "solo" && groupSplitCount != null
        ? Math.min(groupSplitCount, participants, 20)
        : undefined,
      sourceTrainingIds: [],
      preferredExerciseIds: [],
      availableEquipment: inventory,
      availableObstacleExerciseIds: obstacleInventoryDeclared ? availableObstacleExerciseIds : undefined,
      locale,
    };
  }

  async function generate() {
    setBusy(true);
    setError(null);
    try {
      if (manual) {
        const result = await submitManual(requestBody(), history.present, copy.failed);
        setRevision({ value: result.revision, locale });
        setDraft(result.draft);
      } else setDraft(await requestTrainingDraft(requestBody()));
      setSavedId(null);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : ui.t("Quickplan konnte nicht erzeugt werden."));
    } finally {
      setBusy(false);
    }
  }

  async function save() {
    if (savedId || busy || saving || recovery.checking || !canSaveDraft(draft)) return;
    setSaving(true);
    setError(null);
    try {
      if (manual && (!revision || revision.locale !== locale || !ready)) return;
      const payload = manual ? await submitManual(requestBody(), history.present, copy.failed, revision?.value, recovery.saveId()) : await persistTrainingDraft(requestBody(), `Quickplan · ${goal}`, draft, recovery.saveId());
      if (!payload.id) throw new Error(copy.failed);
      setSavedId(payload.id);
      recovery.saved();
      setDraft(payload.draft);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : ui.t("Quickplan konnte nicht gespeichert werden."));
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="planner-panel">
      <fieldset className="min-w-0" aria-busy={!recovery.initialized} disabled={!recovery.initialized || busy || saving || recovery.checking}>
      <PlanningRecoveryNotice {...recovery} pending={Boolean(recovery.pending)} testId={manual ? "manual-recovery" : "quick-planner-recovery"} />
      <PlanningTransfer planner={manual ? "manual" : "quick"} input={requestBody()} groups={groups} busy={busy || saving || recovery.checking}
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
          if (!allowedFocusRegions([bodyRegion], values.avoidBodyRegions).length) setBodyRegion("full-body");
          setEquipment(equipmentFields(values));
          setObstacleInventoryDeclared(values.availableObstacleExerciseIds != null);
          setAvailableObstacleExerciseIds(values.availableObstacleExerciseIds ?? obstacleOptions.map((option) => option.id));
          invalidateDraft();
        }} />
      <PlanningEligibilityNotice />
      <div className="planner-setup">
      <WorkspacePanel icon="team" title={locale === "de" ? "Gruppe und Dauer" : "Group and duration"}
        description={manual ? copy.intro : undefined}>
      {!validSize && <Alert tone="danger">{dictionary.planningGroup.limits}</Alert>}
      <PlanningGroupFields audience={audience} ageRange={ageRange} onChange={(next, ages) => { setAudience(next); setAgeRange(ages); invalidateDraft(); }} />
      <div className="mt-4 grid gap-3 sm:grid-cols-2">
        <PlanningSizeFields participants={participants} duration={duration}
            onParticipants={(value) => { setParticipants(value); invalidateDraft(); }}
            onDuration={(value) => { setDuration(value); invalidateDraft(); }} />
      </div>
      </WorkspacePanel>
      <WorkspacePanel icon="run" title={locale === "de" ? "Trainingsziel und Ort" : "Training goal and location"}
        actions={!manual && <span className="entry-state text-xs">{dictionary.builderEntry.quickBadge}</span>}>
      <div className="grid gap-3 sm:grid-cols-2">
        <Select label={ui.t("Ziel")} value={goal} onChange={(value) => { setGoal(value); invalidateDraft(); }} options={goals.map((value) => [value, ui.label(value)] as const)} />
        <Select label={ui.t("Muskel-/Körperfokus")} value={bodyRegion} onChange={(value) => { setBodyRegion(value); invalidateDraft(); }} options={coarseOptions.map((option) => [option.id, locale === "de" ? option.labelDe : option.labelEn] as const)} />
        <Select label="Format" value={format} onChange={(value) => {
          if (manual && format === "partner" && value !== format) {
            history.reset({ ...history.present, programming: { mode: "standard" } });
          }
          setFormat(value);
          if (value === "partner") {
            setOrganizationMode("team");
            setTeamSize(2);
            setGroupSplitCount(undefined);
          }
          invalidateDraft();
        }} options={formats.map(([id, label]) => [id, ui.label(label)] as const)} />
        <Select label={ui.t("Ort")} value={location} onChange={(value) => { setLocation(value); setVenueId(undefined); invalidateDraft(); }} options={locations.map(([id, label]) => [id, ui.label(label)] as const)} />
        {format !== "partner" && <Select label="Organisation" value={organizationMode} onChange={(value) => { setOrganizationMode(value as "solo" | "team"); invalidateDraft(); }} options={[["solo", ui.t("Alleine / individuell")], ["team", "Teams"]]} />}
      </div>

      <ClubVenuePicker value={venueId} onChange={(value) => { setVenueId(value); if (value) setLocation("outdoor"); invalidateDraft(); }} />

      </WorkspacePanel>
      </div>
      <div className="ui-card planner-settings mt-4 px-5 py-2">
        <details className="ui-disclosure" open={groupSplitCount != null || organizationMode === "team" || mainPartCount > 1}>
          <summary className="min-h-11 py-3 text-sm font-bold">
            {manual ? (locale === "de" ? "Gruppeneinteilung" : "Group setup")
              : (locale === "de" ? "Ablauf anpassen" : "Adjust structure")}
            {!manual && <span className="ml-2 inline-block text-xs font-normal text-[var(--muted)]">
              {locale === "de" ? "Aufwärmen" : "Warm-up"} {warmupCount} · {locale === "de" ? "Hauptteil" : "Main"} {mainPartCounts.join(" + ")} · Cooldown {cooldownCount}
            </span>}
          </summary>
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {!manual && <><NumberField label={ui.t("Warm-up Übungen")} value={warmupCount} min={1} max={6} onChange={(value) => { setWarmupCount(value); invalidateDraft(); }} />
          <NumberField label={ui.t("Hauptteile")} value={mainPartCount} min={1} max={4} onChange={setMainPartCount} />
          <NumberField label={ui.t("Cooldown Übungen")} value={cooldownCount} min={1} max={6} onChange={(value) => { setCooldownCount(value); invalidateDraft(); }} /></>}
          {format === "partner" ? <span className="text-sm font-bold">{locale === "de" ? "2er-Teams" : "Teams of two"}</span> : organizationMode === "team" ? (
            <NumberField label={ui.t("Teamgröße")} value={teamSize} min={2} max={Math.min(20, Math.max(2, participants))} onChange={(value) => { setTeamSize(value); invalidateDraft(); }} />
          ) : (
            <OptionalNumberField
              label={ui.t("Rotationsgruppen")}
              max={Math.min(20, Math.max(1, participants))}
              min={1}
              onChange={(value) => { setGroupSplitCount(value); invalidateDraft(); }}
              placeholder={ui.t("Automatisch")}
              value={groupSplitCount}
            />
          )}
        </div>
        {!manual && <div className={`mt-3 grid gap-3 ${mainPartCount === 1 ? "sm:max-w-xs" : "sm:grid-cols-2 lg:grid-cols-4"}`}>
          {mainPartCounts.map((count, index) => (
            <NumberField
              key={index}
              label={mainPartCount === 1 ? ui.t("Übungen Hauptteil") : `Übungen Hauptteil ${index + 1}`}
              value={count}
              min={1}
              max={8}
              onChange={(value) => setMainPartExerciseCount(index, value)}
            />
          ))}
        </div>}
        </details>
        <p className="mt-1 text-xs leading-5 text-[var(--muted)]">
          {organizationMode === "solo" && groupSplitCount != null
            ? locale === "en" ? `Capacity and equipment checks use ${groupSplitCount} rotation groups of up to ${Math.ceil(participants / groupSplitCount)} participants. ` : `${participants} Teilnehmende werden für Kapazitäts- und Materialprüfung als ${groupSplitCount} Rotationsgruppen mit bis zu ${Math.ceil(participants / groupSplitCount)} Personen je Gruppe gerechnet. `
            : ui.t("Ohne feste Rotationsgruppen verteilt OCRCraft die Teilnehmenden automatisch über die aktiven Stationen.") + " "}
          {inventory.length > 0
            ? locale === "en" ? `Checks include ${inventory.length} equipment quantities and available outdoor alternatives.` : `Die Planung berücksichtigt ${inventory.length} bekannte Equipment-Bestände. Für Outdoor werden vorhandene Outdoor-Ersatzvarianten berücksichtigt.`
            : ui.t("Es ist kein Equipment-Bestand hinterlegt; mögliche Materialkonflikte werden als unbekannt ausgewiesen.")}
        </p>

        <details className="ui-disclosure mt-2 border-t border-[var(--border)]">
          <summary className="min-h-11 py-3 text-sm font-bold">{locale === "de" ? "Material anpassen" : "Adjust equipment"}</summary>
          <EquipmentAvailabilityPicker options={equipmentOptions} value={quantities} onChange={(id, quantity) => {
            setEquipment({ ...quantities, [id]: quantity });
            invalidateDraft();
          }} />
        </details>
        <details className="ui-disclosure border-t border-[var(--border)]" open={obstacleInventoryDeclared}>
          <summary className="min-h-11 py-3 text-sm font-bold">{ui.t("OCR-Hindernisbestand")}</summary>
          <div className="mt-3">
            <ObstacleAvailabilityPicker
              declared={obstacleInventoryDeclared}
              onDeclaredChange={(declared) => {
                setObstacleInventoryDeclared(declared);
                invalidateDraft();
              }}
              onSelectionChange={(ids) => {
                setAvailableObstacleExerciseIds(ids);
                invalidateDraft();
              }}
              options={obstacleOptions}
              selectedIds={availableObstacleExerciseIds}
            />
          </div>
        </details>
      </div>

      {!manual && !savedId && validSize && hasPlanningAge(ageRange) && <PlanningAvailability input={requestBody()} />}
      {manual && <ManualEditor history={history} input={requestBody()} enabled={validSize && hasPlanningAge(ageRange)} onReady={setReady} />}
      <div className="mt-5 flex flex-wrap justify-end gap-2" data-tour="training-save">
        <button className={buttonClass("primary", "px-5 disabled:opacity-50")} disabled={!validSize || !hasPlanningAge(ageRange) || busy || saving || (manual && (!ready || !!savedId))} onClick={generate} type="button">
          {busy ? ui.t("Plane…") : manual ? copy.review : ui.t("Quickplan erstellen")}
        </button>
        {draft && (!manual || savedId || (revision?.locale === locale && ready)) ? <PlanningSaveButton draft={draft} savedId={savedId} saving={saving} onSave={save} /> : null}
      </div>

      {error ? <div className="mt-4"><Alert tone="danger">{error}</Alert></div> : null}
      {draft && !manual && !savedId && <DraftStationReview draft={draft} input={requestBody()} apply={setDraft} busy={busy || saving || recovery.checking} />}
      {savedId ? <SavedTrainingNotice id={savedId} /> : null}
      {draft && (!manual || savedId || (revision?.locale === locale && ready)) ? <div className="mt-6 border-t border-[var(--border)] pt-6"><TrainingDraftPreview draft={draft} saved={Boolean(savedId)} /></div> : null}
      </fieldset>
    </div>
  );
}

function Select({ label, value, onChange, options }: { readonly label: string; readonly value: string; readonly onChange: (value: string) => void; readonly options: readonly (readonly [string, string])[] }) {
  return <label className="ui-field">{label}<select className={formControlClass} onChange={(event) => onChange(event.target.value)} value={value}>{options.map(([id, text]) => <option key={id} value={id}>{text}</option>)}</select></label>;
}

function OptionalNumberField({ label, value, min, max, placeholder, onChange }: { readonly label: string; readonly value?: number; readonly min: number; readonly max: number; readonly placeholder?: string; readonly onChange: (value: number | undefined) => void }) {
  return <label className="ui-field">{label}<input className={formControlClass} max={max} min={min} onChange={(event) => onChange(event.target.value === "" ? undefined : Math.max(min, Math.min(max, Number(event.target.value) || min)))} placeholder={placeholder} type="number" value={value ?? ""} /></label>;
}
