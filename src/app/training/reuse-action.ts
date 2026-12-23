"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { getScreenCopy } from "@/i18n/server-copy";
import { trainingDaySchema } from "@/server/training/training-day";
import { requireTrainer } from "@/server/auth/identity-service";
import { combineTrainingSessions } from "@/server/training/training-session-combine-repository";
import { duplicateTrainingSession } from "@/server/training/training-session-duplicate-repository";
import { reviewReuse, ReuseConflict } from "@/server/training/reuse-review-service";

export type ReuseState = { error?: string; preview?: Awaited<ReturnType<typeof reviewReuse>>["preview"] };

const inputSchema = z.object({
  first: z.string().uuid(), second: z.string().uuid().optional(), title: z.string().trim().max(120).optional(),
  revision: z.string().regex(/^[a-f0-9]{64}$/).optional(),
  day: trainingDaySchema.optional(),
}).refine(({ first, second }) => first !== second);

export async function reuseTrainingAction(input: z.input<typeof inputSchema>): Promise<ReuseState> {
  await requireTrainer();
  const { locale } = await getScreenCopy();
  const en = locale === "en";
  const result = inputSchema.safeParse(input);
  if (!result.success) return { error: en ? "Check your selections." : "Bitte die Auswahl prüfen." };
  const { first, second, title, revision } = result.data;
  let id: string;
  try {
    const { preview, context } = await reviewReuse(first, second, result.data.day, locale);
    if (!revision) return { preview };
    if (revision !== preview.revision) return { error: en ? "Settings have changed. Please review again." : "Vorgaben haben sich geändert. Bitte erneut prüfen." };
    id = second
      ? await combineTrainingSessions({ firstSessionId: first, secondSessionId: second, title, context })
      : await duplicateTrainingSession(first, context);
  } catch (error) {
    return { error: error instanceof ReuseConflict ? error.message : en ? "Unable to reuse this session. Check the group, catalogue and permissions." : "Übernahme nicht möglich. Gruppe, Katalog und Berechtigung prüfen." };
  }
  revalidatePath("/training");
  redirect(`/training/${id}?saved=${second ? "combined" : "duplicated"}`);
}
