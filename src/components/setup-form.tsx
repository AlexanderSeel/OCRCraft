import { getScreenCopy } from "@/i18n/server-copy";
import { setupCodeSource } from "@/server/auth/setup-code";
import { AuthPanel } from "./auth-panel";
import { SetupFields } from "./setup-fields";

export async function SetupForm() {
  const ui = await getScreenCopy();
  return (
    <AuthPanel wide title={ui.t("Super-Admin anlegen")}
      description={ui.t("Lege dein erstes Administratorkonto an. Passwort und Vereinscode wählst du selbst.")}>
      <SetupFields source={setupCodeSource()} />
    </AuthPanel>
  );
}
