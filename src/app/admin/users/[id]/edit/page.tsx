import { getScreenCopy } from "@/i18n/server-copy";
import { Alert } from "@/components/ui/feedback";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { ActionProgressButton } from "@/components/admin/action-progress-button";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { CheckOption, EditorActions, FieldGrid } from "@/components/ui/editor";
import { WorkspacePanel } from "@/components/ui/workspace";
import { buttonClass, formControlClass, FormField } from "@/components/ui/form";
import { TRAINER_QUALIFICATION_LABELS, TRAINER_QUALIFICATION_LEVELS } from "@/domain/training/trainer-qualification";
import { listAppUsers } from "@/server/auth/identity-service";
import { deleteUserAction, setUserPasswordAction, updateUserAction } from "../../../identity-actions";

export const dynamic = "force-dynamic";

type UserEditField = "email" | "role" | "username" | "firstName" | "lastName" | "education" | "trainerQualificationLevel" | "bio" | "specialties" | "profileImage" | "profileImageUri";
type FieldErrors = Partial<Record<UserEditField, string>>;

export default async function EditUserPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ error?: string; field?: string; saved?: string }> }) {
  const ui = await getScreenCopy();
  const [{ id }, query, users] = await Promise.all([params, searchParams, listAppUsers()]);
  const user = users.find((item) => item.id === id);
  if (!user) return <AppShell title={ui.t("Benutzer nicht gefunden")} subtitle={ui.t("Das Profil ist nicht mehr vorhanden.")}><Link className={buttonClass("secondary", "px-4")} href="/admin?tab=users">{ui.t("Zurück zu Benutzer & Profile")}</Link></AppShell>;

  const fieldErrors = getFieldErrors(query.error, query.field);
  const firstErrorField = Object.keys(fieldErrors)[0] as UserEditField | undefined;
  return <AppShell title={`Profil bearbeiten: ${user.firstName} ${user.lastName}`} subtitle={ui.t("Alle Identitäts- und Zugriffsänderungen werden serverseitig geprüft.")}>
    <div className="mx-auto max-w-3xl space-y-5">
      <Link className={buttonClass("secondary", "px-3 text-sm")} href="/admin?tab=users">{ui.t("← Benutzer & Profile")}</Link>
      {query.error ? <Alert tone="danger">{errorMessage(query.error, firstErrorField)}</Alert> : null}
      {query.saved ? <Alert tone="success">{query.saved === "password" ? ui.t("Passwort wurde gesetzt.") : ui.t("Profil wurde gespeichert.")}</Alert> : null}
      <form action={updateUserAction} className="editor-stack">
        <WorkspacePanel title={ui.t("Persönliche Daten")} icon="team"><FieldGrid>
        <input name="id" type="hidden" value={user.id} />
        <Field error={fieldErrors.firstName} label={ui.t("Vorname")} name="firstName" value={user.firstName} required />
        <Field error={fieldErrors.lastName} label={ui.t("Nachname")} name="lastName" value={user.lastName} required />
        <Field error={fieldErrors.username} hint={ui.t("3–40 Zeichen: Buchstaben, Zahlen, Punkt, Unterstrich oder Bindestrich.")} label="Username" name="username" value={user.username} required pattern="[A-Za-z0-9._\-]{3,40}" />
        <Field error={fieldErrors.email} label={ui.t("E-Mail")} name="email" value={user.email} required type="email" />
        </FieldGrid></WorkspacePanel>
        <WorkspacePanel title={ui.t("Rolle und Qualifikation")} icon="shield"><FieldGrid>
        <SelectField error={fieldErrors.role} label={ui.t("Rolle")} name="role" value={user.role} options={[["trainer", ui.t("Trainer")], ["admin", "Admin"], ["super_admin", ui.t("Super-Admin")]]} />
        <SelectField error={fieldErrors.trainerQualificationLevel} label={ui.t("Qualifikationslevel")} name="trainerQualificationLevel" value={user.trainerQualificationLevel} options={TRAINER_QUALIFICATION_LEVELS.map((level) => [level, TRAINER_QUALIFICATION_LABELS[level]] as const)} />
        <Field error={fieldErrors.education} label={ui.t("Ausbildung")} name="education" value={user.education ?? ""} />
        <Field error={fieldErrors.specialties} label={ui.t("Schwerpunkte")} name="specialties" value={user.specialties ?? ""} />
        </FieldGrid>
        <CheckOption defaultChecked={user.active} name="active">{ui.t("Benutzer aktiv")}</CheckOption>
        </WorkspacePanel>
        <WorkspacePanel title={ui.t("Trainerprofil")} icon="manual"><div className="editor-stack">
        <FormField label={ui.t("Kurzprofil")} error={fieldErrors.bio}><textarea className={formControlClass} name="bio" defaultValue={user.bio ?? ""}/></FormField>
        <FieldGrid>
        <FormField label={ui.t("Profilbild hochladen")} error={fieldErrors.profileImage} hint={ui.t("JPEG, PNG oder WebP, maximal 2 MB")}>
          <input accept="image/jpeg,image/png,image/webp" className={formControlClass} name="profileImage" type="file" />
        </FormField>
        <Field error={fieldErrors.profileImageUri} label={ui.t("Profilbild-URL")} name="profileImageUri" value={user.profileImageUri ?? ""} />

        </FieldGrid></div></WorkspacePanel>
        <EditorActions><ActionProgressButton className={buttonClass("primary")} pendingLabel={ui.t("Profil wird gespeichert …")}>{ui.t("Änderungen speichern")}</ActionProgressButton></EditorActions>
      </form>
      <WorkspacePanel icon="settings" title={ui.t("Zugang verwalten")}><form action={setUserPasswordAction} className="mt-3 flex flex-wrap items-end gap-3"><input name="id" type="hidden" value={user.id} /><label className="grid min-w-0 flex-1 gap-1 text-sm font-bold">{ui.t("Neues Passwort")}<input className={`${formControlClass} font-normal`} minLength={8} name="password" required type="password" /></label><ActionProgressButton className={buttonClass("secondary", "px-4")} pendingLabel={ui.t("Passwort wird gesetzt …")}>{ui.t("Passwort setzen")}</ActionProgressButton></form><div className="mt-5 border-t border-[var(--border)] pt-4"><ConfirmPopoverForm action={deleteUserAction} description={`Der Zugang „${user.displayName}“ wird dauerhaft gelöscht.`} title={ui.t("Benutzer löschen?")} triggerLabel={ui.t("Benutzer löschen")}><input name="id" type="hidden" value={user.id} /></ConfirmPopoverForm></div></WorkspacePanel>
    </div>
  </AppShell>;
}

function Field({ error, hint, label, name, value, required = false, pattern, type = "text" }: { error?: string; hint?: string; label: string; name: UserEditField; value: string; required?: boolean; pattern?: string; type?: string }) {
  return <FormField label={label} error={error} hint={hint} required={required}>
    <input className={formControlClass} defaultValue={value} id={"user-" + name} name={name} pattern={pattern} required={required} type={type}/>
  </FormField>;
}

function SelectField({ error, label, name, options, value }: { error?: string; label: string; name: UserEditField; options: readonly (readonly [string, string])[]; value: string }) {
  return <FormField label={label} error={error}>
    <select className={formControlClass} defaultValue={value} id={"user-" + name} name={name}>
      {options.map(([key, text]) => <option key={key} value={key}>{text}</option>)}
    </select>
  </FormField>;
}

function getFieldErrors(code?: string, field?: string): FieldErrors {
  if (code !== "invalid" || !isUserEditField(field)) return {};
  const messages: Record<UserEditField, string> = {
    email: "Bitte eine gültige E-Mail-Adresse eingeben.", role: "Bitte eine gültige Rolle auswählen.", username: "Username: 3–40 Zeichen aus Buchstaben, Zahlen, Punkt, Unterstrich oder Bindestrich.",
    firstName: "Bitte einen Vornamen eingeben.", lastName: "Bitte einen Nachnamen eingeben.", education: "Die Ausbildung darf höchstens 240 Zeichen enthalten.",
    trainerQualificationLevel: "Bitte ein gültiges Qualifikationslevel auswählen.", bio: "Das Kurzprofil darf höchstens 1.000 Zeichen enthalten.", specialties: "Die Schwerpunkte dürfen höchstens 500 Zeichen enthalten.",
    profileImage: "Bitte JPEG, PNG oder WebP bis maximal 2 MB auswählen.", profileImageUri: "Bitte eine gültige Profilbild-URL oder einen lokalen Pfad eingeben.",
  };
  return { [field]: messages[field] };
}

function isUserEditField(field?: string): field is UserEditField { return field !== undefined && ["email", "role", "username", "firstName", "lastName", "education", "trainerQualificationLevel", "bio", "specialties", "profileImage", "profileImageUri"].includes(field); }
function errorMessage(code: string, field?: UserEditField): string { if (code === "permission") return "Änderung nicht möglich: Bitte als aktiver Super-Admin anmelden. Benutzer, Rollen und Passwörter dürfen nur Super-Admins ändern."; if (code === "delete") return "Benutzer konnte nicht gelöscht werden. Prüfe Verknüpfungen und Berechtigung."; if (code === "invalid" && field) return "Bitte korrigiere das markierte Feld."; if (code === "invalid") return "Eingabe ungültig. Bitte prüfe die markierten Felder."; return "Die Änderung konnte nicht gespeichert werden."; }

export const metadata = routeMetadata("userEdit");
