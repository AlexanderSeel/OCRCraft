import { getScreenCopy } from "@/i18n/server-copy";
import { Alert } from "@/components/ui/feedback";
import { SectionTitle } from "@/components/ui/workspace";
import { EditorSection } from "@/components/ui/editor";
import type { SearchProfile } from "@/server/search/search-profile-repository";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass } from "@/components/ui/form";

type FormAction = (formData: FormData) => Promise<void>;

interface SearchProfileSettingsPanelProps {
  readonly profiles: readonly SearchProfile[];
  readonly saveAction: FormAction;
  readonly activateAction: FormAction;
  readonly deleteAction: FormAction;
  readonly saved?: string;
  readonly error?: string;
}

const fields = [
  ["exact", "Exakter Name", "Exakte Übungsnamen."],
  ["prefix", "Namenspräfix", "Name beginnt mit Suchbegriff."],
  ["alias", "Aliase", "Trainerbegriffe und alternative Namen."],
  ["summary", "Kurzbeschreibung", "Zusammenfassung der Übung."],
  ["taxonomy", "Ziele & Taxonomie", "Kategorie, Trainingsziel, Tags und Bewegungsmuster."],
  ["bodyRegions", "Körperregionen", "Muskel- und Körperregionsbegriffe."],
  ["equipment", "Equipment", "Benötigtes Material."],
  ["instructions", "Instruktionen", "Ausführung, Coaching und Sicherheitsdetails im Volltext."],
] as const;

export async function SearchProfileSettingsPanel({
  profiles,
  saveAction,
  activateAction,
  deleteAction,
  saved,
  error,
}: SearchProfileSettingsPanelProps) {
  const ui = await getScreenCopy();
  return (
    <section id="search-profile-settings" className="scroll-mt-24 ui-card ui-panel">
      <SectionTitle icon="filter" title={ui.t("Suchprofile & Feldgewichte")}
        description={ui.t("Höhere Werte gewichten Treffer stärker. Bei 0 bleibt die normale Volltextsuche aktiv.")}
        actions={<strong className="text-sm">{profiles.find(profile => profile.isActive)?.name ?? ui.t("Ausgewogen")}</strong>} />

      {saved ? <Alert tone="success" className="mt-4">{ui.t("Suchprofil gespeichert.")}</Alert> : null}
      {error ? <Alert tone="danger" className="mt-4">{ui.t("Suchprofil konnte nicht geändert werden. Prüfe Name, Gewichte und Berechtigung.")}</Alert> : null}

      <div className="mt-5 grid gap-4">
        {profiles.map((profile) => (
          <EditorSection icon="settings" title={profile.name + (profile.isActive ? " " + ui.t("· Aktiv") : "")} key={profile.id}>
            <form action={saveAction}>
              <input name="id" type="hidden" value={profile.id} />
              <div className="flex flex-wrap items-center gap-3">
                <label className="min-w-0 flex-1 text-sm font-black">
                  {ui.t("Profilname")}
                  <input className="ui-control mt-1" defaultValue={profile.name} maxLength={80} name="name" required />
                </label>
                {profile.isActive ? <span className="rounded-full bg-[var(--accent-soft)] px-3 py-1 text-xs font-black">{ui.t("Aktiv")}</span> : null}
              </div>
              <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
                {fields.map(([name,label,description]) => (
                  <WeightField description={description} key={name} label={label} name={name} value={profile.weights[name]} />
                ))}
              </div>
              <div className="mt-4 flex flex-wrap justify-end gap-2">
                <button className={buttonClass("secondary", "min-h-10 px-3 text-xs")} type="submit">{ui.t("Änderungen speichern")}</button>
              </div>
            </form>
            {!profile.isActive ? (
              <div className="mt-3 flex flex-wrap justify-end gap-2 border-t border-[var(--border)] pt-3">
                <form action={activateAction}>
                  <input name="id" type="hidden" value={profile.id} />
                  <button className={buttonClass("primary", "min-h-10 px-3 text-xs")} type="submit">{ui.t("Profil aktivieren")}</button>
                </form>
                <ConfirmPopoverForm action={deleteAction} description={`Das Suchprofil „${profile.name}“ wird dauerhaft gelöscht.`} title={ui.t("Suchprofil löschen?")} triggerLabel={ui.t("Löschen")}><input name="id" type="hidden" value={profile.id} /></ConfirmPopoverForm>
              </div>
            ) : null}
          </EditorSection>
        ))}
      </div>

      <EditorSection icon="add" title={ui.t("Neues Suchprofil")} className="mt-4">
      <form action={saveAction}>
        <label className="mt-3 block text-sm font-bold">
          {ui.t("Profilname")}
          <input className="ui-control mt-1 max-w-md" maxLength={80} name="name" placeholder={ui.t("z. B. OCR-Technik")} required />
        </label>
        <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {fields.map(([name,label,description], index) => (
            <WeightField description={description} key={name} label={label} name={name} value={[100,75,50,20,25,25,20,10][index]} />
          ))}
        </div>
        <div className="mt-4 flex justify-end">
          <button className={buttonClass("secondary", "min-h-10 px-4 text-xs")} type="submit">{ui.t("Profil anlegen")}</button>
        </div>
      </form>
      </EditorSection>
    </section>
  );
}

function WeightField({
  name,
  label,
  description,
  value,
}: {
  readonly name: string;
  readonly label: string;
  readonly description: string;
  readonly value: number;
}) {
  return (
    <label className="ui-field">
      {label}
      <input className="ui-control" defaultValue={value} max={500} min={0} name={name} required type="number" />
      <span className="font-normal leading-4 text-[var(--muted)]">{description}</span>
    </label>
  );
}
