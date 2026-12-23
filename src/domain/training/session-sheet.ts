import type { StationRestriction } from "./planning-age";
import type { TrainingPhaseKind } from "./model";

export interface StationCard {
  exerciseId: string;
  title: string;
  purpose: string;
  instructions: string;
  equipment: string;
  safety: string;
  images: string[];
  pending: boolean;
  minAge?: number;
  restrictions: StationRestriction[];
  imageCorrection: boolean;
}

export interface StationReview {
  exerciseId: string;
  itemId: string;
  position: number | null;
  title: string;
  minAge?: number;
  restrictions: StationRestriction[];
}

export interface SessionSheet {
  reviews?: StationReview[];
  source?: { date: string; start: string | null; focus: string; equipment: string; review: string };
  cards: Record<string, StationCard[]>;
  illustrations: Record<string, { src: string; equipment: string }>;
}

type TimedPhase = {
  kind: TrainingPhaseKind;
  items: readonly { id: string; durationMinutes: number }[];
};

export function sessionTimes(phases: readonly TimedPhase[], start?: string | null) {
  let minute = 0;
  if (start && /^([01]\d|2[0-3]):[0-5]\d$/.test(start)) {
    const [hour, minutes] = start.split(":").map(Number);
    minute = hour * 60 + minutes;
  } else start = null;
  const initial = minute;
  const pad = (n: number) => String(n).padStart(2, "0");
  const stamp = () => start ? pad(Math.floor(minute / 60) % 24) + ":" + pad(minute % 60) : pad(minute);
  const items = new Map<string, string>();
  for (const phase of phases) {
    for (const item of phase.items) {
      const from = stamp();
      minute += item.durationMinutes;
      items.set(item.id, from + "–" + stamp());
    }
  }
  return { items, total: minute - initial, clock: Boolean(start) };
}
