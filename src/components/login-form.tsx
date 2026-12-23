import { getScreenCopy } from "@/i18n/server-copy";
import { AuthPanel } from "@/components/auth-panel";
import { LoginFields } from "./login-fields";

export async function LoginForm(query: { error?: string; loggedOut?: string }) {
  const ui = await getScreenCopy();
  return (
    <AuthPanel
      title={ui.t("Anmelden")}
      description={ui.t("Melde dich mit deinem persönlichen Konto an.")}
      notice={query.loggedOut ? ui.t("Du wurdest abgemeldet.") : undefined}
    >
      <LoginFields initialError={Boolean(query.error)} />
    </AuthPanel>
  );
}
