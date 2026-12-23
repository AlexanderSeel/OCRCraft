"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { CheckOption } from "@/components/ui/editor";
import type { TrainingObstacleOption } from "@/server/training/training-draft-repository";
import { buttonClass } from "@/components/ui/form";

interface ObstacleAvailabilityPickerProps {
  readonly options: readonly TrainingObstacleOption[];
  readonly declared: boolean;
  readonly selectedIds: readonly string[];
  readonly onDeclaredChange: (declared: boolean) => void;
  readonly onSelectionChange: (ids: readonly string[]) => void;
}

export function ObstacleAvailabilityPicker({
  options,
  declared,
  selectedIds,
  onDeclaredChange,
  onSelectionChange,
}: ObstacleAvailabilityPickerProps) {
  const ui = useScreenCopy();
  const selected = new Set(selectedIds);

  function toggle(id: string) {
    onSelectionChange(selected.has(id)
      ? selectedIds.filter((candidate) => candidate !== id)
      : [...selectedIds, id]);
  }

  return (
    <div className="space-y-3">
      <CheckOption checked={declared} onChange={(event) => onDeclaredChange(event.target.checked)}>
        <span>
          <span className="block font-black">{ui.t("Vereins-Hindernisbestand berücksichtigen")}</span>
          <span className="mt-1 block text-xs leading-5 text-[var(--muted)]">
            {ui.t("Wenn aktiv, sind OCR-Hindernisübungen nur erlaubt, wenn die zugehörige Station unten verfügbar ist. Normale Übungen bleiben davon unberührt. Eine aktive Liste ohne Auswahl bedeutet bewusst: keine Hindernisstation verfügbar.")}
          </span>
        </span>
      </CheckOption>

      {declared ? (
        options.length > 0 ? (
          <div className="space-y-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="text-xs font-bold text-[var(--muted)]">{selected.size} {ui.t("von")} {options.length} {ui.t("Stationen verfügbar")}</span>
              <div className="flex gap-2">
                <button
                  className={buttonClass("secondary", "min-h-9 px-3 py-1.5 text-xs")}
                  onClick={() => onSelectionChange(options.map((option) => option.id))}
                  type="button"
                >
                  {ui.t("Alle")}
                </button>
                <button
                  className={buttonClass("secondary", "min-h-9 px-3 py-1.5 text-xs")}
                  onClick={() => onSelectionChange([])}
                  type="button"
                >
                  {ui.t("Keine")}
                </button>
              </div>
            </div>
            <div className="grid max-h-80 gap-2 overflow-y-auto pr-1 sm:grid-cols-2">
              {options.map((option) => (
                <CheckOption key={option.id} checked={selected.has(option.id)} onChange={() => toggle(option.id)}>
                  <span className="min-w-0">
                    <span className="block font-black">{option.name}</span>
                    <span className="mt-1 block text-xs leading-5 text-[var(--muted)]">
                      {metadata(option, ui)}
                    </span>
                  </span>
                </CheckOption>
              ))}
            </div>
          </div>
        ) : (
          <p className="rounded-lg border border-dashed border-[var(--border)] p-3 text-xs text-[var(--muted)]">
            {ui.t("Im aktuellen Katalog sind keine Übungen mit strukturierter Hindernis-Guidance vorhanden.")}
          </p>
        )
      ) : null}
    </div>
  );
}

function metadata(option: TrainingObstacleOption, ui: ReturnType<typeof useScreenCopy>): string {
  const parts: string[] = [];
  if (option.stationCapacity != null) parts.push(`${ui.t("Kapazität")} ${option.stationCapacity}`);
  if (option.heightCm != null) parts.push(`${ui.t("Höhe")} ${option.heightCm} cm`);
  if (option.spanCm != null) parts.push(`${ui.t("Spannweite")} ${option.spanCm} cm`);
  if (option.reachCm != null) parts.push(`${ui.t("Reichhöhe")} ${option.reachCm} cm`);
  return parts.length > 0 ? parts.join(" · ") : ui.t("OCR-Hindernisstation");
}
