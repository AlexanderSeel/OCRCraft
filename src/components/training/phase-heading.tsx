import type { ReactNode } from "react";
import { TRAINING_PHASES, type TrainingPhaseKind } from "@/domain/training/model";
import { Icon } from "@/components/ui/icon";

export function PhaseHeading({ kind, label, title, duration, actions, as: Heading = "h2" }: {
  kind: TrainingPhaseKind;
  label?: string;
  title: string;
  duration: ReactNode;
  actions?: ReactNode;
  as?: "h2" | "h3" | "h5";
}) {
  return <header className="phase-heading" data-phase={kind}>
    <span aria-hidden="true">{String(TRAINING_PHASES.indexOf(kind) + 1).padStart(2, "0")}</span>
    <div>{label && label !== title && <div className="ui-kicker">{label}</div>}<Heading>{title}</Heading></div>
    <strong><Icon name="clock" size={16}/>{duration}</strong>
    {actions}
  </header>;
}
