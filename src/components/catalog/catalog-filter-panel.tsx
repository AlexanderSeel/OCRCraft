import { getScreenCopy } from "@/i18n/server-copy";
import Link from "@/components/navigation/app-link";
import { FilterBar } from "./filter-bar";
import { buttonClass } from "@/components/ui/form";

export async function CatalogFilterPanel({
  title,
  resetHref,
  hasFilters,
  activeFilterCount,
  children,
  extras,
}: {
  readonly title: string;
  readonly resetHref: string;
  readonly hasFilters: boolean;
  readonly activeFilterCount: number;
  readonly extras?: React.ReactNode;
  readonly children: React.ReactNode;
}) {
  const ui = await getScreenCopy();
  return (
    <FilterBar activeFilterCount={activeFilterCount} title={title}>
      <form className="filter-form" method="get">
        {children}
        <div className="filter-actions">
          <button className={buttonClass("accent")} type="submit">{ui.t("Filtern")}</button>
          {hasFilters ? <Link className={buttonClass("ghost")} href={resetHref}>{ui.t("Zurücksetzen")}</Link> : null}
        </div>
        {extras && <div className="filter-extras">{extras}</div>}
      </form>
    </FilterBar>
  );
}

export async function CatalogPageSize({
  value,
  options = [20, 40, 80],
}: {
  readonly value: number;
  readonly options?: readonly number[];
}) {
  const ui = await getScreenCopy();
  return <label className="filter-size">{ui.t("Pro Seite")}
    <select className="ui-control" defaultValue={String(value)} name="size">
      {options.map((option) => <option key={option} value={option}>{option}</option>)}
    </select>
  </label>;
}

export async function CatalogSearch({ value, placeholder, label: labelOverride }: {
  value: string; placeholder: string; label?: string;
}) {
  const ui = await getScreenCopy();
  const label = labelOverride ?? ui.t("Suchen");
  return <label>{label}<input className="ui-control" defaultValue={value} name="q" placeholder={placeholder} /></label>;
}

export function CatalogSelect({ label, name, value, options }: {
  label: string;
  name: string;
  value: string;
  options: readonly (readonly [string, string])[];
}) {
  return <label>{label}
    <select className="ui-control" defaultValue={value} name={name}>
      {options.map(([id, text]) => <option key={id} value={id}>{text}</option>)}
    </select>
  </label>;
}

export async function ArchiveSelect({ archived }: { archived: boolean }) {
  const ui = await getScreenCopy();
  return <CatalogSelect label="Status" name="status" value={archived ? "archived" : "active"}
    options={[["active", ui.t("Aktiv")], ["archived", ui.t("Archiviert")]]} />;
}
