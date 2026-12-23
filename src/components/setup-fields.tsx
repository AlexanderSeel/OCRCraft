"use client";

import Link from "next/link";
import { useActionState, useEffect, useRef, useState } from "react";
import { setupFirstSuperAdminAction } from "@/app/admin/identity-actions";
import type { SetupField } from "@/server/auth/setup-validation";
import type { ScreenMessage } from "@/i18n/screen-copy";
import { useScreenCopy } from "./i18n/locale-provider";
import { buttonClass, FormField, formControlClass, FormMessage } from "./ui/form";

const fields = [
  ["setupCode", "Einrichtungscode", "password", "one-time-code", "Der Einrichtungscode ist falsch. Kopiere den vollständigen Code und versuche es erneut."],
  ["firstName", "Vorname", "text", "given-name", "Gib einen Vornamen mit bis zu 80 Zeichen ein."],
  ["lastName", "Nachname", "text", "family-name", "Gib einen Nachnamen mit bis zu 80 Zeichen ein."],
  ["username", "Benutzername", "text", "username", "Verwende 3 bis 40 Zeichen aus A–Z, a–z, 0–9, Punkt, Unterstrich oder Bindestrich."],
  ["email", "E-Mail", "email", "email", "Gib eine gültige E-Mail-Adresse ein."],
  ["password", "Passwort", "password", "new-password", "Wähle ein Passwort mit 8 bis 200 Zeichen."],
  ["clubAccessCode", "Vereinscode", "password", "off", "Wähle einen Vereinscode mit 4 bis 200 Zeichen."],
] as const satisfies readonly (readonly [SetupField, ScreenMessage, string, string, ScreenMessage])[];

export function SetupFields({ source }: { source: "launchbay" | "operator" | null }) {
  const ui = useScreenCopy();
  const form = useRef<HTMLFormElement>(null);
  const [failure, action, pending] = useActionState(setupFirstSuperAdminAction, null);
  // Keep the draft in this mounted form only. The action returns field names, never values.
  const [draft, setDraft] = useState<Partial<Record<SetupField, string>>>({});
  const [edited, setEdited] = useState<SetupField[]>([]);
  useEffect(() => {
    if (failure) form.current?.querySelector<HTMLInputElement>('[aria-invalid="true"]')?.focus();
  }, [failure]);

  return (
    <form action={action} aria-busy={pending} ref={form} onSubmit={() => setEdited([])}
      className="mt-5 grid items-start gap-4 sm:grid-cols-2">
      {failure && "error" in failure && (
        <FormMessage className="sm:col-span-2" tone="danger">
          {failure.error === "complete" ? <>{ui.t("Die Einrichtung ist bereits abgeschlossen.")} <Link className="underline" href="/login">{ui.t("Anmelden")}</Link></>
            : ui.t("Die Einrichtung konnte nicht gespeichert werden. Versuche es gleich noch einmal.")}
        </FormMessage>
      )}
      {fields.map(([name, label, type, autoComplete, message]) => {
        const code = name === "setupCode";
        if (code && !source) return null;
        const invalid = failure && "fields" in failure && failure.fields.includes(name) && !edited.includes(name);
        return (
          <div className={code ? "min-w-0 sm:col-span-2" : "min-w-0"} key={name}>
            <FormField required label={ui.t(label)} error={invalid ? ui.t(message) : undefined}>
              <input aria-describedby={code ? "setup-help" : undefined} autoComplete={autoComplete}
                className={formControlClass + " font-normal"} required type={type} id={name} name={name}
                value={draft[name] ?? ""} readOnly={pending}
                onChange={({ currentTarget: { value } }) => {
                  setDraft(current => ({ ...current, [name]: value }));
                  if (invalid) setEdited(current => [...current, name]);
                }} />
            </FormField>
            {code && <p id="setup-help" className="mt-2 text-sm leading-5 text-[var(--muted)]">
              {source === "launchbay" ? <>
                {ui.t("Den vorgegebenen Code findest du auf dem Rechner der Erstinstallation in der lokalen Projektdatei")}{" "}
                <code className="break-all font-bold text-[var(--foreground)]">artifacts/launchbay/first-setup.txt</code>.{" "}
                {ui.t("Du hast keinen Zugriff auf die Datei? Frage die Person, die OCRCraft eingerichtet hat.")}
              </> : ui.t("Den vorgegebenen Code erhältst du von der Person, die OCRCraft bereitgestellt hat.")}
            </p>}
          </div>
        );
      })}
      <button className={buttonClass("primary", "w-full px-4 sm:col-span-2")} disabled={pending} type="submit">
        {pending ? ui.t("Einrichtung wird gespeichert …") : ui.t("Einrichtung abschließen")}
      </button>
    </form>
  );
}
