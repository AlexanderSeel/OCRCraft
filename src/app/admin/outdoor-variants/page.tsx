import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, CatalogSelect } from "@/components/catalog/catalog-filter-panel";
import { CatalogCollection, CatalogEntry } from "@/components/catalog/catalog-entry";
import { routeMetadata } from "@/config/route-titles";
import { SectionTitle, WorkspacePanel } from "@/components/ui/workspace";
import { buttonClass } from "@/components/ui/form";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination, CatalogResultCount } from "@/components/catalog/catalog-controls";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import {
  countDeterministicOutdoorReviews,
  getPortabilityAuditOverview,
  listOutdoorVariantCandidates,
  type OutdoorVariantCandidatePreview,
  type PortabilityAuditEntry,
} from "@/server/exercises/outdoor-variant-enrichment-service";
import {
  approveDeterministicOutdoorReviewsAction,
  approveOutdoorVariantCandidateAction,
  runOutdoorVariantEnrichmentAction,
} from "../actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{
    scanned?: string;
    enriched?: string;
    existing?: string;
    unmappable?: string;
    missingDetails?: string;
    manualReview?: string;
    candidate?: string;
    error?: string;
    q?: string;
    status?: string;
    page?: string;
    size?: string;
    bulkApproved?: string;
  }>;
}

export default async function OutdoorVariantAdminPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const [result, candidates, portabilityAudit, deterministicReviewCount] = await Promise.all([
    searchParams,
    listOutdoorVariantCandidates(),
    getPortabilityAuditOverview(30, ui.locale),
    countDeterministicOutdoorReviews(),
  ]);
  const hasResult = result.scanned != null;
  const searchQuery = result.q?.trim().toLocaleLowerCase("de-DE") ?? "";
  const statusFilter = ["ready", "existing", "review-required", "review"].includes(result.status ?? "") ? result.status : "";
  const filteredCandidates = candidates.filter((candidate) => {
    if (searchQuery && !candidate.name.toLocaleLowerCase("de-DE").includes(searchQuery)) return false;
    if (statusFilter === "review") return candidate.status === "review-required" || candidate.status === "unmappable" || candidate.status === "missing-details";
    return !statusFilter || candidate.status === statusFilter;
  });
  const requestedSize = Number(result.size ?? "12");
  const pageSize = [6, 12, 24].includes(requestedSize) ? requestedSize : 12;
  const page = Math.max(1, Number(result.page ?? "1") || 1);
  const visibleCandidates = filteredCandidates.slice((page - 1) * pageSize, page * pageSize);
  const ready = candidates.filter((candidate) => candidate.status === "ready");
  const existing = candidates.filter((candidate) => candidate.status === "existing");
  const needsReview = candidates.filter((candidate) => candidate.status === "review-required" || candidate.status === "unmappable" || candidate.status === "missing-details");
  const candidateFeedback = outdoorCandidateFeedback(result.candidate);

  return (
    <AppShell
      title={ui.t("Outdoor-Varianten prüfen")}
      subtitle={ui.t("Wähle passende Alternativen für Übungen, die ein Fitnessgerät benötigen.")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("secondary")} href="/admin">
            Administration
          </Link>
          <Link className={buttonClass("secondary")} href="/exercises">
            {ui.t("Übungen")}
          </Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-outdoor-view"><div className="space-y-6">
        {result.error ? (
          <div className="rounded-xl border border-[var(--danger)] bg-[var(--danger-bg)] p-4 text-sm font-bold text-[var(--danger)]">
            {ui.t("Der Outdoor-Varianten-Task konnte nicht abgeschlossen werden. Es wurden keine unvollständigen Varianten übernommen.")}
          </div>
        ) : null}

        {candidateFeedback ? (
          <div className={`rounded-xl border p-4 text-sm font-bold ${candidateFeedback.success ? "border-[var(--success-border)] bg-[var(--success-bg)] text-[var(--success-foreground)]" : "border-[var(--warning)] bg-[var(--warning-bg)]"}`}>
            {ui.label(candidateFeedback.message)}
          </div>
        ) : null}

        {result.bulkApproved ? (
          <div aria-live="polite" className="rounded-xl border border-[var(--success-border)] bg-[var(--success-bg)] p-4 text-sm font-bold text-[var(--success-foreground)]">
            {result.bulkApproved} {ui.t("eindeutige Outdoor-Reviews wurden freigegeben.")}
          </div>
        ) : null}

        {hasResult ? (
          <section className="ui-card ui-panel">
            <div className="text-xs font-black uppercase tracking-[0.14em] text-[var(--muted)]">{ui.t("Letzter Lauf")}</div>
            <div aria-label={ui.t("Ergebnis-Metadaten")} className="mt-4 flex flex-wrap gap-2">
              <MetaTag label={ui.t("Geprüft")} value={result.scanned ?? "0"} />
              <MetaTag label={ui.t("Neu ergänzt")} value={result.enriched ?? "0"} />
              <MetaTag label={ui.t("Schon vorhanden")} value={result.existing ?? "0"} />
              <MetaTag label={ui.t("Nicht abbildbar")} value={result.unmappable ?? "0"} />
              <MetaTag label={ui.t("Details fehlen")} value={result.missingDetails ?? "0"} />
              <MetaTag label={ui.t("Fachreview offen")} value={result.manualReview ?? "0"} />
            </div>
          </section>
        ) : null}

        <WorkspacePanel icon="mountain" title={ui.t("Eignung für draußen")} tour="outdoor-audit"
          description={ui.t("Prüfe die Gründe und Ersatzgeräte für die Outdoor-Einstufung. Offene Prüfungen stehen zuerst.")}>
            <div className="flex flex-wrap gap-2">
              <MetaTag label={ui.t("Gesamt")} value={String(portabilityAudit.summary.total)} />
              <MetaTag label={ui.t("Portabel")} value={String(portabilityAudit.summary.portable)} />
              <MetaTag label={ui.t("Konvertiert")} value={String(portabilityAudit.summary.converted)} />
              <MetaTag label={ui.t("Blockiert")} value={String(portabilityAudit.summary.blocked)} />
              <MetaTag label={ui.t("Review offen")} value={String(portabilityAudit.summary.pending)} />
            </div>
          {portabilityAudit.summary.latestReviewAt ? (
            <p className="mt-3 text-xs font-bold text-[var(--muted)]">
              {ui.t("Letzte Audit-Aktualisierung:")} {formatAuditTime(portabilityAudit.summary.latestReviewAt)}
            </p>
          ) : null}
          <details className="ui-disclosure catalog-tool mt-3">
            <summary>{ui.t("Einzelprüfungen anzeigen (")}{portabilityAudit.entries.length})</summary>
            <div className="grid gap-2">
            {portabilityAudit.entries.length > 0 ? portabilityAudit.entries.map((entry) => (
              <PortabilityAuditRow entry={entry} key={entry.exerciseId} />
            )) : (
              <div className="rounded-xl border border-dashed border-[var(--border)] p-4 text-sm text-[var(--muted)]">
                {ui.t("Noch keine Portabilitätsentscheidungen vorhanden.")}
              </div>
            )}
            </div>
          </details>
        </WorkspacePanel>

        <WorkspacePanel icon="combine" title={ui.t("Geräte für draußen ersetzen")} tour="outdoor-enrichment"
          description={ui.t("Für aktive importierte Übungen gelten nur freigegebene Zuordnungen. Mehrdeutige Geräte musst du einzeln prüfen.")}>
            <div className="flex flex-wrap gap-2">
              <MetaTag label={ui.t("Übernahmebereit")} value={String(ready.length)} />
              <MetaTag label={ui.t("Vorhanden")} value={String(existing.length)} />
              <MetaTag label={ui.t("Manuell prüfen")} value={String(needsReview.length)} />
            </div>
          <details className="ui-disclosure catalog-tool mt-3">
          <summary>{ui.t("Wie funktioniert die Geräteprüfung?")}</summary>
          <div className="mt-3 grid gap-4 lg:grid-cols-3">
            <Info title={ui.t("1. Prüfen")} text={ui.t("Ermittelt Studio-Abhängigkeiten anhand der strukturierten Equipment-Zuordnung – nicht anhand des Übungsnamens.")} />
            <Info title={ui.t("2. Ersetzen")} text={ui.t("Verwendet nur freigegebene Zuordnungen wie Cable → Resistance Band, Bench → Box oder Dumbbell → Kettlebell. Generische Machine-/Instabilitätsgeräte bleiben reviewpflichtig.")} />
            <Info title={ui.t("3. Planbar machen")} text={ui.t("Speichert eigene Outdoor-Equipment-Anforderungen und eine DE/EN-Variantenbeschreibung. Der Outdoor-Training-Builder verwendet danach diese Ersatzgeräte.")} />
          </div>

          <div className="mt-5 ui-inset text-sm leading-6 text-[var(--muted)]">
            {ui.t("Eine Übung wird nur als outdoor-geeignet markiert, wenn alle erkannten Studio-Abhängigkeiten vollständig ersetzt werden können. Bereits migrierte Konvertierungen mit Systemtext bleiben einzeln reviewpflichtig und erhalten eine bewegungsspezifische Vorschau. Trainertexte werden nicht überschrieben. Nur neue, eindeutig sichere Vorschläge können gesammelt angewendet werden.")}
          </div>

          </details>
          <div className="mt-3 flex flex-wrap gap-2" data-tour="outdoor-approval-action">
            {deterministicReviewCount > 0 ? (
              <ConfirmPopoverForm action={approveDeterministicOutdoorReviewsAction} confirmLabel={ui.t("Reviews freigeben")} description={`${deterministicReviewCount} eindeutig sichere Outdoor-Reviews werden freigegeben und als erledigt markiert.`} title={ui.t("Outdoor-Reviews freigeben?")} triggerClassName={buttonClass("secondary")} triggerLabel={`${deterministicReviewCount} eindeutige Reviews freigeben`} />
            ) : null}
            <ConfirmPopoverForm action={runOutdoorVariantEnrichmentAction} confirmLabel={ready.length > 0 ? ui.t("Varianten übernehmen") : ui.t("Prüfung starten")} description={ready.length > 0 ? `${ready.length} sichere Outdoor-Varianten werden gesammelt übernommen. Bereits vorhandene oder reviewpflichtige Übungen bleiben unverändert.` : ui.t("Die importierten Übungen werden erneut geprüft und sichere Outdoor-Varianten werden automatisch vorbereitet.")} title={ready.length > 0 ? ui.t("Outdoor-Varianten übernehmen?") : ui.t("Outdoor-Prüfung starten?")} triggerClassName={buttonClass("accent")} triggerLabel={ready.length > 0 ? `${ready.length} sichere Outdoor-Varianten gesammelt übernehmen` : ui.t("Importierte Übungen erneut prüfen")} />
          </div>
        </WorkspacePanel>

        <section className="space-y-4" data-tour="outdoor-candidates">
          <SectionTitle icon="list" title={ui.t("Übungen mit Studiogeräten")} actions={<span className="entry-state text-sm">{candidates.length} {ui.t("Übungen")}</span>} />
          <div className="catalog-workspace">
          <CatalogFilterPanel activeFilterCount={[searchQuery, statusFilter].filter(Boolean).length} hasFilters={Boolean(searchQuery || statusFilter || page !== 1 || pageSize !== 12)} resetHref="/admin/outdoor-variants" title={ui.t("Outdoor-Filter")}>
              <CatalogSearch value={result.q ?? ""} placeholder={ui.t("z. B. Cable, Bench …")} />
          <CatalogSelect name="status" label="Status" value={statusFilter ?? ""} options={[
            ["", ui.t("Alle")], ["ready", ui.t("Bereit")], ["existing", ui.t("Bereits vorhanden")],
            ["review-required", ui.t("Fachreview offen")], ["review", ui.t("Manuell prüfen")],
          ]} />
          <CatalogPageSize options={[6, 12, 24]} value={pageSize} />
          </CatalogFilterPanel>
          <div className="min-w-0 space-y-4">
          <ResultToolbar><CatalogResultCount from={filteredCandidates.length ? (page - 1) * pageSize + 1 : 0} label={filteredCandidates.length === 1 ? ui.t("Übung") : ui.t("Übungen")} to={Math.min(page * pageSize, filteredCandidates.length)} total={filteredCandidates.length} /></ResultToolbar>
          {visibleCandidates.length === 0 ? (
            <div className="mt-5 rounded-xl border border-dashed border-[var(--border)] p-5 text-sm text-[var(--muted)]">
              {ui.t("Keine importierte aktive Übung mit erkannter Studio-Equipment-Abhängigkeit gefunden.")}
            </div>
          ) : (
            <CatalogCollection>
              {visibleCandidates.map((candidate) => <CandidateCard candidate={candidate} key={candidate.exerciseId} />)}
            </CatalogCollection>
          )}
          <CatalogPagination href={(nextPage) => pageHref(nextPage, searchQuery, statusFilter ?? "", pageSize)} label={ui.t("Outdoor-Varianten")} page={page} totalPages={Math.max(1, Math.ceil(filteredCandidates.length / pageSize))} />
          </div>
          </div>
        </section>
      </div></OverviewLayout>
    </AppShell>
  );
}

async function PortabilityAuditRow({ entry }: { readonly entry: PortabilityAuditEntry }) {
  const ui = await getScreenCopy();
  return (
    <article className="grid gap-3 ui-inset p-3 lg:grid-cols-[minmax(0,1fr)_auto] lg:items-start">
      <div className="min-w-0">
        <div className="flex flex-wrap items-center gap-2">
          <Link className="font-black underline-offset-4 hover:underline" href={`/exercises/${entry.exerciseId}`}>
            {entry.name}
          </Link>
          <span className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-2.5 py-1 text-xs font-black">
            {ui.label(portabilityDispositionLabel(entry.disposition))}
          </span>
          {entry.reviewStatus === "pending" ? (
            <span className="rounded-full border border-[var(--warning)] bg-[var(--warning-bg)] px-2.5 py-1 text-xs font-black text-[var(--warning)]">{ui.t("Review offen")}</span>
          ) : null}
        </div>
        <p className="mt-2 text-sm leading-6">{entry.reason}</p>
        <div className="mt-2 flex flex-wrap gap-x-4 gap-y-1 text-xs text-[var(--muted)]">
          <span><strong>{ui.t("Quelle:")}</strong> {entry.sources}</span>
          {entry.currentOutdoorEquipment !== null ? (
            <span><strong>{ui.t("Material der Outdoor-Variante")}</strong> {entry.currentOutdoorEquipment || ui.t("Ohne Geräte")}</span>
          ) : (
            <span><strong>{ui.t("Ersatz:")}</strong> {entry.replacementEquipment || "–"}</span>
          )}
          <span><strong>Review:</strong> {formatAuditTime(entry.reviewedAt)}{entry.reviewerName ? ` · ${entry.reviewerName}` : ""}</span>
        </div>
      </div>
      <Link className="grid min-h-9 place-items-center rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 text-xs font-black" href={`/exercises/${entry.exerciseId}/edit`}>
        {ui.t("Prüfen")}
      </Link>
    </article>
  );
}

function portabilityDispositionLabel(value: PortabilityAuditEntry["disposition"]): string {
  if (value === "portable") return "Portabel";
  if (value === "converted") return "Konvertiert";
  return "Blockiert";
}

function formatAuditTime(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat("de-DE", {
    dateStyle: "short",
    timeStyle: "short",
    timeZone: "Europe/Berlin",
  }).format(date);
}

function pageHref(page: number, query: string, status: string, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size) });
  if (query) params.set("q", query);
  if (status) params.set("status", status);
  return "/admin/outdoor-variants?" + params.toString();
}

async function CandidateCard({ candidate }: { readonly candidate: OutdoorVariantCandidatePreview }) {
  const ui = await getScreenCopy();
  return (
    <CatalogEntry icon="mountain" href={"/exercises/" + candidate.exerciseId} title={candidate.name} category={ui.label(movementFamilyLabel(candidate.movementFamily))} status={<StatusBadge status={candidate.status} />}
      actions={<>
            <Link className="inline-flex min-h-9 items-center rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 text-xs font-black hover:bg-[var(--surface-elevated)]" href={`/exercises/${candidate.exerciseId}/edit`}>
              {ui.t("Übung öffnen")}
            </Link>
            {candidate.status === "ready" || candidate.status === "review-required" ? (
              <ConfirmPopoverForm action={approveOutdoorVariantCandidateAction} confirmLabel={ui.t("Variante freigeben")} description={ui.t("Die Outdoor-Variante wird für diese Übung freigegeben und kann anschließend in Trainingsplänen verwendet werden.")} title={ui.t("Outdoor-Variante freigeben?")} triggerClassName={buttonClass("accent")} triggerLabel={candidate.status === "review-required" ? ui.t("Variante fachlich freigeben") : ui.t("Diese Variante übernehmen")}>
                <input name="exerciseId" type="hidden" value={candidate.exerciseId} />
              </ConfirmPopoverForm>
            ) : null}
      </>}>
      <div className="view-secondary mt-4 grid gap-3">
        <DataBlock title={ui.t("Original-Equipment")} values={candidate.originalEquipment} empty="Kein Equipment hinterlegt" />
        <DataBlock title={ui.t("Erkannte Ersetzungen")} values={candidate.substitutions} empty="Keine automatische Ersetzung" />
        <DataBlock title={ui.t("Outdoor-Equipment")} values={candidate.outdoorEquipment} empty="Noch nicht vollständig abbildbar" />
      </div>

      {candidate.missingReplacements.length > 0 ? (
        <div className="mt-4 rounded-lg border border-[var(--warning)] bg-[var(--warning-bg)] p-3 text-sm">
          <span className="font-black">{ui.t("Fehlende Ersatzabbildung:")}</span> {candidate.missingReplacements.join(", ")}
        </div>
      ) : null}

      {candidate.variantText ? (
        <div className="view-detail mt-4 ui-tile p-3 text-sm leading-6">
          <div className="mb-1 text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Varianten-Vorschau")}</div>
          {candidate.variantText}
        </div>
      ) : null}

      {candidate.status === "unmappable" || candidate.status === "missing-details" ? (
        <p className="view-secondary mt-3 text-xs leading-5 text-[var(--muted)]">
          {ui.t("Keine automatische Übernahme. Öffne die Übung und hinterlege die Outdoor-Variante sowie das tatsächlich verfügbare Ersatz-Equipment manuell.")}
        </p>
      ) : null}
    </CatalogEntry>
  );
}

function outdoorCandidateFeedback(status?: string): { readonly success: boolean; readonly message: string } | null {
  if (!status) return null;
  if (status === "enriched") return { success: true, message: "Outdoor-Variante wurde strukturiert übernommen und steht dem Outdoor-Training-Builder zur Verfügung." };
  if (status === "existing") return { success: true, message: "Eine bestehende Trainer-Variante wurde beibehalten; Equipment und Fachreview wurden bestätigt." };
  if (status === "unmappable") return { success: false, message: "Diese Übung lässt sich mit den bekannten Ersatzgeräten nicht vollständig automatisch abbilden. Bitte manuell prüfen." };
  if (status === "missing-details") return { success: false, message: "Für diese Übung fehlen strukturierte Übungsdetails. Ergänze diese zuerst im Übungseditor." };
  if (status === "not-found") return { success: false, message: "Die ausgewählte Übung ist nicht mehr als übernahmebereiter Import-Kandidat verfügbar." };
  return { success: false, message: "Die Outdoor-Variante konnte nicht übernommen werden." };
}

function DataBlock({ title, values, empty }: { readonly title: string; readonly values: readonly string[]; readonly empty: string }) {
  return (
    <div>
      <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{title}</div>
      {values.length > 0 ? (
        <ul className="mt-2 space-y-1 text-sm font-semibold">
          {values.map((value) => <li key={value}>• {value}</li>)}
        </ul>
      ) : <p className="mt-2 text-sm text-[var(--muted)]">{empty}</p>}
    </div>
  );
}

function StatusBadge({ status }: { readonly status: OutdoorVariantCandidatePreview["status"] }) {
  const labels: Record<OutdoorVariantCandidatePreview["status"], string> = {
    ready: "Bereit",
    existing: "Bereits vorhanden",
    "review-required": "Fachreview offen",
    unmappable: "Manuell prüfen",
    "missing-details": "Übungsdetails fehlen",
  };
  return <span className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs font-black">{labels[status]}</span>;
}

function movementFamilyLabel(family: OutdoorVariantCandidatePreview["movementFamily"]): string {
  const labels: Record<OutdoorVariantCandidatePreview["movementFamily"], string> = {
    pull: "Zug",
    push: "Druck",
    squat: "Kniebeuge",
    hinge: "Hüftbeuge",
    lunge: "Ausfallschritt",
    carry: "Tragen / Ziehen",
    rotation: "Rotation",
    core: "Rumpf",
    locomotion: "Fortbewegung",
    generic: "Allgemein",
  };
  return labels[family];
}

function MetaTag({ label, value }: { readonly label: string; readonly value: string }) {
  return <span className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--surface-subtle)] px-3 py-1.5 text-xs font-bold"><span className="text-[var(--muted)]">{label}:</span><span>{value}</span></span>;
}

function Info({ title, text }: { readonly title: string; readonly text: string }) {
  return <article className="ui-tile"><h3 className="font-black">{title}</h3><p className="mt-2 text-sm leading-6 text-[var(--muted)]">{text}</p></article>;
}

export const metadata = routeMetadata("outdoor");
