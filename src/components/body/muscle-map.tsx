"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { useMemo, useRef, useState, useSyncExternalStore, type MouseEvent } from "react";
import {
  getBodyRegionAntagonists,
  bodyRegionParent,
  detailBodyRegion,
} from "@/domain/body-regions";
import {
  MUSCLE_MAP_PARTS,
  MUSCLE_MAP_PARTS_BY_OPTION,
  MUSCLE_MAP_REFERENCE_SIZE,
  type MuscleMapPart,
} from "@/data/muscle-map-regions";
import {
  clientPointToMuscleMapPoint,
  findMuscleMapPartAtPoint,
} from "./muscle-map-hit-test";
import { RasterMuscleLayer, type RasterMuscleTone } from "./raster-muscle-layer";
import { useResponsiveImageMap } from "./use-responsive-image-map";
import { RegionPicker } from "./region-picker";
import "./muscle-map.css";
import { buttonClass } from "@/components/ui/form";

export type MuscleEmphasis = "primary" | "secondary";
export const MUSCLE_MAP_DEBUG_STORAGE_KEY = "ocrcraft-muscle-map-debug";
const muscleDebugEvent = "ocrcraft-muscle-map-debug-change";
function subscribeDebug(callback: () => void) {
  window.addEventListener("storage", callback);
  window.addEventListener(muscleDebugEvent, callback);
  return () => { window.removeEventListener("storage", callback); window.removeEventListener(muscleDebugEvent, callback); };
}
function readDebugSetting() {
  try { return window.localStorage.getItem(MUSCLE_MAP_DEBUG_STORAGE_KEY) === "true"; } catch { return false; }
}

export interface MuscleMapOption {
  readonly id: string;
  readonly labelDe: string;
  readonly labelEn?: string;
}

export interface MuscleMapValue {
  readonly id: string;
  readonly emphasis?: MuscleEmphasis;
}

interface MuscleMapProps {
  readonly options: readonly MuscleMapOption[];
  readonly value?: readonly MuscleMapValue[];
  readonly onChange?: (value: readonly MuscleMapValue[]) => void;
  readonly mode?: "select" | "emphasis" | "display";
  readonly fieldName?: string;
  readonly emphasisFieldPrefix?: string;
  readonly disabled?: boolean;
  readonly compact?: boolean;
  /** Limits only the raster view; the accessible selection list remains visible. */
  readonly visualCompact?: boolean;
  readonly title?: string;
  readonly description?: string;
  readonly debug?: boolean;
}

const FALLBACK_OPTION_PARTS: Readonly<Record<string, readonly string[]>> = {
  hips: ["hip-flexors"],
  "upper-arms": ["biceps", "triceps"],
  core: ["abs", "obliques", "serratus"],
  shoulders: ["rear-delts"],
  "upper-back": ["traps", "lats"],
};

function toneFor(mode: MuscleMapProps["mode"], value?: MuscleMapValue): RasterMuscleTone {
  if (!value) return "selected";
  if (mode !== "select") return value.emphasis === "secondary" ? "secondary" : "primary";
  return "selected";
}

function optionParts(optionId: string): readonly MuscleMapPart[] {
  if (optionId === "full-body") return MUSCLE_MAP_PARTS;

  const direct = MUSCLE_MAP_PARTS_BY_OPTION.get(optionId) ?? [];
  if (detailBodyRegion(optionId)) return direct;
  const parentIds = new Set([optionId, ...(FALLBACK_OPTION_PARTS[optionId] ?? [])]);
  return MUSCLE_MAP_PARTS.filter(part => parentIds.has(bodyRegionParent(part.optionId)));
}

function optionForPart(part: MuscleMapPart, optionIds: ReadonlySet<string>, detailed = true): string | null {
  if (detailed && optionIds.has(part.optionId)) return part.optionId;
  const parent = bodyRegionParent(part.optionId);
  if (optionIds.has(parent)) return parent;
  if (optionIds.has(part.optionId)) return part.optionId;
  for (const optionId of optionIds) {
    if (FALLBACK_OPTION_PARTS[optionId]?.includes(bodyRegionParent(part.optionId))) return optionId;
  }
  return null;
}

export function MuscleMap({
  options,
  value = [],
  onChange,
  mode = "select",
  fieldName = "muscle",
  emphasisFieldPrefix = "muscleEmphasis:",
  disabled = false,
  compact = false,
  visualCompact = false,
  title: titleOverride,
  description,
  debug = false,
}: MuscleMapProps) {
  const ui = useScreenCopy();
  const displayName = (option: MuscleMapOption) => (ui.locale === "en" && option.labelEn) || option.labelDe;
  const title = titleOverride ?? ui.t("Muskelgruppen");
  const configuredDebug = useSyncExternalStore(subscribeDebug, readDebugSetting, () => false);
  const showDebug = debug || configuredDebug;
  const [internalSelection, setInternalSelection] = useState<MuscleMapValue[]>(() => [...value]);
  const [hoveredPart, setHoveredPart] = useState<MuscleMapPart | null>(null);
  const [debugPoints, setDebugPoints] = useState<readonly [number, number][]>([]);
  const [debugLastHit, setDebugLastHit] = useState<string | null>(null);
  const [detailed, setDetailed] = useState(() => value.some(item => !!detailBodyRegion(item.id)));
  const [showAntagonists, setShowAntagonists] = useState(false);
  const imageRef = useRef<HTMLImageElement>(null);
  const { scaleX, scaleY } = useResponsiveImageMap(imageRef);

  const selection = onChange || mode === "display" || disabled ? value : internalSelection;
  const interactive = mode !== "display" && !disabled;
  const optionById = useMemo(() => new Map(options.map((option) => [option.id, option])), [options]);
  const selectedById = useMemo(() => new Map(selection.map((item) => [item.id, item])), [selection]);
  const optionIds = useMemo(() => new Set(options.map((option) => option.id)), [options]);

  const visibleParts = useMemo(
    () => MUSCLE_MAP_PARTS.filter(
      (part) => optionIds.has(part.optionId) || optionIds.has(bodyRegionParent(part.optionId))
        || [...optionIds].some((optionId) => FALLBACK_OPTION_PARTS[optionId]?.includes(bodyRegionParent(part.optionId))),
    ),
    [optionIds],
  );

  function optionName(id: string) {
    const option = optionById.get(id);
    return option ? displayName(option) : id;
  }

  const hoveredOptionId = hoveredPart ? optionForPart(hoveredPart, optionIds, detailed) : null;
  const antagonistIds = useMemo(() => {
    if (!showAntagonists) return [] as string[];

    const result = new Set<string>();
    const sources = new Set(selection.map((item) => item.id));
    if (hoveredOptionId) sources.add(hoveredOptionId);

    for (const source of sources) {
      for (const antagonist of getBodyRegionAntagonists(source)) {
        if (optionIds.has(antagonist) && !selectedById.has(antagonist)) result.add(antagonist);
      }
    }
    return [...result];
  }, [hoveredOptionId, optionIds, selectedById, selection, showAntagonists]);

  function setSelection(next: readonly MuscleMapValue[]) {
    if (onChange) onChange(next);
    else setInternalSelection([...next]);
  }

  function cycle(id: string) {
    if (!interactive) return;
    const existing = selection.find((item) => item.id === id);
    if (mode === "select") {
      setSelection(existing ? selection.filter((item) => item.id !== id) : [...selection, { id }]);
      return;
    }
    if (!existing) {
      setSelection([...selection, { id, emphasis: "primary" }]);
      return;
    }
    if ((existing.emphasis ?? "primary") === "primary") {
      setSelection(selection.map((item) => item.id === id ? { ...item, emphasis: "secondary" } : item));
      return;
    }
    setSelection(selection.filter((item) => item.id !== id));
  }

  function setEmphasis(id: string, emphasis: MuscleEmphasis) {
    if (!interactive || mode !== "emphasis") return;
    const existing = selectedById.get(id);
    if (!existing) {
      setSelection([...selection, { id, emphasis }]);
      return;
    }
    setSelection(selection.map((item) => item.id === id ? { ...item, emphasis } : item));
  }

  function addAntagonistsToSelection() {
    if (!interactive || mode !== "select" || antagonistIds.length === 0) return;
    setSelection([
      ...selection,
      ...antagonistIds.map((id) => ({ id })),
    ]);
  }

  function referencePoint(event: MouseEvent<HTMLDivElement>) {
    const image = imageRef.current;
    if (!image) return null;
    const rect = image.getBoundingClientRect();
    return clientPointToMuscleMapPoint(
      event.clientX,
      event.clientY,
      rect,
      MUSCLE_MAP_REFERENCE_SIZE.width,
      MUSCLE_MAP_REFERENCE_SIZE.height,
    );
  }

  function hitPart(event: MouseEvent<HTMLDivElement>): MuscleMapPart | null {
    const point = referencePoint(event);
    return point ? findMuscleMapPartAtPoint(visibleParts, point) : null;
  }

  function handleMapMouseMove(event: MouseEvent<HTMLDivElement>) {
    if (!interactive) return;
    setHoveredPart(hitPart(event));
  }

  function handleMapClick(event: MouseEvent<HTMLDivElement>) {
    if (showDebug) {
      const point = referencePoint(event);
      if (point) setDebugPoints((points) => [...points, [Math.round(point.x), Math.round(point.y)]]);
    }
    if (!interactive) return;
    const part = hitPart(event);
    if (!part) {
      if (showDebug) setDebugLastHit(null);
      return;
    }
    if (showDebug) setDebugLastHit(part.labelDe);
    const optionId = optionForPart(part, optionIds, detailed);
    if (optionId) cycle(optionId);
  }

  const debugCoordinates = debugPoints.flatMap(([x, y]) => [x, y]).join(", ");

  const figure = (
    <div className="muscle-figure">
      <div
        className={`relative mx-auto aspect-[376/504] w-full overflow-hidden rounded-2xl border border-[var(--border)] bg-[var(--muscle-canvas)] shadow-[var(--shadow-card)] ${interactive ? "cursor-pointer" : ""}`}
        onClick={handleMapClick}
        onMouseLeave={() => setHoveredPart(null)}
        onMouseMove={handleMapMouseMove}
      >
        {/* Raster anatomy only: pointer hit-testing uses the same reference box as the image. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          alt={ui.t("Detaillierte anatomische Vorder- und Rückansicht zur Auswahl von Muskelgruppen")}
          className="absolute inset-0 block h-full w-full select-none object-fill"
          draggable={false}
          height={MUSCLE_MAP_REFERENCE_SIZE.height}
          ref={imageRef}
          src="/assets/muscle-map-base.webp"
          width={MUSCLE_MAP_REFERENCE_SIZE.width}
        />

        {showAntagonists ? antagonistIds.flatMap((id) => optionParts(id).map((part) => (
          <RasterMuscleLayer key={`antagonist-${id}-${part.id}`} part={part} tone="antagonist" />
        ))) : null}

        {selection.flatMap((item) => optionParts(item.id).map((part) => (
          <RasterMuscleLayer key={`${item.id}-${part.id}`} part={part} tone={toneFor(mode, item)} />
        )))}

        {showDebug ? visibleParts.map((part) => <RasterMuscleLayer key={`debug-${part.id}`} part={part} subtle tone="selected" />) : null}
        {hoveredPart ? <RasterMuscleLayer part={hoveredPart} tone="hover" /> : null}

        {debugPoints.map(([x, y], index) => (
          <span
            aria-hidden="true"
            className="pointer-events-none absolute size-2 -translate-x-1/2 -translate-y-1/2 rounded-full bg-[var(--focus)] ring-2 ring-white"
            key={`${x}-${y}-${index}`}
            style={{ left: x * scaleX, top: y * scaleY }}
          />
        ))}
      </div>

      <div className="region-sides"><span>{ui.t("Vorderseite")}</span><span>{ui.t("Rückseite")}</span></div>
      {interactive && <div className="region-hover">
        {hoveredOptionId ? optionName(hoveredOptionId) : detailed ? ui.t("Detailauswahl · links/rechts aus Sicht der dargestellten Person") : ui.t("Auswahl ganzer Muskelgruppen")}
      </div>}
    </div>
  );

  return (
    <div className="muscle-map-component" data-compact={compact || visualCompact}>
      {!compact && interactive && <header className="mb-3">
        <h3 className="font-black">{title}</h3>
        {description && <p className="mt-1 text-sm leading-5 text-[var(--muted)]">{description}</p>}
      </header>}
      {interactive ? (
        <RegionPicker figure={figure} options={options} selected={selection} emphasis={mode === "emphasis"}
          detailed={detailed} onDetail={setDetailed} onPick={cycle} onEmphasis={setEmphasis}
          onRemove={id => setSelection(selection.filter(item => item.id !== id))}
          onClear={() => setSelection([])} showOpposing={showAntagonists} onShowOpposing={setShowAntagonists}
          opposing={antagonistIds} onAddOpposing={addAntagonistsToSelection} />
      ) : (
        <div className="region-readonly">
          {figure}
          <dl>
            {(["primary", "secondary"] as const).map(role => {
              const names = selection.filter(item => (item.emphasis ?? "primary") === role).map(item => optionName(item.id));
              return names.length ? <div data-role={role} key={role}>
                <dt>{role === "primary" ? ui.t("Primär") : ui.t("Sekundär")}</dt>
                <dd>{names.join(" · ")}</dd>
              </div> : null;
            })}
          </dl>
        </div>
      )}

      {showDebug ? (
        <details className="rounded-xl border border-[var(--border)] bg-[var(--surface-subtle)] p-2 text-xs">
          <summary className="min-h-8 cursor-pointer font-black">{ui.t("Koordinaten-Debug ·")} {debugPoints.length} {ui.t("Punkte")}</summary>
          <div className="mt-1 font-mono text-[var(--muted)]">
            {ui.t("Raster:")} {MUSCLE_MAP_REFERENCE_SIZE.width} × {MUSCLE_MAP_REFERENCE_SIZE.height} {ui.t("· Skalierung:")} {scaleX.toFixed(3)} × {scaleY.toFixed(3)}
          </div>
          <div className="mt-1 font-mono text-[var(--muted)]">{ui.t("Treffer:")} {debugLastHit ?? ui.t("keine hinterlegte Region")}</div>
          <div className="mt-1 font-mono text-[var(--muted)]">{ui.t("Letzter Punkt:")} {debugPoints.at(-1)?.join(" / ") ?? "–"}</div>
          <textarea className="ui-control mt-2 min-h-20 font-mono" readOnly value={`coordinates: [${debugCoordinates}]`} />
          <div className="mt-2 flex flex-wrap gap-2">
            <button className={buttonClass("secondary", "px-3 py-2")} onClick={() => setDebugPoints((points) => points.slice(0, -1))} type="button">{ui.locale === "de" ? "Letzten Punkt entfernen" : "Undo point"}</button>
            <button className={buttonClass("secondary", "px-3 py-2")} onClick={() => setDebugPoints([])} type="button">{ui.t("Zurücksetzen")}</button>
            <button className={buttonClass("secondary", "px-3 py-2")} onClick={() => void navigator.clipboard.writeText(`[${debugCoordinates}]`)} type="button">{ui.t("Koordinaten kopieren")}</button>
          </div>
        </details>
      ) : null}

      {mode !== "display" ? selection.map((item) => (
        <span key={`fields-${item.id}`}>
          <input name={fieldName} type="hidden" value={item.id} />
          {mode === "emphasis" ? <input name={`${emphasisFieldPrefix}${item.id}`} type="hidden" value={item.emphasis ?? "primary"} /> : null}
        </span>
      )) : null}
    </div>
  );
}
