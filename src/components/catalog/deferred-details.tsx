"use client";

import { useState, type ReactNode } from "react";
import { Disclosure } from "@/components/ui/disclosure";

// Keep an opened form mounted so collapsing it or switching density preserves edits.
export function DeferredDetails({ title, children }: { title: string; children: ReactNode }) {
  const [visited, setVisited] = useState(false);
  return <Disclosure summary={title} className="entry-more" onOpen={() => setVisited(true)}>
    {visited && <div className="entry-panel">{children}</div>}
  </Disclosure>;
}
