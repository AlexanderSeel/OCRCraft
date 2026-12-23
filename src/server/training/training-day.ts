import { z } from "zod";
import { CLUB_VENUE_IDS } from "@/domain/training/club-venues";
import { TRAINING_LOCATIONS } from "@/domain/training/model";

export const trainingDaySchema = z.object({
  participantCount: z.number().int().min(1).max(200),
  minAge: z.number().int().min(3).max(99),
  location: z.enum(TRAINING_LOCATIONS),
  venueId: z.enum(CLUB_VENUE_IDS).optional(),
  quantities: z.record(z.string().min(1).max(100), z.number().int().min(0).max(500)),
}).refine((day) => !day.venueId || day.location === "outdoor");

export type TrainingDay = z.infer<typeof trainingDaySchema>;

// The day's inventory can restrict the plan or quantify unknown stock.
// A review cannot lift limits from the club, group or source sessions.
export function applyDayQuantities(
  limits: ReadonlyMap<string, number>,
  equipment: readonly { id: string }[],
  quantities: TrainingDay["quantities"],
) {
  const stock = new Map(limits);
  const known = new Set(equipment.map(({ id }) => id));
  for (const [id, quantity] of Object.entries(quantities)) {
    if (!known.has(id) || quantity > (limits.get(id) ?? Infinity)) return null;
    stock.set(id, quantity);
  }
  return stock;
}
