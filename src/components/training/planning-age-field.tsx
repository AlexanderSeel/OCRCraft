"use client";

import { hasPlanningAge } from "./quick-create-draft-client";
import { Choice } from "@/components/ui/choice";
import { useLocale, useScreenCopy } from "@/components/i18n/locale-provider";
import { buttonClass, FormField, formControlClass } from "@/components/ui/form";
import { AUDIENCES, type Audience } from "@/domain/training/model";
import { planningAgeRanges } from "@/domain/training/planning-age";

const groupOptions = [
  ["kids", "Spielerisch, altersgerecht, klare Sicherheitsregeln"],
  ["youth", "Technik, Athletik und skalierbare Herausforderung"],
  ["adults", "Breitensport bis wettkampforientiert"],
  ["mixed", "Mehrere Altersgruppen und Leistungsstände"],
] as const;

function PlanningAudienceField({ audience, onChange }: {
  readonly audience: string;
  readonly onChange: (audience: Audience, ages: string) => void;
}) {
  const { dictionary } = useLocale();
  const copy = dictionary.planningAge;
  return <FormField label={copy.audience}>
    <select className={formControlClass} value={audience} onChange={(event) => {
      const next = AUDIENCES.find((id) => id === event.target.value);
      if (next) onChange(next, planningAgeRanges[next]);
    }}>
      {AUDIENCES.map((id) => <option key={id} value={id}>{copy[id]} · {planningAgeRanges[id]}</option>)}
    </select>
  </FormField>;
}

function MixedAgeOptions({ value, onChange }: {
  readonly value: string;
  readonly onChange: (value: string) => void;
}) {
  const { dictionary } = useLocale();
  const copy = dictionary.planningAge;
  return <div role="group" aria-label={copy.range} className="mt-2 grid gap-2 sm:flex sm:flex-wrap">
    {[[copy.all, planningAgeRanges.mixed], [copy.both, "6–14"], [copy.older, "9+"]].map(([label, ages]) => (
      <button key={ages} type="button" className={buttonClass(value === ages ? "accent" : "secondary", "px-2 text-xs whitespace-normal")}
        aria-label={label + " · " + ages} aria-pressed={value === ages} onClick={() => onChange(ages)}>
        <span>{label} · {ages}</span>
      </button>
    ))}
  </div>;
}

function PlanningAgeField({ value, onChange, rangeLabel = false }: {
  readonly value: string;
  readonly onChange: (value: string) => void;
  readonly rangeLabel?: boolean;
}) {
  const { dictionary } = useLocale();
  const copy = dictionary.planningAge;
  return (
    <FormField required error={hasPlanningAge(value) ? undefined : copy.hint} label={rangeLabel ? copy.range : copy.age}>
      <input className={formControlClass} maxLength={200} onChange={(event) => onChange(event.target.value)}
        required placeholder="8–16 / 16+" value={value} />
    </FormField>
  );
}

export function PlanningGroupFields({ audience, ageRange, onChange, guided = false }: {
  audience: string;
  ageRange: string;
  guided?: boolean;
  onChange: (audience: Audience, ages: string) => void;
}) {
  const ui = useScreenCopy();
  const { dictionary } = useLocale();
  const current = AUDIENCES.find(id => id === audience) ?? "mixed";
  const edit = (value: string) => onChange(current, value);
  return <div className="mt-4 space-y-3">
    {guided && <div className="audience-choices" role="group" aria-label={dictionary.planningAge.audience}>
      {groupOptions.map(([id, description]) => (
        <Choice key={id} selected={current === id} description={ui.label(description)}
          onSelect={() => { if (id !== current) onChange(id, planningAgeRanges[id]); }}>
          {dictionary.planningAge[id]} · {planningAgeRanges[id]}
        </Choice>
      ))}
    </div>}
    <div className="grid gap-3 sm:grid-cols-2">
      {!guided && <PlanningAudienceField audience={current} onChange={onChange} />}
      <PlanningAgeField rangeLabel={guided} value={ageRange} onChange={edit} />
      {current === "mixed" && <details className={guided ? "ui-disclosure self-end" : "ui-disclosure sm:col-span-2"}>
        <summary className="min-h-11 cursor-pointer py-3 text-sm font-bold">
          {ui.locale === "de" ? "Altersbereich auswählen" : "Choose an age range"}
        </summary>
        <MixedAgeOptions value={ageRange} onChange={edit} />
      </details>}
    </div>
  </div>;
}
