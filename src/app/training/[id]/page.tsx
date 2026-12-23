import { trainingFormatLabel } from "@/components/training/format-labels";
import { getScreenCopy } from "@/i18n/server-copy";
import { StationFields } from "@/components/training/station-fields";
import { EditorSection } from "@/components/ui/editor";
import { PhaseHeading } from "@/components/training/phase-heading";
import { readSessionSheet } from "@/server/training/session-sheet-repository";
import { StationCards, StationReviewSummary } from "@/components/training/station-cards";
import { TrainingNotes } from "@/components/training/training-notes";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { TrainingSessionOverview } from "@/components/training/training-session-overview";
import { notFound } from "next/navigation";
import { AppShell } from "@/components/app-shell";
import { Disclosure } from "@/components/ui/disclosure";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { Alert } from "@/components/ui/feedback";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { AddTrainingItemForm } from "@/components/training/add-training-item-form";
import { PersistedMainPartProgrammingForm } from "@/components/training/persisted-main-part-programming-form";
import { ReplaceTrainingItemForm } from "@/components/training/replace-training-item-form";
import { TrainingItemAlternatives } from "@/components/training/training-item-alternatives";
import { TrainingItemGuidance } from "@/components/training/training-item-guidance";
import { TrainingItemReorderZone } from "@/components/training/training-item-reorder-zone";
import { TRAINING_PHASE_LABELS } from "@/domain/training/model";
import { mainPartProgrammingLabel } from "@/server/training/main-part-programming";
import { getTrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";
import { getLatestTrainingGeneration } from "@/server/training/training-generation-repository";
import { getTrainingSessionById } from "@/server/training/training-session-repository";
import {
  deleteTrainingItemAction,
  moveTrainingItemAction,
  updateTrainingItemAction,
  updateTrainingSessionMetadataAction,
} from "./actions";
import { ReuseTraining } from "@/components/training/reuse-training";
import { updateTrainingOrganizationAction } from "./organization-action";
import { reorderTrainingItemsAction } from "./reorder-action";
import { createTrainingVersionAction, restoreTrainingVersionAction } from "./version-actions";
import { listTrainingVersions } from "@/server/training/training-version-service";
import { createClubTrainingTemplateAction } from "../templates/actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly params: Promise<{ id: string }>;
  readonly searchParams: Promise<{
    saved?: string;
    error?: string;
    alternativeItem?: string;
    alternativeMode?: string;
  }>;
}

export default async function TrainingDetailPage({ params, searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const [{ id }, query] = await Promise.all([params, searchParams]);
  const session = await getTrainingSessionById(id);
  if (!session) notFound();

  const exerciseIds = session.phases.flatMap((phase) =>
    phase.items.flatMap((item) => item.exerciseId ? [item.exerciseId] : []),
  );
  const [guidanceByExerciseId, generation, versions, sheet] = await Promise.all([
    getTrainingExerciseGuidanceMap(exerciseIds, session.locale),
    getLatestTrainingGeneration(session.id),
    listTrainingVersions(session.id),
    session.source === "imported" ? readSessionSheet(session) : undefined,
  ]);
  const updateMetadataAction = updateTrainingSessionMetadataAction.bind(null, session.id);
  const editable = session.status !== "archived";
  const mainPartCount = Math.max(
    1,
    ...session.phases
      .filter((phase) => phase.kind === "main")
      .flatMap((phase) => phase.items.map((item) => item.mainPartIndex ?? 1)),
  );

  return (
    <AppShell
      title={session.title}
      subtitle={`${session.totalDurationMinutes} Minuten · ${session.itemCount} Übungen · ${session.locale.toUpperCase()}`}
      actions={
        <div className="flex flex-wrap items-start gap-2">
          <Link className={buttonClass("primary", "hidden md:inline-flex")} href={`/training/${session.id}/trainer`} target="_blank">
            {ui.t("Trainermodus")}
          </Link>
          {editable && generation ? (
            <Link className={buttonClass("secondary")} href={`/training/builder?source=${session.id}`}>{ui.t("Im Builder anpassen")}</Link>
          ) : null}
          {!sheet?.source && <ReuseTraining id={session.id} />}
          <Disclosure summary={ui.t("Weitere Aktionen")} summaryClassName={buttonClass("ghost")}>
            <div className="grid gap-1">
              <Link className={buttonClass("secondary")} href={`/training/${session.id}/print`} target="_blank">{ui.t("Druckansicht")}</Link>
              <Link className={buttonClass("secondary")} href={`/api/training/${session.id}/excel`}>{ui.t("Excel exportieren")}</Link>
              {editable && !sheet?.source && <Link className={buttonClass("secondary")} href={`/training/${session.id}/combine`}>{ui.t("Kombinieren")}</Link>}
              <Link className={buttonClass("ghost")} href="/training">{ui.t("Alle Trainings")}</Link>
            </div>
          </Disclosure>
        </div>
      }
    >
      <div className="space-y-6">
        <TrainingSessionOverview sessionId={session.id}
          phases={session.phases.map((phase) => ({ id: phase.id, kind: phase.kind, durationMinutes: phase.items.reduce((sum, item) => sum + item.durationMinutes, 0) }))}
          targetMinutes={session.totalDurationMinutes}
          audience={generation?.request.audience ?? session.audience}
          minAge={generation?.request.minAge ?? session.minAge}
          maxAge={generation?.request.maxAge ?? session.maxAge}
        />
        {sheet?.reviews && <StationReviewSummary reviews={sheet.reviews} locale={session.locale} />}
        {sheet?.source && <Alert><strong>{sheet.source.focus}</strong> {sheet.source.review} {ui.t("Material ·")} {sheet.source.equipment}</Alert>}
        {query.saved ? (
          <Alert tone="success">
            {ui.label(savedMessage(query.saved))}
          </Alert>
        ) : null}
        {query.error ? (
          <Alert tone="danger">
            {query.error === "station-review" ? ui.t("Vor der Freigabe Alter und Fachprüfung der Stationen klären. Der bisherige Status bleibt erhalten.") : query.error === "duplicate"
              ? ui.t("Training konnte nicht dupliziert werden. Bitte erneut versuchen.")
              : query.error === "item-level"
                ? ui.t("Level konnte nicht gespeichert werden. Bitte erneut versuchen.")
                : query.error === "organization"
                  ? ui.t("Solo-/Teamorganisation konnte nicht gespeichert werden. Prüfe die Teamgröße.")
                  : query.error === "programming"
                    ? ui.t("Hauptteil-Programmierung konnte nicht gespeichert werden. Bitte die Werte prüfen.")
              : query.error === "version" ? ui.t("Version konnte nicht erstellt werden. Bitte erneut versuchen.")
                : query.error === "restore" ? ui.t("Version konnte nicht wiederhergestellt werden.")
                : query.error === "template" ? ui.t("Vereinsvorlage konnte nicht gespeichert werden. Bitte Eingaben und Training prüfen.")
                  : ui.t("Änderung konnte nicht gespeichert werden. Bitte Eingaben prüfen und erneut versuchen.")}
          </Alert>
        ) : null}

        {!editable ? (
          <div className="ui-inset text-sm leading-6 text-[var(--muted)]">
            {ui.t("Archivierte Trainings sind schreibgeschützt. Setze den Status auf „Entwurf“, „Bereit“ oder „Abgeschlossen“, um Inhalte wieder zu bearbeiten.")}
          </div>
        ) : null}
        <section className="space-y-4">
          {session.phases.map((phase) => (
            <article
              className="ui-card session-phase" data-phase={phase.kind}
              style={{ scrollMarginTop: "calc(var(--training-header-height, 0px) + var(--training-overview-height, 0px) + 16px)" }}
              id={`phase-${phase.id}`}
              key={phase.id}
            >
              <PhaseHeading kind={phase.kind} title={phase.title} label={TRAINING_PHASE_LABELS[phase.kind]}
                duration={phase.items.reduce((sum, item) => sum + item.durationMinutes, 0) + " Min."} />

              {phase.kind === "main" && phase.items.length > 0 ? (
                <div className="mt-4 grid gap-3 lg:grid-cols-2">
                  {mainPartSummaries(phase.items).map((part) => editable ? (
                    <PersistedMainPartProgrammingForm
                      initialProgramming={part.programming}
                      key={part.index}
                      mainPartIndex={part.index}
                      sessionId={session.id}
                      title={part.title}
                    />
                  ) : (
                    <div className="ui-inset p-3 text-sm" key={part.index}>
                      <span className="font-black">{part.title}</span>
                      {part.programming && (part.programming.mode !== "standard" || part.programming.partnerMode) ? (
                        <span className="ml-2 text-[var(--muted)]">· {ui.label(mainPartProgrammingLabel(part.programming, ui.locale))}</span>
                      ) : null}
                    </div>
                  ))}
                </div>
              ) : null}

              <div className="mt-4">
                {phase.items.length > 0 ? (
                  <TrainingItemReorderZone
                    action={reorderTrainingItemsAction}
                    itemIds={phase.items.map((item) => item.id)}
                    phaseId={phase.id}
                    sessionId={session.id}
                  >
                    {phase.items.map((item, index) => (
                      <div
                        className="session-station"
                        data-training-drop-id={item.id}
                        id={`item-${item.id}`}
                        key={item.id}
                      >
                        <div className="station-layout">
                          <div className="flex flex-col items-center gap-1.5">
                            <div className="station-number">
                              {index + 1}
                            </div>
                            {editable && phase.items.length > 1 ? (
                              <button
                                aria-label={`${item.exerciseName} per Drag-and-Drop verschieben`}
                                className={buttonClass("ghost", "size-9 cursor-grab px-0 text-sm text-[var(--muted)] active:cursor-grabbing")}
                                data-training-drag-id={item.id}
                                draggable
                                title={ui.t("Ziehen, um die Reihenfolge zu ändern")}
                                type="button"
                              >
                                ↕
                              </button>
                            ) : null}
                          </div>
                          <div className="min-w-0">
                            <div className="font-black">{item.exerciseName}</div>
                            <div className="mt-1 flex flex-wrap gap-2 text-xs font-bold text-[var(--muted)]">
                              {phase.kind === "main" ? (
                                <span className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-2 py-0.5 text-[var(--foreground)]">
                                  {item.mainPartTitle ?? `Hauptteil ${item.mainPartIndex ?? 1}`}
                                </span>
                              ) : null}
                              {item.format ? <span>{ui.label(trainingFormatLabel(item.format))}</span> : null}
                              {item.levelLabel ? <span>· {item.levelLabel}</span> : null}
                            </div>
                            <StationCards cards={sheet?.cards[item.id]} locale={session.locale} />
                            <TrainingItemGuidance
                              editable={editable}
                              guidance={item.exerciseId ? guidanceByExerciseId[item.exerciseId] : undefined}
                              itemId={item.id}
                              selectedLevel={item.levelLabel}
                              sessionId={session.id}
                              trainerInstructions={item.instructions}
                            />
                          </div>
                          <div className="font-black">{item.durationMinutes} {ui.t("Min.")}</div>
                        </div>

                        {editable ? (
                          <div className="mt-4 border-t border-[var(--border)] pt-3">
                            <div className="grid gap-2 md:grid-cols-[auto_minmax(0,1fr)] md:items-start">
                              <div className="flex items-start gap-2">
                                <form action={moveTrainingItemAction}>
                                  <input name="sessionId" type="hidden" value={session.id} />
                                  <input name="itemId" type="hidden" value={item.id} />
                                  <input name="direction" type="hidden" value="up" />
                                  <button
                                    aria-label={`${item.exerciseName} nach oben verschieben`}
                                    className={buttonClass("secondary", "size-10 px-0 text-lg")}
                                    disabled={index === 0}
                                    type="submit"
                                  >
                                    ↑
                                  </button>
                                </form>
                                <form action={moveTrainingItemAction}>
                                  <input name="sessionId" type="hidden" value={session.id} />
                                  <input name="itemId" type="hidden" value={item.id} />
                                  <input name="direction" type="hidden" value="down" />
                                  <button
                                    aria-label={`${item.exerciseName} nach unten verschieben`}
                                    className={buttonClass("secondary", "size-10 px-0 text-lg")}
                                    disabled={index === phase.items.length - 1}
                                    type="submit"
                                  >
                                    ↓
                                  </button>
                                </form>
                              </div>
                              <div className="station-tools">
                                <Disclosure summaryClassName={buttonClass("secondary", "justify-start px-3 text-xs")} summary={ui.t("Eintrag bearbeiten")}>
                                  <form action={updateTrainingItemAction} className="editor-stack ui-inset mt-2">
                                    <input name="sessionId" type="hidden" value={session.id} />
                                    <input name="itemId" type="hidden" value={item.id} />
                                    <StationFields phase={phase.kind} item={item}/>
                                    <button className={buttonClass("primary", "justify-self-end")} type="submit">{ui.t("Eintrag speichern")}</button>
                                  </form>
                                </Disclosure>
                                <ReplaceTrainingItemForm
                                  currentExerciseName={item.exerciseName}
                                  itemId={item.id}
                                  sessionId={session.id}
                                />
                                <TrainingItemAlternatives
                                  activeItemId={query.alternativeItem}
                                  activeMode={query.alternativeMode}
                                  currentExerciseName={item.exerciseName}
                                  itemId={item.id}
                                  sessionId={session.id}
                                />
                                <div className="shrink-0">
                                  <ConfirmPopoverForm action={deleteTrainingItemAction} description={`„${item.exerciseName}“ wird aus diesem Training entfernt. Die Übung selbst bleibt im Katalog erhalten.`} title={ui.t("Übung aus Training entfernen?")} triggerLabel={ui.t("Entfernen")}>
                                    <input name="sessionId" type="hidden" value={session.id} />
                                    <input name="itemId" type="hidden" value={item.id} />
                                  </ConfirmPopoverForm>
                                </div>
                              </div>
                            </div>
                          </div>
                        ) : null}
                      </div>
                    ))}
                  </TrainingItemReorderZone>
                ) : (
                  <div className="rounded-xl border border-dashed border-[var(--border)] p-4 text-sm text-[var(--muted)]">
                    {ui.t("Diese Phase enthält noch keine Übung.")}
                  </div>
                )}
              </div>

              {editable ? <AddTrainingItemForm phase={phase.kind} phaseId={phase.id} sessionId={session.id} /> : null}
            </article>
          ))}
        </section>

        {session.notes && !sheet?.source ? (
          <section className="ui-tile p-5 text-sm leading-6 text-[var(--muted)] shadow-[var(--shadow-card)]">
            <div className="mb-1 font-black text-[var(--foreground)]">{ui.t("Notiz")}</div>
            <TrainingNotes notes={session.notes} />
          </section>
        ) : null}
        <EditorSection icon="settings" title={ui.t("Trainingseinstellungen")}>
          <div className="space-y-4">
          <section className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <InfoCard label="Status" value={ui.label(statusLabel(session.status))} />
          <InfoCard label={ui.t("Quelle")} value={ui.label(sourceLabel(session.source))} />
          <InfoCard label={ui.t("Dauer")} value={`${session.totalDurationMinutes} Min.`} />
          <InfoCard
            label="Organisation"
            value={session.organizationMode === "team"
              ? `Team · ${session.teamSize ?? 2} Pers./Team · ${mainPartCount} ${mainPartCount === 1 ? ui.t("Hauptteil") : ui.t("Hauptteile")}`
              : `Individuell · ${mainPartCount} ${mainPartCount === 1 ? ui.t("Hauptteil") : ui.t("Hauptteile")}`}
          />
        </section>

        {editable ? (
          <form
            action={updateTrainingOrganizationAction}
            className="grid gap-4 ui-card ui-panel sm:grid-cols-[minmax(0,1fr)_minmax(0,1fr)_auto] sm:items-end"
          >
            <input name="sessionId" type="hidden" value={session.id} />
            <label className="grid gap-2 text-sm font-bold">
              {ui.t("Organisation Hauptteil")}
              <select
                className={`${formControlClass} font-normal`}
                defaultValue={session.organizationMode}
                name="organizationMode"
              >
                <option value="solo">{ui.t("Alleine / individuelle Rotation")}</option>
                <option value="team">Teams</option>
              </select>
            </label>
            <label className="grid gap-2 text-sm font-bold">
              {ui.t("Teamgröße")}
              <input
                className={`${formControlClass} font-normal`}
                defaultValue={session.teamSize ?? 4}
                max={20}
                min={2}
                name="teamSize"
                type="number"
                title={ui.t("Wird nur bei Teamorganisation verwendet.")}
              />
            </label>
            <button
              className={buttonClass("secondary", "self-end px-4")}
              type="submit"
            >
              {ui.t("Organisation speichern")}
            </button>
          </form>
        ) : null}

        <form
          action={updateMetadataAction}
            className="grid gap-4 ui-card ui-panel md:grid-cols-[minmax(0,1fr)_220px_auto] md:items-end"
        >
          <label className="grid gap-2 text-sm font-bold">
            {ui.t("Trainingstitel")}
            <input
              className={`${formControlClass} font-normal`}
              defaultValue={session.title}
              maxLength={120}
              name="title"
              required
            />
          </label>
          <label className="grid gap-2 text-sm font-bold">
            Status
            <select
              className={`${formControlClass} font-normal`}
              defaultValue={session.status}
              name="status"
            >
              <option value="draft">{ui.t("Entwurf")}</option>
              <option value="ready">{ui.t("Bereit")}</option>
              <option value="completed">{ui.t("Abgeschlossen")}</option>
              <option value="archived">{ui.t("Archiviert")}</option>
            </select>
          </label>
          <EditorSection className="md:col-span-2 xl:col-span-3" icon="mountain" title={ui.t("Optionale Route & GPS-Daten")}>
            <div className="mt-3 grid gap-3 ui-inset p-3 md:grid-cols-2">
              <label className="grid gap-2 text-sm font-bold">{ui.t("Routenname")}<input className={`${formControlClass} font-normal`} defaultValue={session.routeName ?? ""} maxLength={160} name="routeName" placeholder={ui.t("z. B. Vereinsrunde")} /></label>
              <label className="grid gap-2 text-sm font-bold">{ui.t("Strecke (m)")}<input className={`${formControlClass} font-normal`} defaultValue={session.routeDistanceMetres ?? ""} min="0.1" name="routeDistanceMetres" step="0.1" type="number" /></label>
              <label className="grid gap-2 text-sm font-bold">{ui.t("Untergrund")}<input className={`${formControlClass} font-normal`} defaultValue={session.routeSurface ?? ""} maxLength={160} name="routeSurface" placeholder={ui.t("Asphalt, Waldweg …")} /></label>
              <label className="grid gap-2 text-sm font-bold">{ui.t("GPS-/Kartenreferenz")}<input className={`${formControlClass} font-normal`} defaultValue={session.routeGpsReference ?? ""} maxLength={500} name="routeGpsReference" placeholder={ui.t("Link oder interne Referenz")} /></label>
              <label className="grid gap-2 text-sm font-bold md:col-span-2">{ui.t("Routenhinweise")}<textarea className={`${formControlClass} min-h-20 p-3 font-normal`} defaultValue={session.routeNotes ?? ""} maxLength={2000} name="routeNotes" /></label>
            </div>
          </EditorSection>
          <button
            className={buttonClass("primary", "self-end px-5")}
            type="submit"
          >
            {ui.t("Metadaten speichern")}
          </button>
        </form>



</div>
        </EditorSection>
        <EditorSection icon="clock" title={ui.t("Versionen")}>
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div><p className="mt-1 text-sm text-[var(--muted)]">{ui.t("Snapshots sichern Training, Phasen und Übungen für eine spätere Wiederherstellung.")}</p></div>
            <form action={createTrainingVersionAction.bind(null, session.id)}><button className={buttonClass("secondary", "px-3 text-sm")} type="submit">{ui.t("Snapshot erstellen")}</button></form>
          </div>
          {versions.length ? <ul className="mt-3 grid gap-2 text-xs text-[var(--muted)]">{versions.map((version) => <li className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--border)] bg-[var(--surface-subtle)] px-3 py-2" key={version.id}><span><strong className="text-[var(--foreground)]">Version {version.versionNumber}</strong> · {version.createdAt}{version.createdBy ? ` · ${version.createdBy}` : ""}</span><form action={restoreTrainingVersionAction}><input name="sessionId" type="hidden" value={session.id} /><input name="versionId" type="hidden" value={version.id} /><button className={buttonClass("secondary", "px-2 py-1 text-xs")} type="submit">{ui.t("Wiederherstellen")}</button></form></li>)}</ul> : <p className="mt-3 text-sm text-[var(--muted)]">{ui.t("Noch kein Snapshot vorhanden.")}</p>}
        </EditorSection>

        <EditorSection icon="template" title={ui.t("Als Vereinsvorlage speichern")}>
          <div title={ui.t("Speichert die aktuelle Übungsauswahl, Hauptteilstruktur, Programmierung und Teamorganisation als wiederverwendbaren Snapshot.")}>
            <h2 className="font-black">{ui.t("Als Vereinsvorlage speichern")}</h2>
          </div>
          <form action={createClubTrainingTemplateAction} className="mt-4 grid gap-3 md:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)_auto] md:items-end">
            <input name="sessionId" type="hidden" value={session.id} />
            <label className="ui-field">
              {ui.t("Vorlagenname")}
              <input
                className={`${formControlClass} font-normal`}
                defaultValue={session.title}
                maxLength={120}
                minLength={2}
                name="name"
                required
              />
            </label>
            <label className="ui-field">
              {ui.t("Beschreibung")}
              <input
                className={`${formControlClass} font-normal`}
                maxLength={1000}
                name="description"
                placeholder={ui.t("Optional: Einsatz, Gruppe oder besondere Hinweise")}
              />
            </label>
            <button className={buttonClass("secondary", "px-4")} type="submit">
              {ui.t("Vorlage speichern")}
            </button>
          </form>
          <div className="mt-3 text-xs text-[var(--muted)]">
            <Link className="font-bold underline underline-offset-2" href="/training/templates">{ui.t("Vereinsvorlagen verwalten")}</Link>
          </div>
        </EditorSection>

      </div>
    </AppShell>
  );
}

function mainPartSummaries(items: readonly {
  readonly mainPartIndex: number | null;
  readonly mainPartTitle: string | null;
  readonly programming: import("@/domain/training/model").MainPartProgramming | null;
}[]) {
  const summaries = new Map<number, {
    readonly index: number;
    readonly title: string;
    readonly programming: import("@/domain/training/model").MainPartProgramming | null;
  }>();
  for (const item of items) {
    const index = item.mainPartIndex ?? 1;
    if (!summaries.has(index)) {
      summaries.set(index, {
        index,
        title: item.mainPartTitle ?? `Hauptteil ${index}`,
        programming: item.programming,
      });
    }
  }
  return [...summaries.values()].sort((left, right) => left.index - right.index);
}

function savedMessage(saved: string): string {
  if (saved === "item") return "Trainingsinhalt wurde aktualisiert.";
  if (saved === "item-level") return "Level-Zuordnung wurde aktualisiert.";
  if (saved === "organization") return "Solo-/Teamorganisation wurde aktualisiert.";
  if (saved === "programming") return "Hauptteil-Programmierung wurde aktualisiert.";
  if (saved === "duplicated") return "Training wurde als neue Kopie angelegt.";
  if (saved === "combined") return "Kombiniertes Training wurde als neuer Entwurf angelegt.";
  if (saved === "version") return "Training-Snapshot wurde erstellt.";
  if (saved === "restore") return "Training-Snapshot wurde wiederhergestellt.";
  if (saved === "template") return "Training wurde als Vereinsvorlage gespeichert.";
  if (saved === "from-template") return "Neues Training wurde aus einer Vereinsvorlage erstellt.";
  return "Training wurde aktualisiert.";
}

function sourceLabel(source: string): string {
  if (source === "manual") return "Quick Create";
  if (source === "copied") return "Kopie";
  if (source === "combined") return "Kombiniert";
  if (source === "template") return "Vorlage";
  return source;
}

function statusLabel(status: string): string {
  if (status === "draft") return "Entwurf";
  if (status === "ready") return "Bereit";
  if (status === "completed") return "Abgeschlossen";
  if (status === "archived") return "Archiviert";
  return status;
}

function InfoCard({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div className="ui-card p-4">
      <div className="text-xs font-bold uppercase tracking-[0.12em] text-[var(--muted)]">{label}</div>
      <div className="mt-1 font-black">{value}</div>
    </div>
  );
}

export const metadata = routeMetadata("trainingDetail");
