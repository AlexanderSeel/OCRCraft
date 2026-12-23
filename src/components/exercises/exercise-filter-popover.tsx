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
  const [draft, setDraft] = useState(initial);
  const [open, setOpen] = useState(false);
  const close = useCallback(() => setOpen(false), []);
  const remove = (id: string) => setValues((current) => current.filter((value) => value !== id));
  // Dialog content renders in a portal. Keep the successful controls in the GET form.
  return <div className="filter-picker">
    <button aria-expanded={open} aria-haspopup="dialog" className={buttonClass("secondary")} onClick={() => { setDraft(values); setOpen(true); }} type="button">
      {title}{values.length ? " (" + values.length + ")" : ""}<span aria-hidden="true">⌄</span>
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
      <div className={name === "muscle" ? "min-w-0 pb-2" : "max-h-[60vh] overflow-y-auto pb-2"}>
        {name === "muscle" ? <MuscleMap compact mode="select" options={options}
          title={de ? "Muskel- & Körperregionen" : "Muscle and body regions"}
          value={draft.map((id) => ({ id }))} onChange={(selection) => setDraft(selection.map(({ id }) => id))} /> :
          <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
            {options.map(({ id, labelDe, labelEn }) => <label className="flex items-center gap-2 ui-tile p-3 text-sm" key={id}>
              <input checked={draft.includes(id)} onChange={(event) => setDraft(event.target.checked ? [...draft, id] : draft.filter(value => value !== id))}
                type="checkbox" value={id} />{(!de && labelEn) || labelDe}
            </label>)}
          </div>}
      </div>
      <div className="editor-actions">
        <button type="button" className={buttonClass("ghost")} onClick={name === "muscle" ? close : () => setDraft([])}>{name === "muscle" ? (de ? "Abbrechen" : "Cancel") : (de ? "Auswahl löschen" : "Clear selection")}</button>
        <button type="button" className={buttonClass("accent")} onClick={() => { setValues(draft); close(); }}>{de ? "Fertig" : "Done"} ({draft.length})</button>
      </div>
    </Dialog>}
  </div>;
}
