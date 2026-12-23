import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, ArchiveSelect } from "@/components/catalog/catalog-filter-panel";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination, CatalogResultCount } from "@/components/catalog/catalog-controls";
import { EmptyState } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry, CatalogRisk, ActivityFacts, CatalogPicture } from "@/components/catalog/catalog-entry";
import { buttonClass } from "@/components/ui/form";
import { exerciseCategoryLabels, type ExerciseCategory } from "@/domain/exercise/model";
import { countExercises, listExercises } from "@/server/exercises/exercise-repository";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{ q?: string; status?: string; page?: string; size?: string }>;
}

export default async function GamesPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const query = params.q?.trim() ?? "";
  const archived = params.status === "archived";
  const requestedSize = Number.parseInt(params.size ?? "40", 10) || 40;
  const pageSize = [20, 40, 80].includes(requestedSize) ? requestedSize : 40;
  const page = Math.max(1, Number.parseInt(params.page ?? "1", 10) || 1);
  const [total, games] = await Promise.all([
    countExercises({ locale: ui.locale, query, archived, exerciseType: "game" }),
    listExercises({
      locale: ui.locale,
      query,
      archived,
      exerciseType: "game",
      limit: pageSize,
      offset: (page - 1) * pageSize,
    }),
  ]);
  const totalPages = Math.max(1, Math.ceil(total / pageSize));

  return (
    <AppShell
      title={ui.t("Spiele")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("primary", "px-4")} href="/games/new">{ui.t("+ Neues Spiel")}</Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-games-view"><div className="space-y-6">
        <div className="catalog-workspace">
        <CatalogFilterPanel activeFilterCount={[query, archived].filter(Boolean).length} hasFilters={Boolean(query || archived || page !== 1 || pageSize !== 40)} resetHref="/games" title={ui.t("Spielfilter")}>
            <CatalogSearch value={query} placeholder={ui.t("z. B. Team, Reaktion, OCR …")} />
          <ArchiveSelect archived={archived} />
          <CatalogPageSize value={pageSize} />
        </CatalogFilterPanel>

        <div className="min-w-0 space-y-6">
        <ResultToolbar><h2><CatalogResultCount from={(page - 1) * pageSize + 1} label={total === 1 ? ui.t("Spiel") : ui.t("Spiele")} to={Math.min(page * pageSize, total)} total={total} /></h2></ResultToolbar>

        {games.length ? (
          <CatalogCollection>
            {games.map((game, index) => (
              <CatalogEntry href={"/exercises/" + game.id} key={game.id} title={game.name} category={ui.label(categoryLabel(game.category))}
                image={<CatalogPicture fallback="ball" alt={"Spielillustration · " + game.name} priority={index === 0} src={game.imageUrl} />}
                status={<CatalogRisk risk={game.riskLevel} />}
                facts={<ActivityFacts age={game.minAge} phase={game.phase} pending={game.imageReviewStatus === "pending"} />}
                summary={game.summary}
                actions={<>
                  <Link className={buttonClass("accent")} href={"/exercises/" + game.id}>Details</Link>
                  <Link className={buttonClass("ghost")} href={"/exercises/" + game.id + "/edit"}>{archived ? ui.t("Ansehen / Wiederherstellen") : ui.t("Bearbeiten")}</Link>
                </>}>
                <p className="view-secondary mt-3 text-xs text-[var(--muted)]"><strong className="view-detail mr-2 text-[var(--foreground)]">{ui.locale === "de" ? "Material" : "Equipment"}</strong>{game.equipment.join(" · ") || ui.t("Kein Material angegeben")}</p>
              </CatalogEntry>
            ))}
          </CatalogCollection>
        ) : (
          <EmptyState title={ui.t("Keine Spiele gefunden")}>
            {ui.t("Passe den Filter an oder lege ein neues Spiel an. Es erhält anschließend denselben vollständigen Editor wie jede Übung.")}
          </EmptyState>
        )}

        <CatalogPagination href={(nextPage) => pageHref(nextPage, query, archived, pageSize)} label={ui.t("Spiele")} page={page} totalPages={totalPages} />
        </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function categoryLabel(value: string): string {
  return exerciseCategoryLabels[value as ExerciseCategory] ?? value;
}

function pageHref(page: number, query: string, archived: boolean, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size), status: archived ? "archived" : "active" });
  if (query) params.set("q", query);
  return "/games?" + params.toString();
}

export const metadata = routeMetadata("games");
