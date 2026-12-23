import { proposeStationChanges } from "@/server/training/station-review";
import { getOptionalCurrentActor } from "@/server/auth/identity-service";
import { z } from "zod";
import { reviewAiSelection, reviewLocalSelection } from "@/server/training/training-draft-service";
import { reviewedAiTrainingPersistenceSchema } from "@/server/training/reviewed-training-draft-schema";
import { trainingDraftPersistenceSchema } from "@/server/training/training-draft-persistence-schema";

// Rebuild the preview without writing a session or calling an AI provider.
const reviewSchema = z.union([
  trainingDraftPersistenceSchema.refine((value) => value.reviewed != null).transform((input) => ({ mode: "local" as const, input })),
  reviewedAiTrainingPersistenceSchema.transform((input) => ({ mode: "ai" as const, input })),
]);

export async function POST(request: Request) {
  if (!await getOptionalCurrentActor()) return new Response(null, { status: 403 });
  const parsed = reviewSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return Response.json({ error: "invalid-selection" }, { status: 400 });
  try {
    const adjust = new URL(request.url).searchParams.get("adjust") === "stations";
    const proposal = adjust ? await proposeStationChanges(parsed.data.input) : undefined;
    if (adjust && !proposal) return Response.json({ changes: [] });
    const selection = proposal ? reviewSchema.parse(proposal.input) : parsed.data;
    const draft = selection.mode === "local"
      ? await reviewLocalSelection(selection.input)
      : await reviewAiSelection(selection.input);
    return Response.json(proposal ? { changes: proposal.changes, draft } : draft);
  } catch (error) {
    return Response.json({
      error: "review-failed",
      message: error instanceof Error ? error.message : undefined,
    }, { status: 422 });
  }
}
