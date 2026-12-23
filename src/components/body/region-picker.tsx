"use client";

import { useMemo, useState, type ReactNode } from "react";
import { bodyRegionParent, detailBodyRegion } from "@/domain/body-regions";
import { useScreenCopy } from "@/components/i18n/locale-provider";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { SegmentedControl } from "@/components/ui/segmented-control";
import type { MuscleEmphasis, MuscleMapOption, MuscleMapValue } from "./muscle-map";

interface Props {
  figure: ReactNode;
  options: readonly MuscleMapOption[];
  selected: readonly MuscleMapValue[];
  detailed: boolean;
  emphasis: boolean;
  showOpposing: boolean;
  opposing: readonly string[];
  onDetail: (detailed: boolean) => void;
  onPick: (id: string) => void;
  onRemove: (id: string) => void;
  onClear: () => void;
  onEmphasis: (id: string, value: MuscleEmphasis) => void;
  onShowOpposing: (active: boolean) => void;
  onAddOpposing: () => void;
}

const upper = new Set(["neck", "traps", "shoulders", "rear-delts", "chest", "upper-back", "lats", "upper-arms", "biceps", "triceps", "forearms-grip"]);
const core = new Set(["core", "abs", "obliques", "serratus", "lower-back", "hips", "hip-flexors"]);
function area(id: string) {
  const parent = bodyRegionParent(id);
  return parent === "full-body" ? "whole" : upper.has(parent) ? "upper" : core.has(parent) ? "core" : "lower";
}

export function RegionPicker(props: Props) {
  const { options, selected, detailed, emphasis, opposing } = props;
  const ui = useScreenCopy();
  const de = ui.locale === "de";
  const [query, setQuery] = useState("");
  const [group, setGroup] = useState("all");
  const [mobileMap, setMobileMap] = useState(false);
  const names = useMemo(() => new Map(options.map(o => [o.id, (!de && o.labelEn) || o.labelDe])), [options, de]);
  const name = (id: string) => names.get(id) ?? id;
  const active = new Map(selected.map(item => [item.id, item]));
  const search = query.trim().toLowerCase();
  const groups = [
    ["all", de ? "Alle" : "All"], ["upper", de ? "Oberkörper" : "Upper body"],
    ["core", de ? "Rumpf" : "Core"], ["lower", de ? "Unterkörper" : "Lower body"],
    ["whole", de ? "Ganzkörper" : "Whole body"],
  ];
  const hasDetails = options.some(o => detailBodyRegion(o.id));
  const results = useMemo(() => options.filter(option => {
    if (group !== "all" && area(option.id) !== group) return false;
    const detail = detailBodyRegion(option.id);
    if (!search) return Boolean(detail) === (detailed && hasDetails);
    const labels = [option.labelDe, option.labelEn, names.get(bodyRegionParent(option.id))].join(" ").toLowerCase();
    return search.split(/\s+/).every(word => labels.includes(word));
  }), [options, search, names, group, detailed, hasDetails]);

  return <div className="region-picker">
    <div className="region-bar">
      {hasDetails && <SegmentedControl label={de ? "Genauigkeit" : "Level of detail"}
        value={detailed ? "detail" : "broad"} onChange={value => { props.onDetail(value === "detail"); setQuery(""); setGroup("all"); }}
        options={[{ value: "broad", label: ui.t("Hauptbereiche") }, { value: "detail", label: ui.t("Detailbereiche") }]} />}
      <button type="button" className={buttonClass("secondary", "region-switch")} aria-pressed={mobileMap}
        onClick={() => setMobileMap(!mobileMap)}>{mobileMap ? (de ? "Liste" : "List") : de ? "Karte" : "Map"}</button>
    </div>
    <div className="region-columns" data-map={mobileMap}>
      {props.figure}
      <div className="region-browser">
        <input type="search" className={formControlClass} aria-label={ui.t("Muskel suchen")}
          placeholder={de ? "Alle Muskeln durchsuchen …" : "Search all muscles…"} value={query}
          onKeyDown={event => { if (event.key === "Enter") event.preventDefault(); }}
          onChange={event => { setQuery(event.target.value); setGroup("all"); }} />
        <div className="region-groups" role="group" aria-label={ui.t("Körperregionen")}>
          {groups.filter(([key]) => key === "all" || options.some(o => area(o.id) === key)).map(([key, text]) =>
            <button type="button" key={key} aria-pressed={key === group} onClick={() => setGroup(key)}>{text}</button>)}
        </div>
        <div className="region-options" key={group + detailed + search}>
          {results.map(({ id }) => {
            const item = active.get(id);
            const detail = detailBodyRegion(id);
            return <label key={id} data-selected={!!item} data-role={item?.emphasis}>
              <input type="checkbox" checked={!!item} onChange={() => item ? props.onRemove(id) : props.onPick(id)} />
              <span>{name(id)}
                {detail && <small>{name(detail.parentId)} · {detail.view === "front" ? ui.t("vorn") : ui.t("hinten")}</small>}
                {opposing.includes(id) && <small>{ui.t("Gegenmuskel")}</small>}
              </span>
            </label>;
          })}
          {!results.length && <div role="status" className="col-span-full p-3 text-sm">
            {de ? "Keine passenden Bereiche." : "No matching regions."}{" "}
            <button type="button" className="min-h-11 underline" onClick={() => { setQuery(""); setGroup("all"); }}>{ui.t("Zurücksetzen")}</button>
          </div>}
        </div>
      </div>
    </div>
    <div className="region-selection">
      <div className="region-bar">
        <strong aria-live="polite">{selected.length} {ui.t("ausgewählt")}</strong>
        <label><input type="checkbox" checked={props.showOpposing} onChange={event => props.onShowOpposing(event.target.checked)} />
          {ui.t("Gegenmuskel anzeigen")}</label>
        {!!selected.length && <button className={buttonClass("ghost")} type="button" onClick={props.onClear}>{ui.t("Auswahl löschen")}</button>}
      </div>
      <div className="region-tokens">{selected.map(({ id, emphasis: role }) =>
        <div key={id} data-role={role ?? "primary"}>
          <span>{name(id)}</span>
          {emphasis && <SegmentedControl<MuscleEmphasis> label={name(id)} value={role ?? "primary"}
            onChange={value => props.onEmphasis(id, value)} options={[
              { value: "primary", label: ui.t("Primär") }, { value: "secondary", label: ui.t("Sekundär") },
            ]} />}
          <button type="button" onClick={() => props.onRemove(id)}
            aria-label={de ? name(id) + " entfernen" : "Remove " + name(id)}>×</button>
        </div>)}</div>
      {opposing.length > 0 && <div className="region-opposing">
        <strong>{ui.t("Typischer Gegenmuskel")}</strong> · {opposing.map(name).join(", ")}
        {!emphasis && <button type="button" className={buttonClass("secondary")} onClick={props.onAddOpposing}>
          {ui.t("Gegenmuskeln übernehmen (")}{opposing.length})</button>}
      </div>}
    </div>
  </div>;
}
