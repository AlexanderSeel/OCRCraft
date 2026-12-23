"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import { buttonClass } from "@/components/ui/form";
import type { TrainingDraft } from "@/domain/training/draft";
import { canSaveDraft } from "./quick-create-draft-client";

export function PlanningSaveButton({ draft, saving, savedId, onSave }: {
  readonly draft: TrainingDraft | null;
  readonly saving: boolean;
  readonly savedId: string | null;
  readonly onSave: () => void;
}) {
  const { dictionary } = useLocale();
  const copy = dictionary.planningSave;
  return (
    <button
      className={buttonClass("accent", "px-5 disabled:opacity-50")}
      disabled={saving || Boolean(savedId) || !canSaveDraft(draft)}
      onClick={onSave}
      type="button"
    >
      {saving ? copy.saving : savedId ? copy.saved : copy.action}
    </button>
  );
}
