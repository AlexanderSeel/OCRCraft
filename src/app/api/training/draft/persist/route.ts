import { NextRequest, NextResponse } from "next/server";
import {
  createAndPersistDeterministicTrainingDraft,
  persistReviewedAiTrainingDraft,
} from "@/server/training/training-draft-service";
import { trainingDraftPersistenceSchema } from "@/server/training/training-draft-persistence-schema";
import { reviewedAiTrainingPersistenceSchema } from "@/server/training/reviewed-training-draft-schema";

export const dynamic = "force-dynamic";

function requestsAi(body: unknown): boolean {
  if (body == null || typeof body !== "object") return false;
  const request = (body as { readonly request?: unknown }).request;
  return request != null
    && typeof request === "object"
    && (request as { readonly builderMode?: unknown }).builderMode === "ai";
}

export async function POST(request: NextRequest) {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return NextResponse.json(
      { error: "invalid-json", message: "Die Anfrage enthält kein gültiges JSON." },
      { status: 400 },
    );
  }

  const aiMode = requestsAi(body);
  const invalid = (issues: unknown) => NextResponse.json({
    error: "invalid-training-persistence-request",
    message: aiMode
      ? "Der geprüfte AI-Entwurf ist unvollständig oder wurde seit der Vorschau verändert."
      : "Der Trainingsentwurf kann mit diesen Angaben nicht gespeichert werden.",
    issues,
  }, { status: 400 });

  try {
    if (aiMode) {
      const parsed = reviewedAiTrainingPersistenceSchema.safeParse(body);
      if (!parsed.success) return invalid(parsed.error.flatten());
      return NextResponse.json(await persistReviewedAiTrainingDraft(parsed.data), { status: 201 });
    }
    const parsed = trainingDraftPersistenceSchema.safeParse(body);
    if (!parsed.success) return invalid(parsed.error.flatten());
    return NextResponse.json(await createAndPersistDeterministicTrainingDraft(parsed.data), { status: 201 });
  } catch (error) {
    return NextResponse.json(
      {
        error: "training-persistence-failed",
        message: error instanceof Error ? error.message : "Trainingsentwurf konnte nicht gespeichert werden.",
      },
      { status: 422 },
    );
  }
}
