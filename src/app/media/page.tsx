import { getScreenCopy } from "@/i18n/server-copy";
import { Metric } from "@/components/ui/card";
import { EditorSection } from "@/components/ui/editor";
import { MediaWorkflowCopy, MediaSearchInput, MediaBatchError } from "@/components/media/media-workflow-copy";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogFilterPanel, CatalogPageSize, CatalogSelect } from "@/components/catalog/catalog-filter-panel";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { MediaJobRefresh } from "@/components/media/media-job-refresh";
import { OrphanedMediaCleanupForm } from "@/components/media/orphaned-media-cleanup-form";
import { ExternalMediaManager } from "@/components/media/external-media-manager";
import { formatJobTime, reviewLabel, rightsLabel } from "@/components/media/media-labels";
import { DeferredMediaReview } from "@/components/media/deferred-media-review";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry, CatalogPicture } from "@/components/catalog/catalog-entry";
import { buttonClass, formControlClass } from "@/components/ui/form";
import {
  getMediaCatalogSummary,
  listMediaCatalog,
  countMediaCatalog,
  listMediaGenerationCandidates,
  listLegacyTriptychMigrationCandidates,
  type LegacyTriptychMigrationCandidate,
  type MediaCatalogItem,
  type MediaGenerationCandidate,
} from "@/server/media/media-catalog-repository";
import {
  getMediaGenerationQueueSummary,
  listRecentMediaGenerationJobs,
  type RecentMediaGenerationJob,
} from "@/server/media/media-generation-job-repository";
import { cleanupOrphanedMediaAction, deleteExternalMediaAction, finalizeLegacyTriptychMigrationAction, queueMediaBatchAction, retryMediaGenerationJobAction, saveExternalMediaAction } from "./actions";
import { getLegacyMediaMigrationState, legacyMediaMigrationStateLabel } from "@/server/media/legacy-media-migration-core";
import { canApproveMediaReview } from "@/server/media/media-review-core";
import { getMediaMaintenanceSummary } from "@/server/media/media-maintenance-service";
import { getCodexImageP1BatchProgress } from "@/server/images/codex-image-task-service";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{
    q?: string;
    review?: string;
    generation?: string;
    source?: string;
    type?: string;
    reviewSaved?: string;
    reviewError?: string;
    batchQueued?: string;
    batchSkipped?: string;
    batchError?: string;
    batchApproved?: string;
    inventory?: string;
    missingQ?: string;
    missingPage?: string;
    jobRetried?: string;
    cleanupRemoved?: string;
    cleanupError?: string;
    externalSaved?: string;
    externalDeleted?: string;
    externalError?: string;
    legacyRetired?: string;
    legacyError?: string;
    sequenceSaved?: string;
    sequenceError?: string;
    page?: string;
    size?: string;
  }>;
}

export default async function MediaPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const query = params.q?.trim() ?? "";
  const reviewStatus = allowed(params.review, ["pending", "approved", "rejected", "correction"]);
  const generationStatus = allowed(params.generation, ["generating", "generated", "failed"]);
  const sourceType = allowed(params.source, ["ai_generated", "club_created", "external_reference", "club_sheets"]);
  const mediaType = allowed(params.type, ["image", "video", "illustration"]);
  const missingQuery = params.missingQ?.trim() ?? "";
  const missingPage = Math.min(100000, Math.max(1, Number.parseInt(params.missingPage ?? "1", 10) || 1));
  const missingSize = 12;
  const showMissing = params.missingQ != null || params.missingPage != null || Boolean(params.batchError);
  const requestedSize = Number(params.size ?? "12");
  const pageSize = [12, 24, 48].includes(requestedSize) ? requestedSize : 12;
  const page = Math.max(1, Number(params.page ?? "1") || 1);
  const gallery = { q: query, review: reviewStatus, generation: generationStatus, source: sourceType, type: mediaType, page: String(page), size: String(pageSize) };
  function catalogHref(next: number, missing?: number, term = missingQuery, inventory = false) {
    const search = new URLSearchParams();
    for (const [key, value] of Object.entries({ ...gallery, page: String(next) })) {
      if (value) search.set(key, value);
    }
    if (missing) {
      search.set("missingPage", String(missing));
      if (term) search.set("missingQ", term);
    }
    if (inventory) search.set("inventory", "1");
    return "/media?" + search + (inventory ? "#media-inventory" : "") + (missing && !inventory ? "#missing-image-batch" : "");
  }

  const [summary, assetTotal, assets, generationQueue, missingImageExercises, recentJobs, maintenance, legacyCandidates, codexBatchProgress] = await Promise.all([
    getMediaCatalogSummary(),
    countMediaCatalog({ query, reviewStatus, generationStatus, sourceType, mediaType }),
    listMediaCatalog({
      query,
      reviewStatus,
      generationStatus,
      sourceType,
      mediaType,
      limit: pageSize,
      offset: (page - 1) * pageSize,
    }),
    getMediaGenerationQueueSummary(),
    showMissing ? listMediaGenerationCandidates(missingQuery, missingSize + 1, [], (missingPage - 1) * missingSize) : [],
    listRecentMediaGenerationJobs(12),
    params.inventory === "1" || params.cleanupRemoved || params.cleanupError ? getMediaMaintenanceSummary() : null,
    listLegacyTriptychMigrationCandidates(40),
    showMissing ? getCodexImageP1BatchProgress() : [],
  ]);

  return (
    <AppShell
      title={ui.t("Medienkatalog")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <ExternalMediaManager deleteAction={deleteExternalMediaAction} saveAction={saveExternalMediaAction} />
          <Link className={buttonClass("secondary")} href={catalogHref(page, missingPage)}>{ui.t("Fehlende Bilder")}</Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-media-view"><div className="space-y-6">
        {params.reviewSaved ? (
          <Alert tone="success">
            {ui.t("Medienreview gespeichert:")} {ui.label(reviewLabel(params.reviewSaved))}.
          </Alert>
        ) : null}
        {params.reviewError ? (
          <Alert tone="danger">
            {params.reviewError === "qualification"
              ? ui.t("Medienfreigabe blockiert: hierfür ist mindestens die strukturierte Qualifikation Trainer C erforderlich.")
              : params.reviewError === "blocked"
                ? ui.t("Freigabe ist noch gesperrt: externe Rechte/Einwilligung bzw. Biomechanik- und Textprüfung müssen vollständig bestanden sein.")
                : ui.t("Reviewstatus konnte nicht gespeichert werden.")}
          </Alert>
        ) : null}
        {params.batchQueued ? (
          <Alert tone="success">
            {params.batchQueued} {ui.t("KI-Bildjob(s) wurden in die Warteschlange gestellt")}
            {Number(params.batchSkipped ?? 0) > 0 ? `; ${params.batchSkipped} Auswahl(en) waren bereits eingeplant oder nicht aktiv` : ""}.
          </Alert>
        ) : null}
        {params.batchError ? (
          <Alert tone="danger">
            <MediaBatchError code={params.batchError} />
          </Alert>
        ) : null}
        {params.batchApproved ? (
          <Alert tone="success">{params.batchApproved} {ui.t("Medium(en) wurden freigegeben. Nicht freigabefähige oder bereits freigegebene Medien blieben unverändert.")}</Alert>
        ) : null}
        {params.jobRetried ? (
          <Alert tone="success">
            {params.jobRetried === "queued"
              ? ui.t("Der KI-Bildjob wurde erneut in die Warteschlange gestellt.")
              : ui.t("Für diese Übung läuft bereits ein KI-Bildjob.")}
          </Alert>
        ) : null}
        {params.cleanupRemoved ? (
          <Alert tone="success">
            {params.cleanupRemoved} {ui.t("nicht referenzierte Storage-Objekt(e) wurden entfernt.")}
          </Alert>
        ) : null}
        {params.cleanupError ? (
          <Alert tone="danger">
            {ui.t("Die Medienbereinigung konnte nicht vollständig ausgeführt werden.")}
          </Alert>
        ) : null}
        {params.externalSaved ? (
          <Alert tone="success">
            {ui.t("Externes Medium wurde gespeichert.")}
          </Alert>
        ) : null}
        {params.externalDeleted ? (
          <Alert tone="success">
            {ui.t("Externes Medium wurde entfernt.")}
          </Alert>
        ) : null}
        {params.externalError ? (
          <Alert tone="danger">
            {ui.t("Externes Medium konnte nicht gespeichert werden. Prüfe HTTPS-URLs, Lizenz und Einwilligungsstatus.")}
          </Alert>
        ) : null}
        {params.legacyRetired ? (
          <Alert tone="success">
            {params.legacyRetired} {ui.t("Legacy-Triptychon-Asset(s) wurden nach Freigabe der Sequenz als ersetzt markiert.")}
          </Alert>
        ) : null}
        {params.legacyError ? (
          <Alert tone="danger">
            {params.legacyError === "approval"
              ? ui.t("Die Migration kann erst abgeschlossen werden, wenn mindestens eine erzeugte Sequenz fachlich freigegeben wurde.")
              : ui.t("Die Legacy-Migration konnte nicht abgeschlossen werden.")}
          </Alert>
        ) : null}
        {params.sequenceSaved ? (
          <Alert tone="success">
            {ui.t("Bildprüfung wurde gespeichert.")}
          </Alert>
        ) : null}
        {params.sequenceError ? (
          <Alert tone="danger">
            {params.sequenceError === "qualification"
              ? ui.t("Fachliche Sequenzfreigabe blockiert: „Bestanden“ darf erst ab Trainer C vergeben werden. Korrekturbedarf kann weiterhin dokumentiert werden.")
              : ui.t("Bildprüfung nicht gespeichert. Für bestätigte Rechte bitte einen Nachweis angeben.")}
          </Alert>
        ) : null}

        <div className="catalog-workspace" data-tour="media-filters">
        <CatalogFilterPanel activeFilterCount={[query, reviewStatus, generationStatus, sourceType, mediaType].filter(Boolean).length} hasFilters={Boolean(query || reviewStatus || generationStatus || sourceType || mediaType || page !== 1 || pageSize !== 12)} resetHref="/media" title={ui.t("Medienfilter")}>
          <label className="ui-field">
            {ui.t("Suchen")}
            <MediaSearchInput value={query} />
          </label>
          <CatalogSelect label="Review" name="review" value={reviewStatus} options={[
            ["", ui.t("Alle")],
            ["pending", ui.t("Offen")],
            ["correction", ui.t("Korrektur nötig")],
            ["approved", ui.t("Freigegeben")],
            ["rejected", ui.t("Abgelehnt")],
          ]} />
          <CatalogSelect label={ui.t("Generierung")} name="generation" value={generationStatus} options={[
            ["", ui.t("Alle")],
            ["generated", ui.t("Generiert")],
            ["generating", ui.t("In Arbeit")],
            ["failed", ui.t("Fehlgeschlagen")],
          ]} />
          <CatalogSelect label={ui.t("Quelle")} name="source" value={sourceType} options={[
            ["", ui.t("Alle")],
            ["ai_generated", ui.t("AI-generiert")],
            ["club_created", ui.t("Verein")],
            ["club_sheets", ui.t("Vereinspläne")],
            ["external_reference", ui.t("Extern")],
          ]} />
          <CatalogSelect label={ui.t("Medientyp")} name="type" value={mediaType} options={[
            ["", ui.t("Alle")],
            ["illustration", "Illustration"],
            ["image", ui.t("Bild")],
            ["video", "Video"],
          ]} />
          <CatalogPageSize options={[12, 24, 48]} value={pageSize} />
        </CatalogFilterPanel>
        <ResultToolbar>
          <CatalogSummaryStrip items={[
          { label: ui.t("Gefiltert"), value: assetTotal },
          { label: ui.t("Gesamt"), value: summary.total },
          { label: ui.t("Generiert"), value: summary.generated },
          { label: ui.t("Review offen"), value: summary.pendingReview },
          { label: ui.t("Freigegeben"), value: summary.approved },
          { label: ui.t("Abgelehnt"), value: summary.rejected },
          { label: ui.t("Fehlgeschlagen"), value: summary.failed },
          { label: ui.t("Rechte blockiert"), value: summary.rightsBlocked },
        ]} />
        </ResultToolbar>
        <div className="min-w-0 space-y-3">

        <details className="ui-disclosure ui-card catalog-tool" data-tour="media-batch">
          <summary className="cursor-pointer text-base font-black"><MediaWorkflowCopy name="title" /> <span className="ml-2 text-xs font-normal text-[var(--muted)]"><MediaWorkflowCopy name="subtitle" /></span></summary>
          <div className="mt-4 grid gap-4 xl:grid-cols-[minmax(0,1.5fr)_minmax(320px,1fr)]">
          <div>
            <h2 className="text-base font-black"><MediaWorkflowCopy name="title" /></h2>
            <p className="mt-1 max-w-3xl text-sm leading-6 text-[var(--muted)]">
              <MediaWorkflowCopy name="help" />
            </p>
            <form action={queueMediaBatchAction} className="mt-3 flex flex-wrap items-end gap-2" id="media-batch-form">
              <label className="ui-field">
                <MediaWorkflowCopy name="action" />
              <select className={formControlClass} name="batchAction">
                  <option value="generate_ai_image">{ui.t("Neues Bild per KI erzeugen")}</option>
                </select>
              </label>
              <button className={buttonClass("primary", "px-4 py-2")} type="submit">
                {ui.t("Für Auswahl starten")}
              </button>
              <button className={buttonClass("accent", "px-4 py-2")} name="approveSelection" type="submit" value="1">
                {ui.t("Ausgewählte freigeben")}
              </button>
            </form>
            <div className="mt-2 flex flex-wrap items-center gap-2">
              <ConfirmPopoverForm action={queueMediaBatchAction} description={ui.t("Alle Medien, die zu den aktuellen Filtern passen, werden als freigegeben markiert. Prüfe vorher besonders Rechte- und Quellenstatus.")} title={ui.t("Alle passenden Medien freigeben?")} triggerClassName="min-h-10 rounded-xl border border-[var(--border-strong)] px-3 py-2 text-xs font-black" triggerLabel={ui.t("Alle passenden Medien freigeben")}>
                <input name="batchAction" type="hidden" value="approve_media" /><input name="approveAll" type="hidden" value="1" /><input name="filterQuery" type="hidden" value={query} /><input name="filterReviewStatus" type="hidden" value={reviewStatus} /><input name="filterGenerationStatus" type="hidden" value={generationStatus} /><input name="filterSourceType" type="hidden" value={sourceType} /><input name="filterMediaType" type="hidden" value={mediaType} />
              </ConfirmPopoverForm>
              <span className="text-xs text-[var(--muted)]">{ui.t("Aktuelle Filter werden verwendet.")}</span>
            </div>
          </div>
          <div className="rounded-xl bg-[var(--surface-subtle)] p-3">
            <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]"><MediaWorkflowCopy name="jobs" /></div>
            <dl className="mt-2 grid grid-cols-2 gap-2 text-xs sm:grid-cols-4 xl:grid-cols-2">
              <Metric label={ui.t("Wartend")} value={String(generationQueue.queued)} />
              <Metric label={ui.t("Läuft")} value={String(generationQueue.running)} />
              <Metric label={ui.t("Erfolgreich · 24 h")} value={String(generationQueue.succeededRecent)} />
              <Metric label={ui.t("Fehler · 24 h")} value={String(generationQueue.failedRecent)} />
            </dl>
            <MediaJobRefresh active={generationQueue.queued + generationQueue.running > 0} />
          </div>
          </div>
        </details>

        {assets.length ? (
          <CatalogCollection tour="media-review">
            {assets.map((asset) => <MediaCard asset={asset} key={asset.id} />)}
          </CatalogCollection>
        ) : (
          <EmptyState title={ui.t("Keine Medien gefunden")}>
            {ui.t("Der aktuelle Filter trifft auf keinen Medieneintrag. Medien werden immer einer Übung zugeordnet und bleiben über deren Datensatz nachvollziehbar.")}
          </EmptyState>
        )}

        <section className="grid items-start gap-3 xl:grid-cols-2">
          {!showMissing ? (
            <Link id="missing-image-batch" className={buttonClass("secondary")} href={catalogHref(page, missingPage)}>
              {ui.t("Übungen ohne verwendbares Bild")}
            </Link>
          ) : (
          <EditorSection icon="large" id="missing-image-batch" open title={<> {ui.t("Übungen ohne verwendbares Bild")} <span className="ml-2 text-xs font-normal text-[var(--muted)]">{Math.min(missingSize, missingImageExercises.length)} {ui.locale === "en" ? "shown" : "angezeigt"}</span></>}>
            <div className="mt-4">
            <p className="text-sm leading-6 text-[var(--muted)]">
              {ui.t("Hier fehlen Bilder oder die bisherigen Bilder sind fehlerhaft, abgelehnt oder noch ohne Nutzungsfreigabe.")}
            </p>
            <details className="mt-3 rounded-md border border-[var(--border)] p-3">
              <summary className="min-h-11 cursor-pointer py-3 text-sm font-bold"><MediaWorkflowCopy name="exports" /></summary>
              <div className="flex flex-wrap items-center gap-2">
                <a
                  className={buttonClass("secondary", "px-3 text-xs")}
                  href={missingQuery ? `/api/admin/media/codex-image-tasks?q=${encodeURIComponent(missingQuery)}` : "/api/admin/media/codex-image-tasks"}
                >
                  {ui.t("Alle Codex-Aufgaben")}
                </a>
                <a className={buttonClass("secondary", "px-3 text-xs")} href="/api/admin/media/codex-image-tasks?batch=single-subject">
                  {ui.t("Batch 1 · Einzelperson")}
                </a>
                <a className={buttonClass("secondary", "px-3 text-xs")} href="/api/admin/media/codex-image-tasks?batch=ocrfra-obstacles">
                  Batch 2 · OCRFRA
                </a>
                <a className={buttonClass("secondary", "px-3 text-xs")} href="/api/admin/media/codex-image-tasks?batch=games-partner">
                  {ui.t("Batch 3 · Spiele/Partner")}
                </a>
                <a className={buttonClass("secondary", "px-3 text-xs")} href="/api/admin/media/codex-image-review">
                  {ui.t("Pending-Review exportieren")}
                </a>
                <span className="rounded-full bg-[var(--surface-subtle)] px-3 py-1 text-xs font-black">
                  {Math.min(missingSize, missingImageExercises.length)} {ui.locale === "en" ? "shown" : "angezeigt"}
                </span>
              </div>
            <div className="mt-4 grid gap-2 sm:grid-cols-3">
              {codexBatchProgress.map((batch) => (
                <div className="ui-inset p-3" key={batch.id}>
                  <div className="flex items-center justify-between gap-2">
                    <strong className="text-sm">
                      {batch.id === "single-subject"
                        ? ui.t("Batch 1 · Einzelperson")
                        : batch.id === "ocrfra-obstacles"
                          ? "Batch 2 · OCRFRA"
                          : ui.t("Batch 3 · Spiele/Partner")}
                    </strong>
                    <span className="text-xs font-black text-[var(--muted)]">{batch.complete}/{batch.total}</span>
                  </div>
                  <div className="mt-2 h-2 overflow-hidden rounded-full bg-[var(--surface)]" aria-hidden="true">
                    <div
                      className="h-full rounded-full bg-[var(--accent)]"
                      style={{ width: `${batch.total > 0 ? Math.round((batch.complete / batch.total) * 100) : 100}%` }}
                    />
                  </div>
                  <p className="mt-2 text-xs text-[var(--muted)]">
                    {batch.remaining === 0
                      ? ui.t("Kein Ersatzbild mehr offen.")
                      : `${batch.readyToGenerate} bereit · ${batch.activeJobs} laufend · ${batch.remaining} offen`}
                  </p>
                </div>
              ))}
            </div>
            </details>

            <form className="mt-3 flex flex-wrap gap-2" method="get" action="/media#missing-image-batch">
              {Object.entries(gallery).map(([name, value]) => value && <input type="hidden" key={name} name={name} value={value} />)}
              <label className="min-w-0 flex-1">
                <span className="sr-only">{ui.t("Übungen ohne Bild suchen")}</span>
                <MediaSearchInput missing value={missingQuery} />
              </label>
              <button className={buttonClass("secondary", "px-4")} type="submit">
                {ui.t("Liste filtern")}
              </button>
              {missingQuery ? (
                <Link className={buttonClass("secondary", "px-4")} href={catalogHref(page, 1, "")}>
                  {ui.t("Suche löschen")}
                </Link>
              ) : null}
            </form>
            <nav aria-label={ui.t("Übungen ohne Bild")} className="mt-3 flex flex-wrap items-center gap-2 text-sm">
              {missingPage > 1 && <Link className={buttonClass("secondary")} href={catalogHref(page, missingPage - 1)}>{ui.t("Zurück")}</Link>}
              <span>{ui.t("Seite")} {missingPage}</span>
              {missingImageExercises.length > missingSize && <Link className={buttonClass("secondary")} href={catalogHref(page, missingPage + 1)}>{ui.t("Weiter")}</Link>}
            </nav>
            <div className="mt-4 grid gap-2">
              {missingImageExercises.length ? (
                missingImageExercises.slice(0, missingSize).map((candidate) => <MediaGenerationCandidateRow candidate={candidate} key={candidate.exerciseId} />)
              ) : (
                <p className="rounded-xl bg-[var(--surface-subtle)] p-3 text-sm text-[var(--muted)]">
                  {ui.t("Keine passenden Übungen ohne verwendbares Bild gefunden.")}
                </p>
              )}
            </div>
            {missingImageExercises.length > 0 && (
              <button className={buttonClass("secondary", "mt-3")} type="submit" form="media-batch-form">
                {ui.t("KI-Bilder für gesamte Auswahl erstellen")}
              </button>
            )}
            </div>
          </EditorSection>
          )}

          <EditorSection icon="clock" title={<> {ui.t("Letzte KI-Bildjobs")} <span className="ml-2 text-xs font-normal text-[var(--muted)]">{recentJobs.length} {ui.t("Einträge")}</span></>}>
            <div className="mt-4">
            <h2 className="sr-only">{ui.t("Letzte KI-Bildjobs")}</h2>
            <p className="mt-1 text-sm leading-6 text-[var(--muted)]">
              {ui.t("Laufende und abgeschlossene Jobs bleiben nachvollziehbar. Fehlgeschlagene Jobs können direkt erneut eingeplant werden.")}
            </p>
            <div className="mt-4 grid gap-2">
              {recentJobs.length ? (
                recentJobs.map((job) => <RecentMediaJobRow job={job} key={job.id} />)
              ) : (
                <p className="rounded-xl bg-[var(--surface-subtle)] p-3 text-sm text-[var(--muted)]">{ui.t("Noch keine KI-Bildjobs vorhanden.")}</p>
              )}
            </div>
            </div>
          </EditorSection>
        </section>

        <EditorSection icon="combine" title={<> {ui.t("Legacy-Triptychon → Sequenzbild")} <span className="ml-2 text-xs font-normal text-[var(--muted)]">{legacyCandidates.length} offen</span></>}>
          <div className="mt-4">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div>
              <h2 className="text-base font-black">{ui.t("Legacy-Triptychon → Sequenzbild")}</h2>
              <p className="mt-1 max-w-3xl text-sm leading-6 text-[var(--muted)]">
                {ui.t("Alte dreiteilige AI-Illustrationen werden nicht automatisch überschrieben. Zuerst wird eine neue Bewegungssequenz erzeugt und fachlich geprüft; erst nach deren Freigabe kann das Legacy-Asset als ersetzt markiert werden.")}
              </p>
            </div>
            <span className="rounded-full bg-[var(--surface-subtle)] px-3 py-1 text-xs font-black">{legacyCandidates.length} offen</span>
          </div>
          <div className="mt-4 grid gap-2">
            {legacyCandidates.length ? legacyCandidates.map((candidate) => (
              <LegacyMigrationRow candidate={candidate} key={candidate.exerciseId} />
            )) : (
              <p className="rounded-xl bg-[var(--surface-subtle)] p-3 text-sm text-[var(--muted)]">
                {ui.t("Keine aktiven Legacy-Triptychon-Assets mehr zu migrieren.")}
              </p>
            )}
          </div>
          </div>
        </EditorSection>

        <EditorSection id="media-inventory" title={ui.t("Medien-Wartung")} icon="settings" open={Boolean(maintenance)}>
          {!maintenance ? <div className="editor-stack">
            <p className="text-sm">{ui.t("Prüfe, welche Dateien fehlen oder keinem Eintrag zugeordnet sind.")}</p>
            <Link prefetch={false} href={catalogHref(page, params.missingPage || missingQuery ? missingPage : undefined, missingQuery, true)} className={buttonClass("secondary", "justify-self-start")}>{ui.t("Speicher prüfen")}</Link>
          </div> : <>
          <div className="mt-4">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div>
              <h2 className="text-base font-black">{ui.t("Medien-Wartung")}</h2>
              <p className="mt-1 max-w-3xl text-sm leading-6 text-[var(--muted)]">
                {ui.t("OCRCraft vergleicht die im konfigurierten")} {maintenance.storageProvider === "s3" ? ui.t("S3-Storage") : ui.t("Dateisystem")} {ui.t("vorhandenen Objekte mit den in DuckDB referenzierten Medien. Automatisch löschbar sind ausschließlich Objekte ohne Datenbankreferenz.")}
              </p>
            </div>
            {maintenance.available ? <OrphanedMediaCleanupForm action={cleanupOrphanedMediaAction} count={maintenance.orphanedObjectCount} /> : null}
          </div>
          {!maintenance.available ? (
            <p className="mt-4 rounded-xl border border-[var(--warning)] bg-[var(--warning-bg)] p-3 text-sm font-bold text-[var(--warning)]">
              {maintenance.errorMessage}
            </p>
          ) : null}
          <dl className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            <Metric label={ui.t("Storage-Objekte")} value={String(maintenance.storedObjectCount)} />
            <Metric label={ui.t("DB-Referenzen")} value={String(maintenance.referencedObjectCount)} />
            <Metric label={ui.t("Verwaist")} value={String(maintenance.orphanedObjectCount)} />
            <Metric label={ui.t("Referenz fehlt im Storage")} value={String(maintenance.missingObjectCount)} />
          </dl>
          {maintenance.orphanedKeys.length ? (
            <div className="mt-4 rounded-xl bg-[var(--surface-subtle)] p-3">
              <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Verwaiste Objekte")}</div>
              <ul className="mt-2 grid gap-1 font-mono text-xs text-[var(--muted)]">
                {maintenance.orphanedKeys.map((key) => <li className="truncate" key={key}>{key}</li>)}
              </ul>
            </div>
          ) : null}
          {maintenance.missingAssets.length ? (
            <div className="mt-4 rounded-xl border border-[var(--warning)] bg-[var(--warning-bg)] p-3">
              <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--warning)]">{ui.t("Fehlende Storage-Objekte – nur prüfen, keine automatische Löschung")}</div>
              <ul className="mt-2 grid gap-2 text-xs">
                {maintenance.missingAssets.map((asset) => (
                  <li className="flex flex-wrap justify-between gap-2" key={asset.assetId}>
                    <Link className="font-black underline underline-offset-2" href={`/exercises/${asset.exerciseId}`}>{asset.exerciseName}</Link>
                    <span className="max-w-full truncate font-mono text-[var(--muted)]">{asset.storageKey}</span>
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
          </div>
          </>}
        </EditorSection>

        </div>
        <CatalogPagination href={(nextPage) => catalogHref(nextPage)} label={ui.t("Medien")} page={page} totalPages={Math.max(1, Math.ceil(assetTotal / pageSize))} />
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

async function MediaCard({ asset }: { readonly asset: MediaCatalogItem }) {
  const ui = await getScreenCopy();
  const approvalReady = canApproveMediaReview({
    clubSheet: asset.clubSheet,
    sourceType: asset.sourceType,
    illustrationFormat: asset.illustrationFormat,
    rightsStatus: asset.rightsStatus,
    licenseLabel: asset.licenseLabel,
    sourceReference: asset.sourceReference,
    consentRequired: asset.consentRequired,
    consentConfirmed: asset.consentConfirmed,
    biomechanicsReview: asset.biomechanicsReview,
    textMatchReview: asset.textMatchReview,
  });
  return (
    <CatalogEntry title={asset.exerciseName} category={asset.clubSheet ? ui.t("Vereinsplan") : ui.label(mediaTypeLabel(asset.mediaType)) + " · " + ui.label(sourceTypeLabel(asset.sourceType))}
      image={<CatalogPicture src={asset.mediaType === "video" ? asset.thumbnailUrl : asset.imageUrl} alt={asset.exerciseName + (ui.locale === "en" ? " · Media preview" : " · Medienvorschau")} />}
      status={<StatusBadge asset={asset} />}
      facts={<><span>{ui.t("Rechte ·")} {ui.label(rightsLabel(asset.rightsStatus))}</span>
        {asset.width && asset.height ? <span>{asset.width} × {asset.height}</span> : null}
        {asset.textMatchReview === "needs_changes" || asset.biomechanicsReview === "needs_changes" ? <strong className="text-[var(--danger)]">{ui.t("Korrektur nötig")}</strong> : null}
      </>}
      summary={asset.clubSheet ? asset.reviewNotes?.replace(/^Bildabgleich · /, "") : null}
      actions={<div className="flex w-full flex-wrap items-center justify-between gap-2" data-tour="media-approval-action">
            <label className="flex min-h-11 cursor-pointer items-center gap-2 rounded-lg border border-[var(--border)] px-3 text-xs font-black">
              <input form="media-batch-form" name="exerciseId" type="checkbox" value={asset.exerciseId} />
              {ui.t("Auswählen")}
            </label>
        <Link className={buttonClass("ghost")} href={"/exercises/" + asset.exerciseId}>{ui.t("Übung öffnen")}</Link>
      </div>}
      expandedContent={<DeferredMediaReview asset={asset} approvalReady={approvalReady} />}>
      <p className="view-secondary mt-2 text-xs text-[var(--muted)]">{asset.sourceReference ?? asset.provider ?? asset.seedKey}</p>
      <p className="view-detail mt-2 text-xs">{asset.usageNote ?? asset.licenseLabel}</p>
    </CatalogEntry>
  );
}

async function MediaGenerationCandidateRow({ candidate }: { readonly candidate: MediaGenerationCandidate }) {
  const ui = await getScreenCopy();
  const state = candidate.activeJobCount > 0
    ? ui.t("Job läuft bereits")
    : candidate.rightsBlockedImageCount > 0
      ? `${candidate.rightsBlockedImageCount} externes Bild ohne Nutzungsfreigabe`
      : candidate.failedImageCount > 0
        ? `${candidate.failedImageCount} fehlgeschlagen`
        : candidate.imageAssetCount > 0
          ? ui.t("Nur nicht verwendbare Bilder")
          : ui.t("Noch kein Bild");

  return (
    <article className="grid gap-3 ui-inset p-3 sm:grid-cols-[minmax(0,1fr)_auto] sm:items-center">
      <div className="min-w-0">
        <div className="truncate font-black">{candidate.exerciseName}</div>
        <div className="mt-1 text-xs text-[var(--muted)]">
          {candidate.category}{candidate.seedKey ? ` · ${candidate.seedKey}` : ""} · {state}
        </div>
      </div>
      <label className="flex min-h-11 cursor-pointer items-center gap-2 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 text-xs font-black">
        <input
          disabled={candidate.activeJobCount > 0}
          form="media-batch-form"
          name="exerciseId"
          type="checkbox"
          value={candidate.exerciseId}
        />
        {candidate.activeJobCount > 0 ? ui.t("Bereits eingeplant") : ui.t("Auswählen")}
      </label>
    </article>
  );
}

async function LegacyMigrationRow({ candidate }: { readonly candidate: LegacyTriptychMigrationCandidate }) {
  const ui = await getScreenCopy();
  const state = getLegacyMediaMigrationState(candidate);
  return (
    <article className="grid gap-3 ui-inset p-3 md:grid-cols-[minmax(0,1fr)_auto] md:items-center">
      <div className="min-w-0">
        <Link className="font-black underline-offset-4 hover:underline" href={`/exercises/${candidate.exerciseId}`}>
          {candidate.exerciseName}
        </Link>
        <div className="mt-1 text-xs text-[var(--muted)]">
          {candidate.legacyAssetCount} Legacy · {candidate.pendingSequenceCount} {ui.t("Sequenz(en) im Review ·")} {ui.label(legacyMediaMigrationStateLabel(state))}
        </div>
      </div>
      <div className="flex flex-wrap gap-2">
        {state === "needs_generation" ? (
          <form action={queueMediaBatchAction}>
            <input name="batchAction" type="hidden" value="generate_ai_image" />
            <input name="exerciseId" type="hidden" value={candidate.exerciseId} />
            <button className={buttonClass("primary", "px-3 text-xs")} type="submit">
              {ui.t("Sequenz erzeugen")}
            </button>
          </form>
        ) : null}
        {state === "review_pending" ? (
          <Link className={buttonClass("secondary", "px-3 text-xs")} href={`/media?q=${encodeURIComponent(candidate.exerciseName)}&review=pending`}>
            {ui.t("Sequenz prüfen")}
          </Link>
        ) : null}
        {state === "generating" ? (
          <span className="grid min-h-10 place-items-center rounded-lg border border-[var(--border)] px-3 text-xs font-black text-[var(--muted)]">
            {ui.t("Job läuft")}
          </span>
        ) : null}
        {state === "ready_to_finalize" ? (
          <form action={finalizeLegacyTriptychMigrationAction}>
            <input name="exerciseId" type="hidden" value={candidate.exerciseId} />
            <button className={buttonClass("danger", "px-3 text-xs")} type="submit">
              {ui.t("Legacy als ersetzt markieren")}
            </button>
          </form>
        ) : null}
      </div>
    </article>
  );
}

async function RecentMediaJobRow({ job }: { readonly job: RecentMediaGenerationJob }) {
  const ui = await getScreenCopy();
  return (
    <article className="ui-inset p-3">
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div className="min-w-0">
          <Link className="font-black underline-offset-4 hover:underline" href={`/exercises/${job.exerciseId}`}>
            {job.exerciseName}
          </Link>
          <div className="mt-1 text-xs text-[var(--muted)]">{ui.label(jobStatusLabel(job.status))} · {formatJobTime(job.createdAt)}</div>
        </div>
        {job.status === "failed" ? (
          <form action={retryMediaGenerationJobAction}>
            <input name="exerciseId" type="hidden" value={job.exerciseId} />
            <button className={buttonClass("secondary", "px-3 py-2 text-xs")} type="submit">
              {ui.t("Erneut versuchen")}
            </button>
          </form>
        ) : null}
      </div>
      {job.errorMessage ? (
        <p className="mt-2 break-words rounded-lg border border-[var(--danger)] bg-[var(--danger-bg)] p-2 text-xs font-bold text-[var(--danger)]">
          {job.errorMessage}
        </p>
      ) : null}
    </article>
  );
}


async function StatusBadge({ asset }: { readonly asset: MediaCatalogItem }) {
  const ui = await getScreenCopy();
  const label = asset.generationStatus === "failed"
    ? ui.t("Fehler")
    : asset.generationStatus === "generating"
      ? ui.t("In Arbeit")
      : ui.label(reviewLabel(asset.reviewStatus));
  return (
    <span className="shrink-0 rounded-full border border-[var(--border)] bg-[var(--surface-subtle)] px-2.5 py-1 text-xs font-black">
      {label}
    </span>
  );
}

function allowed(value: string | undefined, values: readonly string[]): string {
  return value && values.includes(value) ? value : "";
}

function sourceTypeLabel(value: string): string {
  if (value === "ai_generated") return "AI";
  if (value === "club_created") return "Verein";
  if (value === "external_reference") return "Extern";
  return value;
}

function mediaTypeLabel(value: string): string {
  if (value === "illustration") return "Illustration";
  if (value === "image") return "Bild";
  if (value === "video") return "Video";
  return value;
}

function jobStatusLabel(value: RecentMediaGenerationJob["status"]): string {
  if (value === "queued") return "Wartend";
  if (value === "running") return "Läuft";
  if (value === "succeeded") return "Erfolgreich";
  return "Fehlgeschlagen";
}

export const metadata = routeMetadata("media");
