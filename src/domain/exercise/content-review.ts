import { z } from "zod";

export const reviewScopes = ["audience", "coaching", "logistics", "variants"] as const;
const digest = z.string().regex(/^[a-f0-9]{64}$/);
export const reviewDecision = z.object({
  revision: digest,
  decision: z.enum(["approved", "needs-work"]),
  scopes: z.array(z.enum(reviewScopes)).min(1).max(reviewScopes.length),
  reason: z.string().trim().min(1).max(1000),
}).refine((value) => new Set(value.scopes).size === value.scopes.length &&
  (value.decision !== "approved" || value.scopes.length === reviewScopes.length));

export const reviewSubmission = z.object({
  exerciseId: z.string().uuid(),
  lastEvent: z.union([z.literal(""), z.string().uuid()]),
  review: reviewDecision,
});

export type ReviewSubmission = z.infer<typeof reviewSubmission>;
export type ReviewDecision = z.infer<typeof reviewDecision>;
export interface ExerciseReview {
  readonly missingObstacleSetup?: boolean;
  revision: string;
  lastEvent: string;
  latest?: ReviewDecision & { reviewer: string; createdAt: string };
}

export type ExerciseReviewStatus = ReviewDecision["decision"] | "pending" | "changed";

export function reviewStatus(state: ExerciseReview): ExerciseReviewStatus {
  if (state.missingObstacleSetup && state.latest?.decision === "approved") return "changed";
  if (!state.latest) return "pending";
  return state.latest.revision === state.revision ? state.latest.decision : "changed";
}
