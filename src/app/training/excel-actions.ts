"use server";

import { redirect } from "next/navigation";
import { z } from "zod";
import { requireTrainer } from "@/server/auth/identity-service";
import { AUDIENCES, TRAINING_LOCATIONS } from "@/domain/training/model";
import { importTrainingWorkbook, reviewTrainingWorkbook, TrainingImportError } from "@/server/training/training-excel-service";

const settingsSchema = z.object({
  groupId: z.string().uuid().optional(), participantCount: z.coerce.number().int().min(1).max(200),
  age: z.enum(AUDIENCES), location: z.enum(TRAINING_LOCATIONS), noObstacles: z.boolean(),
  finalMinutes: z.coerce.number().int().min(1).max(180).optional(),
});

export type ImportState = {
  error?: string;
  preview?: Awaited<ReturnType<typeof reviewTrainingWorkbook>>["preview"];
};

export async function importTrainingExcelAction(formData: FormData): Promise<ImportState> {
  await requireTrainer();
  const file = formData.get("file");
  const title = String(formData.get("title") ?? "").trim().slice(0,120);
  const settings = settingsSchema.safeParse({
    groupId: formData.get("groupId") || undefined, participantCount: formData.get("participantCount"),
    age: formData.get("age"), location: formData.get("location"),
    finalMinutes: formData.get("finalMinutes") || undefined, noObstacles: formData.has("noObstacles"),
  });
  if (!settings.success || !(file instanceof File) || !file.size || !/\.xlsx$/i.test(file.name)) {
    return { error: "Bitte XLSX-Datei, Gruppe und Dauer prüfen." };
  }
  let sessionId: string;
  try {
    const bytes = new Uint8Array(await file.arrayBuffer());
    const revision = String(formData.get("revision") ?? "");
    if (!revision) return { preview: (await reviewTrainingWorkbook(bytes, title, settings.data)).preview };
    sessionId = (await importTrainingWorkbook(bytes, title, settings.data, revision)).sessionId;
  } catch (error) {
    return { error: error instanceof TrainingImportError ? error.message : "Datei und Gruppenregeln prüfen und die XLSX-Vorlage verwenden." };
  }
  redirect(`/training/${sessionId}?saved=excel-import`);
}
