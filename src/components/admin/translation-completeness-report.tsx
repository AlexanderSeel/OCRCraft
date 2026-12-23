import { getScreenCopy } from "@/i18n/server-copy";
import { SectionTitle } from "@/components/ui/workspace";
import type { DictionaryCompletenessReport } from "@/i18n/dictionary-completeness";

export async function TranslationCompletenessReport({ report }: { readonly report: DictionaryCompletenessReport }) {
  const ui = await getScreenCopy();
  return (
    <section aria-labelledby="translation-completeness-heading" className="mt-5 ui-inset">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <SectionTitle as="h3" icon="settings" title={ui.t("UI-Übersetzungen")} headingId="translation-completeness-heading"/>
          <p className="mt-1 text-sm leading-6 text-[var(--muted)]">{ui.t("Geprüft werden die strukturellen Schlüssel der lokalen UI-Dictionaries. Fachseiten werden erst als vollständig bewertet, wenn sie ebenfalls über diese Schlüssel laufen.")}</p>
        </div>
        <span className={`rounded-full px-3 py-1.5 text-xs font-black ${report.complete ? "bg-[var(--success-bg)] text-[var(--success-foreground)]" : "bg-[var(--warning-bg)] text-[var(--warning)]"}`}>{report.complete ? ui.t("Schlüssel vollständig") : ui.t("Prüfung offen")}</span>
      </div>
      <div className="mt-4 grid gap-2 text-sm sm:grid-cols-3">
        <div><div className="text-xs text-[var(--muted)]">{ui.t("Sprachen")}</div><div className="font-black">{report.locales.join(" · ")}</div></div>
        <div><div className="text-xs text-[var(--muted)]">{ui.t("Gemeinsame Schlüssel")}</div><div className="font-black">{report.keys}</div></div>
        <div><div className="text-xs text-[var(--muted)]">Status</div><div className="font-black">{report.complete ? ui.t("Keine strukturellen Lücken") : ui.t("Lücken gefunden")}</div></div>
      </div>
      {!report.complete ? <div className="mt-3 grid gap-2 text-xs text-[var(--danger)]">{report.locales.map((locale) => report.missingByLocale[locale].length > 0 ? <p key={`missing-${locale}`}>{locale}: {ui.t("fehlend")} – {report.missingByLocale[locale].join(", ")}</p> : null)}{report.locales.map((locale) => report.orphanByLocale[locale].length > 0 ? <p key={`orphan-${locale}`}>{locale}: {ui.t("verwaist")} – {report.orphanByLocale[locale].join(", ")}</p> : null)}</div> : null}
    </section>
  );
}
