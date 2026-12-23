"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { CheckOption, EditorActions, EditorSection, FieldGrid } from "@/components/ui/editor";
import { WorkspacePanel } from "@/components/ui/workspace";
import { buttonClass, FormField, formControlClass } from "@/components/ui/form";
import type { AppUser } from "@/server/auth/identity-service";
import { PERMISSION_LEVELS, PERMISSION_RESOURCES } from "@/domain/auth/permissions";
import type { AccessRole } from "@/server/auth/permission-service";
import { ActionProgressButton } from "./action-progress-button";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";

type Action = (formData: FormData) => Promise<void>;
const resourceLabels: Record<(typeof PERMISSION_RESOURCES)[number], string> = { training: "Trainings", exercises: "Übungen", groups: "Gruppen", games: "Spiele", obstacles: "Hindernisse", media: "Medien", reports: "Berichte", administration: "Administration" };
const levelLabels: Record<(typeof PERMISSION_LEVELS)[number], string> = { read: "Lesen", write: "Schreiben", admin: "Admin" };

export function RolePermissionsPanel({ roles, users, assignments, createAction, updateAction, deleteAction, assignAction }: { readonly roles: readonly AccessRole[]; readonly users: readonly AppUser[]; readonly assignments: Readonly<Record<string, readonly string[]>>; readonly createAction: Action; readonly updateAction: Action; readonly deleteAction: Action; readonly assignAction: Action }) {
  const ui = useScreenCopy();
  return <div className="editor-stack">
    <WorkspacePanel title={ui.t("Rollen & Rechte")} icon="shield" description={ui.t("Zusätzliche Rollen ergänzen die festen Rechte von Trainern und Administratoren.")}>
      <div className="editor-stack">
        <RoleEditor save={createAction} />
        {roles.map(role => <RoleEditor key={role.id} role={role} save={updateAction} remove={deleteAction}/>)}
        {!roles.length && <p className="text-sm text-[var(--muted)]">{ui.t("Noch keine benutzerdefinierten Rollen.")}</p>}
      </div>
    </WorkspacePanel>
    <WorkspacePanel title={ui.t("Rollen zuweisen")} icon="team" description={ui.t("Die Rechte aller ausgewählten Rollen werden kombiniert.")}>
      {roles.length ? <div className="editor-stack">
        {users.map(user => <form action={assignAction} key={user.id} className="ui-inset editor-stack" aria-label={user.displayName}>
          <input name="userId" type="hidden" value={user.id} />
          <div className="wrap-anywhere"><strong>{user.displayName}</strong><p className="text-sm text-[var(--muted)]">{user.email}</p></div>
          <FieldGrid density="compact">
            {roles.map(role => <CheckOption key={role.id} defaultChecked={assignments[user.id]?.includes(role.id)}
              name="roleId" value={role.id}>{role.name}</CheckOption>)}
          </FieldGrid>
          <EditorActions><ActionProgressButton className={buttonClass("secondary")} pendingLabel={ui.t("Zuweisung …")}>{ui.t("Speichern")}</ActionProgressButton></EditorActions>
        </form>)}
      </div> : <p className="text-sm text-[var(--muted)]">{ui.t("Lege zuerst eine Rolle an.")}</p>}
    </WorkspacePanel>
  </div>;
}

function RoleEditor({ role, save, remove }: { role?: AccessRole; save: Action; remove?: Action }) {
  const ui = useScreenCopy();
  return <EditorSection icon={role ? "shield" : "add"} title={role ? role.name + " · " + (role.active ? ui.t("aktiv") : ui.t("inaktiv")) : ui.t("Rolle anlegen")}>
    <form action={save} className="editor-stack">
      {role && <input name="id" type="hidden" value={role.id}/>}
      <FieldGrid>
        {role ? <CheckOption defaultChecked={role.active} name="active">{ui.t("Aktiv ·")} {role.key}</CheckOption> :
          <FormField label={ui.t("Schlüssel")} required><input className={formControlClass} name="key" pattern="[a-z][a-z0-9_\-]{2,48}" required/></FormField>}
        <FormField label="Name" required><input className={formControlClass} defaultValue={role?.name} name="name" required/></FormField>
      </FieldGrid>
      <FormField label={ui.t("Beschreibung")}><textarea className={formControlClass} defaultValue={role?.description ?? ""} name="description"/></FormField>
      <fieldset className="editor-stack">
        <legend className="mb-2 text-sm font-bold">{ui.t("Bereichsrechte")}</legend>
        <div className="permission-grid" role="region" aria-label={ui.t("Berechtigungstabelle")}>
          {PERMISSION_RESOURCES.map(resource => <div key={resource}>
            <strong>{ui.label(resourceLabels[resource])}</strong>
            {PERMISSION_LEVELS.map(level => <CheckOption key={level}
              aria-label={ui.label(resourceLabels[resource]) + ": " + ui.label(levelLabels[level])}
              defaultChecked={role?.permissions.some(grant => grant.resource === resource && grant.level === level)}
              name="permission" value={resource + ":" + level}>{ui.label(levelLabels[level])}</CheckOption>)}
          </div>)}
        </div>
      </fieldset>
      <EditorActions secondary={role && remove && <ConfirmPopoverForm action={remove}
        description={ui.t("Die Rolle „") + role.name + ui.t("“ und ihre Rechtezuweisungen werden entfernt.")}
        title={ui.t("Rolle löschen?")} triggerLabel={ui.t("Rolle löschen")}><input name="id" type="hidden" value={role.id}/></ConfirmPopoverForm>}>
        <ActionProgressButton className={buttonClass("primary")} pendingLabel={ui.t("Rolle wird gespeichert …")}>
          {role ? ui.t("Änderungen speichern") : ui.t("Rolle anlegen")}
        </ActionProgressButton>
      </EditorActions>
    </form>
  </EditorSection>;
}
