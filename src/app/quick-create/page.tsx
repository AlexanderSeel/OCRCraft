import { getScreenCopy } from "@/i18n/server-copy";
import { routeMetadata } from "@/config/route-titles";
import Link from "@/components/navigation/app-link";
import { AppShell } from "@/components/app-shell";
import { QuickCreateWizard } from "@/components/training/quick-create-wizard";
import { GroupUnavailable } from "@/components/training/group-planning-link";
import { buttonClass } from "@/components/ui/form";
import { getTrainingTemplateByKey, TRAINING_TEMPLATES } from "@/domain/training/training-template-catalog";
import { listClubGroups } from "@/server/groups/group-repository";
import {
  listTrainingEquipmentOptions,
  listTrainingObstacleOptions,
} from "@/server/training/training-draft-repository";

export const dynamic = "force-dynamic";

function localizedTemplates(locale: "de" | "en") {
  return TRAINING_TEMPLATES.map((template) => ({
    key: template.key,
    title: locale === "en" ? template.titleEn : template.titleDe,
    audience: template.audience,
    minAge: template.minAge,
    maxAge: template.maxAge,
    participantCount: template.defaultParticipants,
    durationMinutes: template.durationMinutes,
    goals: template.goals,
    bodyRegions: template.bodyRegions,
    formats: template.formats,
    workout: template.workout && {
      counts: template.workout.counts,
      programming: template.workout.programming,
      instruction: locale === "en" && template.structureEn ? template.structureEn.main : template.structureDe.main,
    },
    location: template.location,
    intensity: template.intensity,
  }));
}

interface PageProps { readonly searchParams: Promise<{ template?: string | string[]; group?: string | string[] }>; }

export default async function QuickCreatePage({ searchParams }: PageProps) {
  const { locale } = await getScreenCopy();
  const templatePresets = localizedTemplates(locale);
  const params = await searchParams;
  const initialTemplate = getTrainingTemplateByKey(typeof params.template === "string" ? params.template : undefined);
  const [equipmentOptions, obstacleOptions, groups] = await Promise.all([
    listTrainingEquipmentOptions(locale),
    listTrainingObstacleOptions(locale),
    listClubGroups(false),
  ]);
  const groupId = groups.find((group) => group.id === params.group)?.id;
  if (params.group !== undefined && !groupId) {
    return <AppShell title="Quick Create"><GroupUnavailable /></AppShell>;
  }

  return (
    <AppShell
      title="Quick Create"
      actions={(
        <div className="flex flex-wrap gap-2">
          <Link
            className={buttonClass("secondary")}
            href="/training/builder"
          >
            Training Builder
          </Link>
        </div>
      )}
    >
      <div data-tour="quick-create"><QuickCreateWizard
        key={`${groupId ?? "new"}:${initialTemplate?.key ?? ""}`}
        initialGroupId={groupId}
        templatePresets={templatePresets}
        initialTemplate={templatePresets.find((template) => template.key === initialTemplate?.key)}
        equipmentOptions={equipmentOptions}
        obstacleOptions={obstacleOptions}
        groupPresets={groups.map((group) => ({
          id: group.id,
          name: group.name,
          youthSafetyProfileName: group.youthSafetyProfileName,
          audience: group.audience,
          minAge: group.minAge,
          maxAge: group.maxAge,
          participantCount: group.defaultParticipantCount,
          durationMinutes: group.defaultDurationMinutes,
          defaultLocation: group.defaultLocation,
          defaultEquipment: group.defaultEquipment,
          skillDistribution: group.skillDistribution,
          preferredFormats: group.preferredFormats,
          defaultOrganizationMode: group.defaultOrganizationMode,
          defaultTeamSize: group.defaultTeamSize,
          defaultGroupSplitCount: group.defaultGroupSplitCount,
          defaultStationGroupSize: group.defaultStationGroupSize,
        }))}
      /></div>
    </AppShell>
  );
}

export const metadata = routeMetadata("quickCreate");
