import "server-only";

import { readWorkbookBlocks, writeWorkbookBlocks, TrainingImportError } from "./workbook-blocks";
import { buildProgrammingWarnings, mainPartProgrammingLabel } from "./main-part-programming";
export { TrainingImportError } from "./workbook-blocks";
import ExcelJS from "exceljs";
import JSZip from "jszip";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { listClubGroups } from "@/server/groups/group-repository";
import { workbookDurations } from "@/domain/training/workbook-timing";
import { listTrainingEquipmentOptions } from "./training-draft-repository";
import { loadPlanningCandidates } from "./training-candidate-service";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { persistTrainingDraft, type TrainingSessionDetail } from "./training-session-repository";
import { validateTrainingSession } from "@/domain/training/validation";
import { inferTrainingPhase, toExerciseReference, type TrainingDraft } from "@/domain/training/draft";
import {
  TRAINING_PHASE_LABELS,
  TRAINING_FORMATS, TRAINING_PHASES,
  type TrainingPhaseKind,
  type TrainingSession,
} from "@/domain/training/model";

const TEMPLATE_PATH = path.join(process.cwd(), "public", "templates", "Trainingsplanung_Vorlage.xlsx");
const HEADERS = ["Zeit", "Bezeichnung der Übung", "Begründung bzw. Ziel/Zweck", "Beschreibung der Übung", "Bild der Übung", "Aufstellung der TN", "Notwendiges Material"] as const;

async function excelJsCompatibleBytes(input: Uint8Array): Promise<Buffer> {
  const zip = await JSZip.loadAsync(input as never);
  const xmlFiles = Object.values(zip.files).filter((file) => file.name.endsWith(".xml"));
  await Promise.all(xmlFiles.map(async (file) => {
    const xml = await file.async("string");
    // The supplied template uses a prefixed default spreadsheet namespace.
    // ExcelJS 4.x expects the same XML with unprefixed element names.
    zip.file(file.name, xml.replaceAll("xmlns:x=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"", "").replaceAll(/<\/?x:/g, (tag) => tag.replace("x:", "")));
  }));
  return await zip.generateAsync({ type: "nodebuffer" });
}

export interface ImportedTrainingResult {
  readonly sessionId: string;
  readonly matchedExercises: number;
  readonly phaseCount: number;
}

interface ImportedRow {
  readonly rowNumber: number;
  readonly name: string;
  readonly purpose: string;
  readonly instructions: string;
  readonly arrangement: string;
  readonly material: string;
  readonly total: number | null;
  readonly startMinute: number | null;
  readonly phase: TrainingPhaseKind;
  readonly mainPartIndex: number;
  readonly mainPartTitle: string;
}

function cellText(row: ExcelJS.Row, column: number): string {
  const value = row.getCell(column).value;
  if (value == null) return "";
  if (typeof value === "object" && "text" in value) return String(value.text ?? "").trim();
  return String(value).trim();
}

function phaseFromText(value: string): TrainingPhaseKind | null {
  const normalized = value.toLocaleLowerCase("de-DE");
  if (/cool[- ]?down|cooldown|stretching|regeneration/.test(normalized)) return "cooldown";
  if (/hauptteil|zirkel|main part/.test(normalized)) return "main";
  if (/aufwärm|warm[- ]?up|mobilisation|aktivierung/.test(normalized)) return "warmup";
  return null;
}

function parseStartMinute(value: string): number | null {
  const match = value.match(/^(\d+)(?:\s*\/\s*\d+)?$/);
  if (!match) return null;
  const minute = Number(match[1].replace(",", "."));
  return Number.isFinite(minute) ? Math.max(0, minute) : null;
}

function phaseHeader(value: string): { readonly phase: TrainingPhaseKind; readonly title: string } | null {
  const phase = phaseFromText(value);
  if (!phase) return null;
  const title = value.replace(/\s+/g, " ").trim();
  return { phase, title: title || TRAINING_PHASE_LABELS[phase] };
}

function worksheetHasData(worksheet: ExcelJS.Worksheet): boolean {
  for (let rowNumber = 2; rowNumber <= worksheet.rowCount; rowNumber += 1) {
    let hasValue = false;
    worksheet.getRow(rowNumber).eachCell({ includeEmpty: false }, (cell) => {
      if (cell.value != null && String(cell.value).trim() !== "") hasValue = true;
    });
    if (hasValue) return true;
  }
  return false;
}

function copyStyle(source: ExcelJS.Cell, target: ExcelJS.Cell): void {
  target.style = { ...source.style };
  target.alignment = { ...source.alignment };
  target.border = { ...source.border };
  target.fill = { ...source.fill };
  target.font = { ...source.font };
}

export async function exportTrainingWorkbook(session: TrainingSessionDetail): Promise<ArrayBuffer> {
  const workbook = new ExcelJS.Workbook();
  await workbook.xlsx.load(await excelJsCompatibleBytes(await readFile(TEMPLATE_PATH)) as never);
  const worksheet = workbook.getWorksheet("Trainingsvorlage") ?? workbook.worksheets[0] ?? workbook.addWorksheet("Trainingsvorlage");
  const templateRow = worksheet.getRow(2);
  const headerRow = worksheet.getRow(1);
  for (let rowNumber = 2; rowNumber <= worksheet.rowCount; rowNumber += 1) worksheet.getRow(rowNumber).values = [];
  let nextRowNumber = 2;
  const appendRow = (values: readonly unknown[]): ExcelJS.Row => {
    const row = worksheet.getRow(nextRowNumber);
    row.values = values as ExcelJS.CellValue[];
    nextRowNumber += 1;
    return row;
  };
  worksheet.views = [{ state: "frozen", ySplit: 1 }];
  worksheet.autoFilter = { from: "A1", to: "G1" };
  worksheet.columns = [
    { key: "time", width: 12 }, { key: "name", width: 30 }, { key: "purpose", width: 38 },
    { key: "instructions", width: 72 }, { key: "image", width: 28 }, { key: "arrangement", width: 30 }, { key: "material", width: 38 },
  ];
  HEADERS.forEach((header, index) => { headerRow.getCell(index + 1).value = header; });

  const totalMinutes = Math.max(1, session.totalDurationMinutes);
  let elapsed = 0;

  let lastMainPart = 0;
  for (const phase of session.phases) {
    const phaseRow = appendRow([null, TRAINING_PHASE_LABELS[phase.kind], null, null, null, null, null]);
    worksheet.mergeCells(`A${phaseRow.number}:G${phaseRow.number}`);
    phaseRow.height = 24;
    const phaseCell = phaseRow.getCell(1);
    phaseCell.value = TRAINING_PHASE_LABELS[phase.kind];
    phaseCell.font = { name: "Aptos", size: 14, bold: true, color: { argb: "FFFFFFFF" } };
    phaseCell.fill = { type: "pattern", pattern: "solid", fgColor: { argb: "FF334155" } };
    phaseCell.alignment = { vertical: "middle", horizontal: "left" };

    for (const item of phase.items) {
      if (phase.kind === "main" && (item.mainPartIndex ?? 1) !== lastMainPart) {
        lastMainPart = item.mainPartIndex ?? 1;
        const subRow = appendRow([null, item.mainPartTitle || `Hauptteil ${lastMainPart}`, null, null, null, null, null]);
        worksheet.mergeCells(`A${subRow.number}:G${subRow.number}`);
        subRow.height = 20;
        subRow.getCell(1).value = `Hauptteil ${lastMainPart}`;
        subRow.getCell(1).font = { name: "Aptos", size: 11, bold: true, color: { argb: "FF334155" } };
        subRow.getCell(1).fill = { type: "pattern", pattern: "solid", fgColor: { argb: "FFE2E8F0" } };
      }
      const row = appendRow([
        `${elapsed}/${totalMinutes}`,
        item.exerciseName,
        [item.format ? `Format: ${item.format}` : "", item.levelLabel ? `Level: ${item.levelLabel}` : ""].filter(Boolean).join(" · "),
        item.instructions ?? "",
        null,
        phase.kind === "main" ? item.mainPartTitle || `Hauptteil ${item.mainPartIndex ?? 1}` : phase.title,
        item.format ? `Format: ${item.format}` : "",
      ]);
      row.height = 72;
      row.eachCell({ includeEmpty: true }, (cell, index) => {
        copyStyle(templateRow.getCell(index), cell);
        cell.alignment = { ...(cell.alignment ?? {}), vertical: "top", wrapText: true };
      });
      elapsed += Math.max(1, Math.round(item.durationMinutes));
    }
  }
  writeWorkbookBlocks(workbook, session);
  workbook.creator = "OCRCraft";
  workbook.subject = "OCRCraft Trainingsplanung";
  workbook.title = session.title;
  return new Uint8Array(await workbook.xlsx.writeBuffer()).buffer as ArrayBuffer;
}

async function parseTrainingWorkbook(buffer: Uint8Array) {
  const workbook = new ExcelJS.Workbook();
  // ExcelJS ships a pre-Node-24 Buffer declaration; the runtime value is a
  // regular Node Buffer and is safe at this third-party boundary.
  await workbook.xlsx.load(await excelJsCompatibleBytes(buffer) as never);
  const preferredWorksheet = workbook.getWorksheet("Trainingsvorlage");
  const worksheet = preferredWorksheet && worksheetHasData(preferredWorksheet)
    ? preferredWorksheet
    : workbook.worksheets.find(worksheetHasData);
  if (!worksheet) throw new TrainingImportError("Die Datei enthält kein Trainingsblatt.");
  const header = HEADERS.map((_, index) => cellText(worksheet.getRow(1), index + 1));
  if (header[0] !== HEADERS[0] || header[1] !== HEADERS[1] || header[3] !== HEADERS[3]) {
    throw new TrainingImportError("Die Excel-Datei entspricht nicht der Trainingsplanung-Vorlage.");
  }

  const rows: ImportedRow[] = [];
  let phase: TrainingPhaseKind = "warmup";
  let mainPartIndex = 1;
  const hasBlocks = Boolean(workbook.getWorksheet("Blockplanung"));
  let mainPartTitle = "Hauptteil";
  for (let rowNumber = 2; rowNumber <= worksheet.rowCount; rowNumber += 1) {
    const row = worksheet.getRow(rowNumber);
    const values = Array.from({ length: 7 }, (_, index) => cellText(row, index + 1));
    if (values.every((value) => !value)) continue;
    const combined = values.slice(0, 4).join(" ");
    const heading = phaseHeader(values[1]) ?? phaseHeader(combined);
    if (heading && parseStartMinute(values[0]) == null && (!values[0] || !values[3] || values[0] === values[1])) {
      phase = heading.phase;
      if (phase === "main") {
        const indexMatch = heading.title.match(/(?:hauptteil|part)\s*(\d+)/i);
        mainPartIndex = indexMatch ? Number(indexMatch[1]) : Math.max(1, mainPartIndex);
        mainPartTitle = heading.title;
      }
      continue;
    }
    if (!values[1]) continue;
    const itemMainPart = hasBlocks ? mainPartIndex : phase === "main" ? Math.max(1, Number(values[1].match(/(?:station|teil|part)\s*(\d+)/i)?.[1] ?? mainPartIndex)) : 0;
    if (phase === "main" && itemMainPart !== mainPartIndex) {
      mainPartIndex = itemMainPart;
      mainPartTitle = `Hauptteil ${mainPartIndex}`;
    }
    const total = values[0].match(/\/\s*(\d+)$/);
    rows.push({ total: total ? Number(total[1]) : null, rowNumber, name: values[1], purpose: values[2], instructions: values[3], arrangement: values[5], material: values[6], startMinute: parseStartMinute(values[0]), phase, mainPartIndex, mainPartTitle });
  }
  if (!rows.length) throw new TrainingImportError("Das Trainingsblatt enthält keine Übungszeilen.");
  const parts = Math.max(1, ...rows.filter((row) => row.phase === "main").map((row) => row.mainPartIndex));
  if (parts > 4) throw new TrainingImportError("Höchstens vier Hauptteile sind möglich.");
  return { title: workbook.title?.trim() || "Importiertes Training", rows, parts, blocks: readWorkbookBlocks(workbook, parts) };
}

export interface ImportSettings {
  groupId?: string;
  participantCount: number;
  age: "mixed" | "kids" | "youth" | "adults";
  finalMinutes?: number;
  location: "outdoor" | "indoor" | "mixed";
  noObstacles: boolean;
}



export async function reviewTrainingWorkbook(buffer: Uint8Array, title: string, settings: ImportSettings) {
  const parsed = await parseTrainingWorkbook(buffer);
  const durations = workbookDurations(parsed.rows, settings.finalMinutes);
  if (!durations) throw new TrainingImportError("Zeitangaben prüfen. Ab 0 fortlaufende Startminuten mit gleicher Gesamtzeit verwenden, etwa 0/75 und 10/75. Bei fehlender Gesamtzeit die letzte Dauer angeben.");
  const totalMinutes = durations.reduce((sum, duration) => sum + duration, 0);
  const group = settings.groupId ? (await listClubGroups(false)).find((item) => item.id === settings.groupId) : undefined;
  if (settings.groupId && !group) throw new TrainingImportError("Diese Gruppe ist nicht mehr aktiv.");
  const audience = group?.audience ?? settings.age;
  const minAge = group?.minAge ?? { kids: 6, youth: 9, mixed: 6, adults: 18 }[audience];
  const maxAge = group ? group.maxAge ?? undefined : { kids: 9, youth: 14, mixed: undefined, adults: undefined }[audience];
  const inventory = await listTrainingEquipmentOptions();
  const stock = new Map(inventory.flatMap((item) => item.quantityAvailable == null ? [] : [[item.id, item.quantityAvailable] as const]));
  for (const item of group?.defaultEquipment ?? []) {
    stock.set(item.equipmentId, Math.min(stock.get(item.equipmentId) ?? Infinity, item.quantityAvailable));
  }
  const main = parsed.rows.filter((row) => row.phase === "main");
  const { parts, blocks } = parsed;
  const formats = parsed.rows.map((row) => {
    const raw = row.material.match(/^Format:\s*(\S+)/i)?.[1] ?? "free";
    const format = TRAINING_FORMATS.find((item) => item === raw);
    if (!format) throw new TrainingImportError(`Unbekanntes Format in Zeile ${row.rowNumber}.`);
    return format;
  });
  const mainFormats = [...new Set(formats.filter((_, index) => parsed.rows[index].phase === "main"))];
  const pairUp = !group && mainFormats.includes("partner");
  const result = trainingDraftRequestSchema.safeParse({
    groupId: group?.id, audience, minAge, maxAge, participantCount: settings.participantCount,
    organizationMode: pairUp ? "team" : group?.defaultOrganizationMode, teamSize: pairUp ? 2 : group?.defaultTeamSize ?? undefined,
    groupSplitCount: group?.defaultGroupSplitCount ?? undefined,
    durationMinutes: totalMinutes, goals: ["OCR"], bodyRegions: [], preferredExerciseIds: [],
    formats: mainFormats,
    intensity: "balanced", location: settings.location,
    availableEquipment: [...stock].map(([equipmentId, quantityAvailable]) => ({ equipmentId, quantityAvailable })),
    availableObstacleExerciseIds: settings.noObstacles ? [] : undefined,
    warmupExerciseCount: parsed.rows.filter((row) => row.phase === "warmup").length,
    cooldownExerciseCount: parsed.rows.filter((row) => row.phase === "cooldown").length,
    mainPartProgramming: blocks?.map((block) => block.programming ?? { mode: "standard" }),
    mainPartCount: parts, mainPartExerciseCounts: Array.from({ length: parts }, (_, i) =>
      main.filter((row) => row.mainPartIndex === i + 1).length),
  });
  if (!result.success) throw new TrainingImportError("Gruppengröße, Phasen, Format und Dauer (30–180 Minuten) prüfen. Pro Hauptteil sind 1–8 Übungen möglich.");
  const request = result.data;
  const { candidates, rules } = await loadPlanningCandidates(request);
  const allItems = parsed.rows.map((row, i) => {
    const matches = candidates.filter((candidate) =>
      candidate.name.toLocaleLowerCase("de-DE") === row.name.toLocaleLowerCase("de-DE") &&
      inferTrainingPhase(candidate) === row.phase);
    if (matches.length !== 1) throw new TrainingImportError(`Zeile ${row.rowNumber} · ${row.name} ist für Gruppe, Phase und Ort nicht eindeutig verfügbar. Prüfe Alter, Freigabe und Material.`);
    return {
      exercise: toExerciseReference(matches[0]), durationMinutes: durations[i], format: formats[i],
      instructions: row.instructions || row.purpose || undefined,
      mainPartIndex: row.phase === "main" ? row.mainPartIndex : undefined,
      mainPartTitle: row.phase === "main" ? blocks?.[row.mainPartIndex - 1]?.title ?? row.mainPartTitle : undefined,
      programming: row.phase === "main" ? blocks?.[row.mainPartIndex - 1]?.programming : undefined,
      levelLabel: row.purpose.match(/(?:^| · )Level: (.+)$/)?.[1],
    };
  });
  const session: TrainingSession = {
    id: randomUUID(), title: title.trim() || parsed.title,
    group: { id: group?.id ?? "imported", name: group?.name ?? "Importierte Gruppe", audience, minAge, maxAge,
      participantCount: request.participantCount, organizationMode: request.organizationMode,
      teamSize: request.teamSize, groupSplitCount: request.groupSplitCount },
    totalDurationMinutes: totalMinutes, focus: [], phases: TRAINING_PHASES.map((kind, sortOrder) => ({
      id: randomUUID(), kind, title: TRAINING_PHASE_LABELS[kind], sortOrder,
      items: allItems.flatMap((item, index) => parsed.rows[index].phase === kind ? [{ ...item, id: randomUUID() }] : []),
    })),
  };
  const validationIssues = validateTrainingSession(session, rules, request.availableEquipment);
  const blocking = validationIssues.filter((issue) => issue.severity === "error");
  if (blocking.length) throw new TrainingImportError(blocking.map((issue) => issue.message).join(" "));
  const warnings = [
    ...validationIssues.map((issue) => issue.message),
    ...buildProgrammingWarnings(session.phases.find((p) => p.kind === "main")?.items ?? [],
      request.participantCount, request.formats.includes("partner"), request.locale),
  ];
  const draft: TrainingDraft = { source: "deterministic", session, validationIssues, warnings };
  const revision = createHash("sha256").update(buffer).update(JSON.stringify([session.title, session.group, request, allItems, warnings])).digest("hex");
  const preview = {
    revision, title: session.title, group: session.group.name, audience, minAge, participantCount: request.participantCount,
    totalMinutes, finalMinutes: durations[durations.length - 1], warnings,
    blocks: blocks?.map(({ title, programming }) => ({
      title, de: mainPartProgrammingLabel(programming, "de"), en: mainPartProgrammingLabel(programming, "en"),
    })),
    rows: allItems.map(({ exercise, durationMinutes }, index) => ({
      name: exercise.name, phase: parsed.rows[index].phase, durationMinutes, capacity: exercise.stationCapacity,
      equipment: exercise.equipmentRequirements?.map((r) => r.quantityPerStation + " × " + r.name) ?? [],
    })),
  };
  return { draft, request, preview };
}

export async function importTrainingWorkbook(buffer: Uint8Array, title: string, settings: ImportSettings, revision: string): Promise<ImportedTrainingResult> {
  const { draft, request, preview } = await reviewTrainingWorkbook(buffer, title, settings);
  if (revision !== preview.revision) throw new TrainingImportError("Datei, Gruppe oder Katalog geändert. Bitte erneut prüfen.");
  const sessionId = await persistTrainingDraft(draft, {
    title: draft.session.title, source: "manual", groupId: request.groupId, notes: "Excel-Import aus Trainingsplanung-Vorlage",
    generation: { builderMode: "local", request, trainerReviewed: true },
  });
  return { sessionId, matchedExercises: new Set(preview.rows.map((row) => row.name)).size, phaseCount: draft.session.phases.length };
}
