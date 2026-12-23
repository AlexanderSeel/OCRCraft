"use client";

import { lazy, Suspense } from "react";
import type { MuscleMapOption, MuscleMapValue } from "@/components/body/muscle-map";
import { DeferredDetails } from "@/components/catalog/deferred-details";
import { useLocale } from "@/components/i18n/locale-provider";

const MapView = lazy(() => import("@/components/body/muscle-map").then(({ MuscleMap }) => ({ default: MuscleMap })));

export function RegionPreview({ options, regions }: { options: readonly MuscleMapOption[]; regions: readonly MuscleMapValue[] }) {
  const { locale } = useLocale();
  return <DeferredDetails title={locale === "de" ? "Muskelkarte" : "Muscle map"}>
    <Suspense fallback={<p role="status">{locale === "de" ? "Muskelkarte wird geladen …" : "Loading muscle map…"}</p>}>
      <div className="mx-auto w-full max-w-2xl"><MapView mode="display" options={options} value={regions} /></div>
    </Suspense>
  </DeferredDetails>;
}
