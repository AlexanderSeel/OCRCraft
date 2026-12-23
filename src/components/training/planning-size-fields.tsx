"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import { FormField, formControlClass } from "@/components/ui/form";

export function validPlanningSize(participants: number, duration: number) {
  return Number.isInteger(participants) && participants >= 1 && participants <= 200
    && Number.isInteger(duration) && duration >= 30 && duration <= 180;
}

export function PlanningSizeFields({ participants, duration, onParticipants, onDuration, options }: {
  participants: number;
  duration: number;
  onParticipants: (value: number) => void;
  onDuration: (value: number) => void;
  options?: readonly number[];
}) {
  const { locale } = useLocale();
  const de = locale === "de";
  return <>
    <FormField label={de ? "Teilnehmer" : "Participants"}>
      <input className={formControlClass} min={1} max={200} required type="number" value={participants || ""}
        onChange={(event) => onParticipants(Number(event.target.value))} />
    </FormField>
    {options ? <FormField label={de ? "Dauer" : "Duration"}>
      <select className={formControlClass} value={duration} onChange={(event) => onDuration(Number(event.target.value))}>
        {options.map((minutes) => <option key={minutes} value={minutes}>{minutes} {de ? "Minuten" : "minutes"}</option>)}
      </select>
    </FormField> : <FormField label={de ? "Dauer (Min.)" : "Duration (min)"}>
      <input className={formControlClass} min={30} max={180} required type="number" value={duration || ""}
        onChange={(event) => onDuration(Number(event.target.value))} />
    </FormField>}
  </>;
}

export function PlanningCountField({ label, value, min, max, name, onChange }: {
  name?: string;
  label: string;
  value: number;
  min: number;
  max: number;
  onChange: (value: number) => void;
}) {
  return <FormField label={label}>
    <input className={formControlClass} max={max} min={min} name={name} type="number" value={value}
      onChange={(event) => onChange(Math.max(min, Math.min(max, Math.trunc(Number(event.target.value)) || min)))} />
  </FormField>;
}
