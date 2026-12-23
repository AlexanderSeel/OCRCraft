"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import type { TrainingItem } from "@/domain/training/model";

const labels = {
  de: { title: "Station und Varianten", supervision: "Aufsicht", normal: "normal", increased: "erhöht", direct: "direkt",
    unknown: "nicht erfasst", setup: "Aufbau", transition: "Wechsel", beginner: "Einstieg", standard: "Standard", advanced: "Fortgeschritten",
    material: "Material je Station", note: "Katalogvarianten vor dem Einsatz auf Alter und Voraussetzungen prüfen." },
  en: { title: "Station and levels", supervision: "Supervision", normal: "normal", increased: "increased", direct: "direct",
    unknown: "not recorded", setup: "Setup", transition: "Transition", beginner: "Beginner", standard: "Standard", advanced: "Advanced",
    material: "Equipment per station", note: "Check age and prerequisites before using a catalog variant." },
} as const;

export function StationGuidance({ item }: { item: TrainingItem }) {
  const { locale } = useLocale();
  const copy = labels[locale];
  const { exercise } = item;
  const requirements = exercise.equipmentRequirements ?? [];
  const seconds = (value?: number) => value == null ? copy.unknown : value + " s";
  return <details className="mt-2 break-words text-xs leading-5">
    <summary className="cursor-pointer py-2 font-bold">{copy.title}</summary>
    <p>{copy.supervision} · {copy[exercise.supervision ?? "unknown"]}</p>
    <p>{copy.setup} · {seconds(exercise.setupSeconds)} / {copy.transition} · {seconds(exercise.transitionSeconds)}</p>
    {requirements.length > 0 && <p>{copy.material} · {requirements.map((r) => r.quantityPerStation + " × " + r.name).join(", ")}</p>}
    <p className="mt-2 text-[var(--muted)]">{copy.note}</p>
    {(["beginner", "standard", "advanced"] as const).map((level) =>
      <p className="mt-1" key={level}><strong>{copy[level]}</strong> · {exercise.catalogLevels?.[level] || copy.unknown}</p>)}
  </details>;
}
