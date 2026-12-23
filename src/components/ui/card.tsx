import type { ReactNode } from "react";

export function Card({ children, className = "", as = "section" }: { readonly children: ReactNode; readonly className?: string; readonly as?: "article" | "div" | "section" }) {
  const Component = as;
  return <Component className={`ui-card ${className}`.trim()}>{children}</Component>;
}

export function CardHeader({ eyebrow, title, children }: { readonly eyebrow?: ReactNode; readonly title: ReactNode; readonly children?: ReactNode }) {
  return (
    <div className="flex flex-wrap items-start justify-between gap-2">
      <div className="min-w-0">
        {eyebrow ? <div className="ui-kicker">{eyebrow}</div> : null}
        <h2 className="mt-1 text-base font-black tracking-[-0.015em]">{title}</h2>
      </div>
      {children}
    </div>
  );
}

export function Metric({ label, value }: { label: ReactNode; value: ReactNode }) {
  return <div className="ui-metric"><dt>{label}</dt><dd>{value}</dd></div>;
}
