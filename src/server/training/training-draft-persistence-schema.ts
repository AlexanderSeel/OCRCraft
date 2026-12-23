import { z } from "zod";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { trainingPhaseRegenerationSchema } from "./training-phase-regeneration-schema";

export const trainingDraftPersistenceSchema = z.object({
  saveId: z.string().regex(/^[a-f0-9]{32}$/).optional(),
  request: trainingDraftRequestSchema.refine((request) => request.builderMode === "local"),
  reviewed: trainingPhaseRegenerationSchema.shape.current.optional(),
  title: z.string().trim().min(1).max(120).optional(),
  groupId: z.string().uuid().optional(),
}).refine(
  (value) => value.groupId === value.request.groupId,
  {
    message: "Die gespeicherte Trainingsgruppe muss der validierten Regelgruppe entsprechen.",
    path: ["groupId"],
  },
);

export type TrainingDraftPersistenceRequest = z.infer<typeof trainingDraftPersistenceSchema>;
