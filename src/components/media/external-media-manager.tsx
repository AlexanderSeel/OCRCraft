"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { InputField } from "@/components/ui/form";
import { EditorActions, FieldGrid } from "@/components/ui/editor";
import { useState } from "react";
import { Dialog } from "@/components/ui/dialog";
import { ConfirmPopoverButton } from "@/components/ui/confirm-popover-form";
import { formControlClass, buttonClass } from "@/components/ui/form";

interface ExerciseOption {
  readonly id: string;
  readonly label: string;
  readonly category: string;
}

export interface ExternalMediaEditorValue {
  readonly id?: string;
  readonly exerciseId: string;
  readonly exerciseName: string;
  readonly mediaType: "image" | "video";
  readonly mediaUrl: string;
  readonly thumbnailUrl: string | null;
  readonly provider: string | null;
  readonly sourceReference: string | null;
  readonly licenseLabel: string | null;
  readonly attributionText: string | null;
  readonly usageNote: string | null;
  readonly rightsStatus: string;
  readonly consentRequired: boolean;
  readonly consentConfirmed: boolean;
}

export function ExternalMediaManager({
  saveAction,
  deleteAction,
  value,
}: {
  readonly saveAction: (formData: FormData) => Promise<void>;
  readonly deleteAction: (formData: FormData) => Promise<void>;
  readonly value?: ExternalMediaEditorValue;
}) {
  const ui = useScreenCopy();
  const [open, setOpen] = useState(false);
  const [exerciseId, setExerciseId] = useState(value?.exerciseId ?? "");
  const [exerciseName, setExerciseName] = useState(value?.exerciseName ?? "");
  const [query, setQuery] = useState("");
  const [results, setResults] = useState<readonly ExerciseOption[]>([]);
  const [searching, setSearching] = useState(false);
  const [mediaType, setMediaType] = useState<"image" | "video">(value?.mediaType ?? "image");

  async function searchExercises() {
    const trimmed = query.trim();
    if (trimmed.length < 2) return;
    setSearching(true);
    try {
      const response = await fetch("/api/search/autocomplete?q=" + encodeURIComponent(trimmed) + "&locale=de&limit=10");
      const payload = await response.json() as { readonly items?: readonly ExerciseOption[] };
      setResults(payload.items ?? []);
    } finally {
      setSearching(false);
    }
  }

  return (
    <>
      <button
        className={buttonClass("secondary", value ? "min-h-9 rounded-lg px-3 py-2 text-xs" : "px-4 py-2.5")}
        onClick={() => setOpen(true)}
        type="button"
      >
        {value ? ui.t("Medium bearbeiten") : ui.t("+ Externes Medium")}
      </button>
      {open ? (
        <Dialog
          eyebrow={ui.t("Medienkatalog")}
          onClose={() => setOpen(false)}
          title={value ? ui.t("Externes Medium bearbeiten") : ui.t("Externes Medium hinzufügen")}
        >
          <form action={saveAction} className="editor-stack">
            {value?.id ? <input name="assetId" type="hidden" value={value.id} /> : null}
            <input name="exerciseId" type="hidden" value={exerciseId} />

            {value ? (
              <div className="rounded-xl bg-[var(--surface-subtle)] p-3">
                <div className="text-xs font-bold uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Übung")}</div>
                <div className="mt-1 font-black">{exerciseName}</div>
              </div>
            ) : (
              <div className="grid gap-2">
                <label className="text-sm font-bold">
                  {ui.t("Übung suchen")}
                  <div className="mt-1 flex gap-2">
                    <input
                      className="ui-control min-w-0 flex-1"
                      onChange={(event) => setQuery(event.target.value)}
                      onKeyDown={(event) => {
                        if (event.key === "Enter") {
                          event.preventDefault();
                          void searchExercises();
                        }
                      }}
                      placeholder={ui.t("mindestens 2 Zeichen")}
                      value={query}
                    />
                    <button
                      className={buttonClass("secondary", "px-4")}
                      disabled={searching}
                      onClick={() => void searchExercises()}
                      type="button"
                    >
                      {searching ? ui.t("Suche …") : ui.t("Suchen")}
                    </button>
                  </div>
                </label>
                {results.length ? (
                  <div className="grid max-h-48 gap-1 overflow-y-auto rounded-xl border border-[var(--border)] p-2">
                    {results.map((item) => (
                      <button
                        className={buttonClass("ghost", "min-h-9 w-full justify-start px-3 py-2 text-left font-normal")}
                        key={item.id}
                        onClick={() => {
                          setExerciseId(item.id);
                          setExerciseName(item.label);
                          setResults([]);
                          setQuery(item.label);
                        }}
                        type="button"
                      >
                        <strong>{item.label}</strong>
                        <span className="ml-2 text-xs text-[var(--muted)]">{item.category}</span>
                      </button>
                    ))}
                  </div>
                ) : null}
                {exerciseId ? <p className="text-xs font-bold text-[var(--success)]">{ui.t("Ausgewählt:")} {exerciseName}</p> : null}
              </div>
            )}

            <FieldGrid>
              <label className="ui-field">
                {ui.t("Medientyp")}
                <select
                  className={formControlClass}
                  name="mediaType"
                  onChange={(event) => setMediaType(event.target.value as "image" | "video")}
                  value={mediaType}
                >
                  <option value="image">{ui.t("Bild / animiertes GIF")}</option>
                  <option value="video">Video</option>
                </select>
              </label>
              <InputField defaultValue={value?.provider ?? ""} label={ui.t("Provider / Quelle")} name="provider" placeholder={ui.t("z. B. Vereinsarchiv, YouTube, Dataset")} />
            </FieldGrid>

            <InputField defaultValue={value?.mediaUrl ?? ""} label={mediaType === "video" ? ui.t("Video-URL (HTTPS)") : ui.t("Bild-URL (HTTPS)")} name="mediaUrl" placeholder="https://…" required />
            <InputField defaultValue={value?.thumbnailUrl ?? ""} label={ui.t("Thumbnail-URL (optional)")} name="thumbnailUrl" placeholder="https://…" />
            <InputField defaultValue={value?.sourceReference ?? ""} label={ui.t("Quellen-/Nachweis-URL")} name="sourceReference" placeholder="https://…" required />

            <FieldGrid>
              <InputField defaultValue={value?.licenseLabel ?? ""} label={ui.t("Lizenz / Verwendungsrecht")} name="licenseLabel" placeholder={ui.t("z. B. CC BY 4.0, Vereinseigen")} required />
              <label className="ui-field">
                {ui.t("Rechteprüfung")}
                <select
                  className={formControlClass}
                  defaultValue={value?.rightsStatus ?? "unreviewed"}
                  name="rightsStatus"
                >
                  <option value="unreviewed">{ui.t("Noch zu prüfen")}</option>
                  <option value="approved">{ui.t("Geprüft / freigegeben")}</option>
                  <option value="restricted">{ui.t("Eingeschränkt / nicht verwenden")}</option>
                </select>
              </label>
            </FieldGrid>

            <InputField defaultValue={value?.attributionText ?? ""} label={ui.t("Attribution / Urheberhinweis")} name="attributionText" placeholder={ui.t("Name / Quelle / vorgeschriebener Hinweis")} />
            <label className="ui-field">
              {ui.t("Nutzungshinweis")}
              <textarea
                className="ui-control min-h-24"
                defaultValue={value?.usageNote ?? ""}
                name="usageNote"
                placeholder={ui.t("Interne Hinweise zur zulässigen Nutzung")}
              />
            </label>

            <fieldset className="ui-inset p-3">
              <legend className="px-1 text-sm font-black">{ui.t("Einwilligung")}</legend>
              <label className="flex items-center gap-2 text-sm font-bold">
                <input defaultChecked={value?.consentRequired ?? false} name="consentRequired" type="checkbox" />
                {ui.t("Personenbezogene Einwilligung erforderlich")}
              </label>
              <label className="mt-2 flex items-center gap-2 text-sm font-bold">
                <input defaultChecked={value?.consentConfirmed ?? false} name="consentConfirmed" type="checkbox" />
                {ui.t("Erforderliche Einwilligung liegt dokumentiert vor")}
              </label>
            </fieldset>

            <EditorActions secondary={value?.id && (
                <ConfirmPopoverButton action={deleteAction} confirmLabel={ui.t("Medium entfernen")} description={ui.t("Das externe Medium wird aus dem Katalog entfernt. Diese Aktion kann nicht über die Oberfläche rückgängig gemacht werden.")} name="assetId" title={ui.t("Externes Medium entfernen?")} triggerClassName={buttonClass("danger")} triggerLabel={ui.t("Medium entfernen")} value={value.id} />
              )}>
                <button className={buttonClass("secondary", "px-4")} onClick={() => setOpen(false)} type="button">{ui.t("Abbrechen")}</button>
                <button
                  className={buttonClass("primary", "px-4")}
                  disabled={!exerciseId}
                  type="submit"
                >
                  {ui.t("Speichern")}
                </button>
              </EditorActions>
          </form>
        </Dialog>
      ) : null}
    </>
  );
}
