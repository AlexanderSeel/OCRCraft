"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";
import { Metric } from "@/components/ui/card";
import Link from "@/components/navigation/app-link";
import { ExternalMediaManager } from "./external-media-manager";
import { VideoPopoverButton } from "./video-popover-button";
import { buttonClass, formControlClass } from "@/components/ui/form";
import type { MediaCatalogItem } from "@/server/media/media-catalog-repository";
import { deleteExternalMediaAction, saveExternalMediaAction, updateMediaReviewStatusAction, updateSequenceMediaAssessmentAction } from "@/app/media/actions";
import { formatJobTime, reviewLabel, rightsLabel } from "./media-labels";

export default function MediaReviewPanel({ asset, approvalReady }: { asset: MediaCatalogItem; approvalReady: boolean }) {
  const ui = useScreenCopy();
  const sourceHref = safeHttps(asset.sourceReference);
  return <>
  <dl className="grid gap-2 text-xs sm:grid-cols-2">
    <Metric label="Review" value={ui.label(reviewLabel(asset.reviewStatus))} />
    <Metric label="Status" value={ui.label(generationLabel(asset.generationStatus))} />
    <Metric label="Format" value={asset.illustrationFormat ?? "–"} />
    <Metric label={ui.t("Sequenz")} value={asset.sequenceStepCount == null ? "–" : `${asset.sequenceStepCount} ${ui.locale === "en" ? "steps" : "Schritte"}`} />
    <Metric label={ui.t("Größe")} value={asset.width && asset.height ? `${asset.width} × ${asset.height}` : "–"} />
    <Metric label="Content-Type" value={asset.contentType ?? "–"} />
    <Metric label={ui.t("Rechte")} value={ui.label(rightsLabel(asset.rightsStatus))} />
    <Metric label={ui.t("Einwilligung")} value={asset.consentRequired ? (asset.consentConfirmed ? ui.t("Bestätigt") : ui.t("Fehlt")) : ui.t("Nicht erforderlich")} />
  </dl>

  {(asset.provider || asset.model || asset.styleProfile) ? (
    <p className="text-xs leading-5 text-[var(--muted)]">
      {[asset.provider, asset.model, asset.styleProfile].filter(Boolean).join(" · ")}
    </p>
  ) : null}
  {asset.licenseLabel ? <p className="text-xs font-bold">{ui.t("Lizenz:")} {asset.licenseLabel}</p> : null}
  {asset.attributionText ? <p className="text-xs text-[var(--muted)]">Attribution: {asset.attributionText}</p> : null}
  {asset.usageNote ? <p className="text-xs text-[var(--muted)]">{asset.usageNote}</p> : null}
  {asset.errorMessage ? <p className="rounded-lg border border-[var(--danger)] bg-[var(--danger-bg)] p-2 text-xs font-bold text-[var(--danger)]">{asset.errorMessage}</p> : null}

  {(asset.clubSheet || (asset.sourceType === "ai_generated" && asset.illustrationFormat === "exercise_sequence")) && asset.generationStatus === "generated" ? (
    <form action={updateSequenceMediaAssessmentAction} className="grid gap-3 ui-inset p-3">
      <input name="assetId" type="hidden" value={asset.id} />
      <input name="exerciseId" type="hidden" value={asset.exerciseId} />
      <div>
        <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{asset.clubSheet ? (ui.locale === "en" ? "Club image · " : "Vereinsbild · ") + asset.sourceReference : ui.t("Fachliche Sequenzprüfung")}</div>
        <p className="mt-1 text-xs leading-5 text-[var(--muted)]">
          {ui.t("Vergleiche jede dargestellte Phase mit den strukturierten Ausführungsschritten und prüfe Haltung, Bewegungsrichtung, Gelenkpositionen, Equipment und sichere Übergänge.")}
        </p>
      </div>
      {asset.clubSheet && <>
        <label className="ui-field">{ui.t("Nutzungsrechte")}
          <select className={formControlClass} name="sheetRights" defaultValue={asset.rightsStatus}>
            <option value="unreviewed">{ui.t("Offen")}</option>
            <option value="restricted">{ui.t("Gesperrt")}</option>
            <option value="approved">{ui.t("Mit Nachweis bestätigt")}</option>
          </select>
        </label>
        <label className="ui-field">{ui.t("Lizenz oder Berechtigungsnachweis")}
          <input className={formControlClass} name="license" maxLength={250} defaultValue={asset.licenseLabel ?? ""} />
        </label>
      </>}
      <div className="grid gap-2 sm:grid-cols-2">
        <ReviewSelect label={ui.t("Biomechanische Plausibilität")} name="biomechanicsReview" value={asset.biomechanicsReview} />
        <ReviewSelect label={ui.t("Übereinstimmung mit Ausführungstext")} name="textMatchReview" value={asset.textMatchReview} />
      </div>
      <label className="ui-field">
        {ui.t("Review-Notiz")}
        <textarea
          className={`${formControlClass} min-h-20 p-2 font-normal`}
          defaultValue={asset.reviewNotes ?? ""}
          maxLength={2000}
          name="reviewNotes"
          placeholder={ui.t("Abweichungen, Korrekturhinweise oder Freigabebegründung")}
        />
      </label>
      <div className="flex flex-wrap items-center justify-between gap-2">
        <span className="text-xs text-[var(--muted)]">
          {asset.reviewerName && asset.reviewedAt ? `${ui.locale === "en" ? "Last reviewed by" : "Zuletzt geprüft von"} ${asset.reviewerName} · ${formatJobTime(asset.reviewedAt)}` : ui.t("Noch nicht fachlich geprüft")}
        </span>
        <button className={buttonClass("secondary", "px-3 text-xs")} type="submit">
          {ui.t("Prüfung speichern")}
        </button>
      </div>
    </form>
  ) : null}

  <div className="flex flex-wrap gap-2">
    <form action={updateMediaReviewStatusAction} className="flex flex-wrap gap-2">
      <input name="assetId" type="hidden" value={asset.id} />
      <input name="exerciseId" type="hidden" value={asset.exerciseId} />
      {asset.reviewStatus !== "approved" && approvalReady ? (
        <button className={buttonClass("primary", "px-3 py-2 text-xs")} name="reviewStatus" type="submit" value="approved">
          {ui.t("Freigeben")}
        </button>
      ) : asset.reviewStatus !== "approved" ? (
        <span className="grid min-h-9 place-items-center rounded-lg border border-[var(--warning)] bg-[var(--warning-bg)] px-3 text-xs font-black text-[var(--warning)]">
          {ui.t("Freigabeprüfung offen")}
        </span>
      ) : null}
      {asset.reviewStatus !== "rejected" ? (
        <button className={buttonClass("danger", "px-3 py-2 text-xs")} name="reviewStatus" type="submit" value="rejected">
          {ui.t("Ablehnen")}
        </button>
      ) : null}
      {asset.reviewStatus !== "pending" ? (
        <button className={buttonClass("secondary", "px-3 py-2 text-xs")} name="reviewStatus" type="submit" value="pending">
          {ui.t("Review öffnen")}
        </button>
      ) : null}
    </form>
    <Link className={buttonClass("secondary", "px-3 py-2 text-xs")} href={`/exercises/${asset.exerciseId}/edit`}>
      {ui.t("Übung bearbeiten")}
    </Link>
    {asset.mediaType === "video" && asset.imageUrl ? (
      <VideoPopoverButton title={asset.exerciseName} videoUrl={asset.imageUrl} thumbnailUrl={asset.thumbnailUrl} />
    ) : null}
    {asset.sourceType === "external_reference" && asset.imageUrl ? (
      <ExternalMediaManager
        deleteAction={deleteExternalMediaAction}
        saveAction={saveExternalMediaAction}
        value={{
          id: asset.id,
          exerciseId: asset.exerciseId,
          exerciseName: asset.exerciseName,
          mediaType: asset.mediaType === "video" ? "video" : "image",
          mediaUrl: asset.imageUrl,
          thumbnailUrl: asset.thumbnailUrl,
          provider: asset.provider,
          sourceReference: asset.sourceReference,
          licenseLabel: asset.licenseLabel,
          attributionText: asset.attributionText,
          usageNote: asset.usageNote,
          rightsStatus: asset.rightsStatus,
          consentRequired: asset.consentRequired,
          consentConfirmed: asset.consentConfirmed,
        }}
      />
    ) : null}
    {sourceHref ? (
      <a className={buttonClass("secondary", "px-3 py-2 text-xs")} href={sourceHref} rel="noreferrer" target="_blank">
        {ui.t("Quelle")}
      </a>
    ) : null}
    </div>
</>;
}

function ReviewSelect({
  label,
  name,
  value,
}: {
  readonly label: string;
  readonly name: string;
  readonly value: "unreviewed" | "pass" | "needs_changes";
}) {
  const ui = useScreenCopy();
  return (
    <label className="ui-field">
      {label}
      <select className={`${formControlClass} px-2 font-normal`} defaultValue={value} name={name}>
        <option value="unreviewed">{ui.t("Noch nicht geprüft")}</option>
        <option value="pass">{ui.t("Bestanden")}</option>
        <option value="needs_changes">{ui.t("Korrektur erforderlich")}</option>
      </select>
    </label>
  );
}

function generationLabel(value: string): string {
  if (value === "generated") return "Generiert";
  if (value === "failed") return "Fehlgeschlagen";
  return "In Arbeit";
}

function safeHttps(value: string | null): string | null {
  if (!value) return null;
  try {
    const parsed = new URL(value);
    return parsed.protocol === "https:" ? parsed.toString() : null;
  } catch {
    return null;
  }
}
