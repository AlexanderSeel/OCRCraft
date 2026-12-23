import type ExcelJS from "exceljs";
import type { MainPartProgramming } from "@/domain/training/model";
import type { TrainingSessionDetail } from "./training-session-repository";
import { mainPartProgrammingSchema } from "./training-draft-schema";

export class TrainingImportError extends Error {}

const SHEET = "Blockplanung";
const fields = [
  ["mode", "Modus"], ["workSeconds", "Arbeit (s)"], ["restSeconds", "Pause (s)"],
  ["rounds", "Runden"], ["scoreMode", "Wertung"], ["roundRestSeconds", "Rundenpause (s)"],
  ["ladderStart", "Start"], ["ladderEnd", "Ende"], ["ladderStep", "Schritt"],
  ["chipperRepsPerExercise", "Wdh. pro Übung"], ["everyValue", "Abstand"], ["everyUnit", "Einheit"],
  ["everyWorkSeconds", "Arbeit je Stopp (s)"], ["everyRestSeconds", "Pause je Stopp (s)"],
  ["partnerMode", "Partnerarbeit"], ["partnerSwitchSeconds", "Wechsel (s)"],
] as const satisfies readonly (readonly [keyof MainPartProgramming, string])[];
const headers = ["Hauptteil", "Titel", ...fields.map(([, label]) => label)];

export function writeWorkbookBlocks(workbook: ExcelJS.Workbook, session: TrainingSessionDetail) {
  const blocks = new Map<number, { title: string; settings: MainPartProgramming | null }>();
  for (const phase of session.phases) {
    if (phase.kind !== "main") continue;
    for (const item of phase.items) {
      const index = item.mainPartIndex ?? 1;
      const title = item.mainPartTitle || `Hauptteil ${index}`;
      const previous = blocks.get(index);
      if (previous && JSON.stringify(previous.settings) !== JSON.stringify(item.programming)) {
        throw new TrainingImportError(`Hauptteil ${index} hat widersprüchliche Vorgaben.`);
      }
      blocks.set(index, { title, settings: item.programming });
    }
  }
  if (!blocks.size) return;
  const sheet = workbook.addWorksheet(SHEET, { views: [{ state: "frozen", xSplit: 2, ySplit: 1 }] });
  sheet.columns = headers.map((header, index) => ({ header, width: index === 1 ? 36 : Math.max(15, header.length + 4) }));
  sheet.getRow(1).font = { bold: true };
  for (const [index, { title, settings }] of blocks) {
    sheet.addRow([index, title, ...fields.map(([key]) => settings?.[key] ?? null)]);
  }
}

export function readWorkbookBlocks(workbook: ExcelJS.Workbook, count: number) {
  const sheet = workbook.getWorksheet(SHEET);
  if (!sheet) return undefined; // Original seven-column club template.
  if (sheet.actualRowCount !== count + 1 || headers.some((label, i) => sheet.getCell(1, i + 1).value !== label)) {
    throw new TrainingImportError("Blockplanung und Hauptteile stimmen nicht überein. Spalten und Anzahl prüfen.");
  }
  return Array.from({ length: count }, (_, i) => {
    const row = sheet.getRow(i + 2);
    const title = row.getCell(2).value;
    if (row.getCell(1).value !== i + 1 || typeof title !== "string" || !title.trim() || title.length > 200) {
      throw new TrainingImportError(`Nummer und Titel in der Blockplanung für Hauptteil ${i + 1} prüfen.`);
    }
    const raw = Object.fromEntries(fields.flatMap(([key], col) => {
      const value = row.getCell(col + 3).value;
      return value == null || value === "" ? [] : [[key, value]];
    }));
    const result = mainPartProgrammingSchema.optional().safeParse(Object.keys(raw).length ? raw : undefined);
    if (!result.success) throw new TrainingImportError(`Blockplanung für Hauptteil ${i + 1} prüfen. Modus, Werte und Einheiten müssen zusammenpassen.`);
    return { title: title.trim(), programming: result.data };
  });
}
