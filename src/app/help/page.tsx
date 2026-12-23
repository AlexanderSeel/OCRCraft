import { getScreenCopy } from "@/i18n/server-copy";
import { routeMetadata } from "@/config/route-titles";
import { AppShell } from "@/components/app-shell";
import { Shortcut, workspaceFor, SectionTitle } from "@/components/ui/workspace";

export const dynamic = "force-dynamic";

const workspaces = [
  { href: "/", title: "Dashboard", text: "Überblick, Status und schnelle Einstiege." },
  { href: "/training", title: "Training", text: "Gespeicherte Einheiten, Vorlagen, Quick Create und Builder." },
  { href: "/exercises", title: "Übungen", text: "Übungskatalog, Coaching, Sicherheit, Equipment und Medien." },
  { href: "/obstacles", title: "Hindernisse", text: "Aufbau, Maße und Sicherheitszonen für OCR-Hindernisse." },
  { href: "/games", title: "Spiele", text: "Spiele nach Alter, Material und Trainingsphase auswählen." },
  { href: "/groups", title: "Gruppen", text: "Zielgruppen, Standardwerte und Vereinsregeln." },
  { href: "/media", title: "Medien", text: "Bilder, Videos, Rechteprüfung und KI-Ersatz." },
  { href: "/exercises/ai-drafts", title: "AI-Entwürfe", text: "KI-Vorschläge prüfen, freigeben oder verwerfen." },
  { href: "/admin/outdoor-variants", title: "Outdoor", text: "Alternativen für Geräte und Übungen im Freien prüfen." },
  { href: "/admin?tab=overview", title: "Administration", text: "Benutzer, Datenqualität, Queue, Datenbank und Einstellungen." },
] as const;

const glossary = [
  ["Portable", "Equipment oder Ausführung, die ohne studioexklusive Maschine in Halle oder Outdoor planbar ist."],
  ["Converted", "Importübung, deren ursprüngliche Studioabhängigkeit auf eine fachlich definierte portable Variante abgebildet wurde."],
  ["Blocked", "Datensatz, der bis zu einer fachlichen Entscheidung nicht automatisch in der aktiven Planung verwendet werden soll."],
  ["Reviewblocker", "Fachlicher oder sicherheitsrelevanter Zustand, der eine automatische Freigabe verhindert."],
  ["Primärmedium", "Das Bild oder Video, das OCRCraft bevorzugt für eine Übung anzeigt."],
  ["AI-Draft", "Noch nicht freigegebener KI-Vorschlag. Er wird erst nach Validierung und Trainerentscheidung produktiv."],
  ["Fallback", "Sichere Ersatzübung oder vereinfachte Variante, wenn die geplante Ausführung nicht möglich ist."],
  ["Stationskapazität", "Maximale Anzahl Teilnehmender, die eine Station gleichzeitig sicher nutzen kann."],
] as const;

export default async function HelpPage() {
  const ui = await getScreenCopy();
  return (
    <AppShell
      title={ui.t("Hilfezentrum")}
    >
      <div className="space-y-6">
        <section className="ui-card p-5" data-tour="help-reopen">
          <SectionTitle icon="help" title={ui.t("Tutorial erneut öffnen")}
            description={<>{ui.t("Wähle unten einen Bereich und tippe dort auf")} <strong>?</strong>{ui.t(". Eine angefangene Tour geht am letzten Schritt weiter.")}</>} />
        </section>

        <section data-tour="help-workspaces">
          <div className="mb-3">
            <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Arbeitsbereiche")}</div>
            <h2 className="mt-1 text-xl font-black">{ui.t("Direkteinstieg")}</h2>
          </div>
          <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
            {workspaces.map((workspace) => (
              <Shortcut as="h3" key={workspace.href} href={workspace.href} title={ui.label(workspace.title)} detail={ui.label(workspace.text)}
                icon={workspaceFor(workspace.href.split("?")[0], ui.locale).icon ?? "template"} />
            ))}
          </div>
        </section>

        <section data-tour="help-glossary">
          <div className="mb-3">
            <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Glossar")}</div>
            <h2 className="mt-1 text-xl font-black">{ui.t("Wichtige Begriffe")}</h2>
          </div>
          <dl className="grid gap-2 lg:grid-cols-2">
            {glossary.map(([term, description]) => (
              <div className="ui-tile" key={term}>
                <dt className="font-black">{ui.label(term)}</dt>
                <dd className="mt-1 text-sm leading-6 text-[var(--muted)]">{ui.label(description)}</dd>
              </div>
            ))}
          </dl>
        </section>

        <section className="ui-tile p-5">
          <div className="text-xs font-black uppercase tracking-[0.12em] text-[var(--muted)]">{ui.t("Fachhinweise")}</div>
          <h2 className="mt-1 text-xl font-black">{ui.t("Vor dem Speichern prüfen")}</h2>
          <ul className="mt-3 grid gap-2 text-sm leading-6 text-[var(--muted)]">
            <li>{ui.t("• Kinder-/Jugend-, Risiko- und Aufsichtsgrenzen sind harte Sicherheitsregeln.")}</li>
            <li>{ui.t("• KI-Ausgaben sind Vorschläge und benötigen weiterhin Validierung bzw. Trainerreview.")}</li>
            <li>{ui.t("• Externe Medien ohne bestätigte Nutzungsrechte gelten nicht als verwendbare Übungsbilder.")}</li>
            <li>{ui.t("• Outdoor-Ersatzgeräte nur freigeben, wenn Bewegungsmuster, Widerstandsrichtung und Sicherheit erhalten bleiben.")}</li>
          </ul>
        </section>
      </div>
    </AppShell>
  );
}

export const metadata = routeMetadata("help");
