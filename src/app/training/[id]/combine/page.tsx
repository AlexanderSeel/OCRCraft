import { getScreenCopy } from "@/i18n/server-copy";
import { SectionTitle } from "@/components/ui/workspace";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { notFound } from "next/navigation";
import { AppShell } from "@/components/app-shell";
import { buttonClass } from "@/components/ui/form";
import {
  getTrainingSessionById,
  listTrainingSessions,
} from "@/server/training/training-session-repository";
import { ReuseTraining } from "@/components/training/reuse-training";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly params: Promise<{ id: string }>;
  readonly searchParams: Promise<{ error?: string }>;
}

export default async function CombineTrainingPage({ params, searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const [{ id }, query] = await Promise.all([params, searchParams]);
  const [session, sessions] = await Promise.all([
    getTrainingSessionById(id),
    listTrainingSessions(false, 200),
  ]);
  if (!session) notFound();

  const candidates = sessions.filter((candidate) => candidate.id !== session.id);

  return (
    <AppShell
      title={ui.t("Trainings kombinieren")}
      subtitle={`„${session.title}“ mit einer zweiten gespeicherten Einheit zu einem neuen Entwurf zusammenführen.`}
      actions={
        <Link
          className={buttonClass("secondary", "px-4")}
          href={`/training/${session.id}`}
        >
          {ui.t("← Zurück zum Training")}
        </Link>
      }
    >
      <div className="mx-auto max-w-4xl space-y-5">
        <section className="grid gap-3 sm:grid-cols-3">
          <InfoCard label={ui.t("Basis")} value={session.title} />
          <InfoCard label={ui.t("Dauer")} value={`${session.totalDurationMinutes} Min.`} />
          <InfoCard label={ui.t("Übungen")} value={String(session.itemCount)} />
        </section>

        {query.error ? (
          <div className="rounded-xl border border-[var(--danger)] bg-[var(--danger-bg)] p-4 text-sm font-bold text-[var(--danger)]">
            {ui.t("Die Trainings konnten nicht kombiniert werden. Bitte Auswahl prüfen und erneut versuchen.")}
          </div>
        ) : null}

        <section className="ui-card ui-panel">
          <SectionTitle title={ui.t("Zweites Training auswählen")} icon="combine"/>
          <p className="mt-1 text-sm leading-6 text-[var(--muted)]">
            {ui.t("Wähle eine Einheit mit derselben Vereinsgruppe und Organisation. Prüfe den gemeinsamen Ablauf vor dem Speichern. Beide Originale bleiben erhalten.")}
          </p>

          {candidates.length > 0 ? (
            <ReuseTraining id={session.id} choices={candidates.map(({ id, title, totalDurationMinutes, itemCount }) => ({ id, title, totalDurationMinutes, itemCount }))} />
          ) : (
            <div className="mt-6 rounded-xl border border-dashed border-[var(--border)] p-6 text-center text-sm text-[var(--muted)]">
              {ui.t("Es gibt noch kein zweites aktives Training zum Kombinieren.")}
            </div>
          )}
        </section>
      </div>
    </AppShell>
  );
}

function InfoCard({ label, value }: { readonly label: string; readonly value: string }) {
  return (
    <div className="ui-card p-4">
      <div className="text-xs font-bold uppercase tracking-[0.12em] text-[var(--muted)]">{label}</div>
      <div className="mt-1 truncate font-black" title={value}>{value}</div>
    </div>
  );
}

export const metadata = routeMetadata("trainingCombine");
