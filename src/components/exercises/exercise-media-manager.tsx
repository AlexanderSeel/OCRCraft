"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { useState } from "react";
import { Dialog } from "@/components/ui/dialog";
import { ImageLightbox } from "@/components/ui/image-lightbox";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass } from "@/components/ui/form";
import type { ExerciseMediaChoice } from "@/server/media/media-catalog-repository";

interface ExerciseMediaManagerProps {
  readonly exerciseName: string;
  readonly choices: readonly ExerciseMediaChoice[];
  readonly selectAction: (formData: FormData) => Promise<void>;
  readonly deleteAction: (formData: FormData) => Promise<void>;
}

export function ExerciseMediaManager({ exerciseName, choices, selectAction, deleteAction }: ExerciseMediaManagerProps) {
  const ui = useScreenCopy();
  const [open, setOpen] = useState(false);

  if (choices.length < 2) return null;

  return (
    <>
      <button className={buttonClass("secondary", "min-h-10 px-4 text-sm")} onClick={() => setOpen(true)} type="button">
        {ui.t("Bilder verwalten (")}{choices.length})
      </button>
      {open ? (
        <Dialog eyebrow={ui.t("Medienauswahl")} onClose={() => setOpen(false)} size="wide" title={`${exerciseName}: Bilder verwalten`}>
          <p className="text-sm leading-6 text-[var(--muted)]">
            {ui.t("Wähle das Bild, das im Katalog und in Trainingsvorschauen zuerst erscheint. Nicht-primäre Bilder können hier dauerhaft entfernt werden.")}
          </p>
          <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {choices.map((choice) => (
              <article className={`overflow-hidden rounded-xl border ${choice.isPrimary ? "border-[var(--accent)]" : "border-[var(--border)]"}`} key={choice.id}>
                <div className="aspect-[4/3] bg-[var(--surface-elevated)]">
                  {choice.url ? <ImageLightbox alt={`${exerciseName} · Medienauswahl`} className="h-full w-full object-contain" containerClassName="relative h-full" src={choice.url} /> : <div className="grid h-full place-items-center p-3 text-center text-xs text-[var(--muted)]">{ui.t("Keine Vorschau")}</div>}
                </div>
                <div className="space-y-2 p-3">
                  <div className="flex flex-wrap items-center justify-between gap-2 text-xs font-bold">
                    <span>{choice.sourceType === "ai_generated" ? ui.t("KI") : choice.sourceType === "external_reference" ? ui.t("Extern") : ui.t("Verein")}</span>
                    {choice.isPrimary ? <span className="rounded-full bg-[var(--accent-soft)] px-2 py-1">{ui.t("Hauptbild")}</span> : null}
                  </div>
                  <div className="text-xs text-[var(--muted)]">{choice.reviewStatus} · {choice.generationStatus}</div>
                  <div className="flex flex-wrap gap-2">
                    <form action={selectAction}>
                      <input name="assetId" type="hidden" value={choice.id} />
                      <button className={buttonClass("secondary", "min-h-9 px-3 py-2 text-xs")} disabled={choice.isPrimary || choice.generationStatus !== "generated"} type="submit">
                        {choice.isPrimary ? ui.t("Hauptbild") : ui.t("Als Hauptbild setzen")}
                      </button>
                    </form>
                    {!choice.isPrimary ? (
                      <ConfirmPopoverForm action={deleteAction} description={ui.t("Das Bild wird aus der Übung entfernt. Das Hauptbild bleibt geschützt und kann nicht über diese Aktion gelöscht werden.")} title={ui.t("Zusätzliches Bild löschen?")} triggerLabel={ui.t("Löschen")}>
                        <input name="assetId" type="hidden" value={choice.id} />
                      </ConfirmPopoverForm>
                    ) : <span className="self-center text-xs text-[var(--muted)]">{ui.t("Hauptbild zuerst ersetzen")}</span>}
                  </div>
                </div>
              </article>
            ))}
          </div>
        </Dialog>
      ) : null}
    </>
  );
}
