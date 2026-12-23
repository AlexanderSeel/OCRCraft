import { getScreenCopy } from "@/i18n/server-copy";
import { SectionTitle } from "@/components/ui/workspace";
import Link from "@/components/navigation/app-link";
import { SeedReviewEvidenceView } from "./seed-review-evidence-view";
import type { SeedCompletenessReport } from "@/server/exercises/seed-completeness-service";
import { Disclosure } from "@/components/ui/disclosure";

interface SeedCompletenessReportProps {
  readonly report: SeedCompletenessReport;
}

export async function SeedCompletenessReportView({ report }: SeedCompletenessReportProps) {
  const ui = await getScreenCopy();
  return (
    <section aria-labelledby="seed-completeness-heading" className="ui-card ui-panel">
      <div className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
        <div>
          <SectionTitle as="h2" icon="settings" title={ui.locale === "de" ? "Pflichtfelder der Übungsdatenbank" : "Required exercise fields"} headingId="seed-completeness-heading"/>
          <p className="mt-2 max-w-3xl text-sm leading-6 text-[var(--muted)]">
            {ui.t("Der Seed-Bestand und der gesamte Katalog werden getrennt geprüft. Der Wert bewertet Identität, zweisprachige Coachingfelder, Progression, Sicherheit, Zielgruppe, Aufsicht, Kapazität, Trainingsziel und Quellenstatus; die fachliche Qualität der Formulierungen bleibt Trainerreview.")}
          </p>
        </div>
        <div aria-label={ui.locale === "de" ? "Pflichtfelder der Basisübungen" : "Required fields of base exercises"} className="min-w-40 ui-inset p-3" role="group">
          <div className="text-2xl font-black">{report.completenessPercent}%</div>
          <div className="text-xs font-semibold text-[var(--muted)]">{report.completeExercises} {ui.t("von")} {report.totalExercises} {ui.locale === "de" ? "Basisübungen mit allen Pflichtfeldern" : "base exercises with all required fields"}</div>
          <div className="mt-1 text-xs font-semibold text-[var(--muted)]">{ui.t("Katalog:")} {report.completeCatalogExercises} {ui.t("von")} {report.totalCatalogExercises}</div>

          <div aria-label={ui.locale === "de" ? "Anteil mit allen Pflichtfeldern" : "Share with all required fields"} aria-valuemax={100} aria-valuemin={0} aria-valuenow={report.completenessPercent} className="mt-2 h-2 overflow-hidden rounded-full bg-[var(--border)]" role="progressbar">
            <div className="h-full rounded-full bg-[var(--success-foreground)]" style={{ width: `${report.completenessPercent}%` }} />
          </div>
        </div>
      </div>

      <SeedReviewEvidenceView evidence={report.reviewEvidence} />

      <div className="mt-4 ui-inset">
        <div className="flex flex-wrap items-start justify-between gap-2">
          <div><h3 className="font-black">{ui.t("Strukturierte DE/EN-Felder")}</h3><p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Pro Seed werden beide Sprachdatensätze für Details, drei Ausführungsschritte, Coaching-Cues sowie Fehlerkorrekturen geprüft.")}</p></div>
          <span className="text-xs font-black text-[var(--muted)]">{report.structuredTranslations.expectedLocalizedRecords} {ui.t("Sprachdatensätze")}</span>
        </div>
        <div className="mt-3 grid gap-2 text-xs sm:grid-cols-4">
          <StructuredMetric label="Details" value={report.structuredTranslations.completeDetailRecords} total={report.structuredTranslations.expectedLocalizedRecords} />
          <StructuredMetric label={ui.t("Ausführung")} value={report.structuredTranslations.completeExecutionRecords} total={report.structuredTranslations.expectedLocalizedRecords} />
          <StructuredMetric label="Coaching" value={report.structuredTranslations.completeCoachingRecords} total={report.structuredTranslations.expectedLocalizedRecords} />
          <StructuredMetric label={ui.t("Korrekturen")} value={report.structuredTranslations.completeCorrectionRecords} total={report.structuredTranslations.expectedLocalizedRecords} />
        </div>
      </div>

      {report.totalExercises === 0 ? (
        <p className="mt-4 ui-inset p-3 text-sm text-[var(--muted)]">
          {ui.t("Es sind noch keine versionierten Seeds in der Datenbank vorhanden.")}
        </p>
      ) : report.incompleteExercises.length === 0 ? (
        <p className="mt-4 rounded-xl border border-[var(--success-border)] bg-[var(--success-bg)] p-3 text-sm font-semibold text-[var(--success-foreground)]">
          {ui.t("Alle versionierten Seeds erfüllen die geprüften Grundfelder.")}
        </p>
      ) : (
        <Disclosure
          className="mt-4 rounded-xl border border-[var(--border)] bg-[var(--surface-subtle)]"
          summaryClassName="min-h-11 px-4 py-3 text-sm font-bold"
          summary={ui.locale === "en" ? `Show ${report.incompleteExercises.length} exercises with missing basic fields` : `${report.incompleteExercises.length} Übungen mit fehlenden Grundfeldern anzeigen`}
        >
          <ul className="space-y-2 border-t border-[var(--border)] p-3">
            {report.incompleteExercises.map((exercise) => (
              <li className="ui-tile p-3" key={exercise.exerciseId}>
                <Link className="font-bold underline decoration-[var(--border)] underline-offset-2 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--focus)]" href={`/exercises/${encodeURIComponent(exercise.exerciseId)}/edit`}>
                  {exercise.nameDe || exercise.seedKey}
                </Link>
                <span className="ml-2 text-xs text-[var(--muted)]">{exercise.nameEn} · {exercise.category}</span>
                <p className="mt-1 text-sm leading-5 text-[var(--muted)]">{ui.t("Fehlt:")} {exercise.missingFields.join(", ")}</p>
              </li>
            ))}
          </ul>
        </Disclosure>
      )}
    </section>
  );
}

function StructuredMetric({ label, value, total }: { readonly label: string; readonly value: number; readonly total: number }) {
  const complete = value === total;
  return <div className={`rounded-lg border p-2 ${complete ? "border-[var(--success-border)] bg-[var(--success-bg)]" : "border-[var(--warning)] bg-[var(--warning-bg)]"}`}><div className="font-black">{label}</div><div className="mt-1 font-semibold">{value} / {total}</div></div>;
}
