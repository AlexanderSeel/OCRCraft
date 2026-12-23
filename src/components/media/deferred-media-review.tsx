"use client";

import { lazy, Suspense } from "react";
import { useScreenCopy } from "@/components/i18n/locale-provider";
import { DeferredDetails } from "@/components/catalog/deferred-details";
import type { MediaCatalogItem } from "@/server/media/media-catalog-repository";

const Review = lazy(() => import("./media-review-panel"));

export function DeferredMediaReview(props: { asset: MediaCatalogItem; approvalReady: boolean }) {
  const ui = useScreenCopy();
  return <DeferredDetails title={ui.t("Prüfen und verwalten")}>
    <Suspense fallback={<p role="status">{ui.locale === "de" ? "Prüfung wird geladen …" : "Loading review…"}</p>}>
      <Review {...props} />
    </Suspense>
  </DeferredDetails>;
}
