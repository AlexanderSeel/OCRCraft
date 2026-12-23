"use client";

import { createContext, useContext, useEffect, useState, type ReactNode } from "react";
import { SegmentedControl } from "./ui/segmented-control";
import { useLocale } from "./i18n/locale-provider";

const views = [
  ["list", "Liste"], ["small", "Klein"],
  ["large", "Groß"], ["detail", "Detail"],
] as const;
function readView(key: string) {
  try {
    const value = localStorage.getItem(key);
    return views.find(([id]) => id === value)?.[0] ?? "small";
  } catch { return "small"; }
}

/** Server-rendered cards stay on the server; this boundary only controls density. */
export function OverviewLayout({ children, storageKey }: { readonly children: ReactNode; readonly storageKey: string }) {
  const [view, setView] = useState<(typeof views)[number][0]>("small");

  useEffect(() => {
    const syncView = () => setView(readView(storageKey));
    syncView();
    window.addEventListener("storage", syncView);
    return () => window.removeEventListener("storage", syncView);
  }, [storageKey]);

  return <ViewContext.Provider value={{ view, change(id) {
    setView(id);
    try { localStorage.setItem(storageKey, id); } catch { /* Session only */ }
  } }}>
    <div className="overview-layout" data-testid="overview-layout" data-view={view}>{children}</div>
  </ViewContext.Provider>;
}

type View = (typeof views)[number][0];
const ViewContext = createContext<{ view: View; change: (id: View) => void } | null>(null);

export function ResultToolbar({ children, actions }: { children: ReactNode; actions?: ReactNode }) {
  const { locale } = useLocale();
  const context = useContext(ViewContext);
  if (!context) throw new Error("ResultToolbar requires OverviewLayout");
  return <div className="result-toolbar">
    <div className="result-summary">{children}</div>
    {actions}
    <SegmentedControl className="catalog-views" label={locale === "de" ? "Übersichtsdarstellung" : "View"}
      value={context.view} options={views.map(([id, label], index) => ({
        value: id, icon: id, label: locale === "de" ? label : ["List", "Small", "Large", "Detail"][index],
      }))} onChange={context.change} />
  </div>;
}
