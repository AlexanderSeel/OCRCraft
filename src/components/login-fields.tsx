"use client";

import { useActionState, useState } from "react";
import { loginAction } from "@/app/admin/identity-actions";
import { useScreenCopy } from "./i18n/locale-provider";
import { buttonClass, FormField, formControlClass, FormMessage } from "./ui/form";

export function LoginFields({ initialError = false }: { initialError?: boolean }) {
  const ui = useScreenCopy();
  const [identity, setIdentity] = useState("");
  const [club, setClub] = useState(false);
  const [edited, setEdited] = useState(false);
  const [failure, action, pending] = useActionState(loginAction, initialError ? "credentials" : null);
  const field = club ? "code" : "password";

  return (
    <form className="mt-5 grid gap-4" action={action} aria-busy={pending}
      onInput={() => setEdited(true)} onSubmit={() => setEdited(false)}>
      {failure && !edited && !pending && <FormMessage tone="danger">
        {failure === "unavailable"
          ? ui.t("Die Anmeldung ist gerade nicht möglich. Versuche es gleich noch einmal.")
          : club ? ui.t("Prüfe deine E-Mail oder deinen Benutzernamen und den Vereinscode.")
            : ui.t("Prüfe deine E-Mail oder deinen Benutzernamen und dein Passwort.")}
      </FormMessage>}
      <FormField required label={ui.t("E-Mail oder Benutzername")}>
        <input className={formControlClass + " font-normal"} autoComplete="username" autoCapitalize="none"
          id="identity" name="identity" required maxLength={254} readOnly={pending}
          value={identity} onChange={event => setIdentity(event.currentTarget.value)} />
      </FormField>
      <FormField required label={club ? ui.t("Vereinscode") : ui.t("Passwort")}>
        <input key={field} className={formControlClass + " font-normal"} type="password"
          autoComplete={club ? "one-time-code" : "current-password"} id={field} name={field}
          minLength={club ? 4 : 8} maxLength={200} required readOnly={pending} />
      </FormField>
      <button className={buttonClass("primary", "w-full px-4")} disabled={pending} type="submit">
        {pending ? ui.t("Anmeldung läuft …") : ui.t("Anmelden")}
      </button>
      <button className={buttonClass("ghost", "w-full text-sm")} disabled={pending} type="button"
        onClick={() => { setEdited(true); setClub(!club); }}>
        {club ? ui.t("Mit Passwort anmelden") : ui.t("Mit Vereinscode anmelden")}
      </button>
    </form>
  );
}
