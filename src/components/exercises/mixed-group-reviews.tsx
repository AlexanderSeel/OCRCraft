"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import Link from "@/components/navigation/app-link";
import { buttonClass, formControlClass } from "@/components/ui/form";
import type { listMixedGroupReviews } from "@/server/exercises/content-review-repository";
import { reviewLabels } from "./content-review";

const copy = {
  de: {
    club: "Vereinspläne prüfen",
    imports: "Outdoor-Importe prüfen",
    importIntro: "Vorgeschlagene Altersgrenzen für importierte Übungen. Prüfe Technik, Aufbau, Material und Aufsicht vor der Freigabe. Die Bildprüfung erfolgt separat.",
    title: "Outdoor 6+ · Fachprüfung", close: "Zur Bibliothek", approved: "freigegeben", archived: "Archiviert",
    intro: "Für gemischte Gruppen ab sechs Jahren. Öffne einen Vorschlag und prüfe beide Sprachfassungen. Erst nach deiner Freigabe steht er unter den passenden Bedingungen im Planer zur Wahl.",
    exercise: "Übungen", game: "Spiele", obstacle: "Hindernisse", capacity: "Plätze", direct: "Direkte Aufsicht",
    empty: "Keine Vorschläge für diese Gruppe vorhanden.",
  },
  en: {
    club: "Review club plan entries",
    imports: "Review outdoor imports",
    importIntro: "Proposed age limits for imported exercises. Check technique, setup, equipment and supervision before approval. Review artwork separately.",
    title: "Outdoor 6+ · Content review", close: "Back to library", approved: "approved", archived: "Archived",
    intro: "For mixed groups aged six and up. Open a proposal and check both languages. Once approved, it becomes available to the planner when conditions match.",
    exercise: "Exercises", game: "Games", obstacle: "Obstacles", capacity: "places", direct: "Direct supervision",
    empty: "No proposals available for this group.",
  },
};

export function ReviewLink() {
  const { locale } = useLocale();
  return <>
    <Link href="/exercises?review=mixed6" className={buttonClass("secondary","px-4")}>{copy[locale].title}</Link>
    <Link href="/exercises?review=club" className={buttonClass("secondary","px-4")}>{copy[locale].club}</Link>
    <Link href="/exercises?review=imports" className={buttonClass("secondary","px-4")}>{copy[locale].imports}</Link>
  </>;
}

export function MixedGroupReviews({ queue, result, status, query }: {
  queue: "imports" | "mixed6" | "club"; result: NonNullable<Awaited<ReturnType<typeof listMixedGroupReviews>>>;
  status: string; query: string;
}) {
  const { items, active, released, total } = result;
  const imports = queue === "imports";
  const { locale } = useLocale();
  const t = copy[locale];
  const groups = imports
    ? [
      { title: "6–9", items: items.filter((item) => item.age != null && item.age <= 9) },
      { title: "10–13", items: items.filter((item) => item.age != null && item.age >= 10 && item.age < 14) },
      { title: "14+", items: items.filter((item) => item.age != null && item.age >= 14) },
      { title: locale === "de" ? "Alter offen" : "Age pending", items: items.filter((item) => item.age == null) },
    ].filter((group) => group.items.length)
    : [
      { title: t.exercise, items: items.filter((item) => item.kind !== "game" && item.kind !== "obstacle") },
      { title: t.game, items: items.filter((item) => item.kind === "game") },
      { title: t.obstacle, items: items.filter((item) => item.kind === "obstacle") },
    ];
  const de = locale === "de";
  return <section aria-labelledby="outdoor-review" className="space-y-3 ui-tile">
    <div className="flex flex-wrap items-center justify-between gap-2">
      <h2 id="outdoor-review" className="text-xl font-black">{queue === "club" ? t.club : imports ? t.imports : t.title}</h2>
      <Link href="/exercises" className={buttonClass("secondary","px-3")}>{t.close}</Link>
    </div>
    <p className="max-w-prose text-sm">{items.length ? (queue === "mixed6" ? t.intro : t.importIntro) : t.empty}</p>
    <form className="grid gap-3 md:grid-cols-[1fr_1fr_auto] md:items-end [&>label]:min-w-0" action="/exercises" key={query + status}>
      <input type="hidden" name="review" value={queue} />
      <label className="ui-field">{de ? "Name in Deutsch oder Englisch" : "German or English name"}
        <input type="search" className={formControlClass} name="q" maxLength={120} defaultValue={query} /></label>
      <label className="ui-field">{de ? "Prüfstatus" : "Review status"}
        <select className={formControlClass} name="status" defaultValue={status}>
          <option value="pending">{de ? "Fachprüfung offen" : "Pending content review"}</option>
          <option value="changed">{de ? "Geändert oder zu korrigieren" : "Changed or needs work"}</option>
          <option value="approved">{de ? "Fachlich freigegeben" : "Content approved"}</option>
          <option value="stock">{de ? "Bestand offen oder zu knapp" : "Stock unknown or insufficient"}</option>
          <option value="image">{de ? "Ohne freigegebenes Bild" : "No approved image"}</option>
          <option value="all">{de ? "Alle inkl. Archiv" : "All including archived"}</option>
        </select></label>
      <button type="submit" className={buttonClass("primary", "px-4")}>{de ? "Filtern" : "Filter"}</button>
    </form>
    <div role="status" className="flex flex-wrap gap-3 font-bold">
      <span>{released} / {active} {t.approved}</span>
      <span>{total} {de ? "Treffer" : "matches"}</span>
    </div>
    <div className={imports ? "grid gap-4" : "grid gap-4 lg:grid-cols-3"}>
      {groups.map((group) => <div key={group.title} className="min-w-0 space-y-2">
        <h3 className="font-black">{group.title}</h3>
        <div className={imports ? "grid gap-2 sm:grid-cols-2 xl:grid-cols-3" : "grid gap-2"}>
        {group.items.map((item) => <Link key={item.id} href={`/exercises/${item.id}#content-review`}
            className="block break-words ui-tile p-3 text-sm hover:bg-[var(--surface-subtle)]">
            <strong>{item[locale]}</strong>
            <div className="my-1 text-xs text-[var(--muted)]">{[item.age ? item.age + "+" : null, item.capacity ? item.capacity + " " + t.capacity : (de ? "Plätze offen" : "Capacity unknown"),
              item.supervision === "direct" ? t.direct : item.supervision === "increased" ? (de ? "Erhöhte Aufsicht" : "Increased supervision") : null].filter(Boolean).join(" · ")}</div>
            {item.equipment.map((need) => <span className="block text-xs" key={need.equipmentId}>
              {need.quantityPerStation} × {need.name} · {de ? "Bestand" : "Stock"} {need.stock ?? "?"}
              {need.archived ? (de ? " · Archiviert" : " · Archived") : need.stock == null ? (de ? " · Prüfen" : " · Verify")
                : need.stock < need.quantityPerStation ? (de ? " · Zu wenig" : " · Insufficient") : null}
            </span>)}
            <span className="font-bold">{item.archived ? t.archived : reviewLabels[locale][item.status]}</span>
            <span className="block text-xs">{item.imageApproved ? (de ? "Bild freigegeben" : "Image approved") : (de ? "Bildfreigabe offen" : "Image approval pending")}</span>
          </Link>)}
        </div>
      </div>)}
    </div>
  </section>;
}
