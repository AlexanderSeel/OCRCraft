"use client";

import { useContext } from "react";
import { useSearchParams } from "next/navigation";
import { useLocale } from "@/components/i18n/locale-provider";
import Link from "@/components/navigation/app-link";
import { buttonClass } from "@/components/ui/form";
import { PlanningComparison, regionNames } from "./planning-comparison";
import { manualCopy } from "@/i18n/manual";
import { transferCopy } from "@/i18n/transfer";
import { resolveBuilderView } from "./builder-view";
import { hasPlanningAge, normalizeTrainingDraftRequest, parseAgeRange, type QuickCreateDraftClientInput } from "./quick-create-draft-client";
import type { QuickCreateGroupPreset } from "./quick-create-wizard";
import { TransferContext, type GroupSettings, type Planner } from "./planning-transfer-provider";

export type GroupProfile = Pick<QuickCreateGroupPreset, "id" | "name" | "youthSafetyProfileName" | "skillDistribution">;
type Named = { readonly id: string; readonly name: string };
export function equipmentFields(settings: GroupSettings) {
  return Object.fromEntries(settings.availableEquipment.map((item) => [item.equipmentId, String(item.quantityAvailable)]));
}

function settings(input: QuickCreateDraftClientInput): GroupSettings {
  const { audience, groupId, participantCount, durationMinutes, location, venueId, organizationMode, teamSize,
    groupSplitCount, availableEquipment, availableObstacleExerciseIds, avoidBodyRegions } = normalizeTrainingDraftRequest(input);
  return { ageRange: input.ageRange, audience, groupId, participantCount, durationMinutes, location, venueId,
    organizationMode, teamSize, groupSplitCount, availableEquipment, availableObstacleExerciseIds, avoidBodyRegions };
}

export function PlanningTransfer({ planner, input, groups, equipment, obstacles, onApply, pending, busy, scopedGroup }: {
  planner: Planner;
  input: QuickCreateDraftClientInput;
  groups: readonly GroupProfile[];
  equipment: readonly Named[];
  obstacles: readonly Named[];
  onApply: (value: GroupSettings) => void;
  pending: boolean;
  busy: boolean;
  scopedGroup?: string;
}) {
  const context = useContext(TransferContext);
  const { dictionary, locale } = useLocale();
  const params = useSearchParams();
  if (!context) return null;
  const { transfer, send } = context;
  const copy = transferCopy[locale];
  const names = { quick: dictionary.builderEntry.quick, detailed: dictionary.builderEntry.detailed, manual: manualCopy[locale].name, wizard: "Quick Create" };
  const current = settings(input);
  const incoming = transfer?.target === planner ? transfer.values : undefined;
  const groupFor = (values: GroupSettings) => groups.find((group) => group.id === values.groupId);
  const groupName = (values: GroupSettings) => groupFor(values)?.name ?? (values.groupId ? copy.unavailable : copy.none);
  const profile = (values: GroupSettings) => groupFor(values)?.youthSafetyProfileName ?? dictionary.planningGroup.standard;
  const mix = (values: GroupSettings) => {
    const distribution = groupFor(values)?.skillDistribution;
    return distribution ? [distribution.beginnerPercent, distribution.intermediatePercent, distribution.advancedPercent].join(" / ") + " %" : copy.unknown;
  };
  const valid = (values: GroupSettings) => (!values.groupId || !!groupFor(values)) && hasPlanningAge(values.ageRange)
    && values.availableEquipment.every((item) => equipment.some((e) => e.id === item.equipmentId) && item.quantityAvailable <= 500)
    && !values.availableObstacleExerciseIds?.some((id) => !obstacles.some((o) => o.id === id))
    && (values.organizationMode !== "team" || (values.teamSize ?? 2) <= values.participantCount);
  const canSend = valid(current) && current.participantCount === input.participantCount && current.durationMinutes === input.durationMinutes
    && current.availableEquipment.length === (input.availableEquipment?.length ?? 0)
    && (input.teamSize == null || input.teamSize === current.teamSize);
  const active = planner === "wizard" || planner === resolveBuilderView({ planner: params.get("planner"), source: params.get("source"), mode: params.get("mode") });
  const button = buttonClass("secondary", "px-3 disabled:opacity-50");
  if (transfer && incoming && active) {
    const fixedTeam = input.formats.includes("partner") || input.formats.includes("team-competition");
    const compatible = valid(incoming) && (!scopedGroup || scopedGroup === incoming.groupId)
      && (!fixedTeam || (incoming.organizationMode === "team" && incoming.teamSize === current.teamSize));
    const describe = (v: GroupSettings) => [
      groupName(v), dictionary.planningAge[v.audience] + " · " + v.ageRange + " / " + parseAgeRange(v.ageRange).minAge,
      mix(v), profile(v), v.participantCount + " / " + v.durationMinutes + " min",
      v.venueId ? dictionary.venues.names[v.venueId] : v.location === "mixed" ? copy.mixed : v.location,
      v.organizationMode === "team" ? copy.team + " " + v.teamSize : copy.rotation + " " + (v.groupSplitCount ?? copy.auto),
      v.availableEquipment.map((item) => (equipment.find((e) => e.id === item.equipmentId)?.name ?? copy.unavailable) + " × " + item.quantityAvailable).sort().join(", ") || copy.unknown,
      v.availableObstacleExerciseIds == null ? copy.unknown : v.availableObstacleExerciseIds.map((id) => obstacles.find((o) => o.id === id)?.name ?? copy.unavailable).sort().join(", ") || copy.empty,
      regionNames(v.avoidBodyRegions, locale) || copy.empty,
    ];
    const before = describe(current);
    const after = describe(incoming);
    return <section aria-label={copy.compare} className="my-4 space-y-3 rounded-xl border border-[var(--brand)] p-4 text-sm">
      <h3 className="text-lg font-black">{copy.compare}</h3>
      <PlanningComparison before={copy.before} after={copy.after + " " + names[transfer.source]}
        rows={[copy.group, copy.age, copy.mix, dictionary.planningGroup.profile, copy.size, copy.place, copy.org, copy.material, copy.obstacles, copy.avoid]
          .map((label, index) => [label, before[index], after[index]])} />
      <p>{copy.hint}</p>
      {pending || !compatible ? <p role="status">{pending ? copy.recovery : copy.blocked}</p> : null}
      <div className="flex flex-wrap gap-2">
        <button type="button" className={buttonClass("primary", "px-4 disabled:opacity-50")} disabled={pending || !compatible}
          onClick={() => { onApply(incoming); send(null); }}>{copy.apply}</button>
        <button type="button" className={button} onClick={() => send(null)}>{copy.cancel}</button>
      </div>
    </section>;
  }
  return <div className="planning-transfer space-y-2 text-sm">
    {planner !== "wizard" && current.groupId ? <p className="font-bold">{groupName(current)} · {profile(current)} · {mix(current)}</p> : null}
    {current.avoidBodyRegions.length > 0 && <p>{copy.avoid} · {regionNames(current.avoidBodyRegions, locale)}</p>}
    <details>
      <summary className="cursor-pointer py-2 font-bold">{copy.title}</summary>
      {!canSend && <p role="status">{copy.blocked}</p>}
      <div className="flex flex-wrap gap-2">
        {(["wizard", "quick", "detailed", "manual"] as const).filter((target) => target !== planner).map((target) => {
          const start = () => send({ target, source: planner, values: current });
          if (busy || !canSend) return <button key={target} type="button" disabled className={button}>{names[target]}</button>;
          if (target === "wizard" || planner === "wizard") {
            return <Link key={target} className={button} onNavigate={start}
              href={target === "wizard" ? "/quick-create" : "/training/builder?planner=" + target}>{names[target]}</Link>;
          }
          return <button key={target} type="button" className={button} onClick={() => {
            start();
            const url = new URL(window.location.href);
            url.searchParams.set("planner", target);
            window.history.pushState(null, "", url);
          }}>{names[target]}</button>;
        })}
      </div>
    </details>
  </div>;
}
