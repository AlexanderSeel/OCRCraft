"use client";

import Link from "@/components/navigation/app-link";
import { useEffect, useRef } from "react";
import type { Audience, TrainingPhaseKind } from "@/domain/training/model";
import { useLocale } from "@/components/i18n/locale-provider";

interface PhaseOverview { readonly id: string; readonly kind: TrainingPhaseKind; readonly durationMinutes: number; }

export function TrainingSessionOverview({ sessionId, phases, targetMinutes, audience, minAge, maxAge }: {
  readonly sessionId: string;
  readonly phases: readonly PhaseOverview[];
  readonly targetMinutes: number;
  readonly audience?: Audience;
  readonly minAge?: number;
  readonly maxAge?: number;
}) {
  const { dictionary, locale } = useLocale();
  const copy = dictionary.trainingOverview;
  const ref = useRef<HTMLElement>(null);
  useEffect(() => {
    const panel = ref.current;
    const main = panel?.closest("main");
    const header = main?.parentElement?.querySelector<HTMLElement>(".app-header");
    if (!panel || !main || !header) return;
    const update = () => {
      main.style.setProperty("--training-header-height", `${header.getBoundingClientRect().height}px`);
      main.style.setProperty("--training-overview-height", `${panel.getBoundingClientRect().height}px`);
    };
    const observer = new ResizeObserver(update);
    observer.observe(header);
    observer.observe(panel);
    update();
    return () => {
      observer.disconnect();
      main.style.removeProperty("--training-header-height");
      main.style.removeProperty("--training-overview-height");
    };
  }, []);
  const plannedMinutes = phases.reduce((sum, phase) => sum + phase.durationMinutes, 0);
  const age = minAge != null && maxAge != null ? `${minAge}–${maxAge}` : minAge != null ? `${minAge}+` : maxAge != null ? `≤ ${maxAge}` : copy.unknown;

  return <section aria-label={copy.title} className="ui-card session-summary sticky top-[var(--training-header-height,0px)] z-10" data-testid="training-session-overview" ref={ref}>
    <div className="flex flex-wrap items-baseline justify-between gap-x-3 gap-y-1 text-sm">
      <h2 className="font-black">{copy.title}</h2>
      <Link className="inline-flex min-h-11 items-center font-bold underline underline-offset-4 md:hidden" href={"/training/" + sessionId + "/trainer"} target="_blank">
        {locale === "de" ? "Trainermodus" : "Coach view"}
      </Link>
      <p data-mismatch={plannedMinutes !== targetMinutes}><strong>{copy.planned}: {plannedMinutes} {copy.minutes}</strong> · {copy.target}: {targetMinutes} {copy.minutes}</p>
    </div>
    <p className="mt-1 text-xs text-[var(--muted)]">{copy.audience}: {audience ? copy[audience] : copy.unknown} · {copy.age}: {age}</p>
    <div aria-hidden="true" className="session-timeline">
      {phases.map(phase => <span key={phase.id} data-phase={phase.kind} style={{ flexGrow: phase.durationMinutes }} />)}
    </div>
    <nav aria-label={copy.title} className="phase-links">
      {phases.map((phase) => <a data-phase={phase.kind} className="phase-link" href={`#phase-${phase.id}`} key={phase.id}>
        <span className="font-bold">{copy[phase.kind]}</span><span className="font-semibold tabular-nums text-[var(--muted)]">{phase.durationMinutes} {copy.minutes}</span>
      </a>)}
    </nav>
  </section>;
}
