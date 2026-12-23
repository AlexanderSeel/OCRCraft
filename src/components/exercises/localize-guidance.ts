import type { TrainingExerciseGuidance } from "@/server/training/training-exercise-guidance-repository";

// The translation query returns an exercise row even if it has no local details.
// Keep supervision, timing and capacity from the canonical exercise.
export function localizeGuidance(
  original: TrainingExerciseGuidance | undefined,
  translation: TrainingExerciseGuidance | undefined,
): TrainingExerciseGuidance | undefined {
  if (!original || !translation) return original ?? translation;
  const translatedText = Object.fromEntries(Object.entries(translation).filter(([key, value]) =>
    typeof value === "string" && value.trim() && !["exerciseId", "supervision", "difficulty"].includes(key),
  ));
  return {
    ...translation,
    ...original,
    ...translatedText,
    supervision: original.supervision ?? translation.supervision,
    difficulty: original.difficulty ?? translation.difficulty,
    stationCapacity: original.stationCapacity ?? translation.stationCapacity,
    setupSeconds: original.setupSeconds ?? translation.setupSeconds,
    transitionSeconds: original.transitionSeconds ?? translation.transitionSeconds,
    executionSteps: translation.executionSteps.length ? translation.executionSteps : original.executionSteps,
    coachingCues: translation.coachingCues.length ? translation.coachingCues : original.coachingCues,
    commonMistakes: translation.commonMistakes.length ? translation.commonMistakes : original.commonMistakes,
  };
}
