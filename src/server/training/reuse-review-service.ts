import "server-only";
import { applyDayQuantities, type TrainingDay } from "./training-day";
import { createHash } from "node:crypto";
import { bodyRegionsOverlap } from "@/domain/body-regions";
import { inferTrainingPhase, toExerciseReference } from "@/domain/training/draft";
import { TRAINING_FORMATS, TRAINING_PHASES, type TrainingSession } from "@/domain/training/model";
import { validateTrainingSession } from "@/domain/training/validation";
import { listClubGroups } from "../groups/group-repository";
import { getTrainingSessionById } from "./training-session-repository";
import { getLatestTrainingGeneration } from "./training-generation-repository";
import { listTrainingEquipmentOptions } from "./training-draft-repository";
import { loadPlanningCandidates } from "./training-candidate-service";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { effectiveTrainingLocation } from "@/domain/training/club-venues";

export class ReuseConflict extends Error {}

export async function reviewReuse(firstId: string, secondId?: string, day?: TrainingDay, locale: "de" | "en" = "de") {
  const en = locale === "en";
  const sources = await Promise.all((secondId ? [firstId, secondId] : [firstId]).map(async (id) => {
    const [session, history] = await Promise.all([getTrainingSessionById(id), getLatestTrainingGeneration(id)]);
    if (!session) throw new ReuseConflict(en ? "A source session is missing." : "Eine Quelle fehlt.");
    return { session, request: history?.request };
  }));
  const [{ session: first, request: original }, second] = sources;
  const [groups, equipment] = await Promise.all([listClubGroups(false), listTrainingEquipmentOptions(locale)]);
  const club = groups.find(({ id }) => id === first.groupId);
  if (first.groupId && !club) throw new ReuseConflict(en ? "The group is no longer active." : "Die Gruppe ist nicht mehr aktiv.");
  if (second && (second.session.groupId !== first.groupId ||
      second.session.organizationMode !== first.organizationMode || second.session.teamSize !== first.teamSize ||
      second.session.groupSplitCount !== first.groupSplitCount)) {
    throw new ReuseConflict(en ? "The groups or team settings differ. Align them in the builder before combining." : "Gruppe oder Organisation weicht ab. Gleiche die Vorgaben vor dem Kombinieren im Builder an.");
  }

  const stockLimits = new Map<string, number>();
  for (const item of equipment) if (item.quantityAvailable != null) stockLimits.set(item.id, item.quantityAvailable);
  for (const item of [...club?.defaultEquipment ?? [], ...sources.flatMap(({ request }) => request?.availableEquipment ?? [])]) {
    stockLimits.set(item.equipmentId, Math.min(stockLimits.get(item.equipmentId) ?? Infinity, item.quantityAvailable));
  }
  const stock = applyDayQuantities(stockLimits, equipment, day?.quantities ?? {});
  if (!stock) throw new ReuseConflict(en ? "Check the quantities against available stock." : "Bitte die Mengen mit dem verfügbaren Bestand abgleichen.");
  const limits = sources.flatMap(({ request }) => request?.availableObstacleExerciseIds ? [request.availableObstacleExerciseIds] : []);
  const allowed = limits[0]?.filter((id) => limits.every((ids) => ids.includes(id)));
  const ages = sources.map(({ request }) => request?.minAge ?? club?.minAge ?? 6);
  if (club?.minAge != null) ages.push(club.minAge);
  const minAge = day?.minAge ?? Math.min(...ages);
  const audience = club?.audience ?? original?.audience ?? "mixed";
  const mixed = sources.some(({ request }) => (request?.audience ?? club?.audience ?? "mixed") !== audience);
  const participantCount = day?.participantCount ?? Math.max(...sources.map(({ request }) => request?.participantCount ?? club?.defaultParticipantCount ?? 16),
    club?.defaultParticipantCount ?? 1);
  const originalLocation = original ? effectiveTrainingLocation(original) : club?.defaultLocation ?? "mixed";
  if (second?.request && (effectiveTrainingLocation(second.request) !== originalLocation ||
      second.request.venueId !== original?.venueId)) throw new ReuseConflict(en ? "The venues differ. Align them in the builder first." : "Die Trainingsorte unterscheiden sich. Bitte zuerst im Builder angleichen.");
  const location = day?.location ?? originalLocation;
  const venueId = day ? day.venueId : original?.venueId;
  const maxAges = sources.map(({ request }) => request?.maxAge ?? club?.maxAge);
  if (club) maxAges.push(club.maxAge);
  const maxAge = maxAges.some((age) => age == null) ? undefined : Math.max(...maxAges.map(Number));
  const avoided = [...new Set(sources.flatMap(({ request }) => request?.avoidBodyRegions ?? []))];
  const youngerGroup = (audience === "adults" && minAge < 18) || (audience === "youth" && minAge < 9);
  const result = trainingDraftRequestSchema.safeParse({
    ...original, groupId: first.groupId ?? undefined, audience: mixed || youngerGroup ? "mixed" : audience, minAge, maxAge,
    participantCount, location, venueId, locale: first.locale, organizationMode: first.organizationMode,
    groupSplitCount: first.groupSplitCount ?? undefined, teamSize: first.teamSize ?? undefined,
    durationMinutes: original?.durationMinutes ?? 75, goals: original?.goals ?? ["OCR"],
    bodyRegions: original?.bodyRegions.filter((region) => !bodyRegionsOverlap(avoided, [region])) ?? [],
    avoidBodyRegions: avoided,
    preferredExerciseIds: original?.preferredExerciseIds ?? [], intensity: original?.intensity ?? "balanced", formats: original?.formats ?? ["free"],
    availableEquipment: [...stock].map(([equipmentId, quantityAvailable]) => ({ equipmentId, quantityAvailable })),
    availableObstacleExerciseIds: allowed,
  });
  if (!result.success) throw new ReuseConflict(en ? "Check current group settings in the builder." : "Aktuelle Gruppenwerte im Builder prüfen.");
  const request = result.data;
  const { candidates, rules } = await loadPlanningCandidates(request);
  const byId = new Map(candidates.map((item) => [item.id, item]));
  const offset = Math.max(0, ...first.phases.filter((phase) => phase.kind === "main")
    .flatMap((phase) => phase.items.map((item) => item.mainPartIndex ?? 1)));
  const issues: string[] = [];
  const phases = TRAINING_PHASES.map((kind, sortOrder) => ({
    kind, sortOrder, id: kind, title: kind,
    items: sources.flatMap(({ session }, sourceIndex) => session.phases.filter((phase) => phase.kind === kind)
      .flatMap((phase) => phase.items.flatMap((item) => {
        const candidate = byId.get(item.exerciseId ?? "");
        const format = TRAINING_FORMATS.find((format) => format === (item.format ?? "free"));
        if (!candidate || !format || inferTrainingPhase(candidate) !== kind || bodyRegionsOverlap(avoided, candidate.bodyRegions)) {
          issues.push(item.exerciseName);
          return [];
        }
        return [{
          id: item.id, exercise: toExerciseReference(candidate), format, durationMinutes: item.durationMinutes,
          programming: item.programming ?? undefined,
          mainPartIndex: kind === "main" ? (item.mainPartIndex ?? 1) + sourceIndex * offset : undefined,
        }];
      }))),
  }));
  if (issues.length) throw new ReuseConflict((en ? "No longer eligible or available · " : "Nicht mehr geeignet oder verfügbar · ") + [...new Set(issues)].join(", "));
  if (phases.some((phase) => !phase.items.length)) throw new ReuseConflict(en ? "A required phase is empty." : "Eine Pflichtphase ist leer.");
  const rows = phases.flatMap(({ items }) => items.map(({ exercise, durationMinutes }) => ({
    name: exercise.name, durationMinutes, capacity: exercise.stationCapacity, supervision: exercise.supervision,
    equipment: exercise.equipmentRequirements?.map((r) => r.quantityPerStation + " × " + r.name) ?? [],
  })));
  const total = rows.reduce((sum, item) => sum + item.durationMinutes, 0);
  const session: TrainingSession = {
    id: firstId, title: first.title, focus: [], phases, totalDurationMinutes: second ? total : first.totalDurationMinutes,
    group: { id: first.groupId ?? "local", name: club?.name ?? "", minAge, maxAge, audience: request.audience,
      participantCount, organizationMode: first.organizationMode, teamSize: request.teamSize, groupSplitCount: request.groupSplitCount },
  };
  const validation = validateTrainingSession(session, rules, request.availableEquipment);
  const errors = validation.filter(({ severity }) => severity === "error");
  if (errors.length) throw new ReuseConflict(errors.map(({ message }) => message).join(" "));
  const revision = createHash("sha256").update(JSON.stringify([sources.map(({ session }) =>
    [session.id,session.updatedAt,session.phases]), request, rules, phases])).digest("hex");
  const [warmup, main, cooldown] = phases;
  const blockCount = Math.max(...main.items.map((item) => item.mainPartIndex ?? 1));
  if (blockCount > 4 || blockCount < 1) throw new ReuseConflict(en ? "The builder supports one to four main parts." : "Der Builder unterstützt ein bis vier Hauptteile.");
  const blocks = Array.from({ length: blockCount }, (_, index) =>
    main.items.filter((item) => item.mainPartIndex === index + 1));
  const context = trainingDraftRequestSchema.safeParse({
    ...request, durationMinutes: total,
    warmupExerciseCount: warmup.items.length, cooldownExerciseCount: cooldown.items.length,
    mainPartCount: blockCount, mainExerciseCount: blocks[0].length,
    mainPartExerciseCounts: blocks.map((items) => items.length),
    mainPartProgramming: blocks.map((items, index) => items[0]?.programming
      ?? (!second ? request.mainPartProgramming[index] : undefined) ?? { mode: "standard" }),
    ...(second && { builderMode: "local", sourceTrainingIds: [firstId, second.session.id], templateKey: undefined,
      preferredExerciseIds: [], competitionStyleKey: undefined,
      formats: [...new Set(main.items.map((item) => item.format))] }),
  });
  if (!context.success) throw new ReuseConflict(en ? "Adjust the duration, station count or formats in the builder before continuing." : "Dauer, Stationsanzahl oder Formate passen nicht in den Builder. Bitte die Vorgaben vor der Übernahme anpassen.");
  return { context: context.data, preview: { revision, rows, group: session.group, total, location, venueId,
    inventory: equipment.map((item) => ({ ...item, quantityAvailable: stockLimits.get(item.id) ?? null })),
    notices: validation.map(({ message }) => message),
    fallback: sources.some(({ request }) => !request), previousCounts: sources.map(({ request }) => request?.participantCount ?? null) } };
}
