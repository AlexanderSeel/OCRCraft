"use client";

import { useId, useState, useSyncExternalStore } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import { Icon } from "@/components/ui/icon";
import { buttonClass } from "@/components/ui/form";

const desktopQuery = "(min-width: 1024px)";
function subscribeToViewport(onChange: () => void) {
  const query = window.matchMedia(desktopQuery);
  query.addEventListener("change", onChange);
  return () => query.removeEventListener("change", onChange);
}

export function FilterBar({ title = "Filter", activeFilterCount = 0, children }: {
  readonly title?: string;
  readonly activeFilterCount?: number;
  readonly children: React.ReactNode;
}) {
  const { dictionary } = useLocale();
  const desktop = useSyncExternalStore(subscribeToViewport, () => window.matchMedia(desktopQuery).matches, () => false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [desktopOpen, setDesktopOpen] = useState(true);
  const expanded = desktop ? desktopOpen : mobileOpen;
  const contentId = useId();
  const countId = useId();
  return (
    <aside data-testid="filter-side-panel" className="catalog-filter ui-card">
      <h2>
        <button aria-controls={contentId} aria-describedby={countId} aria-expanded={expanded} aria-label={`${title}: ${expanded ? dictionary.filters.hide : dictionary.filters.show}`} className={buttonClass("ghost", "w-full justify-between gap-2 px-3 text-sm")} onClick={() => desktop ? setDesktopOpen((value) => !value) : setMobileOpen((value) => !value)} type="button">
          <Icon name="filter" size={16} /><span className="mr-auto">{title}</span>
          <span className="text-xs text-[var(--muted)]" id={countId}>{activeFilterCount} {activeFilterCount === 1 ? dictionary.filters.oneActive : dictionary.filters.active}</span>
          <span aria-hidden="true">{expanded ? "−" : "+"}</span>
        </button>
      </h2>
      <div className="filter-fields" hidden={!expanded} id={contentId}>{children}</div>
    </aside>
  );
}
