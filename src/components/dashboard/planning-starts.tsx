"use client";

import Image from "next/image";
import Link from "@/components/navigation/app-link";
import { useLocale } from "@/components/i18n/locale-provider";
import { Shortcut } from "@/components/ui/workspace";
import { Icon } from "@/components/ui/icon";

export function PlanningStarts() {
  const de = useLocale().locale === "de";
  return <section aria-label={de ? "Schnellaktionen" : "Quick actions"} className="planning-starts">
    <Link href="/quick-create" className="start-guided">
      <Image src="/brand/ocr-training-header.webp" alt="" fill sizes="(max-width: 800px) 100vw, 55vw" loading="eager" />
      <div>
        <h2>{de ? "Training planen" : "Plan a session"}</h2>
        <p>{de ? "Mit Gruppe und Ziel in fünf Schritten zum Entwurf." : "Choose a group and goal to draft a session in five steps."}</p>
        <span>{de ? "Geführt starten" : "Guided start"} <Icon name="arrow" size={18} /></span>
      </div>
    </Link>
    {([
      ["template", "/training/templates", de ? "Vorlage anpassen" : "Adapt a template", de ? "Mit einem fertigen Ablauf starten" : "Start with an existing plan"],
      ["manual", "/training/builder?planner=manual", de ? "Selbst zusammenstellen" : "Build manually", de ? "Übungen und Zeiten frei wählen" : "Choose exercises and timings"],
    ] as const).map(([icon, href, title, detail]) =>
      <Shortcut key={href} href={href} icon={icon} title={title} detail={detail} />)}
  </section>;
}
