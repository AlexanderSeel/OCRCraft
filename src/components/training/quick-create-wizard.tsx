"use client";

import { DraftStationReview } from "./station-review";

import { PlanningAvailability } from "./planning-availability";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import type { MainPartProgramming } from "@/domain/training/model";
import { BODY_REGION_OPTIONS } from "@/domain/body-regions";
import { PlanningSizeFields, validPlanningSize } from "./planning-size-fields";

import { PlanningTransfer, equipmentFields } from "./planning-transfer";

import { PlanningSaveButton } from "./planning-save-button";
import { TemplateReview } from "./template-review";
import { SavedTrainingNotice } from "./saved-training-notice";
import { PlanningGroupFields } from "./planning-age-field";
import { ClubVenuePicker } from "./club-venue-picker";
import type { ClubVenueId } from "@/domain/training/club-venues";

import { PlanningEligibilityNotice } from "./planning-eligibility-notice";

import Link from "@/components/navigation/app-link";
import { PlanningRecoveryNotice } from "./planning-recovery-notice";
import { usePlanningRecovery } from "./use-planning-recovery";
import { QUICK_CREATE_RECOVERY_KEY, quickCreateRecoverySchema } from "./quick-create-recovery";
import { useMemo, useRef, useState } from "react";
import type { TrainingDraft } from "@/domain/training/draft";
import { CompetitionStylePicker } from "./competition-style-picker";
import { getTeamCompetitionStyle } from "@/domain/training/team-competition-catalog";
import type { TrainingObstacleOption } from "@/server/training/training-draft-repository";
import { BodyFocusSelector } from "./body-focus-selector";
import {
  EquipmentAvailabilityPicker,
  type EquipmentAvailabilityOption,
} from "./equipment-availability-picker";
import {
  ExerciseAutocompletePicker,
  type SelectedExerciseReference,
} from "./exercise-autocomplete-picker";
import { ObstacleAvailabilityPicker } from "./obstacle-availability-picker";
import {
  allowedFocusRegions,
  canSaveDraft,
  formatAgeRange,
  hasPlanningAge,
  parseAgeRange,
  planningDefaults,
  persistTrainingDraft,
  requestTrainingDraft,
  type QuickCreateDraftClientInput,
} from "./quick-create-draft-client";
import { TrainingDraftPreview } from "./training-draft-preview";
import { Alert } from "@/components/ui/feedback";
import { SectionTitle, StepTrack } from "@/components/ui/workspace";
import { Card } from "@/components/ui/card";
import { Disclosure } from "@/components/ui/disclosure";
import { Choice } from "@/components/ui/choice";
import { buttonClass, formControlClass, FormField } from "@/components/ui/form";
import { useLocale } from "@/components/i18n/locale-provider";
import { useToast } from "@/components/ui/toast";

const goalOptions = [
  "Ganzkörper",
  "OCR-Technik",
  "Grip",
  "Kraftausdauer",
  "Laufen",
  "Core",
  "Balance",
  "Koordination",
  "Mobility",
  "Teamwork",
] as const;

const formatOptions = [
  ["circuit", "Zirkel", "Stationen rotieren in festen Intervallen"],
  ["rig-run", "Rig & Run", "Laufabschnitte mit OCR-Stationen kombinieren"],
  ["amrap", "AMRAP", "Eigenes Tempo innerhalb eines Zeitfensters"],
  ["emom", "EMOM", "Planbare Arbeit und Pause pro Minute"],
  ["tabata", "Tabata Style", "Kurze intensive Intervalle"],
  ["run-exercise", "Run + Exercise", "Alle X Meter oder Minuten eine Übung"],
  ["technique", "Technik", "Qualität und Hindernisprogression im Fokus"],
  ["relay", "Team / Relay", "Gruppen- und Staffelvarianten"],
  ["partner", "Partner Workout", "Verbindliche 2er-Teams mit Partner-/Teamwork-Übungen"],
  ["team-competition", "Teamwettkampf", "Strukturierte Team-Komplexe mit Rollen, Runden und gemeinsamem Finisher"],
] as const;

const DEFAULT_FORMATS: readonly string[] = ["rig-run"];

const locationOptions = [
  ["mixed", "Flexibel", "Indoor- und Outdoor-geeignete Übungen zulassen"],
  ["indoor", "Indoor", "Nur Übungen verwenden, die für Indoor-Training geeignet sind"],
  ["outdoor", "Outdoor", "Nur Übungen verwenden, die für Outdoor-Training geeignet sind"],
] as const;

export interface QuickCreateTemplatePreset {
  readonly workout?: {
    readonly counts: readonly number[];
    readonly programming: MainPartProgramming;
    readonly instruction: string;
  };
  readonly key: string;
  readonly title: string;
  readonly audience: "kids" | "youth" | "adults" | "mixed";
  readonly minAge: number | null;
  readonly maxAge: number | null;
  readonly participantCount: number;
  readonly durationMinutes: number;
  readonly goals: readonly string[];
  readonly bodyRegions: readonly string[];
  readonly formats: readonly string[];
  readonly location: "indoor" | "outdoor" | "mixed";
  readonly intensity: "technique" | "balanced" | "conditioning";
}

export interface QuickCreateGroupPreset {
  readonly id: string;
  readonly name: string;
  readonly youthSafetyProfileName: string | null;
  readonly audience: "kids" | "youth" | "adults" | "mixed";
  readonly minAge: number | null;
  readonly maxAge: number | null;
  readonly participantCount: number;
  readonly durationMinutes: number | null;
  readonly defaultLocation: "indoor" | "outdoor" | "mixed";
  readonly defaultEquipment: readonly {
    readonly equipmentId: string;
    readonly quantityAvailable: number;
  }[];
  readonly skillDistribution: {
    readonly beginnerPercent: number;
    readonly intermediatePercent: number;
    readonly advancedPercent: number;
  } | null;
  readonly preferredFormats: readonly string[];
  readonly defaultOrganizationMode: "solo" | "team";
  readonly defaultTeamSize: number | null;
  readonly defaultGroupSplitCount: number | null;
  readonly defaultStationGroupSize: number | null;
}

interface QuickCreateWizardProps {
  readonly initialGroupId?: string;
  readonly initialTemplate?: QuickCreateTemplatePreset;
  readonly templatePresets?: readonly QuickCreateTemplatePreset[];
  readonly equipmentOptions: readonly EquipmentAvailabilityOption[];
  readonly obstacleOptions?: readonly TrainingObstacleOption[];
  readonly groupPresets?: readonly QuickCreateGroupPreset[];
}

function toggleValue(values: readonly string[], value: string): string[] {
  return values.includes(value)
    ? values.filter((entry) => entry !== value)
    : [...values, value];
}

function equipmentStateFromCatalog(
  equipmentOptions: readonly EquipmentAvailabilityOption[],
): Readonly<Record<string, string>> {
  return Object.fromEntries(equipmentOptions.flatMap((option) =>
    option.quantityAvailable == null ? [] : [[option.id, String(option.quantityAvailable)]]
  ));
}

function ageRangeForTemplate(template: QuickCreateTemplatePreset): string {
  return formatAgeRange(template.minAge, template.maxAge);
}

function groupValues(preset: QuickCreateGroupPreset, equipment: readonly EquipmentAvailabilityOption[]) {
  return {
    ...preset,
    ages: formatAgeRange(preset.minAge, preset.maxAge),
    formats: preset.preferredFormats.length ? preset.preferredFormats : DEFAULT_FORMATS,
    equipment: preset.defaultEquipment.length
      ? Object.fromEntries(preset.defaultEquipment.map((item) => [item.equipmentId, String(item.quantityAvailable)]))
      : equipmentStateFromCatalog(equipment),
  };
}

export function QuickCreateWizard({
  initialGroupId,
  initialTemplate,
  templatePresets = [],
  equipmentOptions,
  obstacleOptions = [],
  groupPresets = [],
}: QuickCreateWizardProps) {
  const ui = useScreenCopy();
  const { dictionary, locale } = useLocale();
  const { pushToast, updateToast } = useToast();
  const [initialGroup] = useState(() => {
    const group = groupPresets.find((candidate) => candidate.id === initialGroupId);
    return group && groupValues(group, equipmentOptions);
  });
  const recoveryKey = initialGroupId
    ? `${QUICK_CREATE_RECOVERY_KEY}:group:${initialGroupId}`
    : QUICK_CREATE_RECOVERY_KEY;
  const [step, setStep] = useState(1);
  const [selectedGroupId, setSelectedGroupId] = useState(initialGroupId ?? "");
  const [selectedTemplateKey, setSelectedTemplateKey] = useState(initialTemplate?.key ?? "");
  const [pendingTemplate, setPendingTemplate] = useState<QuickCreateTemplatePreset>();
  const [groupType, setGroupType] = useState(initialGroup?.audience ?? initialTemplate?.audience ?? planningDefaults.audience);
  const [ageRange, setAgeRange] = useState(() => initialGroup?.ages ?? (initialTemplate ? ageRangeForTemplate(initialTemplate) : planningDefaults.ageRange));
  const [participantCount, setParticipantCount] = useState(initialGroup?.participantCount ?? initialTemplate?.participantCount ?? planningDefaults.participants);
  const [duration, setDuration] = useState(initialGroup?.durationMinutes ?? initialTemplate?.durationMinutes ?? planningDefaults.duration);
  const [groupSplitCount, setGroupSplitCount] = useState<number | undefined>(initialGroup?.defaultGroupSplitCount ?? undefined);
  const [groupOrganizationMode, setGroupOrganizationMode] = useState<"solo" | "team">(initialGroup?.defaultOrganizationMode ?? "solo");
  const [groupTeamSize, setGroupTeamSize] = useState<number | undefined>(initialGroup?.defaultTeamSize ?? undefined);
  const [stationGroupSizeTarget, setStationGroupSizeTarget] = useState<number | undefined>(initialGroup?.defaultStationGroupSize ?? undefined);
  const [goals, setGoals] = useState<readonly string[]>(initialTemplate?.goals ?? ["Ganzkörper", "OCR-Technik"]);
  const [bodyRegions, setBodyRegions] = useState<readonly string[]>(initialTemplate?.bodyRegions ?? ["forearms-grip", "core"]);
  const [avoidBodyRegions, setAvoidBodyRegions] = useState<readonly string[]>([]);
  const [preferredExercises, setPreferredExercises] = useState<readonly SelectedExerciseReference[]>([]);
  const [formats, setFormats] = useState<readonly string[]>(initialGroup?.formats ?? initialTemplate?.formats ?? DEFAULT_FORMATS);
  const [competitionStyleKey, setCompetitionStyleKey] = useState("");
  const [venueId, setVenueId] = useState<ClubVenueId | undefined>();
  const [location, setLocation] = useState(initialGroup?.defaultLocation ?? initialTemplate?.location ?? "mixed");
  const [availableEquipment, setAvailableEquipment] = useState<Readonly<Record<string, string>>>(() =>
    initialGroup?.equipment ?? equipmentStateFromCatalog(equipmentOptions),
  );
  const [obstacleInventoryDeclared, setObstacleInventoryDeclared] = useState(false);
  const [availableObstacleExerciseIds, setAvailableObstacleExerciseIds] = useState<readonly string[]>(() =>
    obstacleOptions.map((option) => option.id),
  );
  const [intensity, setIntensity] = useState(initialTemplate?.intensity ?? "balanced");
  const [draft, setDraft] = useState<TrainingDraft | null>(null);
  const [generating, setGenerating] = useState(false);
  const [generationError, setGenerationError] = useState<string | null>(null);
  const [sessionTitle, setSessionTitle] = useState(initialTemplate?.title ?? "");
  const [persisting, setPersisting] = useState(false);
  const [persistenceError, setPersistenceError] = useState<string | null>(null);
  const [persistedId, setPersistedId] = useState<string | null>(null);

  const recovery = usePlanningRecovery(recoveryKey, quickCreateRecoverySchema, { step, selectedGroupId, selectedTemplateKey, groupType, ageRange, participantCount, duration, groupSplitCount, groupOrganizationMode, groupTeamSize, stationGroupSizeTarget, goals, bodyRegions, avoidBodyRegions, preferredExercises, formats, competitionStyleKey, location, venueId, availableEquipment, obstacleInventoryDeclared, availableObstacleExerciseIds, intensity, sessionTitle }, (restored) => {
    setStep(restored.step);
    setSelectedGroupId(initialGroupId ?? restored.selectedGroupId);
    setSelectedTemplateKey(restored.selectedTemplateKey);
    setGroupType(restored.groupType);
    setAgeRange(restored.ageRange);
    setParticipantCount(restored.participantCount);
    setDuration(restored.duration);
    setGroupSplitCount(restored.groupSplitCount);
    setGroupOrganizationMode(restored.groupOrganizationMode);
    setGroupTeamSize(restored.groupTeamSize);
    setStationGroupSizeTarget(restored.stationGroupSizeTarget);
    setGoals(restored.goals);
    setBodyRegions(restored.bodyRegions);
    setAvoidBodyRegions(restored.avoidBodyRegions);
    setPreferredExercises(restored.preferredExercises);
    setFormats(restored.formats);
    setCompetitionStyleKey(restored.competitionStyleKey);
    setLocation(restored.venueId ? "outdoor" : restored.location);
    setVenueId(restored.venueId);
    setAvailableEquipment(restored.availableEquipment);
    setObstacleInventoryDeclared(restored.obstacleInventoryDeclared);
    setAvailableObstacleExerciseIds(restored.availableObstacleExerciseIds);
    setIntensity(restored.intensity);
    setSessionTitle(restored.sessionTitle);
    invalidateDraft();
  }, { draft, savedId: persistedId, input: currentDraftInput, onReviewed: setDraft });

  const regionName = (id: string) => {
    const region = BODY_REGION_OPTIONS.find(option => option.id === id);
    return region ? (locale === "en" ? region.labelEn : region.labelDe) : id;
  };
  const formatNames = formats.map(id => ui.label(formatOptions.find(([value]) => value === id)?.[1] ?? id));
  const selectedPreset = groupPresets.find((preset) => preset.id === selectedGroupId);
  const unavailableGroup = Boolean(selectedGroupId && !selectedPreset);
  const ages = parseAgeRange(ageRange);
  function templateFit(template: QuickCreateTemplatePreset) {
    if (ages.minAge == null || (template.minAge != null && ages.minAge < template.minAge) ||
      (template.maxAge != null && (ages.maxAge == null || ages.maxAge > template.maxAge))) return 0;
    return template.audience === groupType ? 2 : template.audience === "mixed" ? 1 : 0;
  }
  const rankedTemplates = [...templatePresets].sort((a, b) => templateFit(b) - templateFit(a));
  const selectedTemplate = templatePresets.find((template) => template.key === selectedTemplateKey);
  const workout = selectedTemplate?.audience === groupType && formats.length === 1
    && formats[0] === selectedTemplate.formats[0] ? selectedTemplate.workout : undefined;
  const selectedLocation = locationOptions.find(([id]) => id === location);
  const selectedObstacleNames = useMemo(
    () => obstacleOptions.filter((option) => availableObstacleExerciseIds.includes(option.id)).map((option) => option.name),
    [availableObstacleExerciseIds, obstacleOptions],
  );
  const durationOptions = useMemo(
    () => [...new Set([45, 60, 75, 90, 120, duration])].sort((a, b) => a - b),
    [duration],
  );
  const derivedGroupSplitCount = groupOrganizationMode === "solo" && groupSplitCount == null && stationGroupSizeTarget != null
    ? Math.ceil(participantCount / stationGroupSizeTarget)
    : undefined;
  const requestedGroupSplitCount = groupSplitCount ?? derivedGroupSplitCount;
  const effectiveGroupSplitCount = groupOrganizationMode === "solo" && requestedGroupSplitCount != null
    ? Math.max(1, Math.min(20, participantCount, requestedGroupSplitCount))
    : undefined;
  const maxRotationGroupSize = effectiveGroupSplitCount == null
    ? undefined
    : Math.ceil(participantCount / effectiveGroupSplitCount);
  const validSize = validPlanningSize(participantCount, duration);
  const canContinue = useMemo(() => {
    if (step === 1) return validSize && !unavailableGroup && hasPlanningAge(ageRange);
    if (step === 2) return goals.length > 0;
    if (step === 3) return formats.length > 0 && (!formats.includes("team-competition") || competitionStyleKey.length > 0);
    return true;
  }, [ageRange, competitionStyleKey, formats, goals.length, step, unavailableGroup, validSize]);

  function invalidateDraft() {
    setDraft(null);
    setGenerationError(null);
    setPersistenceError(null);
    setPersistedId(null);
  }

  function applyGroupPreset(groupId: string) {
    setSelectedGroupId(groupId);
    const preset = groupPresets.find((candidate) => candidate.id === groupId);
    if (!preset) {
      setGroupOrganizationMode("solo");
      setGroupTeamSize(undefined);
      setGroupSplitCount(undefined);
      setStationGroupSizeTarget(undefined);
      invalidateDraft();
      return;
    }

    const values = groupValues(preset, equipmentOptions);
    setGroupType(preset.audience);
    setAgeRange(values.ages);
    setParticipantCount(preset.participantCount);
    if (preset.durationMinutes != null) setDuration(preset.durationMinutes);
    setLocation(preset.defaultLocation);
    setVenueId(undefined);
    setAvailableEquipment(values.equipment);
    setFormats(values.formats);
    setGroupOrganizationMode(preset.defaultOrganizationMode);
    setGroupTeamSize(preset.defaultTeamSize ?? undefined);
    setGroupSplitCount(preset.defaultGroupSplitCount ?? undefined);
    setStationGroupSizeTarget(preset.defaultStationGroupSize ?? undefined);
    invalidateDraft();
  }

  function templateTitle(template: QuickCreateTemplatePreset) {
    return !sessionTitle || sessionTitle === selectedTemplate?.title ? template.title : sessionTitle;
  }

  function applyTemplate(template: QuickCreateTemplatePreset) {
    setPendingTemplate(undefined);
    setSelectedTemplateKey(template.key);
    if (!selectedGroupId) {
      setGroupType(template.audience);
      setAgeRange(ageRangeForTemplate(template));
      setParticipantCount(template.participantCount);
      setDuration(template.durationMinutes);
      setFormats(template.formats);
      if (!template.formats.includes("team-competition")) setCompetitionStyleKey("");
      setLocation(template.location);
      setVenueId(undefined);
    }
    setGoals(template.goals);
    setBodyRegions(allowedFocusRegions(template.bodyRegions, avoidBodyRegions));
    setIntensity(template.intensity);
    setSessionTitle(templateTitle(template));
    invalidateDraft();
  }

  function toggleFocusRegion(regionId: string) {
    const selecting = !bodyRegions.includes(regionId);
    setBodyRegions(toggleValue(bodyRegions, regionId));
    if (selecting) {
      setAvoidBodyRegions((current) => current.filter((id) => id !== regionId));
    }
    invalidateDraft();
  }

  function toggleAvoidRegion(regionId: string) {
    const selecting = !avoidBodyRegions.includes(regionId);
    setAvoidBodyRegions(toggleValue(avoidBodyRegions, regionId));
    if (selecting) {
      setBodyRegions((current) => current.filter((id) => id !== regionId));
    }
    invalidateDraft();
  }

  function applyCompetitionStyle(key: string) {
    setCompetitionStyleKey(key);
    const style = getTeamCompetitionStyle(key);
    if (!style) {
      invalidateDraft();
      return;
    }
    setFormats(style.formats);
    setGoals(style.goals);
    setIntensity(style.intensity);
    setGroupSplitCount(undefined);
    invalidateDraft();
  }

  function currentDraftInput(): QuickCreateDraftClientInput {
    const competitionStyle = getTeamCompetitionStyle(competitionStyleKey);
    const competitionActive = formats.includes("team-competition") && competitionStyle != null;
    return {
      templateKey: selectedTemplateKey || undefined,
      competitionStyleKey: competitionActive ? competitionStyle.key : undefined,
      groupId: selectedGroupId || undefined,
      groupType,
      ageRange,
      locale,
      participantCount,
      durationMinutes: duration,
      goals,
      bodyRegions,
      avoidBodyRegions,
      formats,
      location,
      venueId,
      organizationMode: competitionActive || formats.includes("partner") ? "team" : groupOrganizationMode,
      teamSize: competitionActive
        ? competitionStyle.teamSize
        : formats.includes("partner")
          ? 2
          : groupOrganizationMode === "team"
            ? groupTeamSize ?? 2
            : undefined,
      groupSplitCount: competitionActive || formats.includes("partner") || groupOrganizationMode === "team"
        ? undefined
        : effectiveGroupSplitCount,
      mainPartCount: competitionActive ? competitionStyle.mainPartTitlesDe.length : workout?.counts.length,
      mainPartExerciseCounts: competitionActive ? competitionStyle.mainPartExerciseCounts : workout?.counts,
      mainPartProgramming: competitionActive ? competitionStyle.mainPartProgramming : workout?.counts.map(() => workout.programming),
      availableEquipment: Object.entries(availableEquipment).flatMap(([equipmentId, quantity]) =>
        quantity.trim() === "" ? [] : [{ equipmentId, quantityAvailable: Number(quantity) }]
      ),
      availableObstacleExerciseIds: obstacleInventoryDeclared ? availableObstacleExerciseIds : undefined,
      intensity,
      preferredExerciseIds: preferredExercises.map((item) => item.id),
    };
  }

  async function generateDraft() {
    const toastId = pushToast({
      tone: "loading",
      title: ui.t("Training wird geplant"),
      message: ui.t("OCRCraft stellt den Entwurf zusammen und prüft die Sicherheitsregeln."),
    });
    setGenerating(true);
    setGenerationError(null);
    setPersistenceError(null);
    try {
      const nextDraft = await requestTrainingDraft(currentDraftInput());
      setPersistedId(null);
      setDraft(nextDraft);
      updateToast(toastId, {
        tone: "info",
        title: dictionary.trainingValidation.created,
        message: dictionary.trainingValidation.review,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : ui.t("Trainingsentwurf konnte nicht erstellt werden.");
      setGenerationError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Planung fehlgeschlagen"), message });
    } finally {
      setGenerating(false);
    }
  }

  async function saveDraft() {
    if (persistedId || generating || persisting || recovery.checking || !canSaveDraft(draft)) return;
    const toastId = pushToast({ tone: "loading", title: ui.t("Training wird gespeichert") });
    setPersisting(true);
    setPersistenceError(null);
    try {
      const result = await persistTrainingDraft(currentDraftInput(), sessionTitle, draft, recovery.saveId());
      setDraft(result.draft);
      setPersistedId(result.id);
      recovery.saved();
      updateToast(toastId, {
        tone: "success",
        title: ui.t("Training gespeichert"),
        message: ui.t("Die geprüfte Einheit wurde im Trainingskatalog gespeichert."),
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : ui.t("Trainingsentwurf konnte nicht gespeichert werden.");
      setPersistenceError(message);
      updateToast(toastId, { tone: "error", title: ui.t("Speichern fehlgeschlagen"), message });
    } finally {
      setPersisting(false);
    }
  }

  const stepHeader = useRef<HTMLElement>(null);
  function goToStep(next: number) {
    setStep(next);
    requestAnimationFrame(() => {
      stepHeader.current?.focus({ preventScroll: true });
      stepHeader.current?.scrollIntoView({ block: "start" });
    });
  }

  return (
    <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_330px]" data-quick-create-ready={recovery.initialized} data-quick-create-root>
      <fieldset className="wizard-fields min-w-0" aria-busy={!recovery.initialized} disabled={!recovery.initialized || generating || persisting || recovery.checking}>
      <PlanningRecoveryNotice {...recovery} pending={Boolean(recovery.pending)} testId="quick-create-recovery" />
      <PlanningTransfer planner="wizard" scopedGroup={initialGroupId} input={currentDraftInput()} groups={groupPresets} busy={generating || persisting || recovery.checking}
        equipment={equipmentOptions} obstacles={obstacleOptions} pending={Boolean(recovery.pending)} onApply={(values) => {
          setSelectedGroupId(values.groupId ?? "");
          setGroupType(values.audience);
          setParticipantCount(values.participantCount);
          setGroupOrganizationMode(values.organizationMode);
          setGroupTeamSize(values.teamSize);
          setStationGroupSizeTarget(undefined);
          setStep(1);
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
          invalidateDraft();
        }} />
      {unavailableGroup ? <Alert tone="danger">{dictionary.planningGroup.unavailable}</Alert> : null}
      <PlanningEligibilityNotice />
      <Card className="min-w-0 overflow-hidden">
        <header ref={stepHeader} tabIndex={-1} aria-label={locale === "de" ? `Schritt ${step} von 5` : `Step ${step} of 5`} className="scroll-mt-20 border-b border-[var(--border)] px-4 py-3 sm:px-6">
          <StepTrack current={step} label={locale === "de" ? `Schritt ${step} von 5` : `Step ${step} of 5`}
            steps={[ui.t("Gruppe"), ui.t("Ziele"), ui.t("Ablauf"), ui.t("Intensität"), ui.t("Prüfen")]} />
          {step < 5 && <p className="mt-1 text-sm text-[var(--muted)] xl:hidden">{selectedPreset?.name ?? dictionary.planningAge[groupType]} · {ageRange} · {participantCount} {locale === "de" ? "Personen" : "participants"} · {duration} min · {goals.map(ui.label).join(" / ")}</p>}
        </header>

        <div className="p-4 sm:p-6">
          {selectedTemplate ? (
            <div className="mb-5 flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[var(--accent-strong)] bg-[var(--accent-soft)] p-4">
              <div>
                <div className="text-xs font-black uppercase tracking-[0.1em]">{ui.t("Vorlage geladen")}</div>
                <div className="mt-1 font-black">{selectedTemplate.title}</div>
                {workout && duration === selectedTemplate.durationMinutes && <p className="mt-1 text-sm">{workout.instruction}</p>}
                <p className="mt-1 text-xs opacity-80">{selectedPreset ? dictionary.planningGroup.template : ui.t("Die Vorlage bleibt beim Speichern als Quelle vermerkt.")}</p>
              </div>
              <Link className={buttonClass("secondary")} href="/training/templates">{ui.t("Vorlagenkatalog")}</Link>
            </div>
          ) : null}
          {step === 1 ? (
            <div data-tour="quick-create-audience">
              <SectionTitle as="h3" icon="team" title={ui.t("Für wen und wie lange?")} />

              <div className="wizard-presets">
              {templatePresets.length > 0 ? (
                <FormField label={ui.t("Trainingsvorlage auswählen")} hint={selectedPreset ? dictionary.planningGroup.template : ui.t("Alle Angaben bleiben anpassbar.")}>
                  <select className={`${formControlClass} min-w-0`} value={selectedTemplateKey} onChange={(event) => {
                    if (event.target.value) setPendingTemplate(templatePresets.find((item) => item.key === event.target.value));
                    else { setSelectedTemplateKey(""); invalidateDraft(); }
                  }}>
                    <option value="">{ui.t("Ohne Vorlage starten")}</option>
                    {rankedTemplates.map((template) => <option key={template.key} value={template.key}>{template.title} · {ageRangeForTemplate(template)}{!templateFit(template) && (locale === "de" ? " · Gruppe prüfen" : " · Check group")} · {template.durationMinutes} {ui.t("Min.")}</option>)}
                  </select>
                </FormField>
              ) : null}

              {pendingTemplate && <TemplateReview current={currentDraftInput()} template={pendingTemplate}
                title={sessionTitle} nextTitle={templateTitle(pendingTemplate)}
                onClose={() => setPendingTemplate(undefined)} onApply={() => applyTemplate(pendingTemplate)} />}
              {groupPresets.length > 0 ? (
                <div>
                  {initialGroupId ? <strong>{selectedPreset?.name}</strong> : <FormField label={ui.t("Vereinsgruppe als Vorlage")}>
                    <select
                      className={formControlClass}
                      onChange={(event) => applyGroupPreset(event.target.value)}
                      value={selectedGroupId}
                    >
                      <option value="">{ui.t("Eigene Angaben")}</option>
                      {groupPresets.map((preset) => (
                        <option key={preset.id} value={preset.id}>{preset.name}</option>
                      ))}
                    </select>
                  </FormField>}
                  <p className="mt-2 text-xs leading-5 text-[var(--muted)]">{dictionary.planningGroup.hint}</p>
                  {selectedPreset ? (
                    <div className="mt-2 space-y-1 text-sm">
                      <p>{dictionary.planningGroup.profile} · {selectedPreset.youthSafetyProfileName ?? dictionary.planningGroup.standard}</p>
                      {selectedPreset.skillDistribution ? (
                        <p>{dictionary.planningGroup.levels} · {selectedPreset.skillDistribution.beginnerPercent} / {selectedPreset.skillDistribution.intermediatePercent} / {selectedPreset.skillDistribution.advancedPercent} %</p>
                      ) : null}
                    </div>
                  ) : null}
                </div>
              ) : null}

              </div>
              <PlanningGroupFields guided audience={groupType} ageRange={ageRange}
                onChange={(next, ages) => { setGroupType(next); setAgeRange(ages); invalidateDraft(); }} />
              {!validSize ? <Alert tone="danger">{dictionary.planningGroup.limits}</Alert> : null}
              <div className="mt-4 grid gap-4 sm:grid-cols-2">
                <PlanningSizeFields participants={participantCount} duration={duration} options={durationOptions}
            onParticipants={(value) => { setParticipantCount(value); invalidateDraft(); }}
            onDuration={(value) => { setDuration(value); invalidateDraft(); }} />
              </div>
            </div>
          ) : null}

          {step === 2 ? (
            <div data-tour="quick-create-goals">
              <SectionTitle as="h3" icon="run" title={ui.t("Was soll die Einheit erreichen?")} />
              <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Wähle einen klaren Schwerpunkt und optional unterstützende Bereiche.")}</p>
              <div className="mt-5 flex flex-wrap gap-2">
                {goalOptions.map((goal) => (
                  <Choice key={goal} selected={goals.includes(goal)} onSelect={() => {
                    setGoals(toggleValue(goals, goal));
                    invalidateDraft();
                  }}>{ui.label(goal)}</Choice>
                ))}
              </div>

              <div className="mt-8">
                <div className="font-black">{ui.t("Körperregionen")}</div>
                <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Wähle direkt auf der Körperansicht oder über die beschrifteten Bereiche.")}</p>
                <div className="mt-4">
                  <BodyFocusSelector
                    onToggle={toggleFocusRegion}
                    selected={bodyRegions}
                  />
                </div>
              </div>

              <Disclosure className="mt-6 overflow-hidden ui-tile" summaryClassName="flex items-center justify-between gap-3 px-4 py-4 sm:px-5" summary={
                <>
                  <span>
                    <span className="font-black">{ui.t("Bereiche bewusst ausschließen")}</span>
                    <span className="ml-2 rounded-full border border-[var(--border)] bg-[var(--surface)] px-2 py-0.5 text-[11px] font-bold text-[var(--muted)]">
                      {avoidBodyRegions.length} {ui.t("ausgewählt")}
                    </span>
                    <span className="mt-1 block text-xs font-normal leading-5 text-[var(--muted)]">
                      {ui.t("Übungen mit diesen Körperregionen werden aus der deterministischen Planung ausgeschlossen.")}
                    </span>
                  </span>
                  <span aria-hidden="true" className="text-lg font-black text-[var(--muted)]">+</span>
                </>
              }>
                <div className="border-t border-[var(--border)] bg-[var(--surface)] p-4 sm:p-5">
                  <BodyFocusSelector
                    description={ui.t("Wähle Bereiche, die diese Einheit bewusst nicht belasten soll. Wenn ein Bereich hier ausgewählt wird, wird er automatisch aus dem Trainingsfokus entfernt – und umgekehrt. Diese Einstellung ist eine Planungsregel des Trainers, keine medizinische Diagnose.")}
                    onToggle={toggleAvoidRegion}
                    selected={avoidBodyRegions}
                    title={ui.t("Nicht belasten / vermeiden")}
                    visualCompact
                  />
                </div>
              </Disclosure>

              <div className="mt-8 border-t border-[var(--border)] pt-6">
                <ExerciseAutocompletePicker
                  description={ui.t("Optional: echte Übungen oder Hindernisse aus der Bibliothek vormerken. Namen, Aliase, Tags, Equipment und Körperregionen werden durchsucht.")}
                  label={ui.t("Wunschübungen / Hindernisse")}
                  onChange={(items) => {
                    setPreferredExercises(items);
                    invalidateDraft();
                  }}
                  selected={preferredExercises}
                />
              </div>
            </div>
          ) : null}

          {step === 3 ? (
            <div data-tour="quick-create-format">
              <SectionTitle as="h3" icon="mountain" title={ui.t("Wie und wo soll trainiert werden?")} />
              <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Formate lassen sich kombinieren. Ort, Rotationsgruppen, Equipment und optional der reale Hindernisbestand begrenzen die praktische Planung.")}</p>

              <div className="mt-5">
                <div className="text-sm font-black">{ui.t("Trainingsort")}</div>
                <div className="mt-2 grid gap-3 sm:grid-cols-3">
                  {locationOptions.map(([id, label, description]) => (
                    <Choice selected={location === id} key={id} description={ui.label(description)}
                      onSelect={() => {
                        setLocation(id);
                        setVenueId(undefined);
                        invalidateDraft();
                      }}>
                      {ui.label(label)}
                    </Choice>
                  ))}
                </div>
              </div>

              <ClubVenuePicker value={venueId} onChange={(value) => { setVenueId(value); if (value) setLocation("outdoor"); invalidateDraft(); }} />

              <div className="mt-7 border-t border-[var(--border)] pt-6">
                <div className="text-sm font-black">{ui.t("Trainingsformat")}</div>
                <div className="mt-3 grid gap-3 sm:grid-cols-2">
                  {formatOptions.map(([id, label, description]) => (
                    <Choice selected={formats.includes(id)} key={id} description={ui.label(description)}
                      onSelect={() => {
                        const next = toggleValue(formats, id);
                        setFormats(next);
                        if (id === "team-competition" && !next.includes("team-competition")) setCompetitionStyleKey("");
                        invalidateDraft();
                      }}>
                      {ui.label(label)}
                    </Choice>
                  ))}
                </div>
              </div>

              {formats.includes("team-competition") ? (
                <CompetitionStylePicker value={competitionStyleKey} onChange={applyCompetitionStyle} />
              ) : null}

              <div className="mt-6 ui-inset">
                <label className="grid gap-2 text-sm font-black sm:max-w-xs">
                  {ui.t("Rotationsgruppen (optional)")}
                  <input
                    className={formControlClass}
                    max={Math.min(20, Math.max(1, participantCount))}
                    min={1}
                    onChange={(event) => {
                      setGroupSplitCount(event.target.value === ""
                        ? undefined
                        : Math.max(1, Math.min(20, participantCount, Number(event.target.value) || 1)));
                      invalidateDraft();
                    }}
                    placeholder={ui.t("Automatisch")}
                    type="number"
                    value={groupSplitCount ?? ""}
                  />
                </label>
                <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
                  {ui.t("Leer = automatische Verteilung auf die aktiven Stationen. Eine feste Zahl steuert Stationskapazität und parallelen Equipmentbedarf.")}
                  {stationGroupSizeTarget != null && groupSplitCount == null ? ui.locale === "en" ? ` Club default: up to ${stationGroupSizeTarget} people per station group.` : ` Vereinsdefault: maximal ${stationGroupSizeTarget} Personen je Stationsgruppe.` : ""}
                  {effectiveGroupSplitCount != null ? ui.locale === "en" ? ` Groups: ${effectiveGroupSplitCount}, up to ${maxRotationGroupSize} people each.` : ` Aktuell: ${effectiveGroupSplitCount} Gruppen mit bis zu ${maxRotationGroupSize} Personen.` : ""}
                  {groupOrganizationMode === "team" ? ui.locale === "en" ? ` The club uses teams of ${groupTeamSize ?? 2}. Rotation groups are disabled.` : ` Der Verein nutzt Teams mit je ${groupTeamSize ?? 2} Personen. Rotationsgruppen sind deaktiviert.` : ""}
                </p>
              </div>

              <Disclosure className="mt-6 ui-inset" summaryClassName="text-sm font-black" summary={ui.t("Verfügbare Ausrüstung für Zirkel prüfen")}>
                <p className="mt-2 text-sm leading-6 text-[var(--muted)]">
                  {ui.t("Leeres Feld bedeutet unbekannten Bestand; 0 bedeutet nicht vorhanden. Für Zirkel wird der Bedarf aller gleichzeitig belegten Stationen addiert.")}
                </p>
                <div className="mt-4">
                  <EquipmentAvailabilityPicker
                    onChange={(equipmentId, quantity) => {
                      setAvailableEquipment((current) => ({
                        ...current,
                        [equipmentId]: quantity,
                      }));
                      invalidateDraft();
                    }}
                    options={equipmentOptions}
                    value={availableEquipment}
                  />
                </div>
              </Disclosure>

              <Disclosure className="mt-4 ui-inset" open={obstacleInventoryDeclared} summaryClassName="text-sm font-black" summary={ui.t("Verfügbare OCR-Hindernisse")}>
                <p className="mt-2 text-sm leading-6 text-[var(--muted)]">
                  {ui.t("Optionaler harter Filter für Rig, Wand, Netz, Traverse und andere strukturierte Hindernisstationen. Nicht markierte Hindernisse werden weder lokal noch per AI eingeplant.")}
                </p>
                <div className="mt-4">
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
              </Disclosure>
            </div>
          ) : null}

          {step === 4 ? (
            <div data-tour="quick-create-intensity">
              <SectionTitle as="h3" icon="settings" title={ui.t("Wie anspruchsvoll?")} />
              <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Belastungssteuerung darf konfigurierte Sicherheitsregeln nie überschreiben.")}</p>
              <div className="mt-5 grid gap-3 sm:grid-cols-3">
                {([
                  ["technique", ui.t("Technik zuerst"), ui.t("Mehr Qualität, längere Lernfenster")],
                  ["balanced", ui.t("Ausgewogen"), ui.t("Technik und Conditioning kombinieren")],
                  ["conditioning", "Conditioning", ui.t("Mehr Lauf-/Kraftausdauer bei sauberer Technik")],
                ] as const).map(([id, label, description]) => (
                  <Choice selected={intensity === id} key={id} description={description}
                    onSelect={() => {
                      setIntensity(id);
                      invalidateDraft();
                    }}>
                    {ui.label(label)}
                  </Choice>
                ))}
              </div>

              <div className="mt-8 ui-inset">
                <div className="font-black">{ui.t("Automatische Skalierung")}</div>
                <p className="mt-1 text-sm leading-6 text-[var(--muted)]">
                  {ui.t("Schwierige Stationen erhalten Level 1–3. Bei Mixed-Gruppen werden gemeinsame Bewegungsmuster mit unterschiedlichen Griffen, Lasten, Distanzen oder Wiederholungen bevorzugt.")}
                </p>
              </div>
            </div>
          ) : null}

          {step === 5 ? (
            <div data-tour="quick-create-review">
              <SectionTitle as="h3" icon="check" title={ui.t("Entwurf prüfen")} />
              <PlanningAvailability input={currentDraftInput()} />

              <dl className="mt-5 divide-y divide-[var(--border)] overflow-hidden ui-card">
                {[
                  [ui.t("Vereinsgruppe"), selectedPreset?.name ?? ui.t("Keine feste Gruppe")],
                  [dictionary.planningGroup.profile, selectedPreset?.youthSafetyProfileName ?? dictionary.planningGroup.standard],
                  [ui.t("Gruppe"), `${dictionary.planningAge[groupType]} · ${ageRange} · ${participantCount} ${ui.t("Personen")}`],
                  [ui.t("Rotationsgruppen"), effectiveGroupSplitCount != null
                    ? `${effectiveGroupSplitCount} ${ui.t("Gruppen · max.")} ${maxRotationGroupSize} ${ui.t("Personen")}`
                    : ui.t("Automatische Stationsverteilung")],
                  [ui.t("Dauer"), `${duration} ${ui.t("Minuten")}`],
                  [ui.t("Skill-Mix"), selectedPreset?.skillDistribution
                    ? `${selectedPreset.skillDistribution.beginnerPercent}% Beginner · ${selectedPreset.skillDistribution.intermediatePercent}% Intermediate · ${selectedPreset.skillDistribution.advancedPercent}% Advanced`
                    : ui.t("Keine Gruppenverteilung hinterlegt")],
                  [ui.t("Ziele"), goals.map(ui.label).join(", ")],
                  [ui.t("Körperregionen"), bodyRegions.length ? bodyRegions.map(regionName).join(", ") : ui.t("Keine Vorgabe")],
                  [ui.t("Nicht belasten"), avoidBodyRegions.length ? avoidBodyRegions.map(regionName).join(", ") : ui.t("Keine Ausschlüsse")],
                  [ui.t("Wunschübungen"), preferredExercises.length ? preferredExercises.map((item) => item.label).join(", ") : ui.t("Keine Vorgabe")],
                  [ui.t("Ort"), ui.label(selectedLocation?.[1] ?? location)],
                  [dictionary.venues.title, venueId ? dictionary.venues.names[venueId] : dictionary.venues.none],
                  [ui.t("Formate"), formatNames.join(", ")],
                  [ui.t("Hindernisse"), obstacleInventoryDeclared
                    ? selectedObstacleNames.length > 0
                      ? `${selectedObstacleNames.length} ${ui.t("Stationen verfügbar")}: ${selectedObstacleNames.join(", ")}`
                      : ui.t("Explizit keine Hindernisstation verfügbar")
                    : ui.t("Bestand nicht eingeschränkt")],
                  [ui.t("Ausrichtung"), intensity === "technique" ? ui.t("Technik zuerst") : intensity === "balanced" ? ui.t("Ausgewogen") : "Conditioning"],
                ].map(([label, value]) => (
                  <div className="grid gap-1 px-4 py-3 sm:grid-cols-[140px_1fr]" key={label}>
                    <dt className="text-sm font-bold text-[var(--muted)]">{label}</dt>
                    <dd className="text-sm font-bold">{value}</dd>
                  </div>
                ))}
              </dl>

              {draft ? (
                <label className="mt-5 grid gap-2 text-sm font-bold">
                  {ui.t("Trainingstitel")}
                  <input
                    className={formControlClass}
                    maxLength={120}
                    readOnly={Boolean(persistedId)}
                    onChange={(event) => setSessionTitle(event.target.value)}
                    placeholder={ui.t("z. B. OCR Technik & Ausdauer Dienstag")}
                    value={sessionTitle}
                  />
                  <span className="font-normal text-[var(--muted)]">{ui.t("Optional. Ohne Titel wird der Standardtitel des Entwurfs verwendet.")}</span>
                </label>
              ) : null}

              {generationError ? (
                <div className="mt-5"><Alert tone="danger"><strong>{ui.t("Entwurf konnte nicht erstellt werden")}</strong><p className="mt-1 font-normal leading-6">{generationError}</p></Alert></div>
              ) : null}

              {persistenceError ? (
                <div className="mt-5"><Alert tone="danger"><strong>{ui.t("Entwurf konnte nicht gespeichert werden")}</strong><p className="mt-1 font-normal leading-6">{persistenceError}</p></Alert></div>
              ) : null}

              {persistedId ? <SavedTrainingNotice id={persistedId} showList /> : null}

              {draft && !persistedId && <DraftStationReview draft={draft} input={currentDraftInput()} apply={setDraft} busy={generating || persisting || recovery.checking} />}
              {draft ? <TrainingDraftPreview draft={draft} saved={Boolean(persistedId)} /> : null}
            </div>
          ) : null}
        </div>

        <footer className="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--border)] p-5 sm:p-6" data-tour="training-save">
          <button
            className={buttonClass("secondary", "px-4")}
            disabled={step === 1 || generating || persisting}
            onClick={() => goToStep(step - 1)}
            type="button"
          >
            {ui.t("Zurück")}
          </button>
          {step < 5 ? (
            <button
              className={buttonClass("primary", "px-5")}
              disabled={!canContinue}
              onClick={() => goToStep(step + 1)}
              type="button"
            >
              {ui.t("Weiter")}
            </button>
          ) : (
            <div className="flex flex-wrap justify-end gap-2" data-tour="quick-create-actions">
              <button
                className={buttonClass(draft ? "secondary" : "primary", "px-5")}
                disabled={!validSize || unavailableGroup || !hasPlanningAge(ageRange) || generating || persisting}
                onClick={() => void generateDraft()}
                type="button"
              >
                {generating ? ui.t("Entwurf wird erstellt …") : draft ? ui.t("Entwurf neu erstellen") : ui.t("Trainingsentwurf erstellen")}
              </button>
              <PlanningSaveButton draft={draft} savedId={persistedId} saving={persisting} onSave={saveDraft} />
            </div>
          )}
        </footer>
      </Card>
      </fieldset>

      <aside className="space-y-4 self-start xl:sticky xl:top-20">
        <Card className="wizard-summary">
          <SectionTitle icon="plan" title={locale === "de" ? "Dein Training" : "Your session"} />
          <div className="mt-4 space-y-4">
            <div>
              <div className="text-xs text-[var(--muted)]">{ui.t("Gruppe")}</div>
              <div className="mt-1 font-black">{selectedPreset?.name ?? dictionary.planningAge[groupType]} · {participantCount} {locale === "de" ? "Personen" : "participants"}</div>
              <div className="mt-1 text-sm text-[var(--muted)]">{ageRange} {locale === "de" ? "Jahre" : "years"}</div>
            </div>
            {effectiveGroupSplitCount != null ? (
              <div>
                <div className="text-xs text-[var(--muted)]">Rotation</div>
                <div className="mt-1 text-sm font-bold leading-6">{effectiveGroupSplitCount} {ui.t("Gruppen · max.")} {maxRotationGroupSize} {ui.t("Personen")}</div>
              </div>
            ) : null}
            <div>
              <div className="text-xs text-[var(--muted)]">{ui.t("Zeit")}</div>
              <div className="mt-1 font-black">{duration} {ui.t("Minuten")}</div>
            </div>
            <div>
              <div className="text-xs text-[var(--muted)]">{ui.t("Ort")}</div>
              <div className="mt-1 font-black">{ui.label(selectedLocation?.[1] ?? location)}</div>
            </div>
            <div>
              <div className="text-xs text-[var(--muted)]">{ui.t("Fokus")}</div>
              <div className="mt-1 text-sm font-bold leading-6">{goals.map(ui.label).join(" · ") || ui.t("Noch auswählen")}</div>
            </div>
            {avoidBodyRegions.length > 0 ? (
              <div>
                <div className="text-xs text-[var(--muted)]">{ui.t("Nicht belasten")}</div>
                <div className="mt-1 text-sm font-bold leading-6">{avoidBodyRegions.map(regionName).join(" · ")}</div>
              </div>
            ) : null}
            <div>
              <div className="text-xs text-[var(--muted)]">{ui.t("Wunschübungen")}</div>
              <div className="mt-1 text-sm font-bold leading-6">
                {preferredExercises.length ? preferredExercises.map((item) => item.label).join(" · ") : ui.t("Keine Vorgabe")}
              </div>
            </div>
            <div>
              <div className="text-xs text-[var(--muted)]">Format</div>
              <div className="mt-1 text-sm font-bold leading-6">{formatNames.join(" · ") || ui.t("Noch auswählen")}</div>
            </div>
            {obstacleInventoryDeclared ? (
              <div>
                <div className="text-xs text-[var(--muted)]">{ui.t("Hindernisbestand")}</div>
                <div className="mt-1 text-sm font-bold leading-6">
                  {selectedObstacleNames.length > 0 ? `${selectedObstacleNames.length} ${ui.t("Stationen verfügbar")}` : ui.t("Keine Station verfügbar")}
                </div>
              </div>
            ) : null}
          </div>
        </Card>

        <Card className="min-w-0 p-5">
          <div className="font-black">{dictionary.planningSave.review}</div>
          <p className="mt-2 text-sm leading-6 text-[var(--muted)]">
            {dictionary.planningSave.guidance}
          </p>
        </Card>
      </aside>
    </div>
  );
}
