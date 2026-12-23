"use client";

import { createContext, useContext, useEffect, useState, type ReactNode } from "react";
import { useLocale } from "@/components/i18n/locale-provider";
import { Disclosure } from "@/components/ui/disclosure";
import { buttonClass } from "@/components/ui/form";

interface SourceOption {
  readonly id: string;
  readonly title: string;
  readonly totalDurationMinutes: number;
  readonly itemCount: number;
}

type State = "idle" | "loading" | "failed" | readonly SourceOption[];
const Sources = createContext<{ state: State; load: () => void } | null>(null);

export function BuilderSources({ children, initiallyOpen }: { readonly children: ReactNode; readonly initiallyOpen: boolean }) {
  const [state, setState] = useState<State>(initiallyOpen ? "loading" : "idle");
  useEffect(() => {
    if (state !== "loading") return;
    const controller = new AbortController();
    const { signal } = controller;
    void fetch("/api/training/sources", { signal }).then(async (response) => {
      if (!response.ok) throw new Error();
      const options: SourceOption[] = await response.json();
      if (!signal.aborted) setState(options);
    }).catch(() => { if (!signal.aborted) setState("failed"); });
    return () => controller.abort();
  }, [state]);
  function load() {
    setState((current) => current === "idle" || current === "failed" ? "loading" : current);
  }
  return <Sources.Provider value={{ state, load }}>{children}</Sources.Provider>;
}

export function SourceList({ summary, open, children }: {
  readonly summary: string;
  readonly open?: boolean;
  readonly children: (options: readonly SourceOption[]) => ReactNode;
}) {
  const context = useContext(Sources);
  const { dictionary } = useLocale();
  if (!context) throw new Error("Missing BuilderSources");
  const { state, load } = context;
  return (
    <Disclosure
      className="ui-tile"
      open={open}
      onOpen={load}
      summary={summary}
      summaryClassName="cursor-pointer font-bold"
    >
      {state === "failed" ? (
        <div className="mt-3 flex flex-wrap items-center gap-2">
          <span role="alert">{dictionary.builderEntry.loadError}</span>
          <button className={buttonClass("secondary")} type="button" onClick={load}>{dictionary.routeStates.retry}</button>
        </div>
      ) : typeof state === "string" ? (
        <p className="mt-3 text-sm" role="status">{dictionary.builderEntry.loading}</p>
      ) : state.length === 0 ? (
        <p className="mt-3 text-sm">{dictionary.builderEntry.empty}</p>
      ) : children(state)}
    </Disclosure>
  );
}
