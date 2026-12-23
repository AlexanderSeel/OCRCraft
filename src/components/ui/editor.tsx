import type { ReactNode, ComponentPropsWithoutRef } from "react";
import { Icon, type IconName } from "./icon";

type Content = { children: ReactNode; className?: string };

export function EditorSection({ title, icon, children, className = "", ...props }: Content & {
  title: ReactNode;
  icon: IconName;
} & Pick<ComponentPropsWithoutRef<"details">, "id" | "open" | "onToggle">) {
  return <details className={"ui-disclosure editor-section " + className} {...props}>
    <summary><span className="section-symbol"><Icon name={icon} /></span><span>{title}</span></summary>
    <div className="section-body">{children}</div>
  </details>;
}

export function FieldGrid({ children, className = "", density }: Content & { density?: "compact" }) {
  return <div className={"editor-grid " + className} data-density={density}>{children}</div>;
}

export function EditorActions({ children, secondary, className = "" }: Content & { secondary?: ReactNode }) {
  return <div className={"editor-actions " + className}>{secondary && <div>{secondary}</div>}<div>{children}</div></div>;
}

export function CheckOption({ children, ...input }: { children: ReactNode } &
  Omit<ComponentPropsWithoutRef<"input">, "type" | "children">) {
  return <label className="ui-option"><input {...input} type="checkbox" />{children}</label>;
}
