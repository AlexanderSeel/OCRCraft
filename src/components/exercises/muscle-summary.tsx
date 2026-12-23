import type { ExerciseBodyRegionSelection, ExerciseFacetOption } from "@/server/exercises/exercise-facet-repository";

interface Props {
  locale: "de" | "en";
  regions: readonly ExerciseBodyRegionSelection[];
  options: readonly ExerciseFacetOption[];
}

export function MuscleSummary({ locale, regions, options }: Props) {
  if (!regions.length) return null;
  const en = locale === "en";
  const labels = { primary: en ? "Primary" : "Hauptbelastung", secondary: en ? "Supporting" : "Mitbeteiligt" };
  return (
    <dl className="min-w-0 text-sm leading-5 text-[var(--muted)]">
      {(["primary", "secondary"] as const).map((key) => {
        const names = regions.filter(({ emphasis }) => emphasis === key).map(({ id }) => {
          const option = options.find((item) => item.id === id);
          return (en && option?.labelEn) || option?.labelDe || id;
        });
        return names.length ? (
          <div key={key} className="flex flex-wrap gap-x-2">
            <dt className="font-semibold text-[var(--foreground)]">{labels[key]}</dt>
            <dd>{names.join(" · ")}</dd>
          </div>
        ) : null;
      })}
    </dl>
  );
}
