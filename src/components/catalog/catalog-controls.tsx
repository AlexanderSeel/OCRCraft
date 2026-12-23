import { getScreenCopy } from "@/i18n/server-copy";
import Link from "@/components/navigation/app-link";
import { buttonClass } from "@/components/ui/form";

export async function CatalogResultCount({
  from,
  to,
  total,
  label,
}: {
  readonly from: number;
  readonly to: number;
  readonly total: number;
  readonly label: string;
}) {
  const ui = await getScreenCopy();
  return <span aria-live="polite">{total === 0 ? "0" : `${from}–${to}`} {ui.t("von")} {total} {label}</span>;
}

export async function CatalogPagination({
  page,
  totalPages,
  href,
  label,
}: {
  readonly page: number;
  readonly totalPages: number;
  readonly href: (page: number) => string;
  readonly label: string;
}) {
  const ui = await getScreenCopy();
  if (totalPages <= 1) return null;
  return (
    <div className="pb-28 lg:pb-0">
    <nav aria-label={`${ui.t("Seitennavigation")} ${label}`} data-catalog-pagination className="fixed inset-x-3 bottom-[calc(4.4rem+env(safe-area-inset-bottom))] z-20 flex flex-wrap items-center justify-between gap-2 ui-tile p-3 text-sm shadow-[var(--shadow-card)] lg:static lg:shadow-none">
      <span className="text-[var(--muted)]">{ui.t("Seite")} {page} {ui.t("von")} {totalPages}</span>
      <div className="flex flex-wrap gap-2">
        {page > 1 ? <Link className={buttonClass("secondary")} href={href(page - 1)}>{ui.t("Zurück")}</Link> : null}
        {page < totalPages ? <Link className={buttonClass("secondary")} href={href(page + 1)}>{ui.t("Weiter")}</Link> : null}
      </div>
    </nav>
    </div>
  );
}
