"use client";

import { manualCopy } from "@/i18n/manual";
import { useId, useState, type ReactNode } from "react";
import { useSearchParams } from "next/navigation";
import { useLocale } from "@/components/i18n/locale-provider";
import { SegmentedControl } from "@/components/ui/segmented-control";
import { resolveBuilderView, type BuilderView } from "./builder-view";

export function BuilderWorkspace({ quick, detailed, manual }: { readonly manual: ReactNode; readonly quick: ReactNode; readonly detailed: ReactNode }) {
  const params = useSearchParams();
  const active = resolveBuilderView({ planner: params.get("planner"), source: params.get("source"), mode: params.get("mode") });
  const { dictionary, locale } = useLocale();
  const text = { ...dictionary.builderEntry, manual: manualCopy[locale].name };
  const compact = locale === "de" ? { quick: "Kompakt", detailed: "Detail", manual: "Manuell" } : { quick: "Quick", detailed: "Detail", manual: "Manual" };
  const views = { quick, detailed, manual };
  const choices = ["quick", "detailed", "manual"] as const;
  const id = useId();
  const [visited, setVisited] = useState<readonly BuilderView[]>([active]);
  if (!visited.includes(active)) setVisited([...visited, active]);
  function select(view: BuilderView) {
    if (view === active) return;
    const next = new URLSearchParams(params.toString());
    next.set("planner", view);
    window.history.pushState(null, "", `${window.location.pathname}?${next}${window.location.hash}`);
  }
  return (
    <div className="space-y-5">
      <section aria-label={text.title} data-tour="builder-choice">
        <SegmentedControl label={text.title} className="builder-switch" value={active} onChange={select}
          options={choices.map((view) => ({
            value: view, label: text[view], compactLabel: compact[view], controls: id + "-" + view,
            icon: view === "quick" ? "clock" : view === "manual" ? "manual" : "settings",
            help: view === "quick" ? text.quickHelp : view === "manual" ? manualCopy[locale].help : text.detailedHelp,
          }))} />
      </section>
      {choices.map((view) => <div key={view} hidden={active !== view} id={id + "-" + view}>{visited.includes(view) ? views[view] : null}</div>)}
    </div>
  );
}
