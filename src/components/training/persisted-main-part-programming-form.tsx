"use client";

import { useState } from "react";
import { useScreenCopy } from "@/components/i18n/locale-provider";
import type { MainPartProgramming } from "@/domain/training/model";
import { ProgrammingFields } from "./main-part-programming-editor";
import { updateTrainingMainPartProgrammingAction } from "@/app/training/[id]/programming-action";
import { Disclosure } from "@/components/ui/disclosure";
import { buttonClass } from "@/components/ui/form";

interface PersistedMainPartProgrammingFormProps {
  readonly sessionId: string;
  readonly mainPartIndex: number;
  readonly title: string;
  readonly initialProgramming?: MainPartProgramming | null;
}

export function PersistedMainPartProgrammingForm({
  sessionId,
  mainPartIndex,
  title,
  initialProgramming,
}: PersistedMainPartProgrammingFormProps) {
  const ui = useScreenCopy();
  const [programming, setProgramming] = useState<MainPartProgramming>(initialProgramming ?? { mode: "standard" });

  const en = ui.locale === "en";
  return (
    <Disclosure
      className="rounded-xl border border-[var(--border)] bg-[var(--surface-subtle)]"
      summaryClassName="px-4 py-3 text-sm font-black"
      summary={`${en ? "Program " + title : title + " programmieren"}${programming.mode !== "standard" || programming.partnerMode ? ` · ${shortLabel(programming, en)}` : ""}`}
    >
      <form action={updateTrainingMainPartProgrammingAction} className="grid gap-3 border-t border-[var(--border)] p-4">
        <input name="sessionId" type="hidden" value={sessionId} />
        <input name="mainPartIndex" type="hidden" value={mainPartIndex} />
        <ProgrammingFields persisted value={programming} onChange={setProgramming} partnerWorkout={Boolean(programming.partnerMode)} />
        <div className="flex justify-end">
          <button className={buttonClass("primary", "px-4 text-xs")} type="submit">
            {ui.t("Hauptteil-Programmierung speichern")}
          </button>
        </div>
      </form>
    </Disclosure>
  );
}

function shortLabel(programming: MainPartProgramming, en: boolean): string {
  let base = "Standard";
  if (programming.mode === "interval") base = `${programming.rounds ? programming.rounds + " × " : ""}${programming.workSeconds ?? 0}/${programming.restSeconds ?? 0}s`;
  else if (programming.mode === "rounds") base = `${programming.rounds ?? 1} ${en ? "rounds" : "Runden"}`;
  else if (programming.mode === "ladder") base = `Ladder ${programming.ladderStart ?? 1}→${programming.ladderEnd ?? 1}`;
  else if (programming.mode === "reverse-ladder") base = `Reverse ${programming.ladderStart ?? 1}→${programming.ladderEnd ?? 1}`;
  else if (programming.mode === "pyramid") base = `${en ? "Pyramid to" : "Pyramide bis"} ${programming.ladderEnd ?? 1}`;
  else if (programming.mode === "chipper") base = `Chipper ${programming.chipperRepsPerExercise ?? 20} ${en ? "reps" : "Wdh."}`;
  else if (programming.mode === "every") {
    const trigger = en
      ? `Every ${programming.everyValue ?? 1} ${programming.everyUnit === "checkpoint" ? "checkpoint(s)" : programming.everyUnit === "minutes" ? "min" : "m"}`
      : programming.everyUnit === "checkpoint"
      ? `jeder ${programming.everyValue ?? 1}. Checkpoint`
      : `alle ${programming.everyValue ?? 1} ${programming.everyUnit === "minutes" ? "Min." : "m"}`;
    base = `${trigger} · ${programming.everyWorkSeconds ?? 40}/${programming.everyRestSeconds ?? 20}s`;
  }

  if (!programming.partnerMode) return base;
  const partner = programming.partnerMode === "synchronized"
    ? en ? "synchronised" : "synchron"
    : programming.partnerMode === "alternating"
      ? `${en ? "Switch" : "Wechsel"} ${programming.partnerSwitchSeconds ?? 30}s`
      : programming.partnerMode === "shared-target"
        ? en ? "shared target" : "gemeinsames Ziel"
        : "You-go-I-go";
  return `${base} · ${partner}`;
}
