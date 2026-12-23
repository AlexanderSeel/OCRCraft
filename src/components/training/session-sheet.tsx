import Image from "next/image";
import { sessionTimes, type SessionSheet } from "@/domain/training/session-sheet";
import type { TrainingSessionDetail } from "@/server/training/training-session-repository";
import type { TrainingExerciseGuidanceMap } from "@/server/training/training-exercise-guidance-repository";
import { analyzeMainPartProgramming } from "@/domain/training/programming-math";
import { mainPartProgrammingLabel } from "@/server/training/main-part-programming";
import { TrainingPrintMasthead } from "./training-print-masthead";
import { TrainingPrintGuidance } from "./training-print-guidance";
import { TrainingNotes } from "./training-notes";
import { StationCards } from "./station-cards";
import print from "./training-print.module.css";
import styles from "./session-sheet.module.css";

const formatNames: Readonly<Record<string, readonly [string, string]>> = {
  circuit: ["Zirkel", "Circuit"], tabata: ["Tabata", "Tabata"], amrap: ["AMRAP", "AMRAP"], emom: ["EMOM", "EMOM"],
  "rig-run": ["Rig & Run", "Rig & Run"], "run-exercise": ["Lauf + Übung", "Run + Exercise"],
  technique: ["Technik", "Technique"], relay: ["Staffel", "Relay"], partner: ["Partnerübung", "Partner workout"],
  "team-competition": ["Teamwettkampf", "Team competition"],
};

interface Props {
  session: TrainingSessionDetail;
  sheet: SessionSheet;
  guidance: TrainingExerciseGuidanceMap;
  target?: { minAge?: number; maxAge?: number; goals: readonly string[]; participantCount: number; audience: string };
}

export function SessionSheetView({ session, sheet, guidance, target }: Props) {
  const en = session.locale === "en";
  const source = sheet.source;
  const timing = sessionTimes(session.phases, source?.start);
  const youngest = target?.minAge ?? session.minAge;
  const oldest = target ? target.maxAge : session.maxAge;
  const age = youngest == null ? null : oldest == null ? youngest + "+" : youngest + "–" + oldest;
  const focus = source?.focus ?? target?.goals.join(" · ");
  const allItems = session.phases.flatMap((p) => p.items);
  const sourcePages = source ? stationPages(session.phases, sheet) : [];
  const suffix = source && age ? " · " + age + " · " + source.date : "";
  const title = suffix && session.title.endsWith(suffix) ? session.title.slice(0, -suffix.length) : session.title;
  const equipment = source?.equipment ?? [...new Set(allItems.flatMap((item) =>
    sheet.illustrations[item.exerciseId ?? ""]?.equipment.split(", ") ?? []).filter(Boolean))].join(", ");
  const pending = Object.values(sheet.cards).flat().some((c) => c.pending && c.images.length);
  const labels = en ? { warmup: "Warm-up", main: "Main set", cooldown: "Cooldown" }
    : { warmup: "Aufwärmen", main: "Hauptteil", cooldown: "Cooldown" };
  return <div className={print.sheet + " " + styles.sheet}>
    <TrainingPrintMasthead locale={session.locale} />
    <header className={styles.heading}>
      <div className={styles.meta}>
        {source && <span>{source.date}</span>}
        {age && <span>{en ? "Age" : "Alter"} {age}</span>}
        {target && <span>{target.participantCount} {en ? "participants" : "Personen"}</span>}
        <span>{timing.total} min</span>
        {session.trainerProfile && <span>{session.trainerProfile.name}</span>}
        {session.status === "draft" && <span>{en ? "Draft" : "Entwurf"}</span>}
      </div>
      <h1>{title}</h1>
      {focus && <p className={styles.focus}><strong>{en ? "Focus" : "Ziel & Fokus"}</strong> {focus}</p>}
      {!source && <TrainingNotes notes={session.notes} />}
      {timing.total !== session.totalDurationMinutes && <p className={styles.warning}>
        {en ? "Check total time. Target" : "Zeit prüfen. Vorgabe"} {session.totalDurationMinutes} min
      </p>}
    </header>

    <div className={styles.bar}>{en ? "Schedule" : "Zeitplan"} · {timing.clock ? (en ? "Time" : "Uhrzeit") : (en ? "Minutes" : "Minuten")}</div>
    {session.phases.map((phase) => <section key={phase.id} className={styles.phase}>
      <h2><span>{phase.title.startsWith(labels[phase.kind]) ? phase.title : labels[phase.kind] + " / " + phase.title}</span>
        <span>{phase.items.reduce((sum, item) => sum + item.durationMinutes, 0)} min</span>
      </h2>
      {phase.items.map((item, index) => {
        const first = phase.kind === "main" && (!index || item.mainPartIndex !== phase.items[index - 1].mainPartIndex);
        const block = first && item.programming ? phase.items.filter((x) => x.mainPartIndex === item.mainPartIndex) : [];
        return <div className={styles.row} key={item.id}>
          <strong>{timing.items.get(item.id)}</strong>
          <div>
            {first && item.mainPartTitle && item.mainPartTitle !== phase.title && <b className={styles.block}>{item.mainPartTitle}</b>}
            {first && item.programming && <p>{mainPartProgrammingLabel(item.programming, session.locale)} · {analyzeMainPartProgramming(item.programming,
              block.reduce((sum, x) => sum + x.durationMinutes * 60, 0), block.length, session.locale).summary}</p>}
            <b>{item.exerciseName}</b>
            {item.levelLabel && " · " + item.levelLabel}
            {item.format && item.format !== "free" && " · " + (formatNames[item.format]?.[en ? 1 : 0] ?? item.format)}
            {source && item.instructions && <p>{item.instructions}</p>}
            {sheet.cards[item.id]?.length > 1 && <p className={styles.names}>{sheet.cards[item.id].map((c) => c.title).join(" · ")}</p>}
          </div>
        </div>;
      })}
    </section>)}
    {equipment && <p className={styles.kit}><b>{en ? "Equipment" : "Material"}</b> {equipment}</p>}
    {source && <div className={styles.notice}>
      <b>{en ? "Organisation & safety" : "Organisation & Sicherheit"}</b>
      <p>{source.review}</p>
      {pending && <p>{en ? "Internal draft · image review pending" : "Interner Entwurf · Bildprüfung und Nutzungsrechte offen"}</p>}
    </div>}

    {sourcePages.map((group, i) => <section key={i} className={styles.stations} data-count={group.cards.length}>
      <div className={styles.bar}>{en ? "Station cards" : "Stationskarten"} · {group.phases.join(" / ")}</div>
      <StationCards cards={group.cards} locale={session.locale} />
    </section>)}
    {allItems.some((item) => !sheet.cards[item.id] && (item.exerciseId || !source)) && <section className={styles.stations}>
      <div className={styles.bar}>{en ? "Station cards" : "Stationskarten"} · {session.title}</div>
      <div className={styles.grid}>
        {allItems.map((item) => {
          if (sheet.cards[item.id]) return null;
          const details = guidance[item.exerciseId ?? ""];
          const asset = sheet.illustrations[item.exerciseId ?? ""];
          if (!item.exerciseId && source) return null;
          return <article className={styles.card} key={item.id}>
            <h3>{timing.items.get(item.id)} · {item.exerciseName}</h3>
            {asset?.src && <Image alt={item.exerciseName} width={600} height={260} loading="eager" unoptimized src={asset.src} />}
            <div className={styles.copy}>
              {details?.purpose && <p><b>{en ? "Goal" : "Ziel"}</b> {details.purpose}</p>}
              {asset?.equipment && <p><b>{en ? "Equipment" : "Material"}</b> {asset.equipment}</p>}
              <TrainingPrintGuidance guidance={details} trainerInstructions={source ? null : item.instructions} showYouth={youngest == null || youngest < 18} locale={session.locale} />
            </div>
          </article>;
        })}
      </div>
    </section>}
  </div>;
}

function stationPages(phases: TrainingSessionDetail["phases"], sheet: SessionSheet) {
  const pages: { phases: string[]; cards: SessionSheet["cards"][string] }[] = [];
  for (const phase of phases) {
    const cards = phase.items.flatMap((item) => sheet.cards[item.id] ?? []);
    if (!cards.length) continue;
    const previous = pages.at(-1);
    if (previous && previous.cards.length + cards.length <= 10) {
      previous.phases.push(phase.title);
      previous.cards.push(...cards);
    } else {
      pages.push({ phases: [phase.title], cards });
    }
  }
  return pages;
}
