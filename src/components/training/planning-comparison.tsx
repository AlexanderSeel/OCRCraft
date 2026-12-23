import { BODY_REGION_OPTIONS } from "@/domain/body-regions";

export function regionNames(ids: readonly string[], locale: "de" | "en") {
  return ids.map((id) => {
    const item = BODY_REGION_OPTIONS.find((region) => region.id === id);
    return (locale === "en" ? item?.labelEn : item?.labelDe) ?? id;
  }).join(", ");
}

export function PlanningComparison({ before, after, rows }: {
  before: string;
  after: string;
  rows: readonly (readonly [string, string, string])[];
}) {
  return <div className="text-sm break-words">
    <div className="grid grid-cols-2 gap-3 font-black"><span>{before}</span><span>{after}</span></div>
    <dl>{rows.map(([label, current, next]) =>
      <div key={label} className="grid grid-cols-2 gap-x-3 border-t border-[var(--border)] py-2">
        <dt className="col-span-2 text-xs text-[var(--muted)]">{label}</dt>
        <dd><span className="sr-only">{before} </span>{current}</dd>
        <dd className={current !== next ? "font-black" : ""}><span className="sr-only">{after} </span>{next}</dd>
      </div>)}</dl>
  </div>;
}
