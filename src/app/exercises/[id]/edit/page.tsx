import { getScreenCopy } from "@/i18n/server-copy";
import { Alert } from "@/components/ui/feedback";
import { EditorSection } from "@/components/ui/editor";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { notFound } from "next/navigation";
import { AppShell } from "@/components/app-shell";
import { ImageLightbox } from "@/components/ui/image-lightbox";
import { ExerciseClassificationEditor } from "@/components/exercises/exercise-classification-editor";
import {
  ExerciseDetailEditor,
  ExerciseLogisticsEditor,
} from "@/components/exercises/exercise-detail-editor";
import { ExerciseFacetForm } from "@/components/exercises/exercise-facet-form";
import { ExerciseForm } from "@/components/exercises/exercise-form";
import { ExerciseGuidanceListEditor } from "@/components/exercises/exercise-guidance-list-editor";
import { ExerciseOutdoorVariantEditor } from "@/components/exercises/exercise-outdoor-variant-editor";
import { ExerciseObstacleGuidanceEditor } from "@/components/exercises/exercise-obstacle-guidance-editor";
import { ExerciseProgressionEditor } from "@/components/exercises/exercise-progression-editor";
import { getExerciseClassificationEditorData } from "@/server/exercises/exercise-classification-repository";
import { getExerciseById, getExerciseProgressionRelations, listExerciseRelationOptions } from "@/server/exercises/exercise-repository";
import { getOptionalCurrentActor } from "@/server/auth/identity-service";
import { getExerciseFacetEditorData } from "@/server/exercises/exercise-facet-repository";
import { getExerciseOutdoorVariantEditorData } from "@/server/exercises/exercise-outdoor-variant-repository";
import { getObstacleGuidanceEditorData } from "@/server/obstacles/obstacle-editor-repository";
import { getTrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";
import { hardDeleteExerciseAction, setExerciseArchivedAction, updateExerciseAction } from "../../actions";
import { updateExerciseClassificationAction } from "../classification-actions";
import {
  updateExerciseLogisticsAction,
  updateLocalizedExerciseDetailsAction,
} from "../detail-actions";
import { updateExerciseFacetsAction } from "../facet-actions";
import { updateExerciseGuidanceListsAction } from "../guidance-actions";
import { updateExerciseOutdoorVariantAction } from "../outdoor-variant-actions";
import { updateExerciseObstacleGuidanceAction } from "../obstacle-actions";
import { addExerciseProgressionRelationAction, deleteExerciseProgressionRelationAction } from "../progression-actions";
import { listExerciseMediaChoices } from "@/server/media/media-catalog-repository";
import { generateExerciseImageAction, selectExerciseImageAction } from "../../actions";
import { deleteExerciseMediaAction } from "../../actions";
import { ExerciseMediaManager } from "@/components/exercises/exercise-media-manager";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass } from "@/components/ui/form";

interface PageProps {
  readonly params: Promise<{ id: string }>;
  readonly searchParams: Promise<{
    created?: string;
    saved?: string;
    restored?: string;
    classificationSaved?: string;
    classificationError?: string;
    facetsSaved?: string;
    facetError?: string;
    guidanceSaved?: string;
    guidanceError?: string;
    detailSaved?: string;
    detailError?: string;
    logisticsSaved?: string;
    logisticsError?: string;
    outdoorSaved?: string;
    outdoorError?: string;
    progressionSaved?: string;
    progressionError?: string;
    obstacleSaved?: string;
    obstacleError?: string;
    hardDeleteError?: string;
    mediaSaved?: string;
    mediaQueued?: string;
    mediaDeleted?: string;
    mediaError?: string;
    from?: string;
  }>;
}

export default async function EditExercisePage({ params, searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const { id } = await params;
  const status = await searchParams;
  const exercise = await getExerciseById(id);
  if (!exercise) notFound();
  const actor = await getOptionalCurrentActor();

  const [classification, facets, outdoorVariant, obstacleGuidance, guidanceDeMap, guidanceEnMap, progressionRelations, relationOptions, mediaChoices] = await Promise.all([
    getExerciseClassificationEditorData(exercise.id),
    getExerciseFacetEditorData(exercise.id),
    getExerciseOutdoorVariantEditorData(exercise.id),
    getObstacleGuidanceEditorData(exercise.id),
    getTrainingExerciseGuidanceMap([exercise.id], "de"),
    getTrainingExerciseGuidanceMap([exercise.id], "en"),
    getExerciseProgressionRelations(exercise.id),
    listExerciseRelationOptions(exercise.id),
    listExerciseMediaChoices(exercise.id),
  ]);
  if (!classification) notFound();

  const guidanceDe = guidanceDeMap[exercise.id];
  const guidanceEn = guidanceEnMap[exercise.id];
  const updateAction = updateExerciseAction.bind(null, exercise.id);
  const updateClassificationAction = updateExerciseClassificationAction.bind(null, exercise.id);
  const updateFacetsAction = updateExerciseFacetsAction.bind(null, exercise.id);
  const updateOutdoorVariantAction = updateExerciseOutdoorVariantAction.bind(null, exercise.id);
  const updateObstacleAction = updateExerciseObstacleGuidanceAction.bind(null, exercise.id);
  const updateGuidanceAction = updateExerciseGuidanceListsAction.bind(null, exercise.id);
  const updateDetailAction = updateLocalizedExerciseDetailsAction.bind(null, exercise.id);
  const updateLogisticsAction = updateExerciseLogisticsAction.bind(null, exercise.id);
  const toggleArchivedAction = setExerciseArchivedAction.bind(null, exercise.id, !exercise.archived);
  const hardDeleteAction = hardDeleteExerciseAction.bind(null, exercise.id);
  const addProgressionAction = addExerciseProgressionRelationAction.bind(null, exercise.id);
  const deleteProgressionAction = deleteExerciseProgressionRelationAction.bind(null, exercise.id);
  const selectImageAction = selectExerciseImageAction.bind(null, exercise.id);
  const deleteImageAction = deleteExerciseMediaAction.bind(null, exercise.id);
  const generateImageAction = generateExerciseImageAction.bind(null, exercise.id);
  const manualExercise = exercise.seedKey == null;
  const fullEditorOpen = manualExercise || Boolean(
    status.created
    || status.classificationError
    || status.classificationSaved
    || status.detailError
    || status.logisticsError
    || status.detailSaved
    || status.logisticsSaved
    || status.guidanceError
    || status.guidanceSaved
    || status.outdoorError
    || status.outdoorSaved
    || status.obstacleError
    || status.obstacleSaved,
  );

  return (
    <AppShell
      breadcrumbSection={status.from === "obstacles" || status.obstacleSaved || status.obstacleError || (exercise.category === "ocr-skill" && obstacleGuidance?.hasGuidance) ? "obstacles" : undefined}
      title={exercise.nameDe}
      subtitle={exercise.seedKey ? `Basiskatalog · ${exercise.seedKey}` : ui.t("Vereinsübung")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link
            className={buttonClass("secondary", "px-4 py-2.5 text-sm")}
            href={`/exercises/${exercise.id}`}
          >
            {ui.t("Detailansicht")}
          </Link>
          <Link
            className={buttonClass("secondary", "px-4 py-2.5 text-sm")}
            href="/exercises"
          >
            {ui.t("Zur Bibliothek")}
          </Link>
        </div>
      )}
    >
      <div className="space-y-5">
        {status.created ? (
          <Alert tone="success">
            {ui.t("Grunddaten angelegt. Der vollständige Editor ist geöffnet: ergänze jetzt Trainingsziele, Zielgruppe, Muskeln/Gegenmuskeln, Bewegungsmuster, Equipment, Programmierung, Sicherheit sowie DE/EN-Ausführung und Coaching.")}
          </Alert>
        ) : null}
        {status.saved ? <Alert tone="success">{ui.t("Änderungen gespeichert. Der Suchindex wurde als „dirty“ markiert.")}</Alert> : null}
        {status.restored ? <Alert tone="success">{ui.t("Übung wiederhergestellt.")}</Alert> : null}
        {status.classificationSaved ? <Alert tone="success">{ui.t("Trainingsziele, Bewegungsprofil, Zielgruppe und Dosierungseinheiten wurden gespeichert.")}</Alert> : null}
        {status.facetsSaved ? <Alert tone="success">{ui.t("Körperregionen, Gegenmuskeln, Bewegungsmuster, Tags und Equipment wurden gespeichert.")}</Alert> : null}
        {status.guidanceSaved ? <Alert tone="success">{status.guidanceSaved === "en" ? ui.t("Englische") : ui.t("Deutsche")} {ui.t("Ausführung, Coaching-Cues und Fehlerkorrekturen wurden gespeichert.")}</Alert> : null}
        {status.detailSaved ? <Alert tone="success">{status.detailSaved === "en" ? ui.t("Englische") : ui.t("Deutsche")} {ui.t("Planungs-, Sicherheits- und Skalierungsdetails wurden gespeichert.")}</Alert> : null}
        {status.logisticsSaved ? <Alert tone="success">{ui.t("Schwierigkeit, Aufsicht und Stationslogistik wurden gespeichert.")}</Alert> : null}
        {status.outdoorSaved ? <Alert tone="success">{ui.t("Outdoor-Variante und alternatives Equipment wurden gespeichert und stehen der Outdoor-Trainingsplanung zur Verfügung.")}</Alert> : null}
        {status.progressionSaved ? <Alert tone="success">{ui.t("Progressionsbeziehung gespeichert.")}</Alert> : null}
        {status.obstacleSaved ? <Alert tone="success">{ui.t("Hindernis-Guidance, Stationskapazität und Sicherheitszone wurden gespeichert.")}</Alert> : null}
        {status.mediaSaved ? <Alert tone="success">{ui.t("Das Bild wurde als primäres Übungsbild ausgewählt.")}</Alert> : null}
        {status.mediaDeleted ? <Alert tone="success">{ui.t("Das zusätzliche Bild wurde entfernt.")}</Alert> : null}
        {status.mediaError ? <Alert tone="danger">{status.mediaError === "primary" ? ui.t("Das Hauptbild kann nicht gelöscht werden. Wähle zuerst ein anderes Hauptbild.") : ui.t("Das Bild konnte nicht entfernt werden.")}</Alert> : null}
        {status.mediaQueued ? <Alert tone="success">{ui.t("Die Bildgenerierung wurde im Hintergrund eingeplant.")}</Alert> : null}
        {status.progressionError ? <Alert tone="danger">{ui.t("Die Progressionsbeziehung ist ungültig oder konnte nicht gespeichert werden.")}</Alert> : null}
        {status.classificationError === "invalid" ? <Alert tone="danger">{ui.t("Die Klassifikation ist unvollständig oder ungültig. Wähle mindestens ein Trainingsziel.")}</Alert> : null}
        {status.classificationError === "save" ? <Alert tone="danger">{ui.t("Die Klassifikation konnte nicht gespeichert werden.")}</Alert> : null}
        {status.facetError === "invalid" ? <Alert tone="danger">{ui.t("Die Facetten- oder Gegenmuskel-Auswahl enthält ungültige Werte.")}</Alert> : null}
        {status.facetError === "save" ? <Alert tone="danger">{ui.t("Die Facetten konnten nicht gespeichert werden.")}</Alert> : null}
        {status.guidanceError === "invalid" ? <Alert tone="danger">{ui.t("Die Coaching-Inhalte enthalten leere, unvollständige oder zu lange Einträge.")}</Alert> : null}
        {status.guidanceError === "save" ? <Alert tone="danger">{ui.t("Die Coaching-Inhalte konnten nicht gespeichert werden.")}</Alert> : null}
        {status.detailError === "invalid" ? <Alert tone="danger">{ui.t("Die Planungs- und Sicherheitsdetails enthalten ungültige oder zu lange Werte.")}</Alert> : null}
        {status.detailError === "save" ? <Alert tone="danger">{ui.t("Die Planungs- und Sicherheitsdetails konnten nicht gespeichert werden.")}</Alert> : null}
        {status.logisticsError === "invalid" ? <Alert tone="danger">{ui.t("Die Logistikwerte sind ungültig. Prüfe Zeiten, Kapazität und Pflichtfelder.")}</Alert> : null}
        {status.logisticsError === "save" ? <Alert tone="danger">{ui.t("Die Logistikwerte konnten nicht gespeichert werden.")}</Alert> : null}
        {status.outdoorError === "save" ? <Alert tone="danger">{ui.t("Die Outdoor-Variante konnte nicht gespeichert werden. Prüfe Texte und Equipment-Auswahl.")}</Alert> : null}
        {status.obstacleError === "invalid" ? <Alert tone="danger">{ui.t("Die Hindernis-Guidance ist unvollständig oder enthält ungültige Werte.")}</Alert> : null}
        {status.obstacleError === "save" ? <Alert tone="danger">{ui.t("Die Hindernis-Guidance konnte nicht gespeichert werden.")}</Alert> : null}
        {status.hardDeleteError === "confirmation" ? <Alert tone="danger">{ui.t("Für das endgültige Löschen muss die Bestätigung exakt eingegeben werden.")}</Alert> : null}

        <EditorSection icon="manual" title={ui.t("Stammdaten bearbeiten")} open={Boolean(status.created || status.saved)}>
          <ExerciseForm action={updateAction} exercise={exercise} submitLabel="Änderungen speichern" />
        </EditorSection>

        <section className="ui-card ui-panel">
          <div className="flex flex-wrap items-start justify-between gap-3"><div><h2 className="text-lg font-black">{ui.t("Medien")}</h2><p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Wähle ein vorhandenes Bild als Standard oder plane eine neue KI-Sequenz ein.")}</p></div><div className="flex flex-wrap gap-2">{mediaChoices.length > 1 ? <ExerciseMediaManager choices={mediaChoices} deleteAction={deleteImageAction} exerciseName={exercise.nameDe} selectAction={selectImageAction} /> : null}<form action={generateImageAction}><button className={buttonClass("primary", "px-4 text-sm")} type="submit">{ui.t("Neues Bild per KI erzeugen")}</button></form></div></div>
          {mediaChoices.length ? <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">{mediaChoices.map((media) => <form action={selectImageAction} className={`rounded-xl border p-3 ${media.isPrimary ? "border-[var(--accent)]" : "border-[var(--border)]"}`} key={media.id}><input name="assetId" type="hidden" value={media.id} />{media.url ? <ImageLightbox alt={ui.t("Übungsbild")} className="h-32 w-full rounded-lg bg-[var(--surface-elevated)] object-contain" containerClassName="relative h-32" src={media.url} /> : <div className="grid h-32 place-items-center rounded-lg bg-[var(--surface-subtle)] text-xs text-[var(--muted)]">{ui.t("Kein Vorschaubild")}</div>}<div className="mt-2 flex items-center justify-between gap-2 text-xs"><span className="font-bold">{media.sourceType === "ai_generated" ? ui.t("KI") : ui.t("Extern")} · {media.reviewStatus}</span>{media.generationStatus === "generated" ? <button className={buttonClass("secondary", "min-h-9 px-2 py-1 text-xs")} type="submit">{media.isPrimary ? ui.t("Ausgewählt") : ui.t("Auswählen")}</button> : <span className="text-[var(--muted)]">{media.generationStatus}</span>}</div></form>)}</div> : <p className="mt-4 rounded-xl border border-dashed border-[var(--border)] p-4 text-sm text-[var(--muted)]">{ui.t("Noch kein Bild vorhanden.")}</p>}
        </section>

        <EditorSection icon="team" title={ui.t("Trainingsziele, Zielgruppe & Bewegungsprofil")} open={fullEditorOpen}>
          <div className="mt-4">
            <ExerciseClassificationEditor action={updateClassificationAction} data={classification} disabled={exercise.archived} />
          </div>
        </EditorSection>

        <ExerciseFacetForm action={updateFacetsAction} data={facets} disabled={exercise.archived} />

        <EditorSection icon="combine" title={ui.t("Progressionen, Regressionen & Alternativen")} open={Boolean(status.progressionSaved || status.progressionError || progressionRelations.length)}>
          <p className="mt-3 max-w-4xl text-sm leading-6 text-[var(--muted)]">{ui.t("Verknüpfe eine Übung mit einer leichteren, anspruchsvolleren oder gleichwertigen Variante. Die Beziehung wird separat von den Freitext-Leveln gespeichert.")}</p>
          <div className="mt-4"><ExerciseProgressionEditor addAction={addProgressionAction} deleteAction={deleteProgressionAction} disabled={exercise.archived} options={relationOptions} relations={progressionRelations} /></div>
        </EditorSection>

        {obstacleGuidance && (obstacleGuidance.hasGuidance || exercise.category === "ocr-skill" || exercise.category === "grip-rig") ? (
          <EditorSection icon="shield" title={ui.t("Hindernis-Guidance & Sicherheitszone")} id="obstacle-guidance"
            open={Boolean(status.obstacleSaved || status.obstacleError || obstacleGuidance.hasGuidance)}>
            <p className="mt-3 max-w-4xl text-sm leading-6 text-[var(--muted)]">
              {ui.t("Pflege obstacle-spezifischen Aufbau, Annäherung, Ausführung, Ausstieg und Regression zweisprachig. Stationskapazität und Freizone gelten für beide Sprachen und werden mit der allgemeinen Übungslogistik synchronisiert.")}
            </p>
            <div className="mt-4">
              <ExerciseObstacleGuidanceEditor
                action={updateObstacleAction}
                data={obstacleGuidance}
                disabled={exercise.archived}
              />
            </div>
          </EditorSection>
        ) : null}

        <EditorSection icon="mountain" title={ui.t("Outdoor-Variante & alternatives Equipment")} id="outdoor-variant"
          open={Boolean(status.outdoorSaved || status.outdoorError || outdoorVariant.textDe || outdoorVariant.textEn)}>
          <p className="mt-3 max-w-4xl text-sm leading-6 text-[var(--muted)]">
            {ui.t("Für importierte Studioübungen kann der automatische Gym→Outdoor-Task eine portable Variante erzeugen. Hier bleibt sie vollständig trainerkontrolliert: Originalausführung und Studio-Equipment werden nicht verändert.")}
          </p>
          <ExerciseOutdoorVariantEditor
            action={updateOutdoorVariantAction}
            data={outdoorVariant}
            disabled={exercise.archived}
          />
        </EditorSection>

        <EditorSection icon="settings" title={ui.t("Programmierung, Sicherheit & Stationslogistik")} open={fullEditorOpen}>
          <div className="mb-5">
            <p className="mt-1 max-w-4xl text-sm leading-6 text-[var(--muted)]">
              {ui.t("Pflege Dosierung, Level 1–3, Zielgruppenvarianten und Sicherheitsinformationen sprachspezifisch. Schwierigkeit, Aufsicht, Aufbauzeit und Stationskapazität gelten für die Übung global und werden für beide Sprachen synchron gehalten.")}
            </p>
          </div>
          <ExerciseLogisticsEditor
            action={updateLogisticsAction}
            disabled={exercise.archived}
            guidance={guidanceDe ?? guidanceEn}
          />
          <div className="mt-4 grid gap-4 xl:grid-cols-2">
            <ExerciseDetailEditor
              action={updateDetailAction}
              disabled={exercise.archived}
              guidance={guidanceDe}
              locale="de"
            />
            <ExerciseDetailEditor
              action={updateDetailAction}
              disabled={exercise.archived}
              guidance={guidanceEn}
              locale="en"
            />
          </div>
        </EditorSection>

        <EditorSection icon="run" title={ui.t("Strukturierte Ausführung & Coaching")} open={fullEditorOpen}>
          <div className="mb-5">
            <p className="mt-1 max-w-4xl text-sm leading-6 text-[var(--muted)]">
              {ui.t("Pflege die Reihenfolge der Ausführungsschritte, kurze Trainer-Cues sowie typische Fehler mit konkreter Korrektur getrennt für Deutsch und Englisch. Diese Inhalte werden in der Übungsdetailansicht und direkt in Trainings verwendet.")}
            </p>
          </div>
          <div className="grid gap-4 xl:grid-cols-2">
            <ExerciseGuidanceListEditor
              action={updateGuidanceAction}
              coachingCues={guidanceDe?.coachingCues ?? []}
              commonMistakes={guidanceDe?.commonMistakes ?? []}
              disabled={exercise.archived}
              executionSteps={guidanceDe?.executionSteps ?? []}
              locale="de"
            />
            <ExerciseGuidanceListEditor
              action={updateGuidanceAction}
              coachingCues={guidanceEn?.coachingCues ?? []}
              commonMistakes={guidanceEn?.commonMistakes ?? []}
              disabled={exercise.archived}
              executionSteps={guidanceEn?.executionSteps ?? []}
              locale="en"
            />
          </div>
        </EditorSection>

        <section className="ui-card ui-panel">
          <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
            <div>
              <h2 className="font-black">{exercise.archived ? ui.t("Übung wiederherstellen") : ui.t("Übung archivieren")}</h2>
              <p className="mt-1 text-sm text-[var(--muted)]">
                {exercise.archived
                  ? ui.t("Die Übung wird wieder in Bibliothek und Suchdokumente aufgenommen.")
                  : ui.t("Archivieren entfernt die Übung aus aktiver Bibliothek und Suche, erhält sie aber für Referenzen.")}
              </p>
            </div>
            <ConfirmPopoverForm action={toggleArchivedAction} description={exercise.archived ? ui.t("Die Übung wird wieder in Bibliothek und Suche aufgenommen.") : ui.t("Die Übung wird aus der aktiven Bibliothek und Suche entfernt, bleibt aber für Referenzen erhalten.")} title={exercise.archived ? ui.t("Übung wiederherstellen?") : ui.t("Übung archivieren?")} triggerClassName="ui-button ui-secondary" triggerLabel={exercise.archived ? ui.t("Wiederherstellen") : ui.t("Archivieren")} />
          </div>
        </section>
        {exercise.archived && exercise.seedKey == null && actor?.role === "super_admin" ? (
          <section className="rounded-2xl border border-[var(--danger)] bg-[var(--surface)] p-5 shadow-[var(--shadow-card)]">
            <h2 className="font-black text-[var(--danger)]">{ui.t("Endgültig löschen")}</h2>
            <p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Nur archivierte Vereinsübungen ohne Trainings-, Medien- oder Quellenreferenzen können dauerhaft gelöscht werden. Seeds sind geschützt.")}</p>
            <ConfirmPopoverForm action={hardDeleteAction} confirmLabel={ui.t("Dauerhaft löschen")} description={ui.t("Diese Aktion kann nicht rückgängig gemacht werden. Es werden nur zulässige, archivierte Vereinsübungen akzeptiert.")} title={ui.t("Übung endgültig löschen?")} triggerClassName="min-h-10 rounded-lg bg-[var(--danger)] px-4 text-sm font-black text-white" triggerLabel={ui.t("Dauerhaft löschen")}>
              <label className="grid w-full gap-1 text-xs font-bold"><span>{ui.t("Tippe ENDGÜLTIG LÖSCHEN")}</span><input className="ui-control" name="confirmation" placeholder="ENDGÜLTIG LÖSCHEN" required /></label>
            </ConfirmPopoverForm>
          </section>
        ) : null}
      </div>
    </AppShell>
  );
}

export const metadata = routeMetadata("exerciseEdit");
