import type { ReactNode } from "react";
import Link from "@/components/navigation/app-link";
import { Icon, type IconName } from "./icon";

type HeadingStyle = "plain" | "feature" | "compact";
interface WorkspaceIdentity {
  icon?: IconName;
  section?: string;
  style?: HeadingStyle;
}

const sections = {
  planning: ["Planung", "Planning"],
  library: ["Bibliothek", "Library"],
  content: ["Inhalte", "Content"],
  club: ["Verein", "Club"],
  support: ["Hilfe", "Support"],
} as const;

const areas: Record<string, [IconName, keyof typeof sections]> = {
  "/training": ["plan", "planning"],
  "/quick-create": ["spark", "planning"],
  "/training/builder": ["manual", "planning"],
  "/training/templates": ["template", "planning"],
  "/groups": ["team", "planning"],
  "/groups/safety-profiles": ["shield", "club"],
  "/games": ["ball", "library"],
  "/exercises": ["run", "library"],
  "/obstacles": ["wall", "library"],
  "/media": ["large", "content"],
  "/exercises/ai-drafts": ["spark", "content"],
  "/admin/outdoor-variants": ["mountain", "content"],
  "/admin": ["settings", "club"],
  "/help": ["help", "support"],
};

export function workspaceFor(path: string, locale: string): WorkspaceIdentity {
  if (path === "/") return { style: "plain" };
  const [icon, section] = areas[path] ?? areas["/" + path.split("/")[1]] ?? ["mark", "club"];
  return { icon, section: sections[section][locale === "de" ? 0 : 1], style: areas[path] ? "feature" : "compact" };
}

export function WorkspaceHeading({ style = "compact", section, icon, title, subtitle, actions, actionLabel }: WorkspaceIdentity & {
  title: string; subtitle?: ReactNode; actions?: ReactNode; actionLabel: string;
}) {
  return <div className="page-heading" data-style={style}>
    <div className="workspace-title">
      {section && <div className="workspace-section">{icon && <Icon name={icon} size={18} />}{section}</div>}
      <h1>{title}</h1>
      {subtitle && <p className="page-subtitle">{subtitle}</p>}
    </div>
    {actions && <div aria-label={actionLabel} className="page-actions">{actions}</div>}
  </div>;
}

export function SectionTitle({ icon, title, description, actions, headingId, as: Heading = "h2" }: {
  icon: IconName; title: ReactNode; description?: ReactNode; actions?: ReactNode; headingId?: string; as?: "h2" | "h3";
}) {
  return <div className="section-title">
    <span className="section-symbol"><Icon name={icon} size={21} /></span>
    <div><Heading id={headingId}>{title}</Heading>{description && <p>{description}</p>}</div>
    {actions}
  </div>;
}

export function WorkspacePanel({ children, className = "", tour, ...heading }: Parameters<typeof SectionTitle>[0] & {
  children: ReactNode; className?: string; tour?: string;
}) {
  return <section data-tour={tour} className={"ui-card workspace-panel " + className}>
    <SectionTitle {...heading} />
    <div className="workspace-panel-body">{children}</div>
  </section>;
}

export function Shortcut({ href, icon, title, detail, as: Heading = "h2" }: {
  href: string; icon: IconName; title: string; detail: string; as?: "h2" | "h3";
}) {
  return <Link href={href} className="start-option ui-card">
    <span><Icon name={icon} size={22} /></span>
    <div><Heading>{title}</Heading><p>{detail}</p></div><Icon name="next" size={17} />
  </Link>;
}

export function StepTrack({ steps, current, label }: { steps: readonly string[]; current: number; label: string }) {
  return <div className="step-track">
    <h2>{label}</h2>
    <ol>
      {steps.map((step, index) => <li key={step} data-complete={index + 1 < current} aria-current={index + 1 === current ? "step" : undefined}>
        <span>{index + 1 < current ? <Icon name="check" size={16}/> : index + 1}</span>{step}
      </li>)}
    </ol>
  </div>;
}
