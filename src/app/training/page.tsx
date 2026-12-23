import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, CatalogSelect } from "@/components/catalog/catalog-filter-panel";
import { Icon } from "@/components/ui/icon";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { Disclosure } from "@/components/ui/disclosure";
import { CatalogCollection, CatalogEntry } from "@/components/catalog/catalog-entry";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { buttonClass } from "@/components/ui/form";
import { listTrainingSessionsPage, type TrainingSessionStatus } from "@/server/training/training-session-repository";
import { ExcelImport } from "@/components/training/excel-import";
import { listClubGroups } from "@/server/groups/group-repository";

export const dynamic = "force-dynamic";

const STATUS_LABELS = {
  draft: "Entwurf",
  ready: "Bereit",
  completed: "Abgeschlossen",
  archived: "Archiviert",
} as const;

interface PageProps {
  readonly searchParams: Promise<{ status?: string; q?: string; page?: string; size?: string; excelError?: string }>;
}
export default async function TrainingPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const { status, q, page: pageParam, size: sizeParam, excelError } = await searchParams;
  const archived = status === "archived";
  const query = q?.trim() ?? "";
  const selectedStatus = ["draft", "ready", "completed", "archived"].includes(status ?? "") ? status as TrainingSessionStatus : "";
  const requestedSize = Number(sizeParam ?? "24");
  const pageSize = [12, 24, 48].includes(requestedSize) ? requestedSize : 24;
  const page = Math.max(1, Number(pageParam ?? "1") || 1);
  const [sessionPage, clubGroups] = await Promise.all([
    listTrainingSessionsPage({ includeArchived: archived, query, status: archived ? "archived" : selectedStatus === "archived" ? "" : selectedStatus, limit: pageSize, offset: (page - 1) * pageSize }),
    archived ? [] : listClubGroups(false),
  ]);
  const groups = clubGroups.map(({ id, name, defaultParticipantCount, defaultLocation }) => ({ id, name, defaultParticipantCount, defaultLocation }));
  const sessions = sessionPage.items;
  const filtered = Boolean(query || (!archived && selectedStatus));
  const empty = !sessionPage.total && !filtered && !archived;
  const totalMinutes = sessionPage.totalMinutes;
  const draftCount = sessionPage.draftCount;

  return (
    <AppShell
      title={archived ? ui.t("Training · Archiv") : ui.t("Training")}
      subtitle={archived
        ? ui.t("Archivierte Einheiten ansehen und bei Bedarf über die Detailseite wiederherstellen.")
        : undefined}
      actions={archived ? undefined : (
        <div className="training-start-links">
          <Link
            className={buttonClass("secondary", "px-3.5")}
            href="/training/templates"
          >
            <Icon name="template" size={17} /> {ui.t("Vorlagen")}
          </Link>
          <Link
            className={buttonClass("secondary", "px-3.5")}
            aria-label="Training Builder" href="/training/builder"
          >
            <Icon name="manual" size={17} /> <span><span className="hidden sm:inline">Training </span>Builder</span>
          </Link>
          <Link
            className={buttonClass("primary", "px-3.5")}
            href="/quick-create"
          >
            + Quick Create
          </Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-training-view"><div className="space-y-4">
        {excelError ? <Alert tone="danger">{ui.t("Excel-Import fehlgeschlagen:")} {excelError === "missing" ? ui.t("Bitte eine .xlsx-Datei auswählen.") : excelError === "format" ? ui.t("Bitte eine XLSX-Datei verwenden.") : excelError}</Alert> : null}

        <div className="catalog-workspace" data-empty={empty || undefined}>
        <CatalogFilterPanel activeFilterCount={[query, !archived && selectedStatus].filter(Boolean).length} hasFilters={Boolean(query || (!archived && selectedStatus) || page !== 1 || pageSize !== 24)} resetHref={archived ? "/training?status=archived" : "/training"} title={ui.t("Trainingsfilter")}>
          <CatalogSearch value={query} placeholder={ui.t("Trainingstitel …")} />
          {archived ? <input type="hidden" name="status" value="archived" /> :
            <CatalogSelect name="status" label="Status" value={selectedStatus} options={[
              ["", ui.t("Alle aktiven")], ["draft", ui.t("Entwurf")], ["ready", ui.t("Bereit")], ["completed", ui.t("Abgeschlossen")],
            ]} />}
          <CatalogPageSize options={[12, 24, 48]} value={pageSize} />
        </CatalogFilterPanel>
        <div className="min-w-0 space-y-4">
        <ResultToolbar actions={<>
          {!archived ? (
          <Disclosure
            className="inline-tool"
            open={Boolean(excelError)}
            summary={<><Icon name="upload" size={16}/><span>{ui.t("Training aus Excel importieren")}</span></>}
            summaryClassName={buttonClass("secondary")}
          >
            <p className="max-w-3xl text-sm leading-6 text-[var(--muted)]">{ui.t("Nutze die Vorlage mit Aufwärmen, Hauptteil und Cooldown. Alle Übungen müssen im Katalog vorhanden sein.")}</p>
            <ExcelImport groups={groups} />
          </Disclosure>
        ) : null}
          {archived ? (
            <Link className={buttonClass("secondary", "px-3")} href="/training">
              {ui.t("Aktive Trainings anzeigen")}
            </Link>
          ) : (
            <Link className={buttonClass("secondary", "px-3")} href="/training?status=archived">
              {ui.t("Archiv anzeigen")}
            </Link>
          )}
        </>}>
          <CatalogSummaryStrip items={[
          { label: archived ? ui.t("Archivierte Trainings") : ui.t("Trainings"), value: sessionPage.total === 0 ? 0 : `${(page - 1) * pageSize + 1}–${Math.min(page * pageSize, sessionPage.total)} ${ui.t("von")} ${sessionPage.total}` },
          { label: ui.t("Offene Entwürfe"), value: draftCount },
          { label: ui.t("Geplante Minuten"), value: totalMinutes },
        ]} />
        </ResultToolbar>

        {sessions.length > 0 ? (
          <CatalogCollection size="wide">
            {sessions.map((session) => (
              <CatalogEntry href={"/training/" + session.id} icon="plan" key={session.id} category={session.sheetDate ?? ui.label(sourceLabel(session.source))}
                title={session.sheetDate && session.title.endsWith(" · " + session.sheetDate)
                  ? session.title.slice(0, -session.sheetDate.length - 3) : session.title}
                status={<span className="entry-state" data-state={session.status}>{ui.label(STATUS_LABELS[session.status])}</span>}
                facts={<><strong className="inline-flex items-center gap-1"><Icon name="clock" size={14} />{session.totalDurationMinutes} {ui.t("Min.")}</strong>
                  <span>{session.stationCount ? session.stationCount + " " + ui.t("Stationen") : session.itemCount + " " + ui.t("Übungen")}</span>
                  <span>{session.locale.toUpperCase()}</span></>}
                actions={<>
                  <Link className={buttonClass("accent")} href={"/training/" + session.id}>{archived ? ui.t("Ansehen / Wiederherstellen") : "Details"}</Link>
                  <Link className={buttonClass("secondary")} href={"/training/" + session.id + "/trainer"}>{ui.t("Trainermodus")}</Link>
                  <Link className={buttonClass("ghost", "entry-icon")} aria-label={ui.t("Drucken")} title={ui.t("Drucken")} href={"/training/" + session.id + "/print"}><Icon name="print" size={18} /></Link>
                  {!archived && !session.sheetDate && <Link className={buttonClass("ghost", "entry-icon")} aria-label={ui.t("Kombinieren")} title={ui.t("Kombinieren")} href={"/training/" + session.id + "/combine"}><Icon name="combine" size={18} /></Link>}
                </>}>
                <div className="view-secondary mt-3 text-xs text-[var(--muted)]">{ui.t("Erstellt")} {formatCreatedAt(session.createdAt, ui.locale)}</div>
              </CatalogEntry>
            ))}
          </CatalogCollection>
        ) : (
          <EmptyState title={filtered ? (ui.locale === "de" ? "Keine passenden Trainings" : "No matching sessions")
            : archived ? ui.t("Archiv ist leer") : ui.t("Noch kein Training gespeichert")}>
            {filtered ? <Link className={buttonClass("secondary")} href={archived ? "/training?status=archived" : "/training"}>
              {ui.t("Zurücksetzen")}
            </Link> : archived
              ? ui.t("Archivierte Einheiten erscheinen hier und können über ihre Detailseite wieder aktiviert werden.")
              : ui.t("Plane eine Einheit im Training Builder oder starte mit wenigen Angaben in Quick Create.")}
          </EmptyState>
        )}
        <CatalogPagination href={(nextPage) => pageHref(nextPage, archived, query, selectedStatus, pageSize)} label={ui.t("Trainings")} page={page} totalPages={Math.max(1, Math.ceil(sessionPage.total / pageSize))} />
        </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function pageHref(page: number, archived: boolean, query: string, status: string, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size) });
  if (archived) params.set("status", "archived");
  else if (status) params.set("status", status);
  if (query) params.set("q", query);
  return "/training?" + params.toString();
}

function sourceLabel(source: string): string {
  if (source === "manual") return "Lokal geplant";
  if (source === "ai") return "AI Builder";
  if (source === "copied") return "Kopie";
  if (source === "combined") return "Kombiniert";
  if (source === "template") return "Vorlage";
  if (source === "imported") return "Importiert";
  return source;
}

function formatCreatedAt(value: string, locale: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;

  return new Intl.DateTimeFormat(locale === "de" ? "de-DE" : "en-GB", {
    dateStyle: "medium",
    timeStyle: "short",
    timeZone: "Europe/Berlin",
  }).format(date);
}

export const metadata = routeMetadata("training");
