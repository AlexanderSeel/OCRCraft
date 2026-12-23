import { getScreenCopy } from "@/i18n/server-copy";
import { SectionTitle } from "@/components/ui/workspace";
import { CatalogPagination, CatalogResultCount } from "@/components/catalog/catalog-controls";
import Link from "@/components/navigation/app-link";
import { routeMetadata } from "@/config/route-titles";
import { AppShell } from "@/components/app-shell";
import { SeedCompletenessReportView } from "@/components/admin/seed-completeness-report";
import { CatalogCoverageReportView } from "@/components/admin/catalog-coverage-report";
import { QualityAnalyticsReportView } from "@/components/admin/quality-analytics-report";
import { MuscleMapDebugSetting } from "@/components/admin/muscle-map-debug-setting";
import { DuplicateReviewPanel } from "@/components/admin/duplicate-review-panel";
import { ActionProgressButton } from "@/components/admin/action-progress-button";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { Card, CardHeader } from "@/components/ui/card";
import { CheckOption, EditorSection, FieldGrid } from "@/components/ui/editor";
import { FormField, buttonClass, formControlClass } from "@/components/ui/form";
import { AdminTabs, normalizeAdminTab } from "@/components/admin/admin-tabs";
import { AiProviderSettingsPanel } from "@/components/admin/ai-provider-settings-panel";
import { SearchProfileSettingsPanel } from "@/components/admin/search-profile-settings-panel";
import { getSeedCompletenessReport } from "@/server/exercises/seed-completeness-service";
import { getCatalogCoverageReport } from "@/server/exercises/catalog-coverage-service";
import { getQualityAnalyticsReport } from "@/server/quality/quality-analytics-service";
import { getSearchIndexStates } from "@/server/search/search-index-service";
import { listSearchProfiles } from "@/server/search/search-profile-repository";
import { listRecentAuditEvents } from "@/server/db/audit-service";
import { listDatabaseBackups } from "@/server/db/backup-service";
import { listAiProviderSettings } from "@/server/ai/ai-provider-settings-repository";
import { activateSearchProfileAction, cancelAppTaskAction, createDatabaseBackupAction, deleteAiProviderSettingsAction, deleteAppTaskAction, deleteFailedMediaJobAction, deleteSearchProfileAction, disconnectAiProviderOAuthAction, rebuildSearchIndexesAction, reseedDatabaseAction, resolveDuplicateExerciseAction, resolveDuplicateExercisesBulkAction, restoreDatabaseBackupAction, retryAppTaskAction, saveAiProviderSettingsAction, saveSearchProfileAction, scanDuplicateExercisesAction } from "./actions";
import { getDuplicateComparisonRecords, listDuplicateReviewTasks } from "@/server/exercises/duplicate-review-service";
import { getClubAccessCode, listAppUsers } from "@/server/auth/identity-service";
import { ThemeSwitcher } from "@/components/theme/theme-switcher";
import { createUserAction, loginAction, logoutAction, saveClubAccessCodeAction } from "./identity-actions";
import { IdentityManagementPanel } from "@/components/admin/identity-management-panel";
import { listAppTasks, listQueueIssues } from "@/server/queue/app-task-repository";
import { listAccessRoles, listUserRoleAssignments } from "@/server/auth/permission-service";
import { RolePermissionsPanel } from "@/components/admin/role-permissions-panel";
import { assignRoleAction, createRoleAction, deleteRoleAction, updateRoleAction } from "./role-actions";
import { getDictionaryCompletenessReport } from "@/i18n/dictionary-completeness";
import { TranslationCompletenessReport } from "@/components/admin/translation-completeness-report";
import { listExternalImportSources } from "@/server/exercises/import/external-import-source-repository";
import { saveExternalImportSourceAction, importExternalExercisesAction, previewExternalImportSourceAction, testExternalImportSourceAction } from "./actions";
export const dynamic = "force-dynamic";

interface AdminPageProps {
  readonly searchParams: Promise<{
    readonly reseeded?: string;
    readonly reseedError?: string;
    readonly tab?: string;
    readonly duplicates?: string;
    readonly reports?: string;
    readonly backup?: string;
    readonly backupError?: string;
    readonly rebuild?: string;
    readonly rebuildError?: string;
    readonly restored?: string;
    readonly restoreError?: string;
    readonly aiSaved?: string;
    readonly aiError?: string;
    readonly loginError?: string;
    readonly loggedIn?: string;
    readonly loggedOut?: string;
    readonly userError?: string;
    readonly userSaved?: string;
    readonly searchSaved?: string;
    readonly searchError?: string;
    readonly queueDeleted?: string;
    readonly queued?: string;
    readonly roleSaved?: string;
    readonly roleError?: string;
    readonly importSaved?: string;
    readonly importError?: string;
    readonly imported?: string;
    readonly skipped?: string;
    readonly importTest?: string;
    readonly provider?: string;
    readonly sample?: string;
    readonly available?: string;
    readonly preview?: string;
    readonly languages?: string;
    readonly media?: string;
    readonly samples?: string;
  }>;
}

export default async function AdminPage({ searchParams }: AdminPageProps) {
  const ui = await getScreenCopy();
  const params = await searchParams;
  const activeTab = normalizeAdminTab(params.tab);
  const reports = activeTab === "overview" && params.reports === "1";
  const [searchStates, seedCompleteness, catalogCoverage, qualityAnalytics, duplicates, auditEvents, backups, appUsers, aiProviders, appTasks, searchProfiles, queueIssues, accessRoles, roleAssignments, clubAccessCode, importSources, importCompleteness] = await Promise.all([
    activeTab === "database" ? getSearchIndexStates() : Promise.resolve([]),
    activeTab === "overview" ? getSeedCompletenessReport() : Promise.resolve(null),
    reports ? getCatalogCoverageReport() : Promise.resolve(null),
    reports ? getQualityAnalyticsReport() : Promise.resolve(null),
    activeTab === "quality" ? listDuplicateReviewTasks(Number(params.duplicates)) : null,
    activeTab === "database" ? listRecentAuditEvents() : Promise.resolve([]),
    activeTab === "database" ? listDatabaseBackups() : Promise.resolve([]),
    activeTab === "users" || activeTab === "roles" ? listAppUsers() : Promise.resolve([]),
    activeTab === "settings" ? listAiProviderSettings() : Promise.resolve([]),
    activeTab === "queue" ? listAppTasks() : Promise.resolve([]),
    activeTab === "settings" ? listSearchProfiles() : Promise.resolve([]),
    activeTab === "queue" ? listQueueIssues() : Promise.resolve([]),
    activeTab === "roles" ? listAccessRoles() : Promise.resolve([]),
    activeTab === "roles" ? listUserRoleAssignments() : Promise.resolve({}),
    activeTab === "users" ? getClubAccessCode() : Promise.resolve(null),
    activeTab === "imports" ? listExternalImportSources() : Promise.resolve([]),
    activeTab === "imports" ? getSeedCompletenessReport() : Promise.resolve(null),
  ]);
  const duplicateTasks = duplicates?.tasks ?? [];
  const comparisonRecords = await getDuplicateComparisonRecords(duplicateTasks.flatMap((task) => [task.leftExerciseId, task.rightExerciseId]));
  const { reseeded, reseedError, backup, backupError, rebuild, rebuildError, restored, restoreError, aiSaved, aiError, loginError, loggedIn, loggedOut, userError, userSaved, searchSaved, searchError, queueDeleted, roleSaved, roleError } = params;

  return (
    <AppShell
      title="Administration"
      actions={activeTab === "overview" && <Link className={buttonClass("secondary")} href={reports ? "/admin?tab=overview" : "/admin?tab=overview&reports=1"}>
        {reports ? ui.t("Berichte schließen") : ui.t("Katalog- und Qualitätsberichte")}
      </Link>}
    >
      <div className="admin-workspace">
        <AdminTabs active={activeTab} />
        <div className="min-w-0 space-y-4">
        {queueDeleted === "1" ? <Alert tone="success">{ui.t("Der fehlgeschlagene Medienjob wurde gelöscht.")}</Alert> : null}
        {queueDeleted === "0" ? <Alert tone="danger">{ui.t("Der Fehler konnte nicht gelöscht werden. Der Eintrag ist möglicherweise bereits entfernt oder noch nicht fehlgeschlagen.")}</Alert> : null}
        {params.queued === "duplicate" ? <Alert tone="success">{ui.t("Die Dublettenentscheidung wurde in die Aufgabenqueue gestellt.")}</Alert> : null}
        {params.importSaved ? <Alert tone="success">{ui.t("Importquelle gespeichert.")}</Alert> : null}
        {params.imported ? <Alert tone="success">{params.imported} {ui.t("Übung(en) importiert,")} {params.skipped ?? "0"} {ui.t("bereits vorhanden oder übersprungen.")}</Alert> : null}
        {params.importTest === "ok" ? <Alert tone="success">{ui.t("Verbindung zu")} {params.provider === "exercisedb" ? "ExerciseDB" : "hasaneyldrm"} {ui.t("erfolgreich. Beispiel:")} {params.sample} {ui.t("· Datensätze verfügbar in der Testantwort:")} {params.available}.</Alert> : null}
        {params.importTest === "error" ? <Alert tone="danger">{ui.t("Die Verbindung zu")} {params.provider === "exercisedb" ? "ExerciseDB" : "hasaneyldrm"} {ui.t("konnte nicht geprüft werden.")}</Alert> : null}
        {params.preview ? <Alert tone="success">{ui.t("Vorschau:")} {params.available} {ui.t("Datensatz/Datensätze, Sprachen:")} {params.languages || "keine erkannt"}{ui.t(", Medienreferenzen:")} {params.media ?? "0"}{ui.t(". Beispiele:")} {params.samples || "keine"}</Alert> : null}
        {params.importError ? <Alert tone="danger">{params.importError === "url" ? ui.t("Die Quelladresse muss eine HTTPS-Adresse sein.") : params.importError === "run" ? ui.t("Der Import konnte nicht ausgeführt werden. Prüfe Quelle, Zugriffsschlüssel und Serverprotokoll.") : ui.t("Die Importquelle konnte nicht gespeichert werden.")}</Alert> : null}
        {activeTab === "overview" && seedCompleteness ? <SeedCompletenessReportView report={seedCompleteness} /> : null}
        {activeTab === "overview" && catalogCoverage ? <CatalogCoverageReportView report={catalogCoverage} /> : null}
        {activeTab === "overview" && qualityAnalytics ? <QualityAnalyticsReportView report={qualityAnalytics} /> : null}
        {activeTab === "quality" ? <section className="ui-card ui-panel">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div><SectionTitle as="h2" icon="combine" title={ui.t("Doppelungen prüfen")}/><p className="mt-2 max-w-3xl text-sm leading-6 text-[var(--muted)]">{ui.t("Die Engine vergleicht normalisierte Namen, Aliase, Equipment, Körperregionen und externe IDs. Zusammenführen archiviert den überzähligen Datensatz und erhält die Trainingshistorie.")}</p></div>
            <form action={scanDuplicateExercisesAction}><ActionProgressButton className={buttonClass("primary", "px-4")} pendingLabel={ui.t("Vergleiche Namen, Aliase und Zuordnungen …")}>{ui.t("Jetzt prüfen")}</ActionProgressButton></form>
          </div>
          {duplicates && <CatalogResultCount label={ui.t("offene Treffer")} from={duplicates.offset + 1} to={duplicates.offset + duplicateTasks.length} total={duplicates.total} />}
          {duplicateTasks.length === 0 ? <EmptyState title={ui.t("Keine offenen Doppelungsaufgaben")}>{ui.t("Die Qualitätsprüfung ist aktuell ohne offene Treffer.")}</EmptyState> : <DuplicateReviewPanel key={duplicateTasks.map((task) => task.id).join(",")} page={duplicates?.page ?? 1} bulkAction={resolveDuplicateExercisesBulkAction} comparisonRecords={Object.fromEntries(comparisonRecords)} resolveAction={resolveDuplicateExerciseAction} tasks={duplicateTasks} />}
          {duplicates && <CatalogPagination label={ui.t("Doppelungen")} page={duplicates.page} totalPages={duplicates.pages} href={(page) => "/admin?tab=quality&duplicates=" + page} />}
          <TranslationCompletenessReport report={getDictionaryCompletenessReport()} />
        </section> : null}
        {activeTab === "queue" ? <section className="ui-card ui-panel">
          <div><SectionTitle as="h2" icon="clock" title={ui.t("Hintergrundaufgaben")}/><p className="mt-2 max-w-3xl text-sm leading-6 text-[var(--muted)]">{ui.t("Laufende Prüfungen und Wartungsaktionen blockieren die Oberfläche nicht. Fehlgeschlagene Aufgaben können erneut gestartet oder abgeschlossene Einträge gelöscht werden.")}</p></div>
          <div className="mt-5 grid gap-3">{appTasks.length === 0 && queueIssues.length === 0 ? <EmptyState title={ui.t("Noch keine Aufgaben vorhanden")}>{ui.t("Laufende und abgeschlossene Hintergrundaufgaben werden hier angezeigt.")}</EmptyState> : <>{appTasks.map((task) => <article className="ui-inset" key={task.id}><div className="flex flex-wrap items-start justify-between gap-3"><div><h3 className="font-black">{task.title}</h3><p className="mt-1 text-xs text-[var(--muted)]">{task.status} · {task.createdAt}</p></div><span className="rounded-full bg-[var(--surface)] px-2.5 py-1 text-xs font-black">{task.progress}%</span></div>{task.progressMessage ? <p className="mt-2 text-sm text-[var(--muted)]">{task.progressMessage}</p> : null}{task.errorMessage ? <p className="mt-2 rounded-lg border border-[var(--danger)] bg-[var(--danger-bg)] p-2 text-xs text-[var(--danger)]">{task.errorMessage}</p> : null}<div className="mt-3 flex flex-wrap gap-2">{task.status === "running" || task.status === "queued" ? <form action={cancelAppTaskAction}><input name="id" type="hidden" value={task.id} /><button className={buttonClass("danger", "px-3 py-1.5 text-xs")}>{ui.t("Abbrechen")}</button></form> : null}{task.status === "failed" || task.status === "cancelled" ? <form action={retryAppTaskAction}><input name="id" type="hidden" value={task.id} /><button className={buttonClass("secondary", "px-3 py-1.5 text-xs")}>{ui.t("Erneut starten")}</button></form> : null}{task.status === "succeeded" || task.status === "failed" || task.status === "cancelled" ? <form action={deleteAppTaskAction}><input name="id" type="hidden" value={task.id} /><button className={buttonClass("secondary", "px-3 py-1.5 text-xs")}>{ui.t("Löschen")}</button></form> : null}</div></article>)}{queueIssues.filter((issue) => issue.source === "media").map((issue) => <article className="rounded-xl border border-[var(--danger)] bg-[var(--surface-subtle)] p-4" key={`media-${issue.id}`}><div className="flex items-start justify-between gap-3"><div><h3 className="font-black">{issue.title}</h3><p className="mt-1 text-xs text-[var(--muted)]">{ui.t("KI-Bildjob ·")} {issue.status} · {issue.createdAt}</p></div><span className="text-xs font-black">{issue.progress}%</span></div>{issue.message ? <p className="mt-2 rounded-lg border border-[var(--danger)] bg-[var(--danger-bg)] p-2 text-xs text-[var(--danger)]">{issue.message}</p> : null}{issue.status === "media:failed" ? <form action={deleteFailedMediaJobAction} className="mt-3"><input name="id" type="hidden" value={issue.id} /><button className={buttonClass("danger", "px-3 py-1.5 text-xs")}>{ui.t("Fehler löschen")}</button></form> : null}</article>)}</>}</div>
        </section> : null}
        {activeTab === "imports" ? <ExternalImportPanel completeness={importCompleteness} sources={importSources} /> : null}
        {activeTab === "database" ? <section id="database-settings" className="ui-card ui-panel scroll-mt-24">
          <div className="max-w-3xl">
            <SectionTitle as="h2" icon="upload" title={ui.t("Daten sichern und wiederherstellen")}/>
            <p className="mt-2 text-sm leading-6 text-[var(--muted)]">
              {ui.t("Erstelle eine Sicherung vor dem Import oder dem Zurücksetzen. Beim Wiederherstellen wird der aktuelle Datenbestand ersetzt.")}
            </p>
          </div>

          {reseeded === "1" ? (
            <Alert tone="success">
              {ui.t("Die Datenbank wurde mit den aktuellen Initialdaten neu aufgebaut.")}
            </Alert>
          ) : null}
          {backup ? <Alert tone="success">{ui.t("Backup erstellt:")} {backup}</Alert> : null}
          {backupError ? <Alert tone="danger">{ui.t("Das Datenbank-Backup konnte nicht erstellt werden.")}</Alert> : null}
          {restored ? <Alert tone="success">{ui.t("Backup wiederhergestellt:")} {restored}{ui.t(". Vorher wurde automatisch ein Sicherheitsbackup erstellt.")}</Alert> : null}
          {restoreError ? <Alert tone="danger">{restoreError === "confirmation" ? ui.t("Zur Wiederherstellung muss der Dateiname exakt bestätigt werden.") : ui.t("Das Backup konnte nicht wiederhergestellt werden.")}</Alert> : null}
          <form action={createDatabaseBackupAction} className="mt-4">
            <ActionProgressButton className={buttonClass("secondary", "px-4")} pendingLabel={ui.t("Backup wird erstellt …")}>{ui.t("Datenbank sichern")}</ActionProgressButton>
          </form>
          <EditorSection icon="upload" title={ui.t("Portable Daten exportieren")} className="mt-4">
            <p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Exportiert nur die ausgewählten strukturierten Bereiche als versioniertes JSON. Binärmedien bleiben standardmäßig über Quellen- und Medienmetadaten referenziert.")}</p>
            <form action="/api/admin/export" className="mt-3 editor-stack" method="get" target="_blank">
              <FieldGrid density="compact">
              {[["exercises", ui.t("Übungen")], ["details", "Details"], ["mapping", "Mapping"], ["trainings", ui.t("Trainings")], ["groups", ui.t("Gruppen")], ["media", ui.t("Medien")], ["provenance", ui.t("Provenienz")]].map(([value, label]) => <CheckOption key={value} defaultChecked name="section" value={value}>{label}</CheckOption>)}
              </FieldGrid>
              <CheckOption name="includeBinary" value="1">{ui.t("Binärmedien einbetten (größerer Export)")}</CheckOption>
              <button className={buttonClass("secondary", "px-3 py-2 text-xs")} type="submit">{ui.t("JSON exportieren")}</button>
            </form>
          </EditorSection>
          <EditorSection icon="upload" title={ui.t("Portable Daten importieren")} className="mt-4">
            <p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Nur versionierte `ocrcraft-portable`-JSON-Dateien importieren. Der Schreibvorgang ist auf Super-Admins begrenzt und läuft transaktional.")}</p>
            <form action="/api/admin/import" className="mt-3 flex flex-wrap items-center gap-3" encType="multipart/form-data" method="post" target="_blank">
              <input accept="application/json,.json" aria-label={ui.t("JSON-Datei")} className="ui-control max-w-full text-xs" name="file" required type="file" />
              <button className={buttonClass("secondary", "px-3 py-2 text-xs")} type="submit">{ui.t("JSON importieren")}</button>
            </form>
          </EditorSection>
          <div className="mt-5 ui-inset">
            <div className="flex flex-wrap items-center justify-between gap-2"><h3 className="text-sm font-black">{ui.t("Vorhandene Backups")}</h3><span className="text-xs font-bold text-[var(--muted)]">{backups.length} vorhanden</span></div>
            {backups.length === 0 ? <p className="mt-2 text-sm text-[var(--muted)]">{ui.t("Noch kein Backup vorhanden.")}</p> : <ul className="mt-3 grid gap-2 text-xs text-[var(--muted)]">{backups.slice(0, 5).map((item) => <li className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-2" key={item.fileName}><span><span className="font-bold text-[var(--foreground)]">{item.fileName}</span><span className="ml-2">{formatBytes(item.bytes)} · {item.createdAt}</span></span><ConfirmPopoverForm action={restoreDatabaseBackupAction} description={ui.t("Das aktuelle Datenbankmodell wird durch den gewählten Backupstand ersetzt. Vorher wird ein Sicherheitsbackup angelegt.")} title={ui.t("Backup wiederherstellen?")} triggerLabel={ui.t("Wiederherstellen")}><input aria-label={`${item.fileName} bestätigen`} className="ui-control text-[10px]" name="confirmation" placeholder={ui.t("Dateiname bestätigen")} required /><input name="fileName" type="hidden" value={item.fileName} /></ConfirmPopoverForm></li>)}</ul>}
          </div>
          {reseedError ? (
            <Alert tone="danger">
              {reseedError === "confirmation"
                ? ui.t("Die Bestätigungsphrase stimmt nicht. Es wurden keine Daten geändert.")
                : ui.t("Die Datenbank konnte nicht neu aufgebaut werden. Die Transaktion wurde zurückgerollt.")}
            </Alert>
          ) : null}

          <div className="mt-4">
            <ConfirmPopoverForm action={reseedDatabaseAction} triggerLabel={ui.t("Datenbank zurücksetzen")}
              title={ui.t("Alle gespeicherten Daten löschen?")} confirmLabel={ui.t("Löschen und neu aufbauen")}
              description={ui.t("Trainings, Gruppen und eigene Übungen werden gelöscht. Auch Änderungen am Startkatalog gehen verloren. Diese Aktion lässt sich nicht rückgängig machen.")}>
              <FormField label={ui.t("Tippe OCRCRAFT ZURÜCKSETZEN zur Bestätigung.")} required>
                <input autoComplete="off" className={formControlClass} id="reseed-confirmation" name="confirmation"
                  pattern="OCRCRAFT ZURÜCKSETZEN" required title="OCRCRAFT ZURÜCKSETZEN" />
              </FormField>
            </ConfirmPopoverForm>
          </div>
        </section> : null}

        {activeTab === "users" ? (
          <>
            {loginError ? <Alert tone="danger">{ui.t("Anmeldung fehlgeschlagen. Prüfe E-Mail und Vereinszugangscode.")}</Alert> : null}
            {loggedIn || loggedOut ? <Alert tone="success">{loggedIn ? ui.t("Anmeldung erfolgreich.") : ui.t("Abmeldung erfolgreich.")}</Alert> : null}
            {userError ? <Alert tone="danger">{userError === "permission" ? ui.t("Keine Berechtigung. Benutzer, Rollen und Passwörter dürfen nur Super-Admins ändern.") : userError === "delete" ? ui.t("Benutzer konnte nicht gelöscht werden. Prüfe Verknüpfungen und Berechtigung.") : ui.t("Benutzeränderung nicht möglich. Prüfe Eingaben.")}</Alert> : null}
            {userSaved ? <Alert tone="success">{userSaved === "password" ? ui.t("Passwort wurde gesetzt.") : userSaved === "deleted" ? ui.t("Benutzer wurde gelöscht.") : ui.t("Benutzeränderung gespeichert.")}</Alert> : null}
            {userError === "access-code" ? <Alert tone="danger">{ui.t("Der Vereinscode konnte nicht gespeichert werden.")}</Alert> : null}
            <IdentityManagementPanel
              createAction={createUserAction}
              loginAction={loginAction}
              logoutAction={logoutAction}
              saveAccessCodeAction={saveClubAccessCodeAction}
              accessCodeConfigured={Boolean(clubAccessCode)}
              users={appUsers}
            />
          </>
        ) : null}

        {activeTab === "roles" ? (
          <>
            {roleError ? <Alert tone="danger">{ui.t("Rollenänderung nicht möglich. Prüfe Berechtigung und Eingaben.")}</Alert> : null}
            {roleSaved ? <Alert tone="success">{roleSaved === "deleted" ? ui.t("Rolle wurde gelöscht.") : roleSaved === "assigned" ? ui.t("Rollenzuweisung gespeichert.") : ui.t("Rolle wurde gespeichert.")}</Alert> : null}
            <RolePermissionsPanel assignAction={assignRoleAction} assignments={roleAssignments} createAction={createRoleAction} deleteAction={deleteRoleAction} roles={accessRoles} updateAction={updateRoleAction} users={appUsers} />
          </>
        ) : null}

        {activeTab === "settings" ? (
          <>
            <AiProviderSettingsPanel
              deleteAction={deleteAiProviderSettingsAction}
              disconnectOAuthAction={disconnectAiProviderOAuthAction}
              error={aiError}
              providers={aiProviders}
              saveAction={saveAiProviderSettingsAction}
              saved={aiSaved}
            />
            <SearchProfileSettingsPanel
              activateAction={activateSearchProfileAction}
              deleteAction={deleteSearchProfileAction}
              error={searchError}
              profiles={searchProfiles}
              saveAction={saveSearchProfileAction}
              saved={searchSaved}
            />
            <section className="ui-card ui-panel">
              <SectionTitle as="h2" icon="settings" title={ui.t("Darstellung und Diagnose")}/>
              <p className="mt-2 max-w-3xl text-sm leading-6 text-[var(--muted)]">{ui.t("Seitenspezifische Einstellungen bleiben hier gebündelt. Änderungen werden lokal für dieses Gerät gespeichert.")}</p>
              <div className="mt-5 grid gap-4 md:grid-cols-2">
                <div className="ui-inset">
                  <h3 className="text-sm font-black">{ui.t("Darstellung")}</h3>
                  <p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Wähle zwischen hellem, dunklem und automatisch vom Betriebssystem übernommenem Theme.")}</p>
                  <div className="mt-3"><ThemeSwitcher /></div>
                </div>
                <div className="ui-inset">
                  <h3 className="text-sm font-black">{ui.t("Diagnose")}</h3>
                  <p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Optionale Diagnosewerkzeuge bleiben deaktiviert, solange sie nicht ausdrücklich benötigt werden.")}</p>
                  <div className="mt-3"><MuscleMapDebugSetting /></div>
                </div>
              </div>
            </section>
          </>
        ) : null}

        {activeTab === "database" ? <section className="ui-card ui-panel">
          <div className="flex flex-col justify-between gap-2 sm:flex-row sm:items-start">
            <div>
              <SectionTitle as="h2" icon="filter" title={ui.t("Suchindex-Status")}/>
              <p className="mt-1 max-w-3xl text-sm leading-6 text-[var(--muted)]">
                {ui.t("Änderungen an Übungen aktualisieren die Suchdokumente sofort. Erstelle den Volltextindex danach neu.")}
              </p>
            </div>
            <span className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-3 py-1.5 text-xs font-bold">{ui.t("Read-only Admin")}</span>
          </div>

          <div className="mt-5 grid gap-3 md:grid-cols-2">
            {searchStates.map((state) => (
              <article className="ui-inset" key={state.locale}>
                <div className="flex items-center justify-between gap-3">
                  <div className="font-black">{state.locale === "de" ? "Deutsch" : "English"}</div>
                  <StatusBadge status={state.status} />
                </div>
                <dl className="mt-4 grid gap-3 text-sm sm:grid-cols-2">
                  <div><dt className="text-[var(--muted)]">{ui.t("Dokumente")}</dt><dd className="font-black">{state.indexedDocumentCount}</dd></div>
                  <div><dt className="text-[var(--muted)]">{ui.t("Letzter Rebuild")}</dt><dd className="font-semibold">{state.lastRebuiltAt ?? "noch nicht"}</dd></div>
                </dl>
                {state.lastError ? <p className="mt-3 text-sm font-semibold text-[var(--danger)]">{state.lastError}</p> : null}
              </article>
            ))}
          </div>
          {rebuild ? <Alert tone="success" className="mt-4">{ui.t("Die deutschen und englischen Suchindizes wurden neu aufgebaut.")}</Alert> : null}
          {rebuildError ? <Alert tone="danger" className="mt-4">{ui.t("Der Suchindex konnte nicht vollständig neu aufgebaut werden. Der betroffene Index bleibt als fehlerhaft markiert.")}</Alert> : null}
          <form action={rebuildSearchIndexesAction} className="mt-5">
            <ActionProgressButton className={buttonClass("primary", "px-4")} pendingLabel={ui.t("Deutscher und englischer Suchindex werden aufgebaut …")}>{ui.t("Beide Suchindizes aufbauen")}</ActionProgressButton>
          </form>
          <div className="mt-6 border-t border-[var(--border)] pt-5">
            <h3 className="text-sm font-black">{ui.t("Letzte Betriebsaktionen")}</h3>
            {auditEvents.length === 0 ? <p className="mt-2 text-sm text-[var(--muted)]">{ui.t("Noch keine protokollierten Aktionen.")}</p> : <ul className="mt-3 grid gap-2 text-xs text-[var(--muted)]">{auditEvents.slice(0, 10).map((event) => <li className="rounded-lg border border-[var(--border)] bg-[var(--surface-subtle)] px-3 py-2" key={event.id}><span className="font-black text-[var(--foreground)]">{event.action}</span> · {event.entityType} · {event.createdAt}</li>)}</ul>}
          </div>
        </section> : null}

        </div>
      </div>
    </AppShell>
  );
}

async function StatusBadge({ status }: { readonly status: string }) {
  const ui = await getScreenCopy();
  const label = status === "healthy" ? ui.t("Aktuell") : status === "dirty" ? ui.t("Rebuild nötig") : status;
  return <span className="rounded-full bg-[var(--surface)] px-2.5 py-1 text-xs font-black">{label}</span>;
}

async function ExternalImportPanel({ sources, completeness }: { readonly sources: readonly { provider: "exercisedb" | "hasaneyldrm"; baseUrl: string; enabled: boolean; hasApiKey: boolean; lastImportAt: string | null; lastImportResult: string | null; keyStorageAvailable: boolean }[]; readonly completeness: Awaited<ReturnType<typeof getSeedCompletenessReport>> | null }) {
  const ui = await getScreenCopy();
  const source = (provider: "exercisedb" | "hasaneyldrm") => sources.find((item) => item.provider === provider);
  return <section className="ui-card ui-panel" id="external-imports">
    <div className="max-w-4xl">
      <SectionTitle as="h2" icon="upload" title={ui.t("ExerciseDB und hasaneyldrm")}/>
      <p className="mt-2 text-sm leading-6 text-[var(--muted)]">
        {ui.t("Importiert strukturierte Übungsdaten serverseitig. ExerciseDB wird über AscendAPI/RapidAPI mit Zugriffsschlüssel angesprochen; hasaneyldrm wird als versionierter GitHub-JSON-Datensatz geladen. Importierte Datensätze bleiben zunächst prüfpflichtige externe Katalogeinträge.")}
      </p>
      <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
        {ui.t("Fehlende deutsche Texte werden im Import als Übersetzung erforderlich markiert und dürfen erst nach Trainerprüfung veröffentlicht werden. Für die dauerhafte Schlüsselablage muss")} <code>OCRCRAFT_AI_SECRET_KEY</code> gesetzt sein.
      </p>
    </div>
    <div className="mt-5 grid gap-4 xl:grid-cols-2">
      {(["exercisedb", "hasaneyldrm"] as const).map((provider) => {
        const item = source(provider);
        return <Card className="p-4" key={provider}>
          <CardHeader title={provider === "exercisedb" ? "ExerciseDB / AscendAPI" : ui.t("hasaneyldrm GitHub-Dataset")}>
            <span className="text-xs font-bold text-[var(--muted)]">{item?.hasApiKey ? ui.t("Schlüssel gespeichert") : provider === "exercisedb" ? ui.t("Schlüssel fehlt") : ui.t("kein Schlüssel erforderlich")}</span>
          </CardHeader>
          <form action={saveExternalImportSourceAction} className="mt-4 grid gap-3">
            <input name="provider" type="hidden" value={provider} />
            <label className="ui-field">{ui.t("Quelladresse")}<input className={`${formControlClass} font-normal`} defaultValue={item?.baseUrl} name="baseUrl" required /></label>
            <label className="ui-field">{provider === "exercisedb" ? ui.t("RapidAPI-Schlüssel") : ui.t("Optionaler Zugriffsschlüssel")}<input className={`${formControlClass} font-normal`} name="apiKey" placeholder={item?.hasApiKey ? ui.t("leer lassen, um den Schlüssel zu behalten") : ui.t("Zugriffsschlüssel")} type="password" /></label>
            <div className="flex flex-wrap items-center gap-3 text-xs font-bold"><label className="inline-flex items-center gap-2"><input defaultChecked={item?.enabled ?? true} name="enabled" type="checkbox" value="1" />{ui.t("Quelle aktiv")}</label>{item?.hasApiKey ? <label className="inline-flex items-center gap-2"><input name="clearApiKey" type="checkbox" value="1" />{ui.t("Schlüssel löschen")}</label> : null}</div>
            <button className={buttonClass("secondary", "px-3 py-2 text-xs")} type="submit">{ui.t("Quelle speichern")}</button>
          </form>
          <form action={testExternalImportSourceAction} className="mt-2">
            <input name="provider" type="hidden" value={provider} />
            <button className={buttonClass("secondary", "px-3 py-2 text-xs")} type="submit">{ui.t("Verbindung testen")}</button>
          </form>
          <form action={importExternalExercisesAction} className="mt-4 grid gap-2 border-t border-[var(--border)] pt-4 sm:grid-cols-[1fr_auto] sm:items-end">
            <input name="provider" type="hidden" value={provider} />
            <label className="ui-field">{ui.t("Maximale Datensätze")}<input className={`${formControlClass} text-sm`} defaultValue="25" max="200" min="1" name="limit" type="number" /></label>
            <label className="inline-flex items-center gap-2 text-xs font-bold sm:col-span-2"><input name="autoTranslate" type="checkbox" value="1" />{ui.t("Fehlende deutsche Texte automatisch übersetzen")}</label>
            <div className="flex flex-wrap gap-2 sm:col-span-2"><button className={buttonClass("secondary", "px-3 py-2 text-xs")} formAction={previewExternalImportSourceAction} type="submit">{ui.t("Vorschau laden")}</button><button className={buttonClass("primary", "px-3 py-2 text-xs")} type="submit">{ui.t("Import starten")}</button></div>
          </form>
          <p className="mt-3 text-xs text-[var(--muted)]">{item?.lastImportAt ? `Letzter Import: ${item.lastImportAt} · ${item.lastImportResult ?? ui.t("ohne Ergebnis")}` : ui.t("Noch kein Import ausgeführt.")}</p>
        </Card>;
      })}
    </div>
    {completeness ? <div className="mt-5 ui-inset">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div><h3 className="font-black">{ui.locale === "de" ? "Pflichtfelder im Katalog" : "Required catalog fields"}</h3><p className="mt-1 text-xs leading-5 text-[var(--muted)]">{ui.t("Der Katalog-Audit prüft auch importierte Übungen auf zweisprachige Pflichtfelder, Ausführung, Coaching, Körperregionen, Equipment und strukturierte Basisdaten.")}</p></div>
        <span className="rounded-full border border-[var(--border)] bg-[var(--surface)] px-3 py-1 text-xs font-black">{completeness.completeCatalogExercises} / {completeness.totalCatalogExercises} {ui.locale === "de" ? "mit allen Pflichtfeldern" : "with all required fields"}</span>
      </div>
      {completeness.incompleteCatalogExercises.length ? <div className="mt-3 grid gap-2 text-xs">{completeness.incompleteCatalogExercises.slice(0, 12).map((row) => <div className="flex flex-wrap justify-between gap-2 rounded-lg border border-[var(--border)] bg-[var(--surface)] px-3 py-2" key={row.exerciseId}><span className="font-black">{row.nameDe || row.nameEn}</span><span className="text-[var(--muted)]">{row.missingFields.join(", ")}</span></div>)}</div> : <p className="mt-3 text-xs font-bold text-[var(--success-foreground)]">{ui.t("Keine offenen Pflichtfeldlücken im vollständigen Katalog.")}</p>}
    </div> : null}
  </section>;
}

function formatBytes(bytes: number): string {
  if (bytes < 1024 * 1024) return `${Math.round(bytes / 1024)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export const metadata = routeMetadata("admin");
