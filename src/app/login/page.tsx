import { getScreenCopy } from "@/i18n/server-copy";
import { AuthPanel } from "@/components/auth-panel";
import { routeMetadata } from "@/config/route-titles";
import { redirect } from "next/navigation";
import { hasAppUsers } from "@/server/auth/identity-service";
import { buttonClass, formControlClass } from "@/components/ui/form";
import { loginAction } from "../admin/identity-actions";

export const dynamic = "force-dynamic";

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; loggedOut?: string }>;
}) {
  const ui = await getScreenCopy();
  if (!(await hasAppUsers())) redirect("/setup");
  const query = await searchParams;
  return (
    <AuthPanel
      title={ui.t("Anmelden")}
      description={ui.t("Gib deine E-Mail oder deinen Benutzernamen ein. Wähle anschließend Passwort oder Vereinscode.")}
      error={query.error ? ui.t("Anmeldung fehlgeschlagen. Prüfe Zugangsdaten und Vereinscode.") : undefined}
      notice={query.loggedOut ? ui.t("Du wurdest abgemeldet.") : undefined}
    >
      <form action={loginAction} className="mt-5 grid gap-4">
        <label className="ui-field" htmlFor="identity">
          {ui.t("E-Mail oder Username")}
          <input
            autoComplete="username"
            className={`${formControlClass} font-normal`}
            id="identity"
            name="identity"
            required
          />
        </label>
        <label className="ui-field" htmlFor="password">
          {ui.t("Passwort")}
          <input
            autoComplete="current-password"
            className={`${formControlClass} font-normal`}
            id="password"
            minLength={8}
            name="password"
            type="password"
          />
        </label>
        <label className="ui-field" htmlFor="code">
          {ui.t("Vereinscode")}
          <span className="text-xs font-normal text-[var(--muted)]">
            {ui.t("Alternativ zum Passwort.")}
          </span>
          <input
            autoComplete="one-time-code"
            className={`${formControlClass} font-normal`}
            id="code"
            name="code"
            type="password"
          />
        </label>
        <button
          className={buttonClass("primary", "w-full px-4")}
          type="submit"
        >
          {ui.t("Anmelden")}
        </button>
      </form>
    </AuthPanel>
  );
}

export const metadata = routeMetadata("login");
