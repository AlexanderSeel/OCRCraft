import Image from "next/image";
import Link from "@/components/navigation/app-link";
import type { StationCard, StationReview } from "@/domain/training/session-sheet";
import styles from "./session-sheet.module.css";

function reasons(station: Pick<StationReview, "minAge" | "restrictions">, en: boolean) {
  const labels = {
    group: en ? "Check group" : "Gruppe prüfen",
    audience: en ? "Group not cleared" : "Zielgruppe gesperrt",
    "age-unknown": en ? "Age unverified" : "Alter offen",
    "too-young": (en ? "Minimum age " : "Katalog ab ") + station.minAge,
    archived: en ? "Archived" : "Archiviert",
    review: en ? "Review pending" : "Freigabe offen",
  };
  return station.restrictions.map((issue) => labels[issue]).join(" · ");
}

export function StationReviewSummary({ reviews, locale }: { reviews: StationReview[]; locale: "de" | "en" }) {
  const en = locale === "en";
  const issues = reviews.filter((row) => row.restrictions.length);
  if (!issues.length) return null;
  const conflicts = issues.filter((row) => row.restrictions.includes("too-young")).length;
  const unknown = issues.filter((row) => row.restrictions.includes("age-unknown")).length;
  return <details className="rounded-lg border border-[var(--warning)] bg-[var(--warning-bg)] p-3 text-sm">
    <summary className="min-h-11 cursor-pointer font-bold">
      {en ? "Release blocked" : "Freigabe gesperrt"} · {issues.length}/{reviews.length} {en ? "stations to review" : "Stationen prüfen"}
      <span className="block font-normal">{conflicts} {en ? "above group minimum" : "über dem Gruppenalter"} · {unknown} {en ? "without age limit" : "ohne Altersangabe"}</span>
    </summary>
    <ul className="divide-y divide-[var(--border)]">
      {issues.map((row) => <li key={row.itemId + "/" + row.position} className="flex flex-wrap items-center justify-between gap-x-3">
        <a className="py-3 font-semibold underline" href={"#item-" + row.itemId}>{row.title}</a>
        <span>{reasons(row,en)}</span>
        <Link className="py-3 underline" href={"/exercises/" + row.exerciseId} aria-label={(en ? "Catalogue" : "Katalog") + " · " + row.title}>
          {en ? "Catalogue" : "Katalog"}
        </Link>
      </li>)}
    </ul>
  </details>;
}

export function StationCards({ cards, locale = "de" }: {
  cards?: readonly StationCard[];
  locale?: "de" | "en";
}) {
  if (!cards?.length) return null;
  const en = locale === "en";
  return <div className={styles.grid}>
    {cards.map((card, index) => {
      const warning = [reasons(card, en), card.imageCorrection && (en ? "Image under revision" : "Bild in Korrektur")].filter(Boolean).join(" · ");
      return <article className={styles.card} key={index}>
        <h3>{card.title}</h3>
        <div className={styles.body}>
          {card.images.length > 0 && <div className={styles.images}>
            {card.images.map((src, i) => <Image src={src} key={src} alt={card.title + " · " + (i + 1)}
              loading="eager" unoptimized width={240} height={180} />)}
          </div>}
          <div className={styles.copy}>
            <p><b>{en ? "Goal" : "Ziel"}</b> {card.purpose}</p>
            <p><b>{en ? "How" : "Ablauf"}</b> {card.instructions}</p>
            <p><b>{en ? "Equipment" : "Material"}</b> {card.equipment}</p>
            <p><b>{en ? "Safety" : "Sicherheit"}</b> {card.safety}</p>
          </div>
        </div>
        {warning && <p className={styles.warning}>{warning}</p>}
      </article>;
    })}
  </div>;
}
