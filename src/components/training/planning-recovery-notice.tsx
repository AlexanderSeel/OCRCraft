"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import { buttonClass } from "@/components/ui/form";

export function PlanningRecoveryNotice({ pending, status, restore, clear, testId, checking, retry, reviewError }: {
  readonly retry?: () => void;
  readonly checking: boolean;
  readonly reviewError: string | null;
  readonly pending: boolean;
  readonly status: "idle" | "saving" | "stored" | "restored" | "unavailable";
  readonly restore: () => void;
  readonly clear: () => void;
  readonly testId: string;
}) {
  const { dictionary } = useLocale();
  if (!pending && !checking && !reviewError && status === "idle") return null;
  if (status === "stored" && !pending && !checking && !reviewError && !retry) {
    return <div className="mb-2 flex flex-wrap items-center justify-between gap-2 rounded-md bg-[var(--surface-subtle)] px-3 text-xs" data-testid={testId}>
      <p role="status">{dictionary.recovery.stored}</p>
      <button type="button" className={buttonClass("ghost", "px-2 text-xs")} onClick={clear}>{dictionary.recovery.discard}</button>
    </div>;
  }
  return <div className="space-y-2 ui-tile p-3" data-testid={testId}>
    <p className="text-sm font-bold" role="status">{checking ? dictionary.recovery.checking : pending ? dictionary.recovery.found : dictionary.recovery[status === "idle" ? "stored" : status]}</p>
    {reviewError ? <p className="text-sm text-[var(--danger)]" role="alert">{reviewError}</p> : null}
    <p className="text-xs leading-5 text-[var(--muted)]">{dictionary.recovery.review}</p>
    <div className="flex flex-wrap gap-2">
      {retry ? <button className={buttonClass("secondary")} onClick={retry} type="button">{dictionary.recovery.retry}</button> : null}
      {pending ? <button className={buttonClass("secondary")} onClick={restore} type="button">{dictionary.recovery.restore}</button> : null}
      {pending || status === "stored" || status === "restored" ? <button className={buttonClass("ghost")} onClick={clear} type="button">{dictionary.recovery.discard}</button> : null}
    </div>
  </div>;
}
