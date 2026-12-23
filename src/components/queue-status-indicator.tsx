"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import Link from "@/components/navigation/app-link";
import { useEffect, useState } from "react";
import { Dialog } from "@/components/ui/dialog";
import { Alert } from "@/components/ui/feedback";
import { buttonClass } from "@/components/ui/form";

interface Issue { id: string; title: string; status: string; progress: number; message: string | null; createdAt: string; source: "task" | "media"; }
interface Counts { queued: number; running: number; failed: number }

// Only counts live across page remounts in this tab. The dialog requests fresh details.
let recent: { actorId: string; counts: Counts; expires: number } | undefined;

export function QueueStatusIndicator({ actorId }: { actorId: string }) {
  const ui = useScreenCopy();
  const [summary, setSummary] = useState<Counts>({ queued: 0, running: 0, failed: 0 });
  const [issues, setIssues] = useState<Issue[]>();
  const [failed, setFailed] = useState(false);
  const [open, setOpen] = useState(false);
  function close() {
    setOpen(false);
    setIssues(undefined);
    setFailed(false);
  }
  useEffect(() => {
    let alive = true;
    const controller = new AbortController();
    let timer: number;
    let running = false;
    async function load() {
      if (!alive || running || document.hidden) return;
      running = true;
      let delay = 30000;
      try {
        const response = await fetch(open ? "/api/queue/status" : "/api/queue/status?summary=1", {
          cache: "no-store", signal: controller.signal,
        });
        if (!response.ok) throw new Error("Queue request failed");
        const value: Counts & { stale?: boolean; issues?: Issue[] } = await response.json();
        if (!alive) return;
        if (value.stale) throw new Error("Queue unavailable");
        const { queued, running: inProgress, failed } = value;
        const counts = { queued, running: inProgress, failed };
        setSummary(counts);
        if (open) {
          setIssues(value.issues ?? []);
          setFailed(false);
        }
        if (inProgress || queued) delay = 5000;
        recent = { actorId, counts, expires: Date.now() + delay };
      } catch {
        if (alive && open) setFailed(true);
      } finally {
        running = false;
        if (alive && !document.hidden) timer = window.setTimeout(load, delay);
      }
    }
    function resume() {
      window.clearTimeout(timer);
      if (!document.hidden) void load();
    }
    if (!open && recent?.actorId === actorId && recent.expires > Date.now()) {
      const { counts, expires } = recent;
      queueMicrotask(() => { if (alive) setSummary(counts); });
      timer = window.setTimeout(load, expires - Date.now());
    } else {
      timer = window.setTimeout(load, open ? 0 : 650);
    }
    document.addEventListener("visibilitychange", resume);
    return () => {
      alive = false;
      controller.abort();
      window.clearTimeout(timer);
      document.removeEventListener("visibilitychange", resume);
    };
  }, [actorId, open]);
  const active = summary.queued + summary.running;
  if (!open && !active && !summary.failed) return null;
  return <div className="relative">
    <button aria-expanded={open} aria-haspopup="dialog" aria-label={ui.t("Hintergrundaufgaben anzeigen")} className={buttonClass("secondary", "min-h-9 gap-2 px-3 text-xs shadow-sm")} onClick={() => setOpen((value) => !value)} type="button">
      <span aria-hidden="true" className={`size-2 rounded-full ${summary.failed ? "bg-[var(--danger)]" : "bg-[var(--accent)]"}`} />
      {active ? `${active} ${ui.t("aktiv")}` : `${summary.failed} ${ui.t("Fehler")}`}
    </button>
    {open ? <Dialog title={ui.t("Hintergrundaufgaben")} onClose={close}>
      <p className="text-sm text-[var(--muted)]">{summary.running} {ui.t("läuft ·")} {summary.queued} {ui.t("wartet")} · {summary.failed} {ui.t("Fehler")}</p>
      <div className="mt-3 grid max-h-[min(65vh,30rem)] gap-2 overflow-y-auto pr-1">
        {failed ? <Alert tone="danger">{ui.t("Aufgaben konnten nicht geladen werden.")}</Alert>
          : !issues ? <p role="status">{ui.t("Aufgaben werden geladen …")}</p>
          : !issues.length ? <p>{ui.t("Keine Detaildaten verfügbar.")}</p>
          : issues.map((issue) => <QueueIssue key={issue.source + issue.id} issue={issue} />)}
      </div>
      <Link className={buttonClass("secondary","mt-3")} href="/admin?tab=queue" onClick={close}>{ui.t("Queue öffnen")}</Link>
    </Dialog> : null}
  </div>;
}

function QueueIssue({ issue }: { issue: Issue }) {
  const ui = useScreenCopy();
  const status: Record<string, string> = {
    queued: ui.t("In Warteschlange"), running: ui.t("Läuft"), failed: ui.t("Fehlgeschlagen"),
    succeeded: ui.t("Abgeschlossen"), cancelled: ui.t("Abgebrochen"),
  };
  return <article className="ui-inset p-3">
    <div className="flex items-start justify-between gap-3">
      <h3 className="font-black">{issue.title}</h3>
      <span className="shrink-0 text-xs font-black">{issue.progress}%</span>
    </div>
    <dl className="mt-2 grid grid-cols-[auto_1fr] gap-x-2 gap-y-1 text-xs">
      <dt>{ui.t("Quelle")}</dt><dd>{issue.source === "media" ? ui.t("Medienjob") : ui.t("Systemaufgabe")}</dd>
      <dt>Status</dt><dd>{status[issue.status.replace(/^media:/, "")] ?? issue.status}</dd>
      <dt>{ui.t("Erstellt")}</dt><dd>{issue.createdAt}</dd>
    </dl>
    {issue.message && <Alert tone={issue.status.endsWith("failed") ? "danger" : "info"}>{issue.message}</Alert>}
  </article>;
}
