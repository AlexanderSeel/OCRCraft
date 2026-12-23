import { MuscleSummary } from "@/components/exercises/muscle-summary";
import { exerciseTrainingGoalLabels } from "@/domain/exercise/classification";
import { getExerciseClassificationEditorData } from "@/server/exercises/exercise-classification-repository";
import { localizeGuidance } from "@/components/exercises/localize-guidance";
import { Disclosure } from "@/components/ui/disclosure";
import { buttonClass } from "@/components/ui/form";
import { getScreenCopy } from "@/i18n/server-copy";
import { getExerciseReview } from "@/server/exercises/content-review-repository";
import { ContentReview } from "@/components/exercises/content-review";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { notFound } from "next/navigation";
import { AppShell } from "@/components/app-shell";
import { MuscleMap } from "@/components/body/muscle-map";
import { ExerciseImagePreview } from "@/components/exercises/exercise-image-preview";
import { VideoPopoverButton } from "@/components/media/video-popover-button";
import { WorkspacePanel } from "@/components/ui/workspace";
import { exerciseCategoryLabels, exercisePhaseLabels } from "@/domain/exercise/model";
import { getExerciseFacetEditorData } from "@/server/exercises/exercise-facet-repository";
import { getExerciseById, getExerciseProgressionRelations } from "@/server/exercises/exercise-repository";
import { listExerciseMediaChoices } from "@/server/media/media-catalog-repository";
import { getTrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly params: Promise<{ id: string }>;
}

export default async function ExerciseDetailPage({ params }: PageProps) {
  const ui = await getScreenCopy();
  const { id } = await params;
  const exercise = await getExerciseById(id);
  if (!exercise) notFound();

  const [facets, guidanceDeMap, guidanceEnMap, progressionRelations, mediaChoices, review, classification] = await Promise.all([
    getExerciseFacetEditorData(id),
    getTrainingExerciseGuidanceMap([id], "de"),
    getTrainingExerciseGuidanceMap([id], "en"),
    getExerciseProgressionRelations(id, ui.locale),
    listExerciseMediaChoices(id),
    getExerciseReview(id),
    getExerciseClassificationEditorData(id),
  ]);
  const name = ui.locale === "en" && exercise.nameEn || exercise.nameDe;
  const summary = ui.locale === "en" && exercise.summaryEn || exercise.summaryDe;
  const en = ui.locale === "en";
  const guidance = en ? localizeGuidance(guidanceDeMap[id], guidanceEnMap[id]) : guidanceDeMap[id];
  const reference = en ? guidanceDeMap[id] : guidanceEnMap[id];

  const movementPatterns = facets.movementPatterns.filter((option) => facets.selected.movementPatternIds.includes(option.id));
  const goals = classification?.trainingGoals.map((goal) => exerciseTrainingGoalLabels[goal][ui.locale]) ?? [];
  if (facets.selected.movementPatternIds.includes("stretch")) goals.push(en ? "Stretching" : "Dehnen");
  const tags = facets.tags.filter((option) => facets.selected.tagIds.includes(option.id));
  const equipmentById = new Map(facets.equipment.map((option) => [option.id, option]));
  const bodyRegionById = new Map(facets.bodyRegions.map((option) => [option.id, option]));
  const selectedEquipment = facets.selected.equipment.flatMap((selection) => {
    const option = equipmentById.get(selection.id);
    return option ? [{ ...option, quantityRequired: selection.quantityRequired }] : [];
  });
  const muscleOppositions = facets.selected.muscleOppositions.map((item) => {
    const primary = bodyRegionById.get(item.primaryRegionId)?.[en ? "labelEn" : "labelDe"] ?? item.primaryRegionId;
    const opposing = bodyRegionById.get(item.opposingRegionId)?.[en ? "labelEn" : "labelDe"] ?? item.opposingRegionId;
    return `${primary} ↔ ${opposing}`;
  });

  return (
    <AppShell
      title={name}
      subtitle={summary || ui.t("Übungsdetails, Coaching und Skalierung")}
      actions={
        <div className="flex flex-wrap gap-2">
          <Link
            className={buttonClass("primary")}
            href={`/exercises/${exercise.id}/edit`}
          >
            {ui.t("Bearbeiten")}
          </Link>
          <Link
            className={buttonClass("secondary")}
            href="/exercises"
          >
            {ui.t("← Übungen")}
          </Link>
        </div>
      }
    >
      <div className="space-y-6">
        <section aria-label={ui.t("Übungsmetadaten")} className="flex flex-wrap gap-2">
          <MetaTag label={ui.t("Bereich")} value={ui.label(exerciseCategoryLabels[exercise.category] ?? exercise.category)} />
          {goals.length > 0 && <MetaTag label={en ? "Training goal" : "Trainingsziel"} value={goals.join(" · ")} />}
          <MetaTag label="Phase" value={ui.label(exercisePhaseLabels[exercise.phase] ?? exercise.phase)} />
          <MetaTag label={ui.t("Risiko")} value={exercise.minAge == null && exercise.riskLevel === "low" ? ui.t("Risiko offen") : ui.label(riskLabel(exercise.riskLevel))} />
          <MetaTag label={ui.t("Alter")} value={exercise.minAge == null ? ui.t("Alter offen") : en ? `${exercise.minAge}+` : `ab ${exercise.minAge}`} />
          <MetaTag label="Status" value={exercise.archived ? ui.t("Archiviert") : ui.t("Aktiv")} />
        </section>

        <MuscleSummary locale={ui.locale} options={facets.bodyRegions} regions={facets.selected.bodyRegions} />

        {review ? <ContentReview id={id} state={review} /> : null}

        {mediaChoices.length ? (
          <WorkspacePanel icon="large" title={ui.t("Bild & Video")}>
            <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_minmax(260px,0.8fr)]">
              <div>
                {mediaChoices.find((media) => media.isPrimary && media.url && media.mediaType !== "video")?.url || mediaChoices.find((media) => media.url && media.mediaType !== "video")?.url ? (
                  <div className="relative aspect-video overflow-hidden rounded-xl border border-[var(--border)] bg-[var(--surface-subtle)]">
                    <ExerciseImagePreview
                      alt={name}
                      priority
                      src={mediaChoices.find((media) => media.isPrimary && media.url && media.mediaType !== "video")?.url ?? mediaChoices.find((media) => media.url && media.mediaType !== "video")?.url ?? ""}
                    />
                  </div>
                ) : (
                  <div className="grid aspect-video place-items-center rounded-xl border border-dashed border-[var(--border)] bg-[var(--surface-subtle)] p-4 text-center text-sm text-[var(--muted)]">{ui.t("Kein Bild hinterlegt.")}</div>
                )}
              </div>
              <div className="space-y-3">
                <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Verfügbare Videos")}</div>
                {mediaChoices.filter((media) => media.mediaType === "video" && media.url).map((media) => (
                  <div className="flex items-center justify-between gap-3 ui-inset p-3" key={media.id}>
                    <div className="min-w-0"><div className="font-black">Video</div><div className="mt-1 truncate text-xs text-[var(--muted)]">{media.reviewStatus}</div></div>
                    <VideoPopoverButton title={name} thumbnailUrl={mediaChoices.find((candidate) => candidate.mediaType !== "video" && candidate.url)?.url} videoUrl={media.url!} />
                  </div>
                ))}
                {!mediaChoices.some((media) => media.mediaType === "video" && media.url) ? <p className="text-sm text-[var(--muted)]">{ui.t("Kein Video hinterlegt.")}</p> : null}
              </div>
            </div>
          </WorkspacePanel>
        ) : null}

        <section className="grid gap-5 xl:grid-cols-[minmax(0,1.35fr)_minmax(320px,0.65fr)]">
          <div className="space-y-5">
            <WorkspacePanel icon="list" title={ui.t("Kurz erklärt")}>
              <TextBlock value={summary || guidance?.summary} fallback={ui.t("Noch keine Kurzbeschreibung hinterlegt.")} />
              {guidance?.purpose ? <SubSection title={ui.t("Trainingszweck")}>{guidance.purpose}</SubSection> : null}
            </WorkspacePanel>

            <WorkspacePanel icon="run" title={ui.t("Ausführung")}>
              <div className="grid gap-4 lg:grid-cols-2">
                <div className="space-y-4">
                  <OptionalSection title={ui.t("Aufbau")} value={guidance?.setup} />
                  <OptionalSection title={ui.t("Startposition")} value={guidance?.startPosition} />
                  <OptionalSection title={ui.t("Abschluss / Reset")} value={guidance?.finishReset} />
                </div>
                <div>
                  <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Schritt für Schritt")}</h3>
                  {guidance?.executionSteps.length ? (
                    <ol className="mt-2 list-decimal space-y-2 pl-5 text-sm leading-6">
                      {guidance.executionSteps.map((step, index) => <li key={`${index}-${step}`}>{step}</li>)}
                    </ol>
                  ) : (
                    <p className="mt-2 text-sm text-[var(--muted)]">{ui.t("Noch keine Ausführungsschritte hinterlegt.")}</p>
                  )}
                </div>
              </div>
            </WorkspacePanel>

            <WorkspacePanel icon="team" title="Coaching">
              <div className="grid gap-4 lg:grid-cols-2">
                <div>
                  <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Coaching-Cues")}</h3>
                  {guidance?.coachingCues.length ? (
                    <ul className="mt-2 list-disc space-y-1 pl-5 text-sm leading-6">
                      {guidance.coachingCues.map((cue, index) => <li key={`${index}-${cue}`}>{cue}</li>)}
                    </ul>
                  ) : <p className="mt-2 text-sm text-[var(--muted)]">{ui.t("Keine Coaching-Cues hinterlegt.")}</p>}
                </div>
                <div className="space-y-4">
                  <OptionalSection title={ui.t("Atmung")} value={guidance?.breathingCue} />
                  <OptionalSection title="Tempo" value={guidance?.tempoCue} />
                  <OptionalSection title={ui.t("Qualitätskriterium")} value={guidance?.qualityCriteria} />
                </div>
              </div>
            </WorkspacePanel>

            <WorkspacePanel icon="check" title={ui.t("Häufige Fehler & Korrektur")}>
              {guidance?.commonMistakes.length ? (
                <div className="grid gap-3 lg:grid-cols-2">
                  {guidance.commonMistakes.map((entry, index) => (
                    <div className="ui-inset" key={`${index}-${entry.mistake}`}>
                      <div className="text-sm font-black">{entry.mistake}</div>
                      <div className="mt-2 text-sm leading-6 text-[var(--muted)]"><span className="font-black text-[var(--foreground)]">{ui.t("Korrektur:")}</span> {entry.correction}</div>
                    </div>
                  ))}
                </div>
              ) : <p className="text-sm text-[var(--muted)]">{ui.t("Noch keine typischen Fehler hinterlegt.")}</p>}
            </WorkspacePanel>

            <WorkspacePanel icon="shield" title={ui.t("Sicherheit & Logistik")}>
              <div className="grid gap-4 lg:grid-cols-2">
                <div className="space-y-4">
                  <OptionalSection title={ui.t("Sicherheit")} value={guidance?.safetyNotes} prominent />
                  <OptionalSection title={ui.t("Voraussetzungen")} value={guidance?.prerequisites} />
                  <OptionalSection title="Fallback" value={guidance?.fallbackExercise} />
                </div>
                <dl className="grid grid-cols-2 gap-3 text-sm">
                  <InfoValue label={ui.t("Aufsicht")} value={ui.label(supervisionLabel(guidance?.supervision))} />
                  <InfoValue label={ui.t("Platz")} value={guidance?.spaceRequirement ?? "–"} />
                  <InfoValue label={ui.t("Aufbau")} value={secondsLabel(guidance?.setupSeconds)} />
                  <InfoValue label={ui.t("Wechsel")} value={secondsLabel(guidance?.transitionSeconds)} />
                  <InfoValue label={ui.t("Stationskapazität")} value={guidance?.stationCapacity == null ? "–" : `${guidance.stationCapacity} ${en ? "people" : "Pers."}`} />
                  <InfoValue label={ui.t("Max. gleichzeitig")} value={guidance?.maxSimultaneousParticipants == null ? "–" : `${guidance.maxSimultaneousParticipants} ${en ? "people" : "Pers."}`} />
                  <InfoValue label={ui.t("Schwierigkeit")} value={ui.label(difficultyLabel(guidance?.difficulty))} />
                  <InfoValue label={ui.t("Untergrund")} value={guidance?.surfaceRequirements ?? "–"} />
                  <InfoValue label={ui.t("Wetter / Gelände")} value={guidance?.weatherTerrain ?? "–"} />
                  {guidance?.obstacleConfiguration ? <InfoValue label={ui.t("Hindernis-Konfiguration")} value={guidance.obstacleConfiguration} /> : null}
                  {guidance?.clubObstacleHeightCm != null || guidance?.clubObstacleSpanCm != null || guidance?.clubObstacleReachCm != null ? (
                    <InfoValue label={ui.t("Vereinsmaße")} value={[guidance.clubObstacleHeightCm != null ? `${ui.t("Höhe")} ${guidance.clubObstacleHeightCm} cm` : null, guidance.clubObstacleSpanCm != null ? `${ui.t("Spannweite")} ${guidance.clubObstacleSpanCm} cm` : null, guidance.clubObstacleReachCm != null ? `${ui.t("Reichweite")} ${guidance.clubObstacleReachCm} cm` : null].filter(Boolean).join(" · ")} />
                  ) : null}
                </dl>
              </div>
            </WorkspacePanel>

            <WorkspacePanel icon="clock" title={ui.t("Dosierung & Skalierung")}>
              <div className="grid gap-3 lg:grid-cols-3">
                <LevelCard title={ui.t("Einsteiger")} value={guidance?.beginnerPrescription} />
                <LevelCard title="Standard" value={guidance?.standardPrescription} />
                <LevelCard title={ui.t("Fortgeschritten")} value={guidance?.advancedPrescription} />
              </div>
              <OptionalSection title={ui.t("Belastung / Pause")} value={guidance?.workRestGuidance} />
              {guidance?.paceGuidance ? <OptionalSection title={ui.t("Pace / Tempoleitlinie")} value={guidance.paceGuidance} /> : null}
              {guidance?.heartRateZone ? <OptionalSection title={ui.t("Herzfrequenz-Zone")} value={guidance.heartRateZone} /> : null}
              <div className="mt-4 grid gap-3 lg:grid-cols-3">
                <LevelCard title="Level 1" value={guidance?.level1} />
                <LevelCard title="Level 2" value={guidance?.level2} />
                <LevelCard title="Level 3" value={guidance?.level3} />
              </div>
              <OptionalSection title={ui.t("Kinder-/Jugendvariante")} value={guidance?.childYouthVariant} />
            </WorkspacePanel>

            {progressionRelations.length ? (
              <WorkspacePanel icon="combine" title={ui.t("Verknüpfte Progressionen")}>
                <div className="grid gap-3 sm:grid-cols-2">
                  {progressionRelations.map((relation) => (
                    <Link
                      className="ui-inset hover:border-[var(--control-strong)]"
                      href={`/exercises/${relation.exerciseId}`}
                      key={relation.id}
                    >
                      <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.label(relationTypeLabel(relation.type))}</div>
                      <div className="mt-1 font-black">{relation.exerciseName}</div>
                      {relation.notesDe ? <div className="mt-2 text-sm leading-5 text-[var(--muted)]">{relation.notesDe}</div> : null}
                    </Link>
                  ))}
                </div>
              </WorkspacePanel>
            ) : null}
          </div>

          <aside className="space-y-5">
            <WorkspacePanel icon="run" title={ui.t("Muskeln & Gegenmuskeln")}>
              {facets.selected.bodyRegions.length ? (
                <MuscleMap
                  disabled
                  mode="emphasis"
                  options={facets.bodyRegions}
                  value={facets.selected.bodyRegions}
                  visualCompact
                />
              ) : <p className="text-sm text-[var(--muted)]">{ui.t("Noch keine Muskelregionen zugeordnet.")}</p>}
              <div className="mt-4 border-t border-[var(--border)] pt-4">
                <FacetList title={ui.t("Gespeicherte Gegenmuskel-Paare")} values={muscleOppositions} />
              </div>
            </WorkspacePanel>

            <WorkspacePanel icon="settings" title={ui.t("Trainings-Metadaten")}>
              <FacetList title={ui.t("Bewegungsmuster")} values={movementPatterns.map((item) => ui.locale === "en" && item.labelEn || item.labelDe)} />
              <FacetList title="Tags" values={tags.map((item) => ui.locale === "en" && item.labelEn || item.labelDe)} />
              <FacetList
                title="Equipment"
                values={selectedEquipment.map((item) => `${item.labelDe}${item.quantityRequired > 1 ? ` × ${item.quantityRequired}` : ""}`)}
              />
              <FacetList title={ui.t("Aliase")} values={exercise.aliasesDe} />
            </WorkspacePanel>

            <WorkspacePanel icon="detail" title={ui.t("Quelle / Provenienz")}>
              <dl className="space-y-3 text-sm">
                <InfoValue label={ui.t("Katalogschlüssel")} value={exercise.seedKey ?? ui.t("Manuell angelegt")} />
                <InfoValue label={ui.t("Quelle")} value={exercise.sourceProvider ?? "OCRCraft"} />
                {exercise.sourceLicenseLabel ? <InfoValue label={ui.t("Lizenz")} value={exercise.sourceLicenseLabel} /> : null}
                <InfoValue label="DE" value={exercise.nameDe} />
                <InfoValue label="EN" value={exercise.nameEn} />
              </dl>
              {exercise.sourceUrl ? <a className="mt-3 block break-all text-sm font-bold underline" href={exercise.sourceUrl} rel="noreferrer" target="_blank">{ui.t("Quelle öffnen")}</a> : null}
            </WorkspacePanel>
          </aside>
        </section>

        {reference && (reference.summary || reference.purpose || reference.executionSteps.length > 0) ? (
          <Disclosure className="ui-card" summaryClassName="px-5 py-4 font-black" summary={en ? "German version" : "Englische Fassung"}>
            <div className="grid gap-5 border-t border-[var(--border)] p-5 lg:grid-cols-2">
              <div>
                <h3 className="font-black">{en ? exercise.nameDe : exercise.nameEn}</h3>
                <p className="mt-2 text-sm leading-6 text-[var(--muted)]">{(en ? exercise.summaryDe : exercise.summaryEn) || reference.summary || ui.t("Noch keine Kurzbeschreibung hinterlegt.")}</p>
                {reference.purpose ? <p className="mt-3 text-sm leading-6">{reference.purpose}</p> : null}
              </div>
              <div>
                <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Ausführung")}</h3>
                <ol className="mt-2 list-decimal space-y-1 pl-5 text-sm leading-6">
                  {reference.executionSteps.map((step, index) => <li key={`${index}-${step}`}>{step}</li>)}
                </ol>
              </div>
            </div>
          </Disclosure>
        ) : null}
      </div>
    </AppShell>
  );
}

function SubSection({ title, children }: { readonly title: string; readonly children: React.ReactNode }) {
  return (
    <div className="mt-4">
      <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{title}</h3>
      <div className="mt-1 text-sm leading-6">{children}</div>
    </div>
  );
}

function TextBlock({ value, fallback }: { readonly value?: string | null; readonly fallback: string }) {
  return <p className="text-sm leading-7 text-[var(--foreground)]">{value || fallback}</p>;
}

function OptionalSection({ title, value, prominent = false }: { readonly title: string; readonly value?: string | null; readonly prominent?: boolean }) {
  if (!value) return null;
  return (
    <div className={prominent ? "rounded-xl border border-[var(--warning-border)] bg-[var(--warning-bg)] p-3" : ""}>
      <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{title}</h3>
      <p className="mt-1 text-sm leading-6">{value}</p>
    </div>
  );
}

function MetaTag({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <span className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs font-bold">
      <span className="text-[var(--muted)]">{label}:</span>
      <span>{value}</span>
    </span>
  );
}

function InfoValue({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div className="rounded-xl bg-[var(--surface-subtle)] p-3">
      <dt className="text-xs font-bold text-[var(--muted)]">{label}</dt>
      <dd className="mt-1 font-black">{value}</dd>
    </div>
  );
}

async function LevelCard({ title, value }: { readonly title: string; readonly value?: string | null }) {
  const ui = await getScreenCopy();
  return (
    <div className="ui-inset p-3">
      <div className="text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{title}</div>
      <p className="mt-2 text-sm leading-6">{value || ui.t("Noch nicht hinterlegt.")}</p>
    </div>
  );
}

async function FacetList({ title, values }: { readonly title: string; readonly values: readonly string[] }) {
  const ui = await getScreenCopy();
  return (
    <div className="mb-4 last:mb-0">
      <h3 className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{title}</h3>
      {values.length ? (
        <div className="mt-2 flex flex-wrap gap-2">
          {values.map((value) => <span className="rounded-full border border-[var(--border)] px-2.5 py-1 text-xs font-bold" key={value}>{value}</span>)}
        </div>
      ) : <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Keine Angaben.")}</p>}
    </div>
  );
}

function riskLabel(risk: string): string {
  if (risk === "low") return "Niedrig";
  if (risk === "medium") return "Mittel";
  if (risk === "high") return "Hoch";
  return risk;
}

function relationTypeLabel(type: "regression" | "progression" | "alternative"): string {
  if (type === "regression") return "Regression / leichter";
  if (type === "progression") return "Progression / anspruchsvoller";
  return "Alternative Variante";
}

function difficultyLabel(value?: string | null): string {
  if (value === "beginner") return "Einsteiger";
  if (value === "intermediate") return "Mittel";
  if (value === "advanced") return "Fortgeschritten";
  return value ?? "–";
}

function supervisionLabel(value?: string | null): string {
  if (value === "normal") return "Normal";
  if (value === "increased") return "Erhöht";
  if (value === "direct") return "Direkt";
  return value ?? "–";
}

function secondsLabel(value?: number | null): string {
  if (value == null) return "–";
  if (value < 60) return `${value} Sek.`;
  const minutes = Math.floor(value / 60);
  const seconds = value % 60;
  return seconds ? `${minutes} Min. ${seconds} Sek.` : `${minutes} Min.`;
}

export const metadata = routeMetadata("exerciseDetail");
