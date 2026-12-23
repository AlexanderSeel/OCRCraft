"use client";

import { useLocale } from "@/components/i18n/locale-provider";
import Link from "@/components/navigation/app-link";
import { Alert } from "@/components/ui/feedback";
import { buttonClass } from "@/components/ui/form";

export function GroupPlanningLink({ id }: { readonly id: string }) {
  const { dictionary } = useLocale();
  return <Link className={buttonClass("primary")} href={`/quick-create?group=${encodeURIComponent(id)}`}>{dictionary.planningGroup.start}</Link>;
}

export function GroupUnavailable() {
  const { dictionary } = useLocale();
  return (
    <Alert tone="danger">
      <p className="mb-3">{dictionary.planningGroup.unavailable}</p>
      <Link className={buttonClass("secondary")} href="/groups">{dictionary.planningGroup.back}</Link>
    </Alert>
  );
}
