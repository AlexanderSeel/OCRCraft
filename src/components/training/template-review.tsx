import { formatLabels } from "./format-labels";
import { useLocale, useScreenCopy } from "@/components/i18n/locale-provider";
import { Dialog } from "@/components/ui/dialog";
import { buttonClass } from "@/components/ui/form";
import { transferCopy } from "@/i18n/transfer";
import { PlanningComparison, regionNames } from "./planning-comparison";
import { allowedFocusRegions, formatAgeRange, type QuickCreateDraftClientInput } from "./quick-create-draft-client";
import type { QuickCreateTemplatePreset } from "./quick-create-wizard";

export function TemplateReview({ current, template, title, nextTitle, onApply, onClose }: {
  current: QuickCreateDraftClientInput;
  template: QuickCreateTemplatePreset;
  title: string;
  nextTitle: string;
  onApply: () => void;
  onClose: () => void;
}) {
  const { dictionary, locale } = useLocale();
  const copy = transferCopy[locale];
  const ui = useScreenCopy();
  const formats = (ids: readonly string[]) => ids.map((id) =>
    Object.hasOwn(formatLabels, id) ? ui.label(formatLabels[id as keyof typeof formatLabels]) : id,
  ).join(", ");
  const de = locale === "de";
  const focus = allowedFocusRegions(template.bodyRegions, current.avoidBodyRegions ?? []);
  const location = current.venueId ? dictionary.venues.names[current.venueId] : current.location;
  const group = dictionary.planningAge[current.groupType as QuickCreateTemplatePreset["audience"]] + " · " + current.ageRange;
  const size = current.participantCount + " / " + current.durationMinutes + " min";
  const place = (name?: string) => !name || name === "mixed" ? copy.mixed : name;
  const intensity = (key: string) => key === "technique" ? (de ? "Technik" : "Technique")
    : key === "conditioning" ? (de ? "Kondition" : "Conditioning") : (de ? "Ausgewogen" : "Balanced");
  return <Dialog title={template.title} eyebrow={de ? "Vorlage vergleichen" : "Compare template"} onClose={onClose}>
    <div className="mt-4 space-y-3 text-sm">
      {current.groupId && <p>{dictionary.planningGroup.template}</p>}
      <PlanningComparison before={copy.before} after={de ? "Nach Übernahme" : "After applying"} rows={[
        [de ? "Titel" : "Title", title || "–", nextTitle],
        [copy.group, group, current.groupId ? group : dictionary.planningAge[template.audience] + " · " + formatAgeRange(template.minAge, template.maxAge)],
        [copy.size, size, current.groupId ? size : template.participantCount + " / " + template.durationMinutes + " min"],
        [copy.place, place(location), place(current.groupId ? location : template.location)],
        ["Format", formats(current.formats), formats(current.groupId ? current.formats : template.formats)],
        [de ? "Ziele" : "Goals", current.goals.map(ui.label).join(", ") || "–", template.goals.map(ui.label).join(", ") || "–"],
        [de ? "Körperbereiche" : "Body regions", regionNames(current.bodyRegions, locale) || "–", regionNames(focus, locale) || "–"],
        [de ? "Schwerpunkt" : "Emphasis", intensity(current.intensity), intensity(template.intensity)],
      ]} />
      {!!current.avoidBodyRegions?.length && <p>{copy.avoid} · {regionNames(current.avoidBodyRegions, locale)}</p>}
      <p>{de ? "Ein vorhandener Entwurf wird verworfen. Material und Ausschlüsse bleiben erhalten." : "Applying clears the current draft. Equipment and exclusions stay in place."}</p>
      <div className="flex flex-wrap gap-2">
        <button type="button" className={buttonClass("primary", "px-4")} onClick={onApply}>{de ? "Vorlage übernehmen" : "Apply template"}</button>
        <button type="button" className={buttonClass("secondary", "px-4")} onClick={onClose}>{copy.cancel}</button>
      </div>
    </div>
  </Dialog>;
}
