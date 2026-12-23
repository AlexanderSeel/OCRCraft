"use client";

import Link from "@/components/navigation/app-link";
import { useLocale } from "@/components/i18n/locale-provider";
import { SourceList } from "./builder-sources";
import { buttonClass, formControlClass } from "@/components/ui/form";

export function BuilderSourcePicker({ source, unavailable, mode }: {
  readonly source?: string;
  readonly unavailable: boolean;
  readonly mode: "ai" | "local";
}) {
  const { dictionary } = useLocale();
  const text = dictionary.builderEntry;
  return (
    <div>
      <SourceList open={Boolean(source)} summary={text.source}>
        {(options) => (
          <>
            <form className="mt-3 grid gap-3 sm:grid-cols-[minmax(0,1fr)_auto] sm:items-end" method="get">
              <input name="planner" type="hidden" value="detailed" />
              <input name="mode" type="hidden" value={mode} />
              <label className="ui-field">
                {text.sourceLabel}
                <select className={formControlClass} defaultValue={source ?? ""} name="source">
                  <option value="">{text.newTraining}</option>
                  {options.map((option) => (
                    <option key={option.id} value={option.id}>
                      {option.title} · {option.totalDurationMinutes} {dictionary.trainingOverview.minutes} · {option.itemCount} {text.exercises}
                    </option>
                  ))}
                </select>
              </label>
              <button className={buttonClass("primary")} type="submit">{text.load}</button>
            </form>
            <p className="mt-3 text-sm leading-6 text-[var(--muted)]">{text.sourceHelp}</p>
          </>
        )}
      </SourceList>
      {source ? <Link className={buttonClass("secondary", "mt-2")} href={`/training/builder?planner=detailed&mode=${mode}`}>{text.reset}</Link> : null}
      {unavailable ? <p className="mt-2 text-sm font-bold text-[var(--danger)]" role="alert">{text.sourceUnavailable}</p> : null}
    </div>
  );
}
