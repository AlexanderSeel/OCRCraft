"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import Link from "@/components/navigation/app-link";
import { Alert } from "@/components/ui/feedback";
import { buttonClass } from "@/components/ui/form";

export function SavedTrainingNotice({ id, showList = false }: {
  readonly id: string;
  readonly showList?: boolean;
}) {
  const { dictionary } = useLocale();
  const copy = dictionary.planningSave;
  return (
    <div className="mt-4">
      <Alert tone="success">
        <div className="flex flex-wrap items-center gap-2">
          <strong className="mr-auto">{copy.saved}</strong>
          <Link className={buttonClass("secondary")} href={`/training/${id}`}>{copy.open}</Link>
          {showList ? <Link className={buttonClass("ghost")} href="/training">{copy.list}</Link> : null}
        </div>
      </Alert>
    </div>
  );
}
