import { getScreenCopy } from "@/i18n/server-copy";
import { StepTrack } from "@/components/ui/workspace";
import { buttonClass } from "@/components/ui/form";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { ExerciseForm } from "@/components/exercises/exercise-form";
import { createExerciseAction } from "../actions";

export const dynamic = "force-dynamic";

export default async function NewExercisePage() {
  const ui = await getScreenCopy();
  return (
    <AppShell
      title={ui.t("Neue Übung")}
      subtitle={ui.t("Starte mit Name und Kategorie. Danach ergänzt du Ablauf, Material und Sicherheit.")}
      actions={<Link className={buttonClass("ghost")} href="/exercises">{ui.t("Abbrechen")}</Link>}
    >
      <div className="space-y-4">
        <StepTrack label={ui.t("Schritt 1 von 2")} current={1} steps={[ui.t("Grunddaten"), ui.t("Ablauf und Sicherheit")]} />
        <div data-tour="exercise-identity"><ExerciseForm action={createExerciseAction} submitLabel="Anlegen & vollständigen Editor öffnen" /></div>
      </div>
    </AppShell>
  );
}

export const metadata = routeMetadata("exerciseNew");
