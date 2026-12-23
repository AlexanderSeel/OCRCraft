import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSelect } from "@/components/catalog/catalog-filter-panel";
import { Card } from "@/components/ui/card";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination, CatalogResultCount } from "@/components/catalog/catalog-controls";
import { Alert } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry } from "@/components/catalog/catalog-entry";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass, formControlClass } from "@/components/ui/form";
import {
  TRAINING_TEMPLATES,
  TRAINING_TEMPLATE_FOCUS_KEYS,
  trainingTemplateAudienceLabel,
  trainingTemplateFocusLabel,
  type TrainingTemplateFocus,
} from "@/domain/training/training-template-catalog";
import { formatLabels } from "@/components/training/format-labels";
import { TRAINING_FORMATS, type Audience } from "@/domain/training/model";
import { listClubTrainingTemplates } from "@/server/training/saved-training-template-service";
import { archiveClubTrainingTemplateAction, instantiateClubTrainingTemplateAction, updateClubTrainingTemplateAction } from "./actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{ audience?: string; format?: string; focus?: string; saved?: string; error?: string; page?: string; size?: string }>;
}

const audiences: readonly Audience[] = ["mixed", "adults", "kids", "youth"];

export default async function TrainingTemplatesPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const audience = audiences.includes(params.audience as Audience) ? params.audience as Audience : "";
  const focus = TRAINING_TEMPLATE_FOCUS_KEYS.includes(params.focus as TrainingTemplateFocus)
    ? params.focus as TrainingTemplateFocus
    : "";
  const formats = TRAINING_FORMATS.filter((value) => TRAINING_TEMPLATES.some((item) => item.formats.includes(value)));
  const format = formats.find((value) => value === params.format);
  const filteredTemplates = TRAINING_TEMPLATES.filter((item) =>
    (!audience || item.audience === audience) && (!focus || item.focus === focus)
      && (!format || item.formats.includes(format))
  );
  const requestedSize = Number(params.size ?? "12");
  const pageSize = [6, 12, 24].includes(requestedSize) ? requestedSize : 12;
  const page = Math.min(Math.max(1, Math.ceil(filteredTemplates.length / pageSize)), Math.max(1, Math.floor(Number(params.page) || 1)));
  const templates = filteredTemplates.slice((page - 1) * pageSize, page * pageSize);
  const clubTemplates = await listClubTrainingTemplates(false, 100);

  return (
    <AppShell
      title={ui.t("Trainingsvorlagen")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("secondary", "px-4")} href="/training">
            {ui.t("Training")}
          </Link>
          <Link className={buttonClass("primary", "px-4")} href="/quick-create">
            {ui.t("Ohne Vorlage starten")}
          </Link>
          <Link className={buttonClass("secondary", "px-4")} href="/training/builder?mode=ai">
            {ui.t("Neue Vorlage mit AI planen")}
          </Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-template-view"><div className="space-y-6">
        {params.saved === "archived" ? (
          <Alert tone="success">
            {ui.t("Vereinsvorlage wurde archiviert.")}
          </Alert>
        ) : null}
        {params.saved === "edited" ? <Alert tone="success">{ui.t("Vereinsvorlage wurde aktualisiert.")}</Alert> : null}
        {params.error && params.error !== "edit" ? (
          <Alert tone="danger">
            {params.error === "use"
              ? ui.t("Vereinsvorlage konnte nicht verwendet werden. Prüfe, ob alle referenzierten Übungen noch aktiv sind.")
              : ui.t("Vereinsvorlage konnte nicht archiviert werden.")}
          </Alert>
        ) : null}
        {params.error === "edit" ? <Alert tone="danger">{ui.t("Vereinsvorlage konnte nicht aktualisiert werden. Prüfe Name und Beschreibung.")}</Alert> : null}

        {clubTemplates.length > 0 && <Card className="p-5">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div>
              <h2 className="text-lg font-black">{ui.t("Vereinsvorlagen")}</h2>
              <p className="mt-1 max-w-3xl text-sm leading-6 text-[var(--muted)]">
                {ui.t("Aus der gewählten Vorlage entsteht ein neuer Entwurf. Die Vorlage bleibt unverändert.")}
              </p>
            </div>
            <span className="rounded-full bg-[var(--surface-subtle)] px-3 py-1 text-xs font-black">{clubTemplates.length} gespeichert</span>
          </div>

            <CatalogCollection>
              {clubTemplates.map((item) => (
                <CatalogEntry icon="template" key={item.id} title={item.name} heading="h3" category={ui.t("Vereinsvorlage")} status={item.totalDurationMinutes + " " + ui.t("Min.")}
                  facts={<><span>{item.itemCount} {ui.t("Übungen")}</span><span>{item.organizationMode === "team" ? "Team " + (item.teamSize ?? 2) : "Solo/Rotation"}</span></>}
                  summary={item.description} actions={
                    <form action={instantiateClubTrainingTemplateAction} className="flex-1">
                      <input name="templateId" type="hidden" value={item.id} />
                      <button className={buttonClass("primary", "w-full px-3 text-xs")} type="submit">
                        {ui.t("Als Training bearbeiten")}
                      </button>
                    </form>
                  } moreLabel={ui.t("Vorlage verwalten")} more={<>
                    <ConfirmPopoverForm action={archiveClubTrainingTemplateAction} description={`Die Vorlage „${item.name}“ wird aus der aktiven Vorlagenauswahl entfernt.`} title={ui.t("Vorlage archivieren?")} triggerLabel={ui.t("Archivieren")}><input name="templateId" type="hidden" value={item.id} /></ConfirmPopoverForm>
                    <details className="w-full ui-tile p-3">
                      <summary className="cursor-pointer text-xs font-black">{ui.t("Vorlagenname / Beschreibung bearbeiten")}</summary>
                      <p className="mt-2 text-xs leading-5 text-[var(--muted)]">{ui.t("Für Änderungen an Phasen oder Übungen öffnest du die Vorlage als Training und speicherst danach eine neue, geprüfte Vorlage.")}</p>
                      <form action={updateClubTrainingTemplateAction} className="mt-3 grid gap-2">
                        <input name="templateId" type="hidden" value={item.id} />
                        <label className="ui-field">Name<input className={`${formControlClass} px-2 text-sm font-normal`} defaultValue={item.name} maxLength={120} minLength={2} name="name" required /></label>
                        <label className="ui-field">{ui.t("Beschreibung")}<textarea className={`${formControlClass} min-h-20 px-2 py-2 text-sm font-normal`} defaultValue={item.description ?? ""} maxLength={1000} name="description" /></label>
                        <button className={buttonClass("primary", "px-3 text-xs")} type="submit">{ui.t("Metadaten speichern")}</button>
                      </form>
                    </details>
                  </>}>
                  <div className="view-detail mt-3 text-xs text-[var(--muted)]">
                    {item.sourceTrainingTitle ? <>{ui.t("Quelle:")} <strong className="text-[var(--foreground)]">{item.sourceTrainingTitle}</strong> · </> : null}
                    {item.createdBy ? `${item.createdBy} · ` : ""}{formatTemplateDate(item.createdAt)}
                  </div>
                </CatalogEntry>
              ))}
            </CatalogCollection>
        </Card>}

        <div className="catalog-workspace">
          <CatalogFilterPanel activeFilterCount={[audience, focus, format].filter(Boolean).length} hasFilters={Boolean(audience || focus || format || page !== 1 || pageSize !== 12)} resetHref="/training/templates" title={ui.t("Vorlagenfilter")}>
          <CatalogSelect label={ui.t("Zielgruppe")} name="audience" value={audience ?? ""} options={[
            ["", ui.t("Alle")], ...audiences.map((value) => [value, ui.label(trainingTemplateAudienceLabel(value))] as const),
          ]} />
          <CatalogSelect label={ui.t("Schwerpunkt")} name="focus" value={focus ?? ""} options={[
            ["", ui.t("Alle")], ...TRAINING_TEMPLATE_FOCUS_KEYS.map((value) => [value, ui.label(trainingTemplateFocusLabel(value))] as const),
          ]} />
          <CatalogSelect label={ui.locale === "en" ? "Format" : "Trainingsform"} name="format" value={format ?? ""} options={[
            ["", ui.t("Alle")], ...formats.map((value) => [value, ui.label(formatLabels[value])] as const),
          ]} />
          <CatalogPageSize options={[6, 12, 24]} value={pageSize} />
          </CatalogFilterPanel>

          <div className="min-w-0 space-y-6">
          <ResultToolbar><h2><CatalogResultCount from={filteredTemplates.length ? (page - 1) * pageSize + 1 : 0} label={filteredTemplates.length === 1 ? ui.t("Vorlage") : ui.t("Vorlagen")} to={Math.min(page * pageSize, filteredTemplates.length)} total={filteredTemplates.length} /></h2></ResultToolbar>
          {!clubTemplates.length && <p className="text-sm text-[var(--muted)]">{ui.t("Du kannst jedes fertige Training als Vereinsvorlage speichern. Bis dahin stehen dir diese Startvorlagen zur Verfügung.")}</p>}

          {!templates.length && <p role="status">{ui.locale === "en" ? "No templates match these filters." : "Keine Vorlagen für diese Auswahl."}</p>}
          <CatalogCollection>
          {templates.map((item) => {
            const structure = ui.locale === "en" && item.structureEn ? item.structureEn : item.structureDe;
            return (
            <CatalogEntry icon="template" href={"/quick-create?template=" + encodeURIComponent(item.key)} key={item.key} title={ui.locale === "en" ? item.titleEn : item.titleDe} category={ui.label(trainingTemplateAudienceLabel(item.audience))}
              status={item.durationMinutes + " " + ui.t("Min.")} summary={ui.locale === "en" ? item.descriptionEn : item.descriptionDe}
              facts={<strong>{ui.label(trainingTemplateFocusLabel(item.focus))} · {item.formats.map((value) => ui.label(formatLabels[value])).join(" / ")}</strong>}
              actions={<Link className={buttonClass("accent")} href={"/quick-create?template=" + encodeURIComponent(item.key)}>{ui.t("Vorlage in Quick Create öffnen")}</Link>}>
              <dl className="view-detail mt-4 grid gap-2 text-xs">
                <Phase label={ui.t("Aufwärmen")} value={structure.warmup} />
                <Phase label={ui.t("Hauptteil")} value={structure.main} />
                <Phase label="Cooldown" value={structure.cooldown} />
              </dl>

              <div className="view-detail mt-4 text-xs text-[var(--muted)]">
                <strong className="text-[var(--foreground)]">{ui.t("Materialhinweise:")}</strong> {(ui.locale === "en" && item.materialHintsEn ? item.materialHintsEn : item.materialHintsDe).join(", ")}
              </div>
              <div className="view-detail mt-3 text-xs text-[var(--muted)]">
                {ui.t("Strukturreferenz:")} <a className="font-bold underline underline-offset-2" href={item.provenance.referenceUrl} rel="noreferrer" target="_blank">{item.provenance.referenceProvider}</a>.
                {" "}{ui.t("Die Vorlage selbst ist OCRCraft-Eigeninhalt; keine externen Texte oder Bilder werden übernommen.")}
              </div>

            </CatalogEntry>
            );
          })}
          </CatalogCollection>
          <CatalogPagination href={(nextPage) => pageHref(nextPage, audience, focus, pageSize, format)} label={ui.t("Vorlagen")} page={page} totalPages={Math.max(1, Math.ceil(filteredTemplates.length / pageSize))} />
          </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function pageHref(page: number, audience: string, focus: string, size: number, format?: string): string {
  const params = new URLSearchParams({ page: String(page), size: String(size) });
  if (audience) params.set("audience", audience);
  if (format) params.set("format", format);
  if (focus) params.set("focus", focus);
  return "/training/templates?" + params.toString();
}

function formatTemplateDate(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat("de-DE", {
    dateStyle: "medium",
    timeZone: "Europe/Berlin",
  }).format(date);
}

function Phase({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div className="rounded-xl bg-[var(--surface-subtle)] p-3">
      <dt className="font-black">{label}</dt>
      <dd className="mt-1 leading-5 text-[var(--muted)]">{value}</dd>
    </div>
  );
}

export const metadata = routeMetadata("trainingTemplates");
