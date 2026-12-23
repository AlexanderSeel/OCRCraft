"use client";

import { useScreenCopy } from "@/components/i18n/locale-provider";

import { EditorActions, FieldGrid } from "@/components/ui/editor";
import { useMemo, useState } from "react";
import Link from "@/components/navigation/app-link";
import type { AppUser, UserRole } from "@/server/auth/identity-service";
import {
  TRAINER_QUALIFICATION_LABELS,
  TRAINER_QUALIFICATION_LEVELS,
} from "@/domain/training/trainer-qualification";
import { SectionTitle } from "@/components/ui/workspace";
import { Disclosure } from "@/components/ui/disclosure";
import { ActionProgressButton } from "@/components/admin/action-progress-button";
import { IdentityLoginDialog } from "./identity-login-dialog";
import { ImageLightbox } from "../ui/image-lightbox";
import { buttonClass, formControlClass } from "../ui/form";

type Action = (formData: FormData) => Promise<void>;

export function IdentityManagementPanel({ users, createAction, loginAction, logoutAction, saveAccessCodeAction, accessCodeConfigured }: {
  readonly users: readonly AppUser[];
  readonly createAction: Action;
  readonly loginAction: Action;
  readonly logoutAction: Action;
  readonly saveAccessCodeAction: Action;
  readonly accessCodeConfigured: boolean;
}) {
  const ui = useScreenCopy();
  const [query, setQuery] = useState("");
  const filtered = useMemo(() => {
    const normalized = query.trim().toLocaleLowerCase();
    if (!normalized) return users;
    return users.filter((user) => [user.firstName, user.lastName, user.username, user.email, user.education, user.specialties].filter(Boolean).join(" ").toLocaleLowerCase().includes(normalized));
  }, [query, users]);

  return <section className="space-y-5">
    <div className="ui-card ui-panel">
      <SectionTitle title={ui.t("Benutzer & Profile")} icon="team" description={ui.t("Trainings zeigen die Trainerprofile in Kurzform.")} actions={
      <div className="flex items-center gap-2"><IdentityLoginDialog action={loginAction} /><form action={logoutAction}><button className={buttonClass("secondary", "min-h-10 px-3 text-xs")} type="submit">{ui.t("Abmelden")}</button></form></div>} />
    </div>
    <section className="ui-card ui-panel">
      <Disclosure className="ui-card catalog-tool mb-4" summary={accessCodeConfigured ? ui.t("Vereinscode ändern") : ui.t("Vereinscode festlegen")}>
        <p className="text-sm text-[var(--muted)]">{ui.t("Mitglieder können den Code anstelle ihres Passworts verwenden.")}</p>
        <form action={saveAccessCodeAction} className="mt-3 flex flex-wrap items-end gap-3"><label className="grid min-w-0 flex-auto gap-1 text-sm font-bold" htmlFor="admin-club-access-code">{ui.t("Neuer Vereinscode")}<input className={formControlClass} id="admin-club-access-code" minLength={4} name="clubAccessCode" required type="password" /></label><ActionProgressButton className="ui-button ui-primary" pendingLabel={ui.t("Vereinscode wird gespeichert …")}>{ui.t("Code speichern")}</ActionProgressButton></form>
      </Disclosure>
      <div className="flex flex-wrap items-center justify-between gap-3"><div><h3 className="text-lg font-black">{ui.t("Vereinsmitglieder")}</h3><p className="mt-1 text-sm text-[var(--muted)]">{filtered.length} von {users.length} {ui.t("Profilen")}</p></div><label className="ui-field">{ui.t("Filtern")}<input aria-label={ui.t("Benutzer filtern")} className="ui-control w-64 max-w-full" onChange={(event) => setQuery(event.target.value)} placeholder={ui.t("Vorname, Username, E-Mail …")} value={query} /></label></div>
      <Disclosure className="inline-tool mt-4" summary={ui.t("+ Neues Mitglied")} summaryClassName={buttonClass("primary")}>
      <form action={createAction} className="mt-4 editor-stack ui-inset">
        <FieldGrid>
        <label className="ui-field">{ui.t("Vorname")}<input className={formControlClass} name="firstName" required /></label>
        <label className="ui-field">{ui.t("Nachname")}<input className={formControlClass} name="lastName" required /></label>
        <label className="ui-field">Username<input className={formControlClass} name="username" pattern="[A-Za-z0-9._\-]{3,40}" required /></label>
        <label className="ui-field">{ui.t("E-Mail")}<input className={formControlClass} name="email" required type="email" /></label>
        <label className="ui-field">{ui.t("Startpasswort")}<input className={formControlClass} minLength={8} name="password" required type="password" /></label>
        <label className="ui-field">{ui.t("Qualifikation")}<select className={formControlClass} defaultValue="none" name="trainerQualificationLevel">{TRAINER_QUALIFICATION_LEVELS.map((level) => <option key={level} value={level}>{TRAINER_QUALIFICATION_LABELS[level]}</option>)}</select></label>
        <label className="ui-field">{ui.t("Rolle")}<select className={formControlClass} defaultValue="trainer" name="role"><option value="trainer">{ui.t("Trainer")}</option><option value="admin">Admin</option><option value="super_admin">{ui.t("Super-Admin")}</option></select></label>
        </FieldGrid>
        <EditorActions><ActionProgressButton className={buttonClass("primary")} pendingLabel={ui.t("Benutzer wird gespeichert …")}>{ui.t("Benutzer anlegen")}</ActionProgressButton></EditorActions>
      </form>
      </Disclosure>
      <div className="mt-5 grid gap-2">{filtered.map((user) => <article className="flex flex-wrap items-center gap-3 ui-inset p-3" key={user.id}>
        {user.profileImageDataUrl || user.profileImageUri ? <ImageLightbox alt={`Profilbild: ${user.displayName}`} className="size-12 shrink-0 rounded-full object-cover" containerClassName="relative size-12 shrink-0 overflow-hidden rounded-full" src={user.profileImageDataUrl ?? user.profileImageUri ?? ""} /> : <div aria-hidden="true" className="grid size-12 shrink-0 place-items-center rounded-full bg-[var(--surface-elevated)] text-sm font-black">{initials(user.displayName)}</div>}
        <div className="min-w-0 flex-1"><div className="font-black">{user.firstName} {user.lastName}</div><div className="truncate text-xs text-[var(--muted)]">@{user.username} · {user.email}{user.education ? ` · ${user.education}` : ""}{user.specialties ? ` · ${user.specialties}` : ""}</div></div>
        <span className="rounded-full border border-[var(--border)] px-2 py-1 text-[11px] font-black">{ui.label(roleLabel(user.role))} · {TRAINER_QUALIFICATION_LABELS[user.trainerQualificationLevel]} · {user.active ? ui.t("Aktiv") : ui.t("Inaktiv")}</span>
        <Link className={buttonClass("secondary")} href={`/admin/users/${user.id}/edit`}>{ui.t("Bearbeiten")}</Link>
      </article>)}</div>
      {filtered.length === 0 ? <p className="mt-4 rounded-xl border border-dashed border-[var(--border)] p-4 text-sm text-[var(--muted)]">{ui.t("Keine Profile gefunden.")}</p> : null}
    </section>
  </section>;
}

function initials(name: string): string { const parts = name.trim().split(/\s+/).filter(Boolean); return (parts.length > 1 ? `${parts[0][0]}${parts.at(-1)?.[0] ?? ""}` : parts[0]?.[0] ?? "?").toUpperCase(); }
function roleLabel(role: UserRole): string { return role === "super_admin" ? "Super-Admin" : role === "admin" ? "Admin" : "Trainer"; }
