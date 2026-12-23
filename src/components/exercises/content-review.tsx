"use client";

import { startTransition, useActionState, type FormEvent } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import { Alert } from "@/components/ui/feedback";
import { FormField, formControlClass, buttonClass } from "@/components/ui/form";
import { reviewScopes, reviewStatus, type ExerciseReview } from "@/domain/exercise/content-review";
import { submitContentReview } from "@/app/exercises/[id]/content-review-action";

export const reviewLabels = {
  de: {
    setup: "Freigabe gesperrt. Höhe, Spannweite, Freizone und bei Hangelgeräten die Reichweite vor Ort prüfen und unter Bearbeiten eintragen. Mindestalter bestätigen.",
    title: "Fachprüfung", pending: "Offen", approved: "Fachlich freigegeben", "needs-work": "Nacharbeit nötig",
    changed: "Inhalt geändert · erneut prüfen", previous: "Letzte Entscheidung", version: "Version",
    hint: "Die Entscheidung gilt für diese Fassung des Katalogtexts. Bilder, Videos und die konkrete Einheit werden separat geprüft.",
    policy: "Nacharbeit und Änderungen nach einer Prüfung sperren die Übung für neue Planungen. Outdoor 6+ benötigt vor dem ersten Einsatz eine Freigabe.",
    audience: "Alter, Voraussetzungen, Risiko und Aufsicht", coaching: "Anleitung, Bewegungsablauf und Ziele auf Deutsch und Englisch",
    logistics: "Material, Aufbau, Untergrund und Kapazität", variants: "Level, Alternativen und Outdoor-Einsatz",
    decision: "Entscheidung", reason: "Begründung", submit: "Prüfung dokumentieren", choose: "Bitte wählen",
    invalid: "Gib einen Grund und die geprüften Bereiche an. Eine Freigabe erfordert alle vier Bereiche.",
    stale: "Eintrag oder Prüfung wurde geändert. Lade die Seite neu und prüfe die aktuelle Fassung.",
    failed: "Prüfung konnte nicht gespeichert werden. Prüfe deine Berechtigung und versuche es erneut.",
    saved: "Prüfung dokumentiert.", busy: "Wird gespeichert …",
  },
  en: {
    setup: "Approval blocked. Check height, span, clearance and, for hanging obstacles, reach on site. Record them under Edit and confirm the minimum age.",
    title: "Content review", pending: "Pending", approved: "Content approved", "needs-work": "Needs work",
    changed: "Content changed · review again", previous: "Last decision", version: "Version",
    hint: "The decision covers this version of the catalog text. Images, videos and individual sessions require separate review.",
    policy: "Items marked for revision or edited after review are held from new plans. Outdoor 6+ requires approval before first use.",
    audience: "Age, prerequisites, risk and supervision", coaching: "Instructions, movement and goals in German and English",
    logistics: "Equipment, setup, surface and capacity", variants: "Levels, alternatives and outdoor use",
    decision: "Decision", reason: "Rationale", submit: "Record review", choose: "Choose an option",
    invalid: "Provide a reason and the areas checked. Approval requires all four areas.",
    stale: "The entry or review has changed. Reload and check the current version.",
    failed: "Could not save your review. Check your permissions and try again.",
    saved: "Review recorded.", busy: "Saving …",
  },
} as const;

export function ContentReview({ id, state }: { id: string; state: ExerciseReview }) {
  const { locale } = useLocale();
  const copy = reviewLabels[locale];
  const [result, action, pending] = useActionState(submitContentReview, "");
  const { latest } = state;
  function submit(event: FormEvent<HTMLFormElement>) {
    // React resets uncontrolled fields on any resolved form action, even validation errors.
    // Dispatch explicitly so only a new saved event remounts the form.
    event.preventDefault();
    if (pending) return;
    const values = new FormData(event.currentTarget);
    startTransition(() => action(values));
  }
  return <details id="content-review" className="rounded-xl border border-[var(--border)] bg-[var(--surface)] px-4 text-sm">
    <summary className="cursor-pointer py-4 font-black">{copy.title} · {copy[reviewStatus(state)]}</summary>
    {state.missingObstacleSetup && <Alert tone="warning">{copy.setup}</Alert>}
    <p>{copy.hint} {copy.policy}</p>
    <p className="mt-1 text-xs text-[var(--muted)]">{copy.version} {state.revision.slice(0, 12)}</p>
    {latest && <div className="my-3 space-y-1 break-words rounded-lg bg-[var(--surface-subtle)] p-3">
      <strong>{copy.previous} · {copy[latest.decision]}</strong>
      <p>{latest.reviewer} · {latest.createdAt.slice(0, 16)} · {copy.version} {latest.revision.slice(0, 12)}</p>
      <p>{latest.scopes.map((scope) => copy[scope]).join(" · ")}</p>
      <p>{latest.reason}</p>
    </div>}
    <form action={action} onSubmit={submit} key={state.lastEvent} className="my-4 space-y-3">
      <input type="hidden" name="exerciseId" value={id} />
      <input type="hidden" name="revision" value={state.revision} />
      <input type="hidden" name="lastEvent" value={state.lastEvent} />
      <fieldset disabled={pending} className="grid min-w-0 gap-3">
        <legend className="mb-2 font-bold">{copy.title}</legend>
        {reviewScopes.map((scope) => <label key={scope} className="flex items-start gap-2 py-1">
          <input type="checkbox" className="mt-1" name="scope" value={scope} />{copy[scope]}
        </label>)}
        <FormField label={copy.decision}>
          <select className={formControlClass} name="decision" required defaultValue="">
            <option value="" disabled>{copy.choose}</option>
            <option value="needs-work">{copy["needs-work"]}</option>
            <option value="approved" disabled={state.missingObstacleSetup}>{copy.approved}</option>
          </select>
        </FormField>
        <FormField label={copy.reason}>
          <textarea className={formControlClass + " min-h-24"} name="reason" maxLength={1000} required />
        </FormField>
        <button className={buttonClass("primary", "justify-self-start px-4")} type="submit">{pending ? copy.busy : copy.submit}</button>
      </fieldset>
    </form>
    {result && <div className="mb-4"><Alert tone={result === "saved" ? "success" : "danger"}>
      {result === "saved" ? copy.saved : result === "stale" ? copy.stale : result === "invalid" ? copy.invalid : copy.failed}
    </Alert></div>}
  </details>;
}
