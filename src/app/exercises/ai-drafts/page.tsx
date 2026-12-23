import { getScreenCopy } from "@/i18n/server-copy";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch } from "@/components/catalog/catalog-filter-panel";
import { SectionTitle } from "@/components/ui/workspace";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { Disclosure } from "@/components/ui/disclosure";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry, CatalogAge, CatalogRisk } from "@/components/catalog/catalog-entry";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { exerciseCategoryLabels, exercisePhaseLabels } from "@/domain/exercise/model";
import { getConfiguredAiExerciseDraftProvider } from "@/server/exercises/ai-exercise-draft-provider";
import { countAiExerciseDrafts, listAiExerciseDrafts } from "@/server/exercises/ai-exercise-draft-repository";
import {
  approveAiExerciseDraftAction,
  approveSelectedAiExerciseDraftsAction,
  generateAiExerciseDraftAction,
  rejectAiExerciseDraftAction,
} from "./actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{
    saved?: string;
    error?: string;
    batchApproved?: string;
    batchSkipped?: string;
    history?: string;
    q?: string;
    page?: string;
    size?: string;
  }>;
}

export default async function AiExerciseDraftsPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const query = await searchParams;
  const showHistory = query.history === "1";
  const searchQuery = query.q?.trim().toLocaleLowerCase("de-DE") ?? "";
  const requestedSize = Number(query.size ?? "12");
  const pageSize = [6, 12, 24].includes(requestedSize) ? requestedSize : 12;
  const page = Math.max(1, Number(query.page ?? "1") || 1);
  const provider = await getConfiguredAiExerciseDraftProvider();
  const draftStatus = showHistory ? undefined : "pending";
  const [draftTotal, drafts] = await Promise.all([
    countAiExerciseDrafts(draftStatus, searchQuery),
    listAiExerciseDrafts(draftStatus, pageSize, searchQuery, (page - 1) * pageSize),
  ]);

  const eligible = drafts.filter(draft => draft.status === "pending" && !draft.review?.blocking);

  return (
    <AppShell
      title={ui.t("AI-Übungsentwürfe")}
      subtitle={ui.t("Erst nach deiner Freigabe erscheint der Vorschlag im Übungskatalog.")}
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link
            className={buttonClass("secondary", "px-4")}
            href={showHistory ? "/exercises/ai-drafts" : "/exercises/ai-drafts?history=1"}
          >
            {showHistory ? ui.t("Offene Entwürfe") : ui.t("Verlauf")}
          </Link>
          <Link
            className={buttonClass("secondary", "px-4")}
            href="/exercises"
          >
            {ui.t("← Übungsbibliothek")}
          </Link>
        </div>
      )}
    >
      <OverviewLayout storageKey="ocrcraft-ai-drafts-view"><div className="space-y-6">
        {query.saved ? (
          <Alert tone="success">{query.saved === "rejected" ? ui.t("AI-Entwurf wurde verworfen.") : ui.t("AI-Entwurf wurde erzeugt und wartet auf Trainerprüfung.")}</Alert>
        ) : null}
        {query.error ? <ErrorNotice code={query.error} /> : null}
        {query.batchApproved ? (
          <Alert tone="success">
            {query.batchApproved} {ui.t("AI-Entwurf/Entwürfe wurden freigegeben.")} {query.batchSkipped ?? "0"} {ui.t("Entwurf/Entwürfe blieben wegen Review-Blockern oder eines parallelen Vorgangs offen.")}
          </Alert>
        ) : null}

        <details className="ui-card ui-disclosure catalog-tool" data-tour="ai-draft-create" open={Boolean(query.error || (provider && !drafts.length && !showHistory))}>
          <summary>
            <SectionTitle icon="spark" title={ui.t("Übung vorschlagen lassen")}
              description={provider ? provider.id + " · " + (provider.modelId ?? ui.t("Modell")) : ui.t("AI nicht konfiguriert")} />
          </summary>
          <p className="mt-3 text-sm text-[var(--muted)]">
            {ui.t("Beschreibe Ziel, Gruppe, Material und Übungsart. Prüfe den Vorschlag vor der Freigabe und ergänze die Details zu Ausführung, Belastung und Sicherheit im Editor.")}
          </p>
          <form action={generateAiExerciseDraftAction} className="mt-4 space-y-3">
            <label className="grid gap-2 text-sm font-black">
              Briefing
              <textarea
                className={`${formControlClass} min-h-32 p-3 font-normal leading-6`}
                maxLength={3000}
                minLength={10}
                name="brief"
                placeholder={ui.t("z. B. Eine gelenkschonende Partnerübung für Erwachsene, die Griffkraft und Rumpfstabilität trainiert, indoor ohne Zusatzgewicht funktioniert und gut als Hauptteil-Station geeignet ist.")}
                required
              />
            </label>
            <div className="flex justify-end">
              <button
                className={buttonClass("primary", "px-5")}
                disabled={!provider}
                type="submit"
              >
                {ui.t("AI-Entwurf erzeugen")}
              </button>
            </div>
          </form>
        </details>

        <section className="space-y-4" data-tour="ai-draft-review">
          <div data-tour={drafts.length > 0 && (showHistory || eligible.length < 2) ? "ai-draft-approval-action" : undefined}><SectionTitle icon="list" title={showHistory ? ui.t("Alle AI-Entwürfe") : ui.t("Offene AI-Entwürfe")} /></div>

          <div className="catalog-workspace" data-tour="ai-draft-filters">
          <CatalogFilterPanel activeFilterCount={[searchQuery].filter(Boolean).length} hasFilters={Boolean(searchQuery || showHistory || page !== 1 || pageSize !== 12)} resetHref={showHistory ? "/exercises/ai-drafts?history=1" : "/exercises/ai-drafts"} title={ui.t("Entwurfsfilter")}>
              {showHistory ? <input name="history" type="hidden" value="1" /> : null}
              <CatalogSearch value={query.q ?? ""} placeholder={ui.t("z. B. Carry, Partner, Grip …")} />
          <CatalogPageSize options={[6, 12, 24]} value={pageSize} />
          </CatalogFilterPanel>
          <div className="min-w-0 space-y-4">
          <ResultToolbar><CatalogSummaryStrip items={[{
            label: draftTotal === 1 ? ui.t("Entwurf") : ui.t("Entwürfe"),
            value: draftTotal === 0 ? "0" : `${Math.min((page - 1) * pageSize + 1, draftTotal)}–${Math.min(page * pageSize, draftTotal)} von ${draftTotal}`,
          }]} /></ResultToolbar>
          {!showHistory && eligible.length > 1 && (
            <div data-tour="ai-draft-approval-action">
              <ConfirmPopoverForm action={approveSelectedAiExerciseDraftsAction.bind(null, eligible.map(draft => draft.id))}
                title={ui.t("Welche Entwürfe freigeben?")} description={ui.t("Wähle die geprüften Entwürfe dieser Seite aus. Alle anderen bleiben offen.")}
                triggerClassName={buttonClass("secondary")} triggerLabel={ui.t("Mehrere auswählen")} confirmLabel={ui.t("Auswahl freigeben")}>
                <fieldset className="max-h-[45dvh] space-y-1 overflow-y-auto">
                  <legend className="sr-only">{ui.t("Offene AI-Entwürfe")}</legend>
                  {eligible.map(({ id, proposal }) => (
                    <label className="flex min-h-11 items-center gap-2 text-sm" key={id}>
                      <input type="checkbox" name="draftId" value={id} />
                      {ui.locale === "en" ? proposal.nameEn : proposal.nameDe}
                      <CatalogAge age={proposal.minAge} /><CatalogRisk risk={proposal.riskLevel} />
                    </label>
                  ))}
                </fieldset>
              </ConfirmPopoverForm>
            </div>
          )}
          {drafts.length === 0 ? (
            <div data-tour="ai-draft-approval-action"><EmptyState title={showHistory ? ui.t("Noch keine AI-Übungsentwürfe") : ui.t("Keine offenen AI-Übungsentwürfe")}>
              {showHistory ? ui.t("Es wurden bisher keine AI-Übungsentwürfe gespeichert.") : ui.t("Alle AI-Übungsentwürfe wurden bearbeitet oder es gibt aktuell keine neuen Vorschläge.")}
            </EmptyState></div>
          ) : (
            <CatalogCollection>
              {drafts.map((draft) => (
                <CatalogEntry icon="spark" key={draft.id} title={ui.locale === "en" ? draft.proposal.nameEn : draft.proposal.nameDe} heading="h3" category={ui.label(exerciseCategoryLabels[draft.proposal.category])}
                  status={ui.label(statusLabel(draft.status))} summary={ui.locale === "en" ? draft.proposal.summaryEn : draft.proposal.summaryDe}
                  facts={<><CatalogAge age={draft.proposal.minAge} /><CatalogRisk risk={draft.proposal.riskLevel} /><span>{ui.label(exercisePhaseLabels[draft.proposal.phase])}</span></>}
                  actions={<>
                  {draft.status === "pending" ? (
                    <div className="view-actions flex flex-wrap gap-2">
                      <ConfirmPopoverForm action={rejectAiExerciseDraftAction} confirmLabel={ui.t("Entwurf verwerfen")} description={ui.t("Der AI-Entwurf wird verworfen und steht anschließend nicht mehr zur Freigabe bereit.")} title={ui.t("AI-Entwurf verwerfen?")} triggerClassName={buttonClass("danger", "px-4 text-xs")} triggerLabel={ui.t("Verwerfen")}>
                        <input name="id" type="hidden" value={draft.id} />
                      </ConfirmPopoverForm>
                      {!draft.review?.blocking ? (
                        <ConfirmPopoverForm action={approveAiExerciseDraftAction} confirmLabel={ui.t("Freigeben")} description={ui.t("Aus dem Entwurf wird eine aktive Übung angelegt und im vollständigen Editor geöffnet.")} title={ui.t("AI-Entwurf freigeben?")} triggerClassName={buttonClass("primary", "px-4 text-xs")} triggerLabel={ui.t("Freigeben & im Voll-Editor öffnen")}>
                          <input name="id" type="hidden" value={draft.id} />
                        </ConfirmPopoverForm>
                      ) : null}
                    </div>
                  ) : draft.approvedExerciseId ? (
                    <div className="mt-4 flex justify-end border-t border-[var(--border)] pt-4">
                      <Link className={buttonClass("secondary", "px-3 text-xs")} href={`/exercises/${draft.approvedExerciseId}/edit`}>
                        {ui.t("Freigegebene Übung öffnen")}
                      </Link>
                    </div>
                  ) : null}
                  </>}>
                  <p className="view-secondary mt-2 text-sm text-[var(--muted)]">{ui.locale === "en" ? draft.proposal.nameDe : draft.proposal.nameEn} · {draft.providerModel ?? draft.providerId}</p>
                  <p className="view-detail mt-2 text-sm leading-6 text-[var(--muted)]">{ui.locale === "en" ? draft.proposal.summaryDe : draft.proposal.summaryEn}</p>

                  <dl className="view-secondary mt-4 grid gap-2 text-sm sm:grid-cols-3">
                    <Meta label={ui.t("Risiko")} value={ui.label(riskLabel(draft.proposal.riskLevel))} />
                    <Meta label={ui.t("Mindestalter")} value={draft.proposal.minAge == null ? "–" : `${draft.proposal.minAge}+`} />
                    <Meta label={ui.t("Aliase")} value={String(draft.proposal.aliasesDe.length + draft.proposal.aliasesEn.length)} />
                  </dl>

                  {draft.proposal.rationale ? (
                    <div className="view-detail mt-4 rounded-xl bg-[var(--surface-subtle)] p-3 text-xs leading-5 text-[var(--muted)]">
                      <span className="font-black text-[var(--foreground)]">{ui.t("AI-Begründung:")} </span>{draft.proposal.rationale}
                    </div>
                  ) : null}

                  {draft.review ? (
                    <div className="mt-4 ui-inset p-3">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{ui.t("Deterministischer Review")}</span>
                        <span className={draft.review.blocking
                          ? "rounded-full bg-[var(--danger-bg)] px-2.5 py-1 text-xs font-black text-[var(--danger)]"
                          : "rounded-full bg-[var(--success-bg)] px-2.5 py-1 text-xs font-black text-[var(--success-foreground)]"}>
                          {draft.review.blocking ? ui.t("Freigabe blockiert") : ui.t("Kein harter Blocker")}
                        </span>
                      </div>
                      {draft.review.issues.length ? (
                        <ul className="mt-3 space-y-2 text-xs leading-5">
                          {draft.review.issues.map((issue, index) => (
                            <li className={issue.severity === "blocker" ? "font-bold text-[var(--danger)]" : "text-[var(--muted)]"} key={issue.code + "-" + index}>
                              {issue.severity === "blocker" ? ui.t("Blocker") : ui.t("Hinweis")} · {issue.message}
                            </li>
                          ))}
                        </ul>
                      ) : (
                        <p className="mt-2 text-xs text-[var(--muted)]">{ui.t("Keine Konflikte mit aktiven Übungen oder Gruppenregeln erkannt.")}</p>
                      )}
                    </div>
                  ) : null}

                  <Disclosure className="view-detail mt-4 rounded-xl border border-[var(--border)] bg-[var(--surface-subtle)]" summaryClassName="px-3 py-2 text-xs font-black" summary={ui.t("Originales Trainer-Briefing")}>
                    <p className="border-t border-[var(--border)] p-3 text-sm leading-6 text-[var(--muted)]">{draft.requestText}</p>
                  </Disclosure>

                </CatalogEntry>
              ))}
            </CatalogCollection>
          )}
          <CatalogPagination href={(nextPage) => pageHref(nextPage, showHistory, searchQuery, pageSize)} label={ui.t("AI-Entwürfe")} page={page} totalPages={Math.max(1, Math.ceil(draftTotal / pageSize))} />
          </div>
          </div>
        </section>
      </div></OverviewLayout>
    </AppShell>
  );
}

function pageHref(page: number, history: boolean, query: string, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size) });
  if (history) params.set("history", "1");
  if (query) params.set("q", query);
  return "/exercises/ai-drafts?" + params.toString();
}

async function ErrorNotice({ code }: { readonly code: string }) {
  const ui = await getScreenCopy();
  const message = code === "selection"
    ? ui.t("Bitte mindestens einen sichtbaren Entwurf auswählen.")
    : code === "not-configured"
    ? ui.t("AI-Übungsentwürfe sind nicht konfiguriert.")
    : code === "invalid-brief"
      ? ui.t("Das Briefing ist zu kurz oder ungültig.")
      : code === "not-pending"
        ? ui.t("Dieser Entwurf wurde bereits bearbeitet oder von einem anderen Vorgang übernommen.")
        : code === "approval"
          ? ui.t("Der Entwurf konnte nicht freigegeben werden. Prüfe insbesondere mögliche Namensduplikate.")
          : code === "rejection"
            ? ui.t("Der Entwurf konnte nicht verworfen werden.")
            : ui.t("Der AI-Entwurf konnte nicht erzeugt werden.");
  return <Alert tone="danger">{message}</Alert>;
}

function Meta({ label, value }: { readonly label: string; readonly value: string }) {
  return <div className="rounded-lg bg-[var(--surface-subtle)] p-2"><dt className="text-xs text-[var(--muted)]">{label}</dt><dd className="mt-0.5 font-black">{value}</dd></div>;
}

function statusLabel(status: string): string {
  if (status === "pending") return "Offen";
  if (status === "approving") return "Wird freigegeben";
  if (status === "approved") return "Freigegeben";
  if (status === "rejected") return "Verworfen";
  return status;
}

function riskLabel(risk: string): string {
  if (risk === "low") return "Niedrig";
  if (risk === "medium") return "Mittel";
  if (risk === "high") return "Hoch";
  return risk;
}

export const metadata = routeMetadata("aiDrafts");
