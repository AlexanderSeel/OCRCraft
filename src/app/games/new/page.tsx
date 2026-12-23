import { getScreenCopy } from "@/i18n/server-copy";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { GameCreationForm } from "@/components/exercises/game-creation-form";
import { buttonClass } from "@/components/ui/form";
import { createExerciseAction } from "@/app/exercises/actions";

export default async function NewGamePage() {
  const ui = await getScreenCopy();
  return (
    <AppShell
      title={ui.t("Neues Spiel")}
      actions={<Link className={buttonClass("secondary", "px-4")} href="/games">{ui.t("Abbrechen")}</Link>}
    >
      <GameCreationForm action={createExerciseAction} />
    </AppShell>
  );
}

export const metadata = routeMetadata("gameNew");
