import { getScreenCopy } from "@/i18n/server-copy";
import { PlanningStarts } from "./planning-starts";
import { Disclosure } from "@/components/ui/disclosure";
import { Icon } from "@/components/ui/icon";
import Link from "@/components/navigation/app-link";
import type { DashboardActivityBucket, DashboardBucket, DashboardExerciseUsage, DashboardRecentTraining, DashboardSnapshot } from "@/server/dashboard/dashboard-repository";
import { Card } from "@/components/ui/card";
import { buttonClass } from "@/components/ui/form";
import { StatCard } from "@/components/ui/stat-card";

export async function DashboardOverview({ snapshot }: { readonly snapshot: DashboardSnapshot }) {
  const ui = await getScreenCopy();
  return (
    <div className="space-y-4">
      <PlanningStarts />
      <div className="grid min-w-0 gap-4 xl:grid-cols-[minmax(0,1.55fr)_minmax(19rem,1fr)]">
        <Card className="min-w-0 overflow-hidden">
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-[var(--border)] px-4 py-3">
            <div><h2 className="text-base font-black">{ui.t("Letzte Trainings")}</h2></div>
            <Link className={buttonClass("ghost")} href="/training">{ui.t("Alle Trainings")} <Icon name="arrow" size={16} /></Link>
          </div>
          {snapshot.training.recent.length ? (
            <div className="divide-y divide-[var(--border)]">
              {snapshot.training.recent.slice(0, 5).map((training) => (
                <Link className="group grid gap-2 px-5 py-5 transition hover:bg-[var(--surface-subtle)] sm:grid-cols-[minmax(0,1fr)_auto] sm:items-center" href={`/training/${training.id}`} key={training.id}>
                  <div className="min-w-0">
                    <div className="flex min-w-0 flex-wrap items-center gap-2">
                      <h3 className="break-words text-base font-black group-hover:text-[var(--brand)]">{training.title}</h3>
                      <StatusBadge status={training.status} />
                    </div>
                    <div className="mt-1 flex flex-wrap gap-x-3 gap-y-1 text-xs text-[var(--muted)]">
                      <span>{ui.label(sourceLabel(training.source))}</span><span>{training.durationMinutes} {ui.t("Min.")}</span><span>{training.itemCount} {ui.t("Übungen")}</span><span>{formatCreatedAt(training.createdAt, ui.locale)}</span>
                    </div>
                  </div>
                  <span className="hidden text-[var(--muted)] sm:block"><Icon name="next" /></span>
                </Link>
              ))}
            </div>
          ) : (
            <div className="p-6 text-center"><p className="text-sm font-bold">{ui.t("Noch kein Training gespeichert.")}</p><Link className={buttonClass("primary", "mt-3")} href="/quick-create">{ui.t("Erstes Training erstellen")}</Link></div>
          )}
        </Card>

        <Card className="min-w-0 overflow-hidden">
          <div className="border-b border-[var(--border)] px-4 py-3"><h2 className="mt-1 text-base font-black">{ui.t("Offene Aufgaben")}</h2></div>
          <div className="divide-y divide-[var(--border)]">
            {![snapshot.training.draft, snapshot.ai.pendingDrafts, snapshot.media.pendingReview, snapshot.media.queue.failedRecent, snapshot.obstacles.highRisk, snapshot.groups.withoutTraining].some(Boolean)
              && <p className="p-5 text-sm text-[var(--muted)]">{ui.t("Keine offenen Aufgaben.")}</p>}
            <AttentionRow count={snapshot.training.draft} detail={ui.t("Trainings warten auf Fertigstellung.")} href="/training?status=draft" label={ui.t("Offene Entwürfe")} />
            <AttentionRow count={snapshot.ai.pendingDrafts} detail={ui.t("Übungsvorschläge zu prüfen.")} href="/exercises/ai-drafts?status=pending" label={ui.t("AI-Entwürfe")} />
            <AttentionRow count={snapshot.media.pendingReview} detail={ui.t("Bilder und Videos prüfen.")} href="/media?review=pending" label={ui.t("Medienprüfung")} />
            <AttentionRow count={snapshot.media.queue.failedRecent} detail={ui.t("Bildjobs sind in den letzten 24 Stunden fehlgeschlagen.")} href="/media" label={ui.t("Bildgenerierung 24h")} />
            <AttentionRow count={snapshot.obstacles.highRisk} detail={ui.t("Aktive Hindernisse mit hohem Risiko.")} href="/obstacles?risk=high" label={ui.t("Hindernisse mit hohem Risiko")} />
            <AttentionRow count={snapshot.groups.withoutTraining} detail={ui.t("Aktive Gruppen ohne verknüpftes Training.")} href="/groups" label={ui.t("Gruppen ohne Training")} />
          </div>
        </Card>
      </div>

      <section aria-label={ui.t("Dashboard Kennzahlen")} className="dashboard-numbers ui-card">
        <StatCard label={ui.t("Trainings")} value={String(snapshot.training.total)} detail={`${snapshot.training.draft} ${ui.t("Entwürfe")} · ${snapshot.training.ready} ${ui.t("bereit")}`} />
        <StatCard label={ui.t("Trainingsvolumen")} value={formatMinutes(snapshot.training.totalMinutes)} detail={`${snapshot.training.completed} ${ui.t("abgeschlossen")}`} />
        <StatCard label={ui.t("Übungspool")} value={String(snapshot.exercises.active)} detail={`${snapshot.exercises.games} ${ui.t("Spiele")} · ${snapshot.exercises.categories.length} ${ui.t("Kategorien")}`} />
        <StatCard label={ui.t("Vereinsgruppen")} value={String(snapshot.groups.active)} detail={snapshot.groups.withoutTraining ? `${snapshot.groups.withoutTraining} ${ui.t("noch ohne Training")}` : ui.t("Alle mit Training verknüpft")} />
        <StatCard label={ui.t("Medienprüfung")} value={String(snapshot.media.pendingReview)} detail={snapshot.media.failed ? `${snapshot.media.failed} ${ui.t("fehlgeschlagene Assets")}` : ui.t("Keine fehlgeschlagenen Assets")} />
      </section>

      <Disclosure className="ui-card px-5" summaryClassName="py-4 text-sm font-bold" summary={ui.t("Statistiken und Katalogqualität")}>
      <div className="space-y-4 pb-5">
      <div className="grid min-w-0 gap-4 xl:grid-cols-[minmax(0,1.45fr)_minmax(18rem,.65fr)]">
        <ActivityCard activity={snapshot.training.activity} draft={snapshot.training.draft} ready={snapshot.training.ready} completed={snapshot.training.completed} sources={snapshot.training.sources} />
        <OperationsCard snapshot={snapshot} />
      </div>

      <div className="grid min-w-0 gap-4 xl:grid-cols-3">
        <DistributionCard buckets={snapshot.exercises.categories} emptyText={ui.t("Noch keine aktiven Übungen vorhanden.")} href="/exercises" labelForKey={exerciseCategoryLabel} title={ui.t("Übungspool")} total={snapshot.exercises.active} />
        <DistributionCard buckets={snapshot.groups.audiences} emptyText={ui.t("Noch keine Vereinsgruppen vorhanden.")} href="/groups" labelForKey={audienceLabel} title={ui.t("Gruppenstruktur")} total={snapshot.groups.active} />
        <Card className="p-4">
          <div className="flex items-start justify-between gap-2"><div><div className="ui-kicker">Readiness</div><h2 className="mt-1 text-base font-black">{ui.t("Inhaltsqualität")}</h2></div><Link className="text-xs font-black text-[var(--brand)] hover:underline" href="/media">{ui.t("Medien →")}</Link></div>
          <div className="mt-4 space-y-4">
            <ProgressMetric label={ui.t("Medien freigegeben")} value={snapshot.media.approved} total={snapshot.media.total} />
            <ProgressMetric label={ui.t("Medien generiert")} value={snapshot.media.generated} total={snapshot.media.total} />
            <ProgressMetric label={ui.t("Hindernisse mit Club-Maßen")} value={snapshot.obstacles.withClubDimensions} total={snapshot.obstacles.active} />
          </div>
          <div className="mt-4 grid grid-cols-2 gap-2 border-t border-[var(--border)] pt-3 text-xs">
            <Link className="rounded-md bg-[var(--surface-subtle)] px-3 py-2 font-bold hover:text-[var(--brand)]" href="/games">{ui.t("Spiele")} <strong className="float-right text-[var(--foreground)]">{snapshot.exercises.games}</strong></Link>
            <Link className="rounded-md bg-[var(--surface-subtle)] px-3 py-2 font-bold hover:text-[var(--brand)]" href="/obstacles">{ui.t("Hindernisse")} <strong className="float-right text-[var(--foreground)]">{snapshot.obstacles.active}</strong></Link>
          </div>
        </Card>
      </div>

      <div className="grid min-w-0 gap-4 xl:grid-cols-[minmax(0,1.35fr)_minmax(19rem,.65fr)]">
        <TrainingMixCard snapshot={snapshot} />
        <ExerciseUsageCard exercises={snapshot.analytics.topExercises} />
      </div>
      </div>
      </Disclosure>
    </div>
  );
}

async function TrainingMixCard({ snapshot }: { readonly snapshot: DashboardSnapshot }) {
  const ui = await getScreenCopy();
  const maxRegion = Math.max(1, ...snapshot.analytics.bodyRegions.map((region) => region.count));
  const coverage = percentage(snapshot.analytics.distinctExercisesUsed, snapshot.exercises.active);
  return (
    <Card className="min-w-0 p-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div><div className="ui-kicker">{ui.t("8 Wochen · Trainingsmix")}</div><h2 className="mt-1 text-base font-black">{ui.t("Übungs- & Körperregionsnutzung")}</h2></div>
        <Link className="text-xs font-black text-[var(--brand)] hover:underline" href="/exercises">{ui.t("Übungspool →")}</Link>
      </div>
      <div className="mt-3 grid gap-2 sm:grid-cols-3">
        <CompactMetric label={ui.t("Pool genutzt")} value={`${snapshot.analytics.distinctExercisesUsed} / ${snapshot.exercises.active}`} detail={`${coverage}% ${ui.t("des aktiven Pools")}`} />
        <CompactMetric label={ui.t("Laufvolumen")} value={formatMinutes(snapshot.analytics.runningMinutes)} detail={`${snapshot.analytics.runningItems} ${ui.t("Laufbausteine")}`} />
        <CompactMetric label={ui.t("Primärregionen")} value={String(snapshot.analytics.bodyRegions.length)} detail={ui.t("In gespeicherten Trainings")} />
      </div>
      <div className="mt-4">
        <div className="mb-2 flex items-center justify-between gap-2"><h3 className="text-xs font-black">{ui.t("Häufige primäre Körperregionen")}</h3><span className="text-[10px] text-[var(--muted)]">{ui.t("nach Übungseinsatz")}</span></div>
        {snapshot.analytics.bodyRegions.length ? <div className="grid gap-2 sm:grid-cols-2">
          {snapshot.analytics.bodyRegions.map((region) => (
            <div key={region.key}>
              <div className="mb-1 flex items-center justify-between gap-2 text-[11px]"><span className="truncate font-bold">{region.key}</span><strong>{region.count}</strong></div>
              <div className="h-1.5 overflow-hidden rounded-sm bg-[var(--surface-subtle)]"><div className="h-full bg-[var(--accent-strong)]" style={{ width: `${Math.max(7, Math.round((region.count / maxRegion) * 100))}%` }} /></div>
            </div>
          ))}
        </div> : <p className="text-sm text-[var(--muted)]">{ui.t("Noch keine Körperregionsnutzung aus Trainings ableitbar.")}</p>}
      </div>
    </Card>
  );
}

async function ExerciseUsageCard({ exercises }: { readonly exercises: readonly DashboardExerciseUsage[] }) {
  const ui = await getScreenCopy();
  return (
    <Card className="min-w-0 overflow-hidden">
      <div className="flex items-start justify-between gap-2 border-b border-[var(--border)] px-4 py-3">
        <div><div className="ui-kicker">{ui.t("Nutzungsfrequenz")}</div><h2 className="mt-1 text-base font-black">{ui.t("Häufig verwendete Übungen")}</h2></div>
        <span className="text-[10px] text-[var(--muted)]">{ui.t("8 Wochen")}</span>
      </div>
      {exercises.length ? <div className="divide-y divide-[var(--border)]">
        {exercises.map((exercise, index) => (
          <Link className="grid grid-cols-[24px_minmax(0,1fr)_auto] items-center gap-2 px-4 py-2.5 hover:bg-[var(--surface-subtle)]" href={`/exercises/${exercise.id}`} key={exercise.id}>
            <span className="text-[10px] font-black text-[var(--muted)]">{String(index + 1).padStart(2, "0")}</span>
            <span className="min-w-0"><strong className="block truncate text-xs">{exercise.name}</strong><span className="text-[10px] text-[var(--muted)]">{exercise.minutes} {ui.t("Min. geplant")}</span></span>
            <span className="rounded-sm bg-[var(--surface-subtle)] px-1.5 py-0.5 text-[10px] font-black">{exercise.uses}×</span>
          </Link>
        ))}
      </div> : <p className="p-4 text-sm text-[var(--muted)]">{ui.t("Noch keine Übungsnutzung vorhanden.")}</p>}
    </Card>
  );
}

function CompactMetric({ label, value, detail }: { readonly label: string; readonly value: string; readonly detail: string }) {
  return <div className="rounded-md border border-[var(--border)] bg-[var(--surface-subtle)] px-3 py-2"><div className="text-[10px] font-black uppercase tracking-[0.07em] text-[var(--muted)]">{label}</div><div className="mt-0.5 text-lg font-black tracking-[-0.03em]">{value}</div><div className="truncate text-[10px] text-[var(--muted)]">{detail}</div></div>;
}

async function ActivityCard({ activity, draft, ready, completed, sources }: {
  readonly activity: readonly DashboardActivityBucket[];
  readonly draft: number;
  readonly ready: number;
  readonly completed: number;
  readonly sources: readonly DashboardBucket[];
}) {
  const ui = await getScreenCopy();
  const maxCount = Math.max(1, ...activity.map((item) => item.count));
  return (
    <Card className="min-w-0 p-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div><div className="ui-kicker">{ui.t("8 Wochen")}</div><h2 className="mt-1 text-base font-black">{ui.t("Trainingsaktivität")}</h2></div>
        <div className="flex flex-wrap gap-1.5 text-[10px] font-black">
          <StatusChip label={ui.t("Entwurf")} value={draft} tone="warning" />
          <StatusChip label={ui.t("Bereit")} value={ready} tone="accent" />
          <StatusChip label={ui.t("Abgeschlossen")} value={completed} tone="success" />
        </div>
      </div>
      {activity.length ? (
        <div className="mt-4 grid min-h-36 grid-cols-4 items-end gap-2 sm:grid-cols-8" aria-label={ui.t("Trainings pro Woche")}>
          {activity.map((item) => {
            const height = Math.max(12, Math.round((item.count / maxCount) * 100));
            return (
              <div className="grid min-w-0 gap-1.5" key={item.weekStart}>
                <div className="flex h-24 items-end rounded-sm bg-[var(--surface-subtle)] p-0.5" title={`${item.count} ${ui.t("Trainings")} · ${item.minutes} ${ui.t("Minuten")}`}>
                  <div className="w-full rounded-sm bg-[var(--brand)]" style={{ height: `${height}%` }} />
                </div>
                <div className="min-w-0 text-center"><div className="text-xs font-black">{item.count}</div><div className="truncate text-[10px] text-[var(--muted)]">{formatWeek(item.weekStart)}</div></div>
              </div>
            );
          })}
        </div>
      ) : <p className="mt-4 text-sm text-[var(--muted)]">{ui.t("In den letzten acht Wochen wurden noch keine Trainings gespeichert.")}</p>}
      <div className="mt-3 flex flex-wrap gap-x-4 gap-y-1 border-t border-[var(--border)] pt-3 text-xs text-[var(--muted)]">
        <span className="font-bold text-[var(--foreground)]">{ui.t("Quellen")}</span>
        {sources.length ? sources.map((source) => <span key={source.key}>{ui.label(sourceLabel(source.key))} <strong className="text-[var(--foreground)]">{source.count}</strong></span>) : <span>{ui.t("Noch keine Trainingsquellen")}</span>}
      </div>
    </Card>
  );
}

async function OperationsCard({ snapshot }: { readonly snapshot: DashboardSnapshot }) {
  const ui = await getScreenCopy();
  const activeImageJobs = snapshot.media.queue.queued + snapshot.media.queue.running;
  return (
    <Card className="min-w-0 overflow-hidden">
      <div className="border-b border-[var(--border)] px-4 py-3"><div className="ui-kicker">Pipelines</div><h2 className="mt-1 text-base font-black">AI & Content Ops</h2></div>
      <div className="grid grid-cols-2 border-b border-[var(--border)]">
        <OperationMetric href="/exercises/ai-drafts?status=pending" label="AI Drafts" value={snapshot.ai.pendingDrafts + snapshot.ai.approvingDrafts} detail={snapshot.ai.approvingDrafts ? `${snapshot.ai.approvingDrafts} ${ui.t("in Freigabe")}` : ui.t("Trainerreview")} />
        <OperationMetric href="/media" label={ui.t("Bildjobs")} value={activeImageJobs} detail={snapshot.media.queue.running ? `${snapshot.media.queue.running} ${ui.t("laufen")}` : "Queue"} />
        <OperationMetric href="/games" label={ui.t("Spiele")} value={snapshot.exercises.games} detail={ui.t("Aktiver Katalog")} />
        <OperationMetric href="/media?review=pending" label="Review" value={snapshot.media.pendingReview} detail={ui.t("Offene Medien")} />
      </div>
      <div className="grid grid-cols-2 gap-px bg-[var(--border)]">
        <PipelineState label="24h erfolgreich" value={snapshot.media.queue.succeededRecent} good />
        <PipelineState label="24h fehlgeschlagen" value={snapshot.media.queue.failedRecent} />
      </div>
    </Card>
  );
}

function OperationMetric({ href, label, value, detail }: { readonly href: string; readonly label: string; readonly value: number; readonly detail: string }) {
  return <Link className="min-w-0 border-r border-t border-[var(--border)] px-3 py-3 first:border-t-0 even:border-r-0 hover:bg-[var(--surface-subtle)]" href={href}><div className="text-[10px] font-black uppercase tracking-[0.08em] text-[var(--muted)]">{label}</div><div className="mt-1 text-xl font-black tracking-[-0.03em]">{value}</div><div className="truncate text-[10px] text-[var(--muted)]">{detail}</div></Link>;
}

function PipelineState({ label, value, good = false }: { readonly label: string; readonly value: number; readonly good?: boolean }) {
  return <div className="bg-[var(--surface)] px-3 py-2.5"><div className="text-[10px] text-[var(--muted)]">{label}</div><div className={`mt-0.5 text-sm font-black ${good ? "text-[var(--success)]" : value > 0 ? "text-[var(--danger)]" : "text-[var(--foreground)]"}`}>{value}</div></div>;
}

function StatusChip({ label, value, tone }: { readonly label: string; readonly value: number; readonly tone: "warning" | "accent" | "success" }) {
  const classes = tone === "warning" ? "border-[var(--warning)] bg-[var(--warning-bg)]" : tone === "success" ? "border-[var(--success-border)] bg-[var(--success-bg)]" : "border-[var(--accent-strong)] bg-[var(--accent-soft)]";
  return <span className={`rounded-sm border px-2 py-1 ${classes}`}>{label} {value}</span>;
}

function AttentionRow({ count, label, detail, href }: { readonly count: number; readonly label: string; readonly detail: string; readonly href: string }) {
  if (!count) return null;
  return <Link className="flex min-h-14 items-center gap-3 px-5 py-2 text-sm hover:bg-[var(--surface-subtle)]" href={href} title={detail}>
    <span className="flex-1 font-semibold">{label}</span>
    <strong className="rounded-md bg-[var(--surface-subtle)] px-2.5 py-1 text-xs tabular-nums">{count}</strong>
    <Icon name="next" size={16} />
  </Link>;
}

async function DistributionCard({ buckets, title, total, href, emptyText, labelForKey }: { readonly buckets: readonly DashboardBucket[]; readonly title: string; readonly total: number; readonly href: string; readonly emptyText: string; readonly labelForKey: (key: string) => string }) {
  const ui = await getScreenCopy();
  const max = Math.max(1, ...buckets.map((bucket) => bucket.count));
  return <Card className="p-4"><div className="flex items-start justify-between gap-2"><div><div className="ui-kicker">{ui.t("Verteilung")}</div><h2 className="mt-1 text-base font-black">{title}</h2></div><Link className="text-xs font-black text-[var(--brand)] hover:underline" href={href}>{total} {ui.locale === "en" ? "total" : "gesamt"} →</Link></div>{buckets.length ? <div className="mt-4 space-y-2.5">{buckets.map((bucket) => <div key={bucket.key}><div className="mb-1 flex items-center justify-between gap-2 text-xs"><span className="truncate font-bold">{ui.label(labelForKey(bucket.key))}</span><strong>{bucket.count}</strong></div><div className="h-1.5 overflow-hidden rounded-sm bg-[var(--surface-subtle)]" role="progressbar" aria-label={ui.label(labelForKey(bucket.key))} aria-valuemax={max} aria-valuemin={0} aria-valuenow={bucket.count}><div className="h-full bg-[var(--accent-strong)]" style={{ width: `${Math.max(6, Math.round((bucket.count / max) * 100))}%` }} /></div></div>)}</div> : <p className="mt-4 text-sm text-[var(--muted)]">{emptyText}</p>}</Card>;
}

function ProgressMetric({ label, value, total }: { readonly label: string; readonly value: number; readonly total: number }) {
  const percent = percentage(value, total);
  return <div><div className="mb-1 flex items-center justify-between gap-2 text-xs"><span className="font-bold">{label}</span><span className="text-[var(--muted)]"><strong className="text-[var(--foreground)]">{value}</strong> / {total}</span></div><div className="h-2 overflow-hidden rounded-sm bg-[var(--surface-subtle)]" role="progressbar" aria-label={label} aria-valuemax={100} aria-valuemin={0} aria-valuenow={percent}><div className="h-full bg-[var(--brand)]" style={{ width: `${percent}%` }} /></div></div>;
}

async function StatusBadge({ status }: { readonly status: DashboardRecentTraining["status"] }) {
  const ui = await getScreenCopy();
  const classes = status === "ready" ? "border-[var(--accent-strong)] bg-[var(--accent-soft)]" : status === "completed" ? "border-[var(--success-border)] bg-[var(--success-bg)]" : status === "draft" ? "border-[var(--warning)] bg-[var(--warning-bg)]" : "border-[var(--border)] bg-[var(--surface-subtle)]";
  return <span className={`rounded-sm border px-1.5 py-0.5 text-[10px] font-black ${classes}`}>{ui.label(statusLabel(status))}</span>;
}

function percentage(value: number, total: number): number { return total <= 0 ? 0 : Math.max(0, Math.min(100, Math.round((value / total) * 100))); }
function formatMinutes(minutes: number): string { if (minutes < 60) return `${minutes} Min.`; const hours = Math.floor(minutes / 60); const remainder = minutes % 60; return remainder ? `${hours}h ${remainder}m` : `${hours}h`; }
function formatCreatedAt(value: string, locale: string): string { const date = new Date(value); return Number.isNaN(date.getTime()) ? value : new Intl.DateTimeFormat(locale === "de" ? "de-DE" : "en-GB", { dateStyle: "medium", timeZone: "Europe/Berlin" }).format(date); }
function formatWeek(value: string): string { const date = new Date(value.replace(" ", "T")); return Number.isNaN(date.getTime()) ? value.slice(0, 10) : new Intl.DateTimeFormat("de-DE", { day: "2-digit", month: "2-digit", timeZone: "Europe/Berlin" }).format(date); }
function statusLabel(status: DashboardRecentTraining["status"]): string { return status === "draft" ? "Entwurf" : status === "ready" ? "Bereit" : status === "completed" ? "Abgeschlossen" : "Archiviert"; }
function sourceLabel(source: string): string { return source === "manual" ? "Lokal geplant" : source === "ai" ? "AI Builder" : source === "template" ? "Vorlage" : source; }
function audienceLabel(key: string): string { return key === "kids" ? "Kids" : key === "youth" ? "Youth" : key === "adults" ? "Erwachsene" : key === "mixed" ? "Gemischt" : key; }
function exerciseCategoryLabel(key: string): string {
  const labels: Readonly<Record<string, string>> = { "ocr-skill": "OCR-Technik", strength: "Kraft", endurance: "Ausdauer", mobility: "Mobility", coordination: "Koordination", running: "Laufen", warmup: "Warm-up", cooldown: "Cooldown", general: "Allgemein" };
  return labels[key] ?? key;
}
