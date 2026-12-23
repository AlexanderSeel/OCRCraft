import type { TrainingDraft } from "@/domain/training/draft";
import { defaultVenueRunningTrigger, getClubVenue } from "@/domain/training/club-venues";
import { getDictionary } from "@/i18n/dictionaries";
import type { MainPartProgramming, PartnerWorkMode } from "@/domain/training/model";
import { analyzeMainPartProgramming } from "@/domain/training/programming-math";
import type { TrainingDraftRequest } from "./training-draft-schema";

const STANDARD_PROGRAMMING: MainPartProgramming = { mode: "standard" };

/**
 * Applies trainer-owned block programming after exercise composition. The AI
 * and local planners may choose exercises, but may not rewrite interval/round/
 * ladder/every-X prescriptions selected by the trainer.
 */
export function applyMainPartProgramming(
  request: TrainingDraftRequest,
  draft: TrainingDraft,
): TrainingDraft {
  const configured = request.mainPartProgramming ?? [];
  const phases = draft.session.phases.map((phase) => {
    if (phase.kind !== "main") return phase;
    return {
      ...phase,
      items: phase.items.map((item) => {
        const index = Math.max(1, item.mainPartIndex ?? 1) - 1;
        let baseProgramming = configured[index] ?? STANDARD_PROGRAMMING;
        if (baseProgramming.mode === "standard" && index === 0) {
          if (request.formats.includes("tabata")) baseProgramming = { mode: "interval", workSeconds: 20, restSeconds: 10 };
          else if (request.formats.includes("emom")) baseProgramming = { mode: "interval", workSeconds: 40, restSeconds: 20 };
          else if (request.formats.includes("run-exercise")) {
            baseProgramming = {
              mode: "every",
              ...defaultVenueRunningTrigger(request.venueId),
              everyWorkSeconds: 40,
              everyRestSeconds: 20,
            };
          }
        }
        baseProgramming = withProgrammingDefaults(baseProgramming);
        return {
          ...item,
          programming: request.formats.includes("partner")
            ? withPartnerDefaults(baseProgramming)
            : baseProgramming,
        };
      }),
    };
  });

  const programmingWarnings = [...buildProgrammingWarnings(
    phases.find((phase) => phase.kind === "main")?.items ?? [],
    request.participantCount,
    request.formats.includes("partner"),
    request.locale,
  )];
  const venue = getClubVenue(request.venueId);
  if (venue) {
    const copy = getDictionary(request.locale).venues;
    programmingWarnings.push(`${copy.names[venue.id]}: ${copy.planningWarning}`);
  }
  return {
    ...draft,
    session: { ...draft.session, phases },
    warnings: [...draft.warnings, ...programmingWarnings],
  };
}

export function mainPartProgrammingLabel(programming: MainPartProgramming | undefined, locale: "de" | "en" = "de"): string {
  const en = locale === "en";
  let base = en ? "Standard / self-paced" : "Standard / frei programmiert";
  if (!programming) return base;
  if (programming.mode === "interval") {
    base = `${programming.rounds ? programming.rounds + " × " : ""}${programming.workSeconds ?? 0}s ${en ? "work" : "Arbeit"} / ${programming.restSeconds ?? 0}s ${en ? "rest" : "Pause"}`;
  } else if (programming.mode === "rounds") {
    const rest = programming.roundRestSeconds ?? 0;
    base = en
      ? `${programming.rounds ?? 1} rounds · for ${programming.scoreMode === "time" ? "time" : "quality"}${rest ? ` · ${rest}s between rounds` : ""}`
      : `${programming.rounds ?? 1} Runden · ${programming.scoreMode === "time" ? "auf Zeit" : "auf Qualität"}${rest ? ` · ${rest}s Rundenpause` : ""}`;
  } else if (programming.mode === "ladder") {
    base = `Ladder ${programming.ladderStart ?? 1}→${programming.ladderEnd ?? 1} · +${programming.ladderStep ?? 1}`;
  } else if (programming.mode === "reverse-ladder") {
    base = `Reverse Ladder ${programming.ladderStart ?? 1}→${programming.ladderEnd ?? 1} · -${programming.ladderStep ?? 1}`;
  } else if (programming.mode === "pyramid") {
    base = `${en ? "Pyramid" : "Pyramide"} ${programming.ladderStart ?? 1}→${programming.ladderEnd ?? 1}→${programming.ladderStart ?? 1} · ${en ? "step" : "Schritt"} ${programming.ladderStep ?? 1}`;
  } else if (programming.mode === "chipper") {
    base = `Chipper · ${programming.chipperRepsPerExercise ?? 20} ${en ? "reps per exercise" : "Wdh./Übung"}`;
  } else if (programming.mode === "every") {
    const unit = programming.everyUnit === "metres" ? "m" : programming.everyUnit === "minutes" ? "Min." : "Checkpoint";
    const trigger = programming.everyUnit === "checkpoint"
      ? `${en ? "Every" : "An jedem"} ${programming.everyValue ?? 1}${en ? "" : "."} ${unit}`
      : `${en ? "Every" : "Alle"} ${programming.everyValue ?? 1} ${unit}`;
    base = `${trigger} · ${programming.everyWorkSeconds ?? 40}s ${en ? "work" : "Arbeit"} / ${programming.everyRestSeconds ?? 20}s Reset`;
  }
  return programming.partnerMode
    ? `${base} · ${partnerWorkModeLabel(programming.partnerMode, programming.partnerSwitchSeconds, en)}`
    : base;
}

function partnerWorkModeLabel(mode: PartnerWorkMode, switchSeconds: number | undefined, en: boolean): string {
  if (en) {
    if (mode === "synchronized") return "Synchronized partners";
    if (mode === "alternating") return `Switch partners every ${switchSeconds ?? 30}s`;
    if (mode === "shared-target") return "Shared partner target";
    return "You go, I go";
  }
  if (mode === "synchronized") return "Partner: synchron";
  if (mode === "alternating") return `Partner: Wechsel alle ${switchSeconds ?? 30}s`;
  if (mode === "shared-target") return "Partner: gemeinsames Ziel";
  return "Partner: You-go-I-go";
}

function withProgrammingDefaults(programming: MainPartProgramming): MainPartProgramming {
  if (programming.mode === "rounds") {
    return { ...programming, roundRestSeconds: programming.roundRestSeconds ?? 0 };
  }
  if (programming.mode === "chipper") {
    return { ...programming, chipperRepsPerExercise: programming.chipperRepsPerExercise ?? 20 };
  }
  if (programming.mode === "every") {
    return {
      ...programming,
      everyWorkSeconds: programming.everyWorkSeconds ?? 40,
      everyRestSeconds: programming.everyRestSeconds ?? 20,
    };
  }
  return programming;
}

function withPartnerDefaults(programming: MainPartProgramming): MainPartProgramming {
  const partnerMode = programming.partnerMode ?? "you-go-i-go";
  return {
    ...programming,
    partnerMode,
    partnerSwitchSeconds: partnerMode === "alternating"
      ? programming.partnerSwitchSeconds ?? 30
      : undefined,
  };
}

export function buildProgrammingWarnings(
  items: readonly TrainingDraft["session"]["phases"][number]["items"][number][],
  participantCount: number,
  partnerWorkout: boolean,
  locale: "de" | "en",
): readonly string[] {
  const warnings: string[] = [];
  if (partnerWorkout && participantCount % 2 !== 0) {
    warnings.push(`Partner Workout: ${participantCount} Teilnehmende ergeben keine vollständigen Paare. Plane eine rotierende dritte Person oder ein bewusstes Wechselteam ein.`);
  }

  const blockIndices = [...new Set(items.map((item) => item.mainPartIndex ?? 1))].sort((a, b) => a - b);
  for (const blockIndex of blockIndices) {
    const blockItems = items.filter((item) => (item.mainPartIndex ?? 1) === blockIndex);
    const programming = blockItems[0]?.programming;
    if (!programming) continue;
    const blockSeconds = blockItems.reduce((sum, item) => sum + item.durationMinutes * 60, 0);
    const analysis = analyzeMainPartProgramming(programming, blockSeconds, blockItems.length, locale);
    for (const warning of analysis.warnings) warnings.push(`${locale === "en" ? "Main block" : "Hauptteil"} ${blockIndex}: ${warning}`);

    if (programming.partnerMode === "alternating") {
      const switchSeconds = programming.partnerSwitchSeconds ?? 30;
      if (switchSeconds >= blockSeconds) {
        warnings.push(`Hauptteil ${blockIndex}: Partner-Wechsel nach ${switchSeconds}s ist nicht kürzer als der gesamte Block (${blockSeconds}s).`);
      }
    }
  }
  return warnings;
}
