import type { ScreenMessage } from "@/i18n/screen-copy";
import { getScreenCopy } from "@/i18n/server-copy";
import { Metric } from "@/components/ui/card";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, CatalogSelect, ArchiveSelect } from "@/components/catalog/catalog-filter-panel";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { RemoveObstacleAssignmentForm } from "@/components/obstacles/remove-obstacle-assignment-form";
import {
  getObstacleCatalogSummary,
  listObstacleCatalogPage,
  type ObstacleCatalogItem,
} from "@/server/obstacles/obstacle-catalog-repository";
import { listObstacleCandidates, type ObstacleCandidate } from "@/server/obstacles/obstacle-assignment-repository";
import { assignExerciseAsObstacleAction } from "./actions";
import { ImageLightbox } from "@/components/ui/image-lightbox";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry, CatalogRisk, CatalogAge, CatalogPicture } from "@/components/catalog/catalog-entry";
import { buttonClass, formControlClass } from "@/components/ui/form";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{
    q?: string;
    risk?: string;
    status?: string;
    candidateQ?: string;
    assignment?: string;
    assignmentError?: string;
    page?: string;
    size?: string;
  }>;
}

export default async function ObstaclesPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const query = params.q?.trim() ?? "";
  const riskLevel = allowed(params.risk, ["low", "medium", "high"]);
  const archived = params.status === "archived";
  const candidateQuery = params.candidateQ?.trim() ?? "";
  const requestedSize = Number(params.size ?? "12");
  const pageSize = [12, 24, 48].includes(requestedSize) ? requestedSize : 12;
  const page = Math.max(1, Number(params.page ?? "1") || 1);

  const [summary, obstaclePage, candidates] = await Promise.all([
    getObstacleCatalogSummary(),
    listObstacleCatalogPage({ locale: ui.locale, query, riskLevel, archived, limit: pageSize, offset: (page - 1) * pageSize }),
    candidateQuery ? listObstacleCandidates(candidateQuery) : Promise.resolve([]),
  ]);
  const obstacles = obstaclePage.items;

  return (
    <AppShell
      title={ui.t("Hinderniskatalog")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("secondary", "px-4")} href="/exercises?category=ocr-skill">
            {ui.t("OCR-Übungen")}
          </Link>
          <Link className={buttonClass("secondary", "px-4")} href="/media">
            {ui.t("Medien")}
          </Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-obstacles-view"><div className="space-y-6">
        {params.assignment === "added" ? (
          <Alert tone="success">
            {ui.t("Die Übung wurde als Hindernis übernommen. Vorhandene Übungsdaten wurden als Ausgangspunkt für die Hindernis-Guidance verwendet.")}
          </Alert>
        ) : null}
        {params.assignment === "already" ? (
          <Alert>
            {ui.t("Die Übung ist bereits als Hindernis zugeordnet.")}
          </Alert>
        ) : null}
        {params.assignment === "removed" ? (
          <Alert tone="success">
            {ui.t("Die Hindernis-Zuordnung wurde entfernt. Die Übung selbst bleibt vollständig erhalten.")}
          </Alert>
        ) : null}
        {params.assignmentError ? (
          <Alert tone="danger">
            {ui.t("Die Hindernis-Zuordnung konnte nicht geändert werden.")}
          </Alert>
        ) : null}

        <div className="catalog-workspace">
        <CatalogFilterPanel activeFilterCount={[query, riskLevel, archived].filter(Boolean).length} hasFilters={Boolean(query || riskLevel || archived || page !== 1 || pageSize !== 12)} resetHref="/obstacles" title={ui.t("Hindernisfilter")}>
          <CatalogSearch value={query} placeholder={ui.t("z. B. Wall, Rig, Cargo Net, Rope …")} />
          <CatalogSelect label={ui.t("Risiko")} name="risk" value={riskLevel ?? ""} options={[
            ["", ui.t("Alle")], ["low", ui.t("Niedrig")], ["medium", ui.t("Mittel")], ["high", ui.t("Hoch")],
          ]} />
          <ArchiveSelect archived={archived} />
          <CatalogPageSize options={[12, 24, 48]} value={pageSize} />
        </CatalogFilterPanel>
        <ResultToolbar>
          <CatalogSummaryStrip items={[
          { label: ui.t("Gefiltert"), value: obstaclePage.total },
          { label: ui.t("Aktiv"), value: summary.active },
          { label: ui.t("Archiviert"), value: summary.archived },
          { label: ui.t("Hohes Risiko"), value: summary.highRisk },
          { label: ui.t("Mit Club-Maßen"), value: summary.withClubDimensions },
        ]} />
        </ResultToolbar>
        <div className="min-w-0 space-y-4">

        <details className="ui-disclosure ui-card catalog-tool" data-tour="obstacle-create" open={Boolean(candidateQuery)}>
          <summary data-tour="obstacle-candidate-search"><h2>{ui.t("Bestehende Übung als Hindernis übernehmen")}</h2></summary>
          <form className="mt-3 flex min-w-0 flex-col gap-2 sm:flex-row" method="get">
            <label className="min-w-0 flex-1"><span className="sr-only">{ui.t("Bestehende Übung suchen")}</span><input className={`${formControlClass} min-w-0`} defaultValue={candidateQuery} name="candidateQ" placeholder={ui.t("Übung suchen, z. B. Box, Hang, Carry ...")} /></label>
            <button className={buttonClass("primary", "shrink-0 px-5")} type="submit">{ui.t("Übungen suchen")}</button>
          </form>
          {candidateQuery ? candidates.length ? <div className="mt-4 grid gap-2" data-tour="obstacle-candidate-review">{candidates.map((candidate) => <ObstacleCandidateRow candidate={candidate} key={candidate.exerciseId} />)}</div> : <p className="mt-4 rounded-md bg-[var(--surface-subtle)] p-3 text-sm text-[var(--muted)]">{ui.t("Keine noch nicht zugeordneten aktiven Übungen für „")}{candidateQuery}{ui.locale === "de" ? "“ gefunden." : "”."}</p> : null}
        </details>

        {obstacles.length ? (
          <CatalogCollection tour="obstacle-safety-review">
            {obstacles.map((obstacle) => <ObstacleCard obstacle={obstacle} key={obstacle.exerciseId} />)}
          </CatalogCollection>
        ) : (
          <EmptyState title={ui.t("Keine Hindernisse gefunden")}>{ui.t("Ändere die Filter oder ordne oben eine Übung als Hindernis zu.")}</EmptyState>
        )}
        <CatalogPagination href={(nextPage) => pageHref(nextPage, query, riskLevel, archived, pageSize)} label={ui.t("Hindernisse")} page={page} totalPages={Math.max(1, Math.ceil(obstaclePage.total / pageSize))} />
        </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function pageHref(page: number, query: string, risk: string, archived: boolean, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size), status: archived ? "archived" : "active" });
  if (query) params.set("q", query);
  if (risk) params.set("risk", risk);
  return "/obstacles?" + params.toString();
}

async function ObstacleCard({ obstacle }: { readonly obstacle: ObstacleCatalogItem }) {
  const ui = await getScreenCopy();
  return (
    <CatalogEntry href={"/exercises/" + obstacle.exerciseId} title={obstacle.name} category={obstacle.category}
      image={<CatalogPicture fallback="wall" alt={obstacle.name + " · " + ui.t("Hindernisvorschau")} src={obstacle.imageUrl} />}
      status={<CatalogRisk risk={obstacle.riskLevel} />}
      facts={<><CatalogAge age={obstacle.minAge} />
        {obstacle.supervision && <span>{ui.label(supervisionLabel(obstacle.supervision))}</span>}
        {obstacle.clearZoneMetres == null && <strong>{ui.t("Freizone vor Ort prüfen")}</strong>}
        <span>{[obstacle.indoorSuitable && "Indoor",obstacle.outdoorSuitable && "Outdoor"].filter(Boolean).join(" / ") || ui.t("Ort offen")}</span></>}
      actions={<>
        <Link className={buttonClass("accent")} href={"/exercises/" + obstacle.exerciseId}>{ui.t("Öffnen")}</Link>
        <Link className={buttonClass("ghost")} data-tour="obstacle-edit" href={"/exercises/" + obstacle.exerciseId + "/edit?from=obstacles#obstacle-guidance"}>{ui.t("Bearbeiten")}</Link>
      </>}
      moreLabel={ui.t("Zuordnung verwalten")}
      more={<RemoveObstacleAssignmentForm exerciseId={obstacle.exerciseId} exerciseName={obstacle.name} />}>
      {obstacle.seedKey && <div className="view-detail mt-2 text-xs text-[var(--muted)]">{obstacle.seedKey}</div>}
      <div className="space-y-3">
          <dl className="view-secondary grid gap-2 text-xs grid-cols-2">
            <Metric label={ui.t("Stationskapazität")} value={String(obstacle.stationCapacity)} />
            <Metric label={ui.t("Freizone")} value={obstacle.clearZoneMetres == null ? ui.t("Vor Ort prüfen") : `${obstacle.clearZoneMetres.toFixed(1)} m`} />
            <Metric label={ui.t("Club-Maße")} value={dimensionLabel(obstacle, ui.t)} />
          </dl>

          {obstacle.equipment.length ? (
            <div className="view-secondary flex flex-wrap gap-1.5">
              {obstacle.equipment.map((item) => <Badge key={item}>{item}</Badge>)}
            </div>
          ) : null}

          <section className="view-detail rounded-xl bg-[var(--surface-subtle)] p-3">
            <h3 className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Aufbau")}</h3>
            <p className="mt-1 text-sm leading-6">{obstacle.equipmentConfiguration}</p>
          </section>

          <details className="view-detail ui-tile p-3">
            <summary className="cursor-pointer text-sm font-black">{ui.t("Ablauf, Voraussetzungen & Alternativen")}</summary>
            <div className="mt-3 space-y-3 text-sm leading-6">
              <Guidance label={ui.t("Voraussetzung")} value={obstacle.prerequisites} />
              <Guidance label={ui.t("Annäherung")} value={obstacle.approach} />
              <Guidance label={ui.t("Ausführung")} value={obstacle.execution} />
              <Guidance label={ui.t("Ausstieg / Reset")} value={obstacle.exitReset} />
              <Guidance label={ui.t("Alternative")} value={obstacle.fallbackExercise} />
            </div>
          </details>

      </div>
    </CatalogEntry>
  );
}

async function ObstacleCandidateRow({ candidate }: { readonly candidate: ObstacleCandidate }) {
  const ui = await getScreenCopy();
  return (
    <article className="grid gap-3 ui-inset p-3 sm:grid-cols-[72px_minmax(0,1fr)_auto] sm:items-center">
      <div className="h-16 overflow-hidden rounded-lg bg-[var(--surface)]">
        {candidate.imageUrl ? (
          <ImageLightbox alt={`${candidate.name} · ${ui.t("Hindernisvorschau")}`} className="h-full w-full object-contain" containerClassName="relative h-full" src={candidate.imageUrl} />
        ) : (
          <div className="grid h-full place-items-center text-[10px] font-bold text-[var(--muted)]">{ui.t("Kein Bild")}</div>
        )}
      </div>
      <div className="min-w-0">
        <div className="truncate font-black">{candidate.name}</div>
        <div className="mt-1 text-xs text-[var(--muted)]">
          {candidate.category} · {ui.label(riskLabel(candidate.riskLevel))}
          {candidate.seedKey ? ` · ${candidate.seedKey}` : ""}
        </div>
      </div>
      <form action={assignExerciseAsObstacleAction} className="flex flex-wrap justify-end gap-2">
        <input name="exerciseId" type="hidden" value={candidate.exerciseId} />
        <button className={buttonClass("secondary", "px-3 py-2 text-xs")} name="next" type="submit" value="catalog">
          {ui.t("Übernehmen")}
        </button>
        <button className={buttonClass("primary", "px-3 py-2 text-xs")} name="next" type="submit" value="edit">
          {ui.t("Übernehmen & prüfen")}
        </button>
      </form>
    </article>
  );
}

function Badge({ children }: { readonly children: React.ReactNode }) {
  return <span className="rounded-full border border-[var(--border)] bg-[var(--surface-subtle)] px-2.5 py-1 text-xs font-bold">{children}</span>;
}


function Guidance({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div>
      <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{label}</div>
      <p className="mt-0.5">{value || "–"}</p>
    </div>
  );
}

function allowed(value: string | undefined, values: readonly string[]): string {
  return value && values.includes(value) ? value : "";
}

function riskLabel(value: string): string {
  if (value === "high") return "Hohes Risiko";
  if (value === "medium") return "Mittleres Risiko";
  return "Niedriges Risiko";
}

function supervisionLabel(value: string): string {
  if (value === "normal") return "Reguläre Aufsicht";
  if (value === "direct") return "Direkte Aufsicht";
  if (value === "increased") return "Erhöhte Aufsicht";
  return value;
}

function dimensionLabel(obstacle: ObstacleCatalogItem, t: (key: ScreenMessage) => string): string {
  const dimensions = [
    obstacle.clubHeightCm == null ? null : `${t("Höhe")} ${formatCm(obstacle.clubHeightCm)}`,
    obstacle.clubSpanCm == null ? null : `${t("Spannweite")} ${formatCm(obstacle.clubSpanCm)}`,
    obstacle.clubReachCm == null ? null : `${t("Reichweite")} ${formatCm(obstacle.clubReachCm)}`,
  ].filter(Boolean);
  return dimensions.length ? dimensions.join(" · ") : t("nicht gepflegt");
}

function formatCm(value: number): string {
  return Number.isInteger(value) ? `${value} cm` : `${value.toFixed(1)} cm`;
}

export const metadata = routeMetadata("obstacles");
