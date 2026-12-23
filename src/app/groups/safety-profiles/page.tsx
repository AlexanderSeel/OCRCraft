import { getScreenCopy } from "@/i18n/server-copy";
import { Metric } from "@/components/ui/card";
import { WorkspacePanel } from "@/components/ui/workspace";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import type { ReactNode } from "react";
import { AppShell } from "@/components/app-shell";
import { Disclosure } from "@/components/ui/disclosure";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { buttonClass, formControlClass } from "@/components/ui/form";
import {
  TRAINER_QUALIFICATION_LABELS,
  TRAINER_QUALIFICATION_LEVELS,
} from "@/domain/training/trainer-qualification";
import {
  listYouthSafetyProfiles,
  type YouthSafetyProfile,
} from "@/server/groups/youth-safety-profile-repository";
import {
  listTrainingObstacleOptions,
  type TrainingObstacleOption,
} from "@/server/training/training-draft-repository";
import {
  createYouthSafetyProfileAction,
  setYouthSafetyProfileArchivedAction,
  updateYouthSafetyProfileAction,
} from "./actions";

export const dynamic = "force-dynamic";

interface PageProps {
  readonly searchParams: Promise<{ archived?: string; saved?: string; error?: string }>;
}

export default async function SafetyProfilesPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const archived = params.archived === "1";
  const [allProfiles, obstacles] = await Promise.all([
    listYouthSafetyProfiles(archived),
    listTrainingObstacleOptions(ui.locale),
  ]);
  const profiles = archived ? allProfiles.filter((item) => item.archived) : allProfiles;

  return (
    <AppShell
      title={ui.t("Kids & Youth · Schutzprofile")}
      subtitle={ui.t("Wiederverwendbare Alters-, Risiko-, Impact-, Aufsichts- und Hindernisgrenzen für Vereinsgruppen.")}
      actions={
        <div className="flex flex-wrap gap-2">
          <Link className={buttonClass("secondary", "px-4")} href="/groups">
            {ui.t("Gruppen")}
          </Link>
          <Link className={buttonClass("secondary", "px-4")} href={archived ? "/groups/safety-profiles" : "/groups/safety-profiles?archived=1"}>
            {archived ? ui.t("Aktive Profile") : ui.t("Archiv")}
          </Link>
        </div>
      }
    >
      <div className="space-y-6">
        {params.saved ? <Message success>{ui.t("Schutzprofil wurde gespeichert.")}</Message> : null}
        {params.error ? (
          <Message>
            {params.error === "linked"
              ? ui.t("Das Profil kann nicht archiviert werden, solange es einer aktiven Gruppe zugeordnet ist.")
              : ui.t("Schutzprofil konnte nicht gespeichert werden. Prüfe Altersbereich und Hindernisauswahl.")}
          </Message>
        ) : null}

        {!archived ? (
          <Disclosure
            className="inline-tool"
            summary={ui.t("+ Neues Schutzprofil")}
            summaryClassName={buttonClass("primary")}
          >
            <form action={createYouthSafetyProfileAction} className="border-t border-[var(--border)] p-5">
              <ProfileFields obstacles={obstacles} />
              <div className="mt-4 flex justify-end">
                <button className={buttonClass("primary", "px-5")} type="submit">
                  {ui.t("Schutzprofil anlegen")}
                </button>
              </div>
            </form>
          </Disclosure>
        ) : null}

        <section className="profile-list">
          {profiles.map((profile) => (
            <WorkspacePanel icon="shield" key={profile.id} title={profile.name}
              description={profile.audience === "kids" ? ui.t("Kinder") : ui.t("Jugend")}
              actions={<span className="entry-state text-xs">{profile.archived ? ui.t("Archiviert") : ui.t("Aktiv")}</span>}>
              <dl className="profile-facts">
                <Metric label={ui.t("Alter")} value={`${profile.minAge}–${profile.maxAge}`} />
                <Metric label={ui.t("Max. Risiko")} value={ui.label(riskLabel(profile.maximumRiskLevel))} />
                <Metric label={ui.t("Max. Impact")} value={ui.label(impactLabel(profile.maximumImpactLevel))} />
                <Metric label={ui.t("Aufsicht")} value={ui.label(supervisionLabel(profile.supervisionRequirement))} />
                <Metric label={ui.t("Mindestqualifikation")} value={TRAINER_QUALIFICATION_LABELS[profile.minimumTrainerQualification]} />
              </dl>
              <div className="mt-3 rounded-xl bg-[var(--surface-subtle)] p-3 text-sm">
                <strong>{profile.restrictions.length} {ui.t("gesperrte Hindernisse")}</strong>
                {profile.restrictions.length ? (
                  <div className="mt-2 flex flex-wrap gap-1.5">
                    {profile.restrictions.map((item) => <span className="rounded-lg border border-[var(--border)] bg-[var(--surface)] px-2 py-1 text-xs font-bold" key={item.exerciseId}>{item.exerciseName}</span>)}
                  </div>
                ) : <p className="mt-1 text-xs text-[var(--muted)]">{ui.t("Keine zusätzlichen Hindernissperren.")}</p>}
              </div>
              {profile.notes ? <p className="mt-3 text-sm leading-6 text-[var(--muted)]">{profile.notes}</p> : null}

              <div className="mt-4 flex flex-wrap gap-2 border-t border-[var(--border)] pt-4">
                {!profile.archived ? (
                  <Disclosure className="inline-tool" summary={ui.t("Bearbeiten")} summaryClassName={buttonClass("accent")}>
                    <form action={updateYouthSafetyProfileAction} className="border-t border-[var(--border)] p-4">
                      <input name="id" type="hidden" value={profile.id} />
                      <ProfileFields obstacles={obstacles} profile={profile} />
                      <div className="mt-4 flex justify-end">
                        <button className={buttonClass("primary", "px-4 text-xs")} type="submit">{ui.t("Änderungen speichern")}</button>
                      </div>
                    </form>
                  </Disclosure>
                ) : null}
                <ConfirmPopoverForm action={setYouthSafetyProfileArchivedAction} description={profile.archived ? ui.t("Das Sicherheitsprofil wird wieder für die aktive Gruppenplanung verfügbar.") : ui.t("Das Sicherheitsprofil wird archiviert; bestehende Trainings bleiben erhalten.")} title={profile.archived ? ui.t("Sicherheitsprofil wiederherstellen?") : ui.t("Sicherheitsprofil archivieren?")} triggerClassName={buttonClass("secondary", "px-4")} triggerLabel={profile.archived ? ui.t("Wiederherstellen") : ui.t("Archivieren")}>
                  <input name="id" type="hidden" value={profile.id} />
                  <input name="archived" type="hidden" value={profile.archived ? "false" : "true"} />
                </ConfirmPopoverForm>
              </div>
            </WorkspacePanel>
          ))}
        </section>
      </div>
    </AppShell>
  );
}

async function ProfileFields({
  profile,
  obstacles,
}: {
  readonly profile?: YouthSafetyProfile;
  readonly obstacles: readonly TrainingObstacleOption[];
}) {
  const ui = await getScreenCopy();
  const restricted = new Set(profile?.restrictions.map((item) => item.exerciseId) ?? []);
  return (
    <>
      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
        <label className="ui-field md:col-span-2">
          Name
          <input className={`${formControlClass} font-normal`} defaultValue={profile?.name ?? ""} maxLength={120} name="name" required />
        </label>
        <label className="ui-field">
          {ui.t("Zielgruppe")}
          <select className={`${formControlClass} font-normal`} defaultValue={profile?.audience ?? "kids"} name="audience">
            <option value="kids">{ui.t("Kinder")}</option>
            <option value="youth">{ui.t("Jugend")}</option>
          </select>
        </label>
        <label className="ui-field">
          {ui.t("Aufsicht")}
          <select className={`${formControlClass} font-normal`} defaultValue={profile?.supervisionRequirement ?? "direct"} name="supervisionRequirement">
            <option value="normal">{ui.t("Normale Aufsicht")}</option>
            <option value="increased">{ui.t("Erhöhte Aufsicht")}</option>
            <option value="direct">{ui.t("Direkte Traineraufsicht")}</option>
          </select>
        </label>
        <label className="ui-field">
          {ui.t("Mindestqualifikation Trainer")}
          <select className={`${formControlClass} font-normal`} defaultValue={profile?.minimumTrainerQualification ?? "assistant"} name="minimumTrainerQualification">
            {TRAINER_QUALIFICATION_LEVELS.map((level) => <option key={level} value={level}>{TRAINER_QUALIFICATION_LABELS[level]}</option>)}
          </select>
        </label>
        <label className="ui-field">{ui.t("Mindestalter")}<input className={`${formControlClass} font-normal`} defaultValue={profile?.minAge ?? 7} max={17} min={3} name="minAge" type="number" /></label>
        <label className="ui-field">{ui.t("Höchstalter")}<input className={`${formControlClass} font-normal`} defaultValue={profile?.maxAge ?? 11} max={17} min={3} name="maxAge" type="number" /></label>
        <label className="ui-field">
          {ui.t("Maximales Risiko")}
          <select className={`${formControlClass} font-normal`} defaultValue={profile?.maximumRiskLevel ?? "medium"} name="maximumRiskLevel">
            <option value="low">{ui.t("Niedrig")}</option><option value="medium">{ui.t("Mittel")}</option><option value="high">{ui.t("Hoch")}</option>
          </select>
        </label>
        <label className="ui-field">
          {ui.t("Maximaler Impact")}
          <select className={`${formControlClass} font-normal`} defaultValue={profile?.maximumImpactLevel ?? "moderate"} name="maximumImpactLevel">
            <option value="low">{ui.t("Niedrig")}</option><option value="moderate">{ui.t("Moderat")}</option><option value="high">{ui.t("Hoch")}</option>
          </select>
        </label>
      </div>
      <label className="mt-4 grid gap-1.5 text-sm font-bold">
        {ui.t("Hinweise")}
        <textarea className={`${formControlClass} min-h-20 p-3 font-normal`} defaultValue={profile?.notes ?? ""} maxLength={1200} name="notes" />
      </label>
      <details className="mt-4 ui-inset" open={restricted.size > 0}>
        <summary className="cursor-pointer text-sm font-black">{ui.t("Gesperrte Hindernisse (")}{restricted.size})</summary>
        <p className="mt-2 text-xs leading-5 text-[var(--muted)]">{ui.t("Diese Hindernisse werden für Gruppen mit diesem Profil bereits vor lokaler oder AI-Planung aus dem Kandidatenpool entfernt.")}</p>
        <div className="mt-3 grid gap-2 sm:grid-cols-2 xl:grid-cols-3">
          {obstacles.map((obstacle) => (
            <label className="flex min-h-11 items-center gap-2 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 text-sm font-bold" key={obstacle.id}>
              <input defaultChecked={restricted.has(obstacle.id)} name="restrictedExerciseIds" type="checkbox" value={obstacle.id} />
              <span>{obstacle.name}</span>
            </label>
          ))}
        </div>
      </details>
    </>
  );
}

function Message({ children, success = false }: { readonly children: ReactNode; readonly success?: boolean }) {
  return <div className={success
    ? "rounded-xl border border-[var(--success-border)] bg-[var(--success-bg)] p-4 text-sm font-bold text-[var(--success-foreground)]"
    : "rounded-xl border border-[var(--danger)] bg-[var(--danger-bg)] p-4 text-sm font-bold text-[var(--danger)]"}>{children}</div>;
}
function riskLabel(value: string) { return value === "low" ? "Niedrig" : value === "medium" ? "Mittel" : "Hoch"; }
function impactLabel(value: string) { return value === "low" ? "Niedrig" : value === "moderate" ? "Moderat" : "Hoch"; }
function supervisionLabel(value: string) { return value === "direct" ? "Direkt" : value === "increased" ? "Erhöht" : "Normal"; }

export const metadata = routeMetadata("safetyProfiles");
