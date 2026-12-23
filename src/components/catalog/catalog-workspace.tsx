import { getScreenCopy } from "@/i18n/server-copy";
import type { ReactNode } from "react";

export interface CatalogSummaryItem {
  readonly label: string;
  readonly value: ReactNode;
}

export async function CatalogSummaryStrip({ items }: { readonly items: readonly CatalogSummaryItem[] }) {
  const ui = await getScreenCopy();
  return (
    <div aria-label={ui.t("Katalogübersicht")} className="catalog-summary-strip">
      {items.map((item) => (
        <span key={item.label}>
          <strong>{item.value}</strong>
          <span>{item.label}</span>
        </span>
      ))}
    </div>
  );
}
