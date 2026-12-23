"use client";

import { useCallback, useState } from "react";
import { MuscleMap, type MuscleMapOption } from "@/components/body/muscle-map";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass } from "@/components/ui/form";
import { useLocale } from "@/components/i18n/locale-provider";

export function ExerciseFilterPopover({ title, name, options, initial }: {
  title: string;
  name: "muscle" | "facet";
  options: readonly MuscleMapOption[];
  initial: readonly string[];
}) {
  const de = useLocale().locale === "de";
  const [values, setValues] = useState(initial);
  const [open, setOpen] = useState(false);
  const close = useCallback(() => setOpen(false), []);
  const remove = (id: string) => setValues((current) => current.filter((value) => value !== id));
  // Dialog content renders in a portal. Keep the successful controls in the GET form.
  return <div className="filter-picker">
    <button aria-expanded={open} aria-haspopup="dialog" className={buttonClass("secondary")} onClick={() => setOpen(true)} type="button">
      {title}<span aria-hidden="true">⌄</span>
    </button>
    {values.map((id) => {
      const option = options.find((item) => item.id === id);
      const label = (!de && option?.labelEn) || option?.labelDe || id;
      return <span key={id}>
        <input type="hidden" name={name} value={id} />
        <button type="button" className={buttonClass("ghost")} onClick={() => remove(id)}
          aria-label={de ? label + " entfernen" : "Remove " + label}>{label} ×</button>
      </span>;
    })}
    {open && <Dialog onClose={close} title={title} size="wide" eyebrow={de ? "Übungsfilter" : "Exercise filters"}>
      <div className="max-h-[60vh] overflow-y-auto">
        {name === "muscle" ? <MuscleMap compact mode="select" options={options}
          title={de ? "Muskel- & Körperregionen" : "Muscle and body regions"}
          value={values.map((id) => ({ id }))} onChange={(selection) => setValues(selection.map(({ id }) => id))} /> :
          <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
            {options.map(({ id, labelDe, labelEn }) => <label className="flex items-center gap-2 ui-tile p-3 text-sm" key={id}>
              <input checked={values.includes(id)} onChange={(event) => event.target.checked ? setValues([...values, id]) : remove(id)}
                type="checkbox" value={id} />{(!de && labelEn) || labelDe}
            </label>)}
          </div>}
      </div>
      <div className="mt-4 flex flex-wrap justify-between gap-2">
        <button type="button" className={buttonClass("ghost")} onClick={() => setValues([])}>{de ? "Auswahl löschen" : "Clear selection"}</button>
        <button type="button" className={buttonClass("accent")} onClick={close}>{de ? "Fertig" : "Done"} ({values.length})</button>
      </div>
    </Dialog>}
  </div>;
}
