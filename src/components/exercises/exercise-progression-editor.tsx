import { getScreenCopy } from "@/i18n/server-copy";
import type { ExerciseProgressionRelation, ExerciseRelationOption } from "@/server/exercises/exercise-repository";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass, formControlClass } from "@/components/ui/form";

export async function ExerciseProgressionEditor({
  relations,
  options,
  addAction,
  deleteAction,
  disabled,
}: {
  readonly relations: readonly ExerciseProgressionRelation[];
  readonly options: readonly ExerciseRelationOption[];
  readonly addAction: (formData: FormData) => void | Promise<void>;
  readonly deleteAction: (formData: FormData) => void | Promise<void>;
  readonly disabled: boolean;
}) {
  const ui = await getScreenCopy();
  return (
    <div className="space-y-4">
      {relations.length ? <div className="grid gap-2 sm:grid-cols-2">
        {relations.map((relation) => (
          <div className="flex items-start justify-between gap-3 ui-inset p-3" key={relation.id}>
            <div><div className="text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{label(relation.type)}</div><div className="font-bold">{relation.exerciseName}</div>{relation.notesDe ? <p className="mt-1 text-sm text-[var(--muted)]">{relation.notesDe}</p> : null}</div>
            {!disabled ? <ConfirmPopoverForm action={deleteAction} description={`Die Verknüpfung „${relation.exerciseName}“ wird aus dieser Übung entfernt.`} title={ui.t("Verknüpfung entfernen?")} triggerLabel={ui.t("Entfernen")}><input name="relationId" type="hidden" value={relation.id} /></ConfirmPopoverForm> : null}
          </div>
        ))}
      </div> : <p className="text-sm text-[var(--muted)]">{ui.t("Noch keine verknüpften Varianten.")}</p>}
      <form action={addAction} className="grid gap-3 rounded-xl border border-dashed border-[var(--border)] p-3 sm:grid-cols-2">
        <label className="text-sm font-bold">{ui.t("Beziehung")}<select className={`${formControlClass} mt-1`} defaultValue="regression" disabled={disabled} name="type"><option value="regression">{ui.t("Regression / leichter")}</option><option value="progression">{ui.t("Progression / anspruchsvoller")}</option><option value="alternative">Alternative</option></select></label>
        <label className="text-sm font-bold">{ui.t("Übung")}<select className={`${formControlClass} mt-1`} defaultValue="" disabled={disabled} name="relatedExerciseId" required><option value="">{ui.t("Übung auswählen …")}</option>{options.map((option) => <option key={option.id} value={option.id}>{option.name}</option>)}</select></label>
        <label className="text-sm font-bold sm:col-span-2">{ui.t("Hinweis (DE)")}<input className={`${formControlClass} mt-1`} disabled={disabled} maxLength={500} name="notesDe" /></label>
        <label className="text-sm font-bold sm:col-span-2">{ui.t("Hinweis (EN)")}<input className={`${formControlClass} mt-1`} disabled={disabled} maxLength={500} name="notesEn" /></label>
        <button className={buttonClass("primary", "sm:col-span-2 sm:w-fit")} disabled={disabled || options.length === 0} type="submit">{ui.t("Beziehung speichern")}</button>
      </form>
    </div>
  );
}

function label(type: ExerciseProgressionRelation["type"]): string { return type === "regression" ? "Regression / leichter" : type === "progression" ? "Progression / anspruchsvoller" : "Alternative"; }
