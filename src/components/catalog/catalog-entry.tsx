import { getScreenCopy } from "@/i18n/server-copy";
import type { ReactNode } from "react";
import Link from "@/components/navigation/app-link";
import { Icon, type IconName } from "@/components/ui/icon";
import { Disclosure } from "@/components/ui/disclosure";
import { exercisePhaseLabels, type ExercisePhase } from "@/domain/exercise/model";
import { ExerciseImagePreview } from "@/components/exercises/exercise-image-preview";
import "./catalog-entry.css";

export function CatalogCollection({ children, tour, size = "standard" }: { children: ReactNode; tour?: string; size?: "standard" | "wide" }) {
  return <section className="catalog-results" data-size={size} data-tour={tour}>
    <div className="catalog-items">{children}</div>
  </section>;
}

interface EntryProps {
  title: string;
  category: ReactNode;
  icon?: IconName;
  href?: string;
  status?: ReactNode;
  image?: ReactNode;
  facts?: ReactNode;
  summary?: ReactNode;
  children?: ReactNode;
  actions?: ReactNode;
  more?: ReactNode;
  expandedContent?: ReactNode;
  moreLabel?: string;
  heading?: "h2" | "h3";
}

export async function CatalogEntry({ title, category, href, icon, status, image, facts, summary, children, actions, more, expandedContent, moreLabel, heading: Heading = "h2" }: EntryProps) {
  const ui = await getScreenCopy();
  return <article className="catalog-card" data-image={image ? "yes" : "no"}>
    {image && <div className="entry-picture">{image}</div>}
    <div className="entry-content">
      <div className="entry-heading">
        <div className="entry-category">{icon && <span className="section-symbol"><Icon name={icon} size={20} /></span>}{category}</div>
        {status && <div className="entry-status">{status}</div>}
      </div>
      <Heading className="entry-title">{href ? <Link href={href}>{title}</Link> : title}</Heading>
      {facts && <div className="entry-facts">{facts}</div>}
      {summary && <p className="entry-summary">{summary}</p>}
      {children}
    </div>
    {actions && <div className="entry-actions">{actions}</div>}
    {expandedContent}
    {more && <Disclosure className="entry-more" summary={moreLabel ?? ui.t("Weitere Optionen")}><div className="entry-panel">{more}</div></Disclosure>}
  </article>;
}

export async function CatalogPicture({ src, alt, priority, fallback = "run" }: { fallback?: IconName; src?: string | null; alt: string; priority?: boolean }) {
  const ui = await getScreenCopy();
  return src ? <ExerciseImagePreview src={src} key={src} alt={alt} priority={priority} /> :
    <div className="entry-empty" aria-label={ui.t("Ohne Bild")} role="img"><Icon name={fallback} size={50} /></div>;
}

export async function CatalogRisk({ risk }: { risk: string }) {
  const ui = await getScreenCopy();
  return <span className="entry-risk" data-risk={risk}>
    {risk === "high" ? ui.t("Hohes Risiko") : risk === "medium" ? ui.t("Mittleres Risiko") : risk === "low" ? ui.t("Niedriges Risiko") : ui.t("Risiko offen")}
  </span>;
}

export async function CatalogAge({ age }: { age?: number | null }) {
  const ui = await getScreenCopy();
  return <strong className={age == null ? "text-[var(--warning)]" : undefined}>{age == null ? ui.t("Alter offen") : ui.locale === "en" ? "Age " + age + "+" : "Ab " + age + " J."}</strong>;
}

export async function ActivityFacts({ age, phase, pending }: { age: number | null; phase: string | null; pending?: boolean }) {
  const ui = await getScreenCopy();
  return <>
    <CatalogAge age={age} />
    {phase && <span>{ui.label(exercisePhaseLabels[phase as ExercisePhase] ?? phase)}</span>}
    {pending && <span className="text-[var(--warning)]">{ui.t("Bild ungeprüft")}</span>}
  </>;
}
