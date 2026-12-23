import { MuscleSummary } from "@/components/exercises/muscle-summary";
import { exerciseTrainingGoals, exerciseTrainingGoalLabels } from "@/domain/exercise/classification";
import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, CatalogSelect, ArchiveSelect } from "@/components/catalog/catalog-filter-panel";
import { MixedGroupReviews, ReviewLink } from "@/components/exercises/mixed-group-reviews";
import { listMixedGroupReviews } from "@/server/exercises/content-review-repository";
import { routeMetadata } from "@/config/route-titles";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { RegionPreview } from "@/components/exercises/region-preview";
import { ExerciseFilterPopover } from "@/components/exercises/exercise-filter-popover";
import { CatalogCollection, CatalogEntry, CatalogRisk, ActivityFacts, CatalogPicture } from "@/components/catalog/catalog-entry";
import { EmptyState } from "@/components/ui/feedback";
import { buttonClass } from "@/components/ui/form";
import { expandBodyRegionIds } from "@/domain/body-regions";
import {
  exerciseCategoryLabels,
  type ExerciseCategory,
} from "@/domain/exercise/model";
import {
  getExerciseFocusMap,
  listExerciseIdsForSetting,
  type LibrarySetting,
  listBodyRegionOptions,
  listExerciseIdsForFocus,
  listExerciseIdsForTags,
  listTagOptions,
  listExerciseIdsForBodyRegions,
} from "@/server/exercises/exercise-facet-repository";
import { countExercises, getExerciseCategoryCounts } from "@/server/exercises/exercise-repository";
import { searchExercises } from "@/server/search/exercise-search-service";
import { getOptionalCurrentActor } from "@/server/auth/identity-service";
import { getExerciseLibraryPersonalization } from "@/server/exercises/exercise-personalization-repository";
import { setExerciseFavoriteAction } from "./actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{
    review?: string;
    setting?: string;
    q?: string;
    focus?: string;
    category?: string;
    status?: string;
    muscle?: string | string[];
    page?: string;
    size?: string;
    facet?: string | string[];
    collection?: string;
  }>;
}

export default async function ExercisesPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  if (params.review === "mixed6" || params.review === "imports" || params.review === "club") {
    const query = params.q?.trim().slice(0, 120) ?? "";
    const status = ["all", "image", "approved", "changed", "stock"].includes(params.status ?? "") ? params.status! : "pending";
    const result = await listMixedGroupReviews(params.review, { query, status, page: Number(params.page), locale: ui.locale });
    if (result) return <AppShell title={ui.t("Übungsbibliothek")}>
      <MixedGroupReviews queue={params.review} result={result} query={query} status={status} />
      <CatalogPagination page={result.page} totalPages={result.pages} label={ui.locale === "de" ? "Fachprüfung" : "Content review"}
        href={(page) => "/exercises?" + new URLSearchParams({ review: params.review!, q: query, status, page: String(page) })} />
    </AppShell>;
  }
  const query = params.q?.trim() ?? "";
  const category = params.category?.trim() || undefined;
  const focus = params.focus === "stretch" ? "stretch" : exerciseTrainingGoals.find((goal) => goal === params.focus);
  const archived = params.status === "archived";
  const setting: LibrarySetting = params.setting === "gym" || params.setting === "outdoor" || params.setting === "review" || params.setting === "all" ? params.setting : archived ? "all" : "club";
  const customSetting = setting !== (archived ? "all" : "club");
  const settingLabels = ui.locale === "de"
    ? { club: "Verein inkl. offener Prüfung", outdoor: "Outdoor", gym: "Nur Fitnessstudio", review: "Outdoor-Eignung offen", all: "Alle Orte" }
    : { club: "Club including pending review", outdoor: "Outdoor", gym: "Gym only", review: "Outdoor suitability pending", all: "All settings" };
  const selectedMuscles = parameterList(params.muscle);
  const selectedFacets = parameterList(params.facet);
  const collection = params.collection === "favorites" || params.collection === "recent" ? params.collection : "";
  const actor = await getOptionalCurrentActor();
  const personalization = actor
    ? await getExerciseLibraryPersonalization(actor.id)
    : { favoriteExerciseIds: [] as readonly string[], recentExercises: [] as readonly { exerciseId: string; useCount: number; lastUsedAt: string }[] };
  const favoriteIds = new Set(personalization.favoriteExerciseIds);
  const recentById = new Map(personalization.recentExercises.map((item) => [item.exerciseId,item]));
  const personalFilterIds = collection === "favorites"
    ? favoriteIds
    : collection === "recent"
      ? new Set(personalization.recentExercises.map((item) => item.exerciseId))
      : null;
  const requestedSize = Number.parseInt(params.size ?? "20", 10) || 20;
  const pageSize = [20, 40, 80, 120].includes(requestedSize) ? requestedSize : 20;
  const page = Math.max(1, Number.parseInt(params.page ?? "1", 10) || 1);

  const settings = setting === "all" ? Promise.resolve(undefined) : listExerciseIdsForSetting(setting);
  const [settingIds, focusIds, muscleIds, facetIds, categoryCounts, bodyRegionOptions, tagOptions] = await Promise.all([
    settings,
    focus ? listExerciseIdsForFocus(focus) : undefined,
    selectedMuscles.length ? listExerciseIdsForBodyRegions(expandBodyRegionIds(selectedMuscles)) : undefined,
    selectedFacets.length ? listExerciseIdsForTags(selectedFacets) : undefined,
    settings.then((ids) => getExerciseCategoryCounts(ids, archived)),
    listBodyRegionOptions(),
    listTagOptions(),
  ]);
  const filters = [settingIds && new Set(settingIds), personalFilterIds, focusIds && new Set(focusIds), muscleIds && new Set(muscleIds), facetIds && new Set(facetIds)]
    .filter((ids) => ids != null);
  const eligibleIds = filters.length ? [...filters[0]].filter((id) => filters.every((set) => set.has(id))) : undefined;
  const criteria = { locale: ui.locale, query, category, archived, eligibleIds };
  const [exercises, filteredTotal] = await Promise.all([
    searchExercises({ ...criteria, limit: pageSize, offset: (page - 1) * pageSize }),
    countExercises(criteria),
  ]);
  const focusMap = await getExerciseFocusMap(exercises.map((exercise) => exercise.id));

  const runningCount = categoryCounts.find((item) => item.category === "running")?.count ?? 0;

  return (
    <AppShell
      title={ui.t("Übungsbibliothek")}
      actions={
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("secondary", "px-4")} href="/media?missingPage=1#missing-image-batch">
            {ui.t("Bilder ohne Übungsvorschau")}
          </Link>
          <Link
            className={buttonClass("primary", "px-4")}
            href="/exercises/new"
          >
            {ui.t("+ Neue Übung")}
          </Link>
        </div>
      }
    >
      <OverviewLayout storageKey="ocrcraft-exercise-view"><div className="space-y-4">
        <div className="catalog-workspace">
        <CatalogFilterPanel activeFilterCount={[query, category, focus, archived, collection, customSetting].filter(Boolean).length + selectedMuscles.length + selectedFacets.length}
          title={ui.t("Übungsfilter")} resetHref="/exercises"
          hasFilters={Boolean(query || category || focus || archived || customSetting || collection || selectedMuscles.length || selectedFacets.length || page !== 1 || pageSize !== 20)}
          extras={<>
            <ExerciseFilterPopover key={"muscle-" + selectedMuscles.join(",")} name="muscle" title={ui.t("Muskelgruppen")} initial={selectedMuscles} options={bodyRegionOptions} />
            <ExerciseFilterPopover key={"facet-" + selectedFacets.join(",")} name="facet" title={ui.t("Trainingsfacetten")} initial={selectedFacets} options={tagOptions} />
          </>}>
          <CatalogSearch value={query} placeholder={ui.t("z. B. Monkey Bars, Kniebeugen, Lauf ABC …")} />
          <CatalogSelect label={ui.locale === "de" ? "Trainingsziel" : "Training goal"} name="focus" value={focus ?? ""} options={[
            ["", ui.locale === "de" ? "Alle Ziele" : "All goals"],
            ...exerciseTrainingGoals.map((goal) => [goal, exerciseTrainingGoalLabels[goal][ui.locale]] as const),
            ["stretch", ui.locale === "de" ? "Dehnen" : "Stretching"],
          ]} />
          <CatalogSelect label={ui.t("Bereich")} name="category" value={category ?? ""} options={[
            ["", ui.t("Alle Bereiche")],
            ...categoryCounts.map(({ category, count }) => [category, ui.label(categoryLabel(category)) + " (" + count + ")"] as const),
          ]} />
          <CatalogSelect label={ui.locale === "de" ? "Trainingsort" : "Training setting"} name="setting" value={setting}
            options={Object.entries(settingLabels)} />
          <ArchiveSelect archived={archived} />
          <CatalogSelect label={ui.t("Sammlung")} name="collection" value={collection} options={[
            ["", ui.t("Alle Übungen")], ["favorites", ui.t("Meine Favoriten (") + favoriteIds.size + ")"],
            ["recent", ui.t("Zuletzt verwendet (") + recentById.size + ")"],
          ]} />
          <CatalogPageSize options={[20, 40, 80, 120]} value={pageSize} />
        </CatalogFilterPanel>
        <div className="min-w-0 space-y-4">

        <ResultToolbar actions={<>
          <ReviewLink />
          {archived ? (
            <Link className={buttonClass("secondary", "px-3")} href="/exercises">
              {ui.t("Aktive Übungen anzeigen")}
            </Link>
          ) : (
            <Link className={buttonClass("secondary", "px-3")} href="/exercises?status=archived">
              {ui.t("Archiv anzeigen")}
            </Link>
          )}
        </>}>
          <CatalogSummaryStrip items={[
            { label: ui.t("Übungen"), value: filteredTotal === 0 ? "0" : `${Math.min((page - 1) * pageSize + 1, filteredTotal)}–${Math.min(page * pageSize, filteredTotal)} ${ui.t("von")} ${filteredTotal}` },
            { label: ui.t("Laufen"), value: runningCount },
            { label: ui.t("Kategorien"), value: categoryCounts.length },
            { label: ui.t("Favoriten"), value: `★ ${favoriteIds.size}` },
            { label: ui.t("Zuletzt verwendet"), value: recentById.size },
          ]} />
        </ResultToolbar>

        <CatalogCollection>
          {exercises.map((exercise, index) => {
            const profile = focusMap[exercise.id];
            const affectedMuscles = profile?.regions ?? [];
            const category = ui.label(categoryLabel(exercise.category));
            const goals = profile?.goals.map((goal) => exerciseTrainingGoalLabels[goal][ui.locale]) ?? [];
            if (profile?.setting) goals.unshift(settingLabels[profile.setting]);
            if (profile?.stretching) goals.unshift(ui.locale === "de" ? "Dehnen" : "Stretching");
            return (
              <CatalogEntry href={"/exercises/" + exercise.id} key={exercise.id} title={exercise.name} category={[...new Set([category, ...goals])].join(" · ")}
                image={<CatalogPicture fallback="run" alt={"Übungsillustration · " + exercise.name} priority={index === 0} src={exercise.imageUrl} />}
                status={<CatalogRisk risk={exercise.minAge == null && exercise.riskLevel === "low" ? "unknown" : exercise.riskLevel} />}
                expandedContent={affectedMuscles.length > 0 && <RegionPreview options={bodyRegionOptions} regions={affectedMuscles} />}
                facts={<ActivityFacts age={exercise.minAge} phase={exercise.phase} pending={exercise.imageReviewStatus === "pending"} />}
                summary={exercise.summary}
                actions={<>
                  <form action={setExerciseFavoriteAction}>
                    <input name="exerciseId" type="hidden" value={exercise.id} />
                    <input name="favorite" type="hidden" value={favoriteIds.has(exercise.id) ? "0" : "1"} />
                    <button
                      aria-label={ui.locale === "en" ? (favoriteIds.has(exercise.id) ? "Remove from favourites: " : "Add to favourites: ") + exercise.name : favoriteIds.has(exercise.id) ? `${exercise.name} aus Favoriten entfernen` : `${exercise.name} zu Favoriten hinzufügen`}
                      className={buttonClass("ghost", "entry-star size-11")}
                      title={ui.t("Favorit")} type="submit"
                    >
                      {favoriteIds.has(exercise.id) ? "★" : "☆"}
                    </button>
                  </form>
                  <Link
                    className={buttonClass("accent")}
                    href={`/exercises/${exercise.id}`}
                  >
                    Details
                  </Link>
                  <Link
                    className={buttonClass("ghost", "px-2")}
                    href={`/exercises/${exercise.id}/edit`}
                  >
                    {archived ? ui.t("Ansehen / Wiederherstellen") : ui.t("Bearbeiten")}
                  </Link>
                </>}>
                {exercise.imageLicenseLabel && <p className="mt-1 text-xs text-[var(--muted)]">{exercise.imageLicenseLabel}</p>}
                {affectedMuscles.length > 0 ? (
                  <div className="mt-2 flex items-center gap-3">
                    <MuscleSummary locale={ui.locale} options={bodyRegionOptions} regions={affectedMuscles} />
                  </div>
                ) : null}
                <div className="view-secondary mt-2 flex flex-wrap gap-2 text-xs text-[var(--muted)]">
                  {exercise.imageFormat === "exercise_sequence" && <span>{ui.t("Schrittfolge ·")} {exercise.sequenceStepCount ?? "–"} {ui.t("Schritte")}</span>}
                  {exercise.seedKey && <span>{exercise.seedKey.startsWith("club-sheet-") ? ui.t("Vereinsimport") : ui.t("Initialkatalog")}</span>}
                  {recentById.has(exercise.id) && <span>{ui.t("Zuletzt genutzt ·")} {recentById.get(exercise.id)?.useCount}×</span>}
                  {exercise.equipment.map((item) => <span key={item}>{item}</span>)}
                </div>
              </CatalogEntry>
            );
          })}
        </CatalogCollection>
        <CatalogPagination href={(nextPage) => pageHref(nextPage, params)} label={ui.t("Übungen")} page={page} totalPages={Math.max(1, Math.ceil(filteredTotal / pageSize))} />

        {exercises.length === 0 ? (
          <EmptyState title={ui.t("Keine Übungen gefunden")}>{ui.t("Keine Übung passt zu diesem Filter.")}</EmptyState>
        ) : null}
        </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function parameterList(value: string | string[] | undefined): readonly string[] {
  const values = Array.isArray(value) ? value : value ? [value] : [];
  return [...new Set(values.map((item) => item.trim()).filter(Boolean))];
}

type ExerciseSearchParams = {
  readonly setting?: string;
  readonly q?: string;
  readonly focus?: string;
  readonly category?: string;
  readonly status?: string;
  readonly muscle?: string | string[];
  readonly size?: string;
  readonly page?: string;
  readonly facet?: string | string[];
  readonly collection?: string;
};

function pageHref(page: number, params: ExerciseSearchParams): string {
  const query = new URLSearchParams();
  if (params.q) query.set("q", params.q);
  if (params.setting) query.set("setting", params.setting);
  if (params.focus) query.set("focus", params.focus);
  if (params.category) query.set("category", params.category);
  if (params.status) query.set("status", params.status);
  if (params.size) query.set("size", params.size);
  if (params.collection) query.set("collection", params.collection);
  for (const muscle of parameterList(params.muscle)) query.append("muscle", muscle);
  for (const facet of parameterList(params.facet)) query.append("facet", facet);
  query.set("page", String(page));
  return `/exercises?${query.toString()}`;
}

function categoryLabel(category: string): string {
  return exerciseCategoryLabels[category as ExerciseCategory] ?? category;
}

export const metadata = routeMetadata("exercises");
