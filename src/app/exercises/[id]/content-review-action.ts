"use server";

import { revalidatePath } from "next/cache";
import { reviewSubmission } from "@/domain/exercise/content-review";
import { saveExerciseReview } from "@/server/exercises/content-review-repository";

export async function submitContentReview(_previous: string, form: FormData) {
  const parsed = reviewSubmission.safeParse({
    exerciseId: form.get("exerciseId"),
    lastEvent: form.get("lastEvent"),
    review: {
      revision: form.get("revision"), scopes: form.getAll("scope"),
      decision: form.get("decision"), reason: form.get("reason"),
    },
  });
  if (!parsed.success) return "invalid";
  try {
    if (!await saveExerciseReview(parsed.data)) return "stale";
  } catch { return "failed"; }
  revalidatePath("/exercises/" + parsed.data.exerciseId);
  revalidatePath("/exercises");
  return "saved";
}
