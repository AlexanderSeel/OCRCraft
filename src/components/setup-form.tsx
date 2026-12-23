import { getScreenCopy } from "@/i18n/server-copy";
import { AuthPanel } from "@/components/auth-panel";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { setupFirstSuperAdminAction } from "@/app/admin/identity-actions";
import { needsSetupCode } from "@/server/auth/setup-code";

export async function SetupForm(query: { error?: string }) {
  const ui = await getScreenCopy();
  return (
    <AuthPanel wide
      title={ui.t("Super-Admin anlegen")}
      description={ui.t("Es existiert noch kein Benutzer. Lege jetzt das erste Super-Admin-Konto und den Vereinscode an. Danach ist die Anwendung nur noch nach Anmeldung erreichbar.")}
      error={query.error ? ui.t("Die Einrichtung konnte nicht gespeichert werden. Prüfe alle Felder.") : undefined}
    >
      <form
        action={setupFirstSuperAdminAction}
        className="mt-5 grid gap-4 sm:grid-cols-2"
      >
        {needsSetupCode() && (
          <label className="ui-field sm:col-span-2" htmlFor="setupCode">
            {ui.t("Einrichtungscode")}
            <input
              autoComplete="one-time-code"
              className={`${formControlClass} font-normal`}
              id="setupCode"
              name="setupCode"
              required
              type="password"
            />
          </label>
        )}
        <label className="ui-field" htmlFor="firstName">
          {ui.t("Vorname")}
          <input
            className={`${formControlClass} font-normal`}
            id="firstName"
            name="firstName"
            required
          />
        </label>
        <label className="ui-field" htmlFor="lastName">
          {ui.t("Nachname")}
          <input
            className={`${formControlClass} font-normal`}
            id="lastName"
            name="lastName"
            required
          />
        </label>
        <label className="ui-field" htmlFor="username">
          {ui.t("Benutzername")}
          <input
            className={`${formControlClass} font-normal`}
            id="username"
            name="username"
            pattern="[A-Za-z0-9._-]{3,40}"
            required
          />
        </label>
        <label className="ui-field" htmlFor="email">
          {ui.t("E-Mail")}
          <input
            className={`${formControlClass} font-normal`}
            id="email"
            name="email"
            required
            type="email"
          />
        </label>
        <label className="ui-field" htmlFor="password">
          {ui.t("Passwort")}
          <input
            className={`${formControlClass} font-normal`}
            id="password"
            minLength={8}
            name="password"
            required
            type="password"
          />
        </label>
        <label
          className="ui-field"
          htmlFor="clubAccessCode"
        >
          {ui.t("Vereinscode")}
          <input
            className={`${formControlClass} font-normal`}
            id="clubAccessCode"
            minLength={4}
            name="clubAccessCode"
            required
            type="password"
          />
        </label>
        <button
          className={buttonClass("primary", "w-full px-4 sm:col-span-2")}
          type="submit"
        >
          {ui.t("Einrichtung abschließen")}
        </button>
      </form>
    </AuthPanel>
  );
}
