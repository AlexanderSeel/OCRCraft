"use client";

import { useId, useState, type ReactNode } from "react";
import { Icon, type IconName } from "./icon";
import "./detail-sections.css";

interface Section {
  readonly label: string;
  readonly icon: IconName;
  readonly content: ReactNode;
}

/** Keep panels mounted so switching sections never discards form edits. */
export function DetailSections({ label, sections }: { label: string; sections: readonly Section[] }) {
  const id = useId();
  const [active, setActive] = useState(0);
  return <div className="detail-sections">
    <div role="group" aria-label={label} className="detail-switcher">
      {sections.map((section, index) => <button type="button" key={section.label}
        aria-controls={id + index} aria-pressed={active === index} onClick={() => setActive(index)}>
        <Icon name={section.icon} size={18} />{section.label}
      </button>)}
    </div>
    {sections.map((section, index) => <section key={section.label} id={id + index} hidden={active !== index}
      className="detail-section" aria-label={section.label}>{section.content}</section>)}
  </div>;
}
