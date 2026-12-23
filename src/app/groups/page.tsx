import { getScreenCopy } from "@/i18n/server-copy";
import { Metric } from "@/components/ui/card";
import { CheckOption, EditorSection, FieldGrid } from "@/components/ui/editor";
import { CatalogFilterPanel, CatalogPageSize, CatalogSearch, CatalogSelect } from "@/components/catalog/catalog-filter-panel";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { GroupPlanningLink } from "@/components/training/group-planning-link";
import { AppShell } from "@/components/app-shell";
import { OverviewLayout, ResultToolbar } from "@/components/overview-layout";
import { CatalogPagination } from "@/components/catalog/catalog-controls";
import { CatalogSummaryStrip } from "@/components/catalog/catalog-workspace";
import { CLUB_RULE_PROFILES } from "@/domain/training/club-rules";
import {
  GROUP_PRESETS,
  getGroupPreset,
  type GroupPresetDefinition,
} from "@/domain/training/group-presets";
import type { TrainingFormat } from "@/domain/training/model";
import { Disclosure } from "@/components/ui/disclosure";
import { ConfirmPopoverForm } from "@/components/ui/confirm-popover-form";
import { Alert, EmptyState } from "@/components/ui/feedback";
import { CatalogCollection, CatalogEntry } from "@/components/catalog/catalog-entry";
import { buttonClass, formControlClass } from "@/components/ui/form";
import type { ClubGroup } from "@/server/groups/group-repository";
import { listClubGroupsPage } from "@/server/groups/group-repository";
import {
  listYouthSafetyProfiles,
  type YouthSafetyProfile,
} from "@/server/groups/youth-safety-profile-repository";
import {
  listTrainingEquipmentOptions,
  type TrainingEquipmentOption,
} from "@/server/training/training-draft-repository";
import {
  createClubGroupAction,
  setClubGroupArchivedAction,
  updateClubGroupAction,
} from "./actions";

export const dynamic = "force-dynamic";

const GROUP_FORMAT_OPTIONS: readonly (readonly [TrainingFormat, string])[] = [
  ["circuit", "Zirkel"],
  ["tabata", "Tabata"],
  ["amrap", "AMRAP"],
  ["emom", "EMOM"],
  ["rig-run", "Rig & Run"],
  ["run-exercise", "Run + Exercise"],
  ["technique", "Technik"],
  ["relay", "Team / Relay"],
  ["partner", "Partner Workout"],
];

interface PageProps {
  readonly searchParams: Promise<{ archived?: string; saved?: string; error?: string; preset?: string; q?: string; audience?: string; size?: string; page?: string }>;
}

export default async function GroupsPage({ searchParams }: PageProps) {
  const ui = await getScreenCopy();
  const query = await searchParams;
  const archivedView = query.archived === "1";
  const selectedPreset = archivedView ? undefined : getGroupPreset(query.preset);
  const searchQuery = query.q?.trim().toLocaleLowerCase("de-DE") ?? "";
  const audienceFilter = ["adults", "kids", "youth", "mixed"].includes(query.audience ?? "") ? query.audience ?? "" : "";
  const requestedSize = Number(query.size ?? 40);
  const pageSize = [20, 40, 80].includes(requestedSize) ? requestedSize : 40;
  const page = Math.max(1, Number(query.page ?? "1") || 1);
  const [groupPage, equipmentOptions, safetyProfiles] = await Promise.all([
    listClubGroupsPage({ includeArchived: archivedView, query: searchQuery, audience: audienceFilter, limit: pageSize, offset: (page - 1) * pageSize }),
    listTrainingEquipmentOptions(ui.locale),
    listYouthSafetyProfiles(false),
  ]);
  const groups = groupPage.items;

  return (
    <AppShell
      title={archivedView ? ui.t("Gruppen · Archiv") : ui.t("Gruppen")}
      actions={
        <div className="flex flex-wrap gap-2">
          <Link
            className={buttonClass("secondary", "px-4")}
            data-tour="group-safety-rule"
            href="/groups/safety-profiles"
          >
            {ui.t("Kids/Youth-Schutzprofile")}
          </Link>
          <Link
            className={buttonClass("secondary", "px-4")}
            href={archivedView ? "/groups" : "/groups?archived=1"}
          >
            {archivedView ? ui.t("Aktive Gruppen") : ui.t("Archiv")}
          </Link>
        </div>
      }
    >
      <OverviewLayout storageKey="ocrcraft-groups-view"><div className="space-y-6">
        {query.saved ? (
          <Alert tone="success">
            {ui.label(savedMessage(query.saved))}
          </Alert>
        ) : null}
        {query.error ? (
          <Alert tone="danger">
            {ui.t("Gruppe konnte nicht gespeichert werden. Bitte Eingaben und Altersbereich prüfen.")}
          </Alert>
        ) : null}

        <div className="catalog-workspace" data-tour="group-filters">
        <CatalogFilterPanel activeFilterCount={[searchQuery, audienceFilter].filter(Boolean).length} hasFilters={Boolean(searchQuery || audienceFilter || query.size)} resetHref={archivedView ? "/groups?archived=1" : "/groups"} title={ui.t("Gruppenfilter")}>
            <input name="archived" type="hidden" value={archivedView ? "1" : "0"} />
            <CatalogSearch value={query.q ?? ""} placeholder={ui.t("z. B. Kids Mittwoch")} />
          <CatalogSelect label={ui.t("Zielgruppe")} name="audience" value={audienceFilter ?? ""} options={[
            ["", ui.t("Alle")], ["kids", "Kids"], ["youth", ui.t("Jugend")], ["adults", ui.t("Erwachsene")], ["mixed", ui.t("Gemischt")],
          ]} />
          <CatalogPageSize value={pageSize} />
        </CatalogFilterPanel>
        <div className="min-w-0 space-y-4" data-tour="group-results">
        <ResultToolbar actions={<>
        {!archivedView ? (
          <div className="group-create" data-tour="group-create">
            <Disclosure
              className="inline-tool"
              open={Boolean(selectedPreset)}
              summaryClassName={buttonClass("primary")}
              summary={ui.t("+ Neue Gruppe anlegen")}
            >
            <div className="border-t border-[var(--border)] px-5 pt-5">
              <div className="text-xs font-black uppercase tracking-[0.1em] text-[var(--muted)]">{ui.t("Startvorlage")}</div>
              <div className="mt-2 flex flex-wrap gap-2">
                {GROUP_PRESETS.map((preset) => (
                  <Link
                    className={`rounded-lg border px-3 py-2 text-xs font-black ${
                      selectedPreset?.key === preset.key
                        ? "border-[var(--control-strong)] bg-[var(--control-strong)] text-[var(--control-strong-foreground)]"
                        : "border-[var(--border)] bg-[var(--surface-subtle)] hover:bg-[var(--surface-elevated)]"
                    }`}
                    href={`/groups?preset=${preset.key}`}
                    key={preset.key}
                  >
                    {preset.labelDe}
                  </Link>
                ))}
                {selectedPreset ? (
                  <Link className={buttonClass("secondary", "px-3 py-2 text-xs")} href="/groups">
                    {ui.t("Ohne Vorlage")}
                  </Link>
                ) : null}
              </div>
              <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
                {selectedPreset
                  ? selectedPreset.descriptionDe
                  : ui.t("Vorlagen setzen nur editierbare Startwerte. Beim Speichern entsteht eine normale Vereinsgruppe.")}
              </p>
            </div>
            <form action={createClubGroupAction} className="p-5">
              <GroupFields equipmentOptions={equipmentOptions} preset={selectedPreset} safetyProfiles={safetyProfiles} />
              <div className="mt-4 flex justify-end">
                <button
                  className={buttonClass("primary", "px-5")}
                  type="submit"
                >
                  {ui.t("Gruppe anlegen")}
                </button>
              </div>
            </form>
            </Disclosure>
          </div>
        ) : null}

        </>}><CatalogSummaryStrip items={[{ label: archivedView ? ui.t("Archivierte Gruppen") : ui.t("Gruppen"), value: groupPage.total === 0 ? "0" : `${Math.min((page - 1) * pageSize + 1, groupPage.total)}–${Math.min(page * pageSize, groupPage.total)} ${ui.t("von")} ${groupPage.total}` }]} /></ResultToolbar>
        <CatalogCollection size="wide" tour="group-cards">
          {groups.map((group) => (
            <CatalogEntry icon="team" key={group.id} title={group.name} category={ui.label(audienceLabel(group.audience))}
              status={group.archived ? ui.t("Archiviert") : ui.t("Aktiv")}
              facts={<><strong>{ageLabel(group, ui.locale)}</strong><span>{group.defaultParticipantCount} {ui.t("Personen")}</span>
                {group.defaultDurationMinutes && <span>{group.defaultDurationMinutes} {ui.t("Min.")}</span>}<span>{ui.label(locationLabel(group.defaultLocation))}</span></>}
              actions={group.archived ? null : <GroupPlanningLink id={group.id} />}
              moreLabel={group.archived ? ui.t("Wiederherstellen") : ui.t("Gruppe bearbeiten")}
              more={<>
                {!group.archived && (
                    <form action={updateClubGroupAction} className="border-t border-[var(--border)] p-4">
                      <input name="id" type="hidden" value={group.id} />
                      <GroupFields equipmentOptions={equipmentOptions} group={group} safetyProfiles={safetyProfiles} />
                      <div className="mt-4 flex justify-end">
                        <button
                          className={buttonClass("primary", "px-4")}
                          type="submit"
                        >
                          {ui.t("Änderungen speichern")}
                        </button>
                      </div>
                    </form>
                )}
                <ConfirmPopoverForm action={setClubGroupArchivedAction} description={group.archived ? ui.t("Die Gruppe wird wieder für die aktive Auswahl und Trainingsplanung verfügbar.") : ui.t("Die Gruppe wird aus der aktiven Auswahl genommen. Bestehende Trainings bleiben erhalten.")} title={group.archived ? ui.t("Gruppe wiederherstellen?") : ui.t("Gruppe archivieren?")} triggerClassName={buttonClass(group.archived ? "secondary" : "danger", "px-4 py-3")} triggerLabel={group.archived ? ui.t("Wiederherstellen") : ui.t("Archivieren")}>
                  <input name="id" type="hidden" value={group.id} />
                  <input name="archived" type="hidden" value={group.archived ? "false" : "true"} />
                </ConfirmPopoverForm>
              </>}>
              <dl className="view-detail mt-4 grid gap-2 text-sm sm:grid-cols-2 lg:grid-cols-4">
                <Metric label={ui.t("Alter")} value={ageLabel(group, ui.locale)} />
                <Metric label={ui.t("Teilnehmer")} value={String(group.defaultParticipantCount)} />
                <Metric label={ui.t("Dauer")} value={group.defaultDurationMinutes ? `${group.defaultDurationMinutes} Min.` : "–"} />
                <Metric label={ui.t("Ort")} value={ui.label(locationLabel(group.defaultLocation))} />
                <Metric label="Equipment" value={group.defaultEquipment.length ? `${group.defaultEquipment.length} Overrides` : "Global"} />
                <Metric label={ui.t("Skill-Mix")} value={ui.label(skillDistributionLabel(group))} />
                <Metric label={ui.t("Formate")} value={group.preferredFormats.length ? String(group.preferredFormats.length) : ui.t("Offen")} />
                <Metric label={ui.t("Regelprofil")} value={ruleProfileLabel(group.ruleProfile)} />
                <Metric label={ui.t("Max. Risiko")} value={ui.label(riskLabel(group.maximumRiskLevel))} />
                <Metric label={ui.t("Schutzprofil")} value={group.youthSafetyProfileName ?? ui.t("Keines")} />
                <Metric label="Organisation" value={group.defaultOrganizationMode === "team" ? `Team · ${group.defaultTeamSize ?? 2}` : "Solo / Rotation"} />
                <Metric label={ui.t("Rotationsgruppen")} value={group.defaultGroupSplitCount == null ? ui.t("Automatisch") : String(group.defaultGroupSplitCount)} />
                <Metric label={ui.t("Ziel Stationsgruppe")} value={group.defaultStationGroupSize == null ? ui.t("Offen") : `max. ${group.defaultStationGroupSize} Pers.`} />
              </dl>

              <div className="view-secondary mt-3 text-xs font-semibold text-[var(--muted)]">
                {group.linkedTrainingCount} {ui.t("verknüpfte Trainings · Standardsprache")} {group.defaultLocale.toUpperCase()}
              </div>

            </CatalogEntry>
          ))}
        </CatalogCollection>

        {groups.length === 0 ? (
          <EmptyState title={archivedView ? ui.t("Keine archivierten Gruppen") : ui.t("Noch keine Gruppen")}>
              {archivedView
                ? ui.t("Archivierte Gruppen erscheinen hier und können jederzeit wiederhergestellt werden.")
                : ui.t("Lege Gruppen für Kinder, Jugend, Erwachsene oder gemischte Trainings an. Die Standardwerte können später von Quick Create übernommen werden.")}
          </EmptyState>
        ) : null}
        <CatalogPagination href={(nextPage) => pageHref(nextPage, archivedView, searchQuery, audienceFilter, pageSize)} label={ui.t("Gruppen")} page={page} totalPages={Math.max(1, Math.ceil(groupPage.total / pageSize))} />
        </div>
        </div>
      </div></OverviewLayout>
    </AppShell>
  );
}

function pageHref(page: number, archived: boolean, query: string, audience: string, size: number): string {
  const params = new URLSearchParams({ page: String(page), size: String(size), archived: archived ? "1" : "0" });
  if (query) params.set("q", query);
  if (audience) params.set("audience", audience);
  return "/groups?" + params.toString();
}

async function GroupFields({
  group,
  preset,
  equipmentOptions,
  safetyProfiles,
}: {
  readonly group?: ClubGroup;
  readonly preset?: GroupPresetDefinition;
  readonly equipmentOptions: readonly TrainingEquipmentOption[];
  readonly safetyProfiles: readonly YouthSafetyProfile[];
}) {
  const ui = await getScreenCopy();
  const equipmentById = new Map(group?.defaultEquipment.map((item) => [item.equipmentId, item.quantityAvailable]) ?? []);
  return (
    <>
    <div className="editor-stack">
    <FieldGrid>
      <label className="ui-field">
        Name
        <input
          className={formControlClass}
          defaultValue={group?.name ?? preset?.defaultName ?? ""}
          maxLength={120}
          name="name"
          placeholder={ui.t("z. B. OCR Kids Mittwoch")}
          required
        />
      </label>
      <label className="ui-field">
        {ui.t("Zielgruppe")}
        <select
          className={formControlClass}
          defaultValue={group?.audience ?? preset?.audience ?? "mixed"}
          name="audience"
        >
          <option value="kids">{ui.t("Kinder")}</option>
          <option value="youth">{ui.t("Jugend")}</option>
          <option value="adults">{ui.t("Erwachsene")}</option>
          <option value="mixed">{ui.t("Gemischt")}</option>
        </select>
      </label>
      <label className="ui-field">
        {ui.t("Standardsprache")}
        <select
          className={formControlClass}
          defaultValue={group?.defaultLocale ?? "de"}
          name="defaultLocale"
        >
          <option value="de">{ui.t("Deutsch")}</option>
          <option value="en">English</option>
        </select>
      </label>
      <label className="ui-field">
        {ui.t("Mindestalter")}
        <input
          className={formControlClass}
          defaultValue={group?.minAge ?? preset?.minAge ?? ""}
          max={99}
          min={3}
          name="minAge"
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Höchstalter")}
        <input
          className={formControlClass}
          defaultValue={group?.maxAge ?? preset?.maxAge ?? ""}
          max={99}
          min={3}
          name="maxAge"
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Teilnehmerzahl")}
        <input
          className={formControlClass}
          defaultValue={group?.defaultParticipantCount ?? preset?.participantCount ?? 12}
          max={500}
          min={1}
          name="defaultParticipantCount"
          required
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Standarddauer (Min.)")}
        <input
          className={formControlClass}
          defaultValue={group?.defaultDurationMinutes ?? preset?.durationMinutes ?? 60}
          max={480}
          min={10}
          name="defaultDurationMinutes"
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Standard-Trainingsort")}
        <select
          className={formControlClass}
          defaultValue={group?.defaultLocation ?? preset?.defaultLocation ?? "mixed"}
          name="defaultLocation"
        >
          <option value="mixed">{ui.t("Flexibel")}</option>
          <option value="indoor">Indoor</option>
          <option value="outdoor">Outdoor</option>
        </select>
      </label>
    </FieldGrid>
    <FieldGrid>
      <label className="ui-field">
        {ui.t("Standard-Organisation")}
        <select
          className={formControlClass}
          defaultValue={group?.defaultOrganizationMode ?? preset?.defaultOrganizationMode ?? "solo"}
          name="defaultOrganizationMode"
        >
          <option value="solo">{ui.t("Solo / Rotationsgruppen")}</option>
          <option value="team">{ui.t("Feste Teams")}</option>
        </select>
      </label>
      <label className="ui-field">
        {ui.t("Standard-Teamgröße")}
        <input
          className={formControlClass}
          defaultValue={group?.defaultTeamSize ?? preset?.defaultTeamSize ?? ""}
          max={20}
          min={2}
          name="defaultTeamSize"
          placeholder={ui.t("nur bei Teams")}
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Rotationsgruppen")}
        <input
          className={formControlClass}
          defaultValue={group?.defaultGroupSplitCount ?? preset?.defaultGroupSplitCount ?? ""}
          max={20}
          min={1}
          name="defaultGroupSplitCount"
          placeholder="automatisch"
          type="number"
        />
      </label>
      <label className="ui-field">
        {ui.t("Zielgröße je Station")}
        <input
          className={formControlClass}
          defaultValue={group?.defaultStationGroupSize ?? preset?.defaultStationGroupSize ?? ""}
          max={100}
          min={1}
          name="defaultStationGroupSize"
          placeholder={ui.t("z. B. 4")}
          type="number"
        />
        <span className="text-xs font-normal text-[var(--muted)]">{ui.t("Dient Quick Create als Fallback zur automatischen Gruppenteilung.")}</span>
      </label>
    </FieldGrid>
    <fieldset className="ui-inset"><legend className="px-1 text-sm font-bold">{ui.t("Sicherheit und Aufsicht")}</legend>
    <FieldGrid>
      <label className="ui-field">
        {ui.t("Club-Regelprofil")}
        <select
          className={formControlClass}
          defaultValue={group?.ruleProfile ?? preset?.ruleProfile ?? "standard"}
          name="ruleProfile"
        >
          {CLUB_RULE_PROFILES.map((profile) => (
            <option key={profile.key} value={profile.key}>{profile.labelDe}</option>
          ))}
        </select>
      </label>
      <label className="ui-field" data-tour="group-safety-rule">
        {ui.t("Kids/Youth-Schutzprofil")}
        <select
          className={formControlClass}
          defaultValue={group?.youthSafetyProfileId ?? ""}
          name="youthSafetyProfileId"
        >
          <option value="">{ui.t("Kein zusätzliches Schutzprofil")}</option>
          {safetyProfiles.map((profile) => (
            <option key={profile.id} value={profile.id}>
              {profile.audience === "kids" ? "Kids" : "Youth"} · {profile.name} · {profile.minAge}–{profile.maxAge}
            </option>
          ))}
        </select>
        <span className="text-xs font-normal text-[var(--muted)]">{ui.t("Nur für passende Kids-/Youth-Gruppen und vollständig passenden Altersbereich.")}</span>
      </label>
      <label className="ui-field">
        {ui.t("Maximales Risikoniveau")}
        <select
          className={formControlClass}
          defaultValue={group?.maximumRiskLevel ?? preset?.maximumRiskLevel ?? ""}
          name="maximumRiskLevel"
        >
          <option value="">{ui.t("Kein Gruppenlimit")}</option>
          <option value="low">{ui.t("Niedrig")}</option>
          <option value="medium">{ui.t("Mittel")}</option>
          <option value="high">{ui.t("Hoch")}</option>
        </select>
      </label>
    </FieldGrid>
    </fieldset>
    <EditorSection icon="wall" title={"Ausrüstung für Quick Create · " + (group?.defaultEquipment.length ?? 0) + " Vorgaben"} open={Boolean(group?.defaultEquipment.length)}>
      <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
        {ui.t("Leeres Feld nutzt den globalen OCRCraft-Bestand. 0 bedeutet für diese Gruppe bewusst nicht verfügbar; positive Werte überschreiben den globalen Bestand.")}
      </p>
      <div className="mt-4 grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        {equipmentOptions.map((option) => (
          <label className="ui-field" key={option.id}>
            {option.name}
            <input
              className={formControlClass}
              defaultValue={equipmentById.get(option.id) ?? ""}
              max={500}
              min={0}
              name={`equipmentQty:${option.id}`}
              placeholder={option.quantityAvailable == null ? ui.t("Global: unbekannt") : `Global: ${option.quantityAvailable}`}
              type="number"
            />
          </label>
        ))}
      </div>
    </EditorSection>

    <EditorSection icon="team" title={ui.t("Skill-Verteilung & bevorzugte Formate")} open={Boolean(group?.skillDistribution || group?.preferredFormats.length || preset?.skillDistribution || preset?.preferredFormats.length)}>
      <p className="mt-2 text-xs leading-5 text-[var(--muted)]">
        {ui.t("Die Skill-Verteilung ist optional. Wenn sie gepflegt wird, müssen Beginner, Intermediate und Advanced zusammen 100 % ergeben. Bevorzugte Formate werden von Quick Create als Gruppenstandard übernommen.")}
      </p>
      <div className="mt-4 grid gap-3 sm:grid-cols-3">
        <label className="ui-field">
          Beginner %
          <input className={formControlClass} defaultValue={group?.skillDistribution?.beginnerPercent ?? preset?.skillDistribution?.beginnerPercent ?? ""} max={100} min={0} name="skillBeginnerPercent" type="number" />
        </label>
        <label className="ui-field">
          Intermediate %
          <input className={formControlClass} defaultValue={group?.skillDistribution?.intermediatePercent ?? preset?.skillDistribution?.intermediatePercent ?? ""} max={100} min={0} name="skillIntermediatePercent" type="number" />
        </label>
        <label className="ui-field">
          Advanced %
          <input className={formControlClass} defaultValue={group?.skillDistribution?.advancedPercent ?? preset?.skillDistribution?.advancedPercent ?? ""} max={100} min={0} name="skillAdvancedPercent" type="number" />
        </label>
      </div>
      <div className="mt-4">
        <div className="text-xs font-black uppercase tracking-[0.08em] text-[var(--muted)]">{ui.t("Bevorzugte Trainingsformate")}</div>
        <div className="mt-2 grid gap-2 sm:grid-cols-2 xl:grid-cols-4">
          {GROUP_FORMAT_OPTIONS.map(([format, label]) => (
            <CheckOption key={format} defaultChecked={(group?.preferredFormats ?? preset?.preferredFormats ?? []).includes(format)} name="preferredFormats" value={format}>{ui.label(label)}</CheckOption>
          ))}
        </div>
      </div>
    </EditorSection>
    </div>
    </>
  );
}


function audienceLabel(audience: ClubGroup["audience"]): string {
  if (audience === "kids") return "Kinder";
  if (audience === "youth") return "Jugend";
  if (audience === "adults") return "Erwachsene";
  return "Gemischt";
}

function ageLabel(group: ClubGroup, locale: string): string {
  if (group.minAge != null && group.maxAge != null) return `${group.minAge}–${group.maxAge}`;
  if (group.minAge != null) return locale === "de" ? `ab ${group.minAge}` : group.minAge + "+";
  if (group.maxAge != null) return locale === "de" ? `bis ${group.maxAge}` : "up to " + group.maxAge;
  return locale === "de" ? "offen" : "open";
}

function locationLabel(location: ClubGroup["defaultLocation"]): string {
  if (location === "indoor") return "Indoor";
  if (location === "outdoor") return "Outdoor";
  return "Flexibel";
}

function ruleProfileLabel(profile: ClubGroup["ruleProfile"]): string {
  return CLUB_RULE_PROFILES.find((item) => item.key === profile)?.labelDe ?? profile;
}

function skillDistributionLabel(group: ClubGroup): string {
  if (!group.skillDistribution) return "Offen";
  return `${group.skillDistribution.beginnerPercent}/${group.skillDistribution.intermediatePercent}/${group.skillDistribution.advancedPercent} %`;
}

function riskLabel(risk: ClubGroup["maximumRiskLevel"]): string {
  if (risk === "low") return "Niedrig";
  if (risk === "medium") return "Mittel";
  if (risk === "high") return "Hoch";
  return "Kein Limit";
}

function savedMessage(saved: string): string {
  if (saved === "created") return "Gruppe wurde angelegt.";
  if (saved === "updated") return "Gruppe wurde aktualisiert.";
  if (saved === "archived") return "Gruppe wurde archiviert.";
  if (saved === "restored") return "Gruppe wurde wiederhergestellt.";
  return "Gruppe wurde gespeichert.";
}

export const metadata = routeMetadata("groups");
