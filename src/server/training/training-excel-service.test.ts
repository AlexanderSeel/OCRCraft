import ExcelJS from "exceljs";
import { describe, expect, it, vi } from "vitest";
vi.mock("server-only", () => ({}));
const mocks = vi.hoisted(() => ({
  persistTrainingDraftMock: vi.fn().mockResolvedValue("imported-session"),
  planning: vi.fn(),
}));
vi.mock("./training-draft-repository", () => ({ listTrainingEquipmentOptions: async () => [] }));
vi.mock("./training-candidate-service", () => ({ loadPlanningCandidates: mocks.planning }));
vi.mock("./training-session-repository", () => ({ persistTrainingDraft: mocks.persistTrainingDraftMock }));
import { exportTrainingWorkbook, importTrainingWorkbook, reviewTrainingWorkbook } from "./training-excel-service";
import type { TrainingSessionDetail } from "./training-session-repository";

describe("training Excel export", () => {
  it("keeps the template columns and writes explicit phase/subheadings", async () => {
    const session = {
      id: "training-1",
      title: "OCR Grundlagen",
      status: "draft",
      source: "manual",
      totalDurationMinutes: 30,
      locale: "de",
      itemCount: 3,
      createdAt: "2026-09-27T10:00:00.000Z",
      trainerProfile: null,
      groupId: null,
      notes: null,
      routeName: null,
      routeDistanceMetres: null,
      routeSurface: null,
      routeGpsReference: null,
      routeNotes: null,
      updatedAt: "2026-09-27T10:00:00.000Z",
      organizationMode: "solo",
      teamSize: null,
      groupSplitCount: null,
      phases: [
        { id: "warmup", kind: "warmup", title: "Aufwärmen", sortOrder: 0, items: [{ id: "w1", exerciseId: "e1", exerciseName: "Laufen", format: "free", durationMinutes: 5, instructions: "Locker laufen.", levelLabel: null, sortOrder: 0, mainPartIndex: null, mainPartTitle: null, programming: null }] },
        { id: "main", kind: "main", title: "Hauptteil", sortOrder: 1, items: [{ id: "m1", exerciseId: "e2", exerciseName: "Bear Crawl", format: "circuit", durationMinutes: 20, instructions: "Kontrolliert bewegen.", levelLabel: "Standard", sortOrder: 0, mainPartIndex: 1, mainPartTitle: "Hauptteil 1 · Technik", programming: null }] },
        { id: "cooldown", kind: "cooldown", title: "Cooldown & Stretching", sortOrder: 2, items: [{ id: "c1", exerciseId: "e3", exerciseName: "Atmung", format: "free", durationMinutes: 5, instructions: "Ruhig atmen.", levelLabel: null, sortOrder: 0, mainPartIndex: null, mainPartTitle: null, programming: null }] },
      ],
    } satisfies TrainingSessionDetail;

    const workbook = new ExcelJS.Workbook();
    await workbook.xlsx.load(await exportTrainingWorkbook(session) as never);
    const sheet = workbook.getWorksheet("Trainingsvorlage");
    expect(sheet).toBeDefined();
    expect(sheet?.getRow(1).getCell(1).text).toBe("Zeit");
    expect(sheet?.getRow(2).getCell(1).text).toBe("Aufwärmen");
    expect(sheet?.getRow(4).getCell(1).text).toBe("Hauptteil");
    expect(sheet?.getRow(5).getCell(1).text).toContain("Hauptteil 1");
    expect(sheet?.getRow(7).getCell(1).text).toBe("Cooldown & Stretching");
  });

  it("round-trips exported phase headings into an imported draft", async () => {
    const source = {
      id: "training-2", title: "Roundtrip", status: "draft", source: "manual", totalDurationMinutes: 30, locale: "de", itemCount: 3,
      createdAt: "2026-09-27T10:00:00.000Z", trainerProfile: null, groupId: null, notes: null, routeName: null, routeDistanceMetres: null,
      routeSurface: null, routeGpsReference: null, routeNotes: null, updatedAt: "2026-09-27T10:00:00.000Z", organizationMode: "solo", teamSize: null,
      groupSplitCount: null,
      phases: [
        { id: "w", kind: "warmup", title: "Aufwärmen", sortOrder: 0, items: [{ id: "w1", exerciseId: "w1", exerciseName: "Laufen", format: "free", durationMinutes: 5, instructions: "Locker.", levelLabel: null, sortOrder: 0, mainPartIndex: null, mainPartTitle: null, programming: null }], },
        { id: "m", kind: "main", title: "Hauptteil", sortOrder: 1, items: [{ id: "m1", exerciseId: "m1", exerciseName: "Bear Crawl", format: "partner", durationMinutes: 20, instructions: "Kontrolliert.", levelLabel: null, sortOrder: 0, mainPartIndex: 1, mainPartTitle: "Ausdauer", programming: { mode: "interval", workSeconds: 30, restSeconds: 15, rounds: 8, partnerMode: "alternating", partnerSwitchSeconds: 30 } }], },
        { id: "c", kind: "cooldown", title: "Cooldown & Stretching", sortOrder: 2, items: [{ id: "c1", exerciseId: "c1", exerciseName: "Atmung", format: "free", durationMinutes: 5, instructions: "Ruhig.", levelLabel: null, sortOrder: 0, mainPartIndex: null, mainPartTitle: null, programming: null }], },
      ],
    } satisfies TrainingSessionDetail;
    const buffer = await exportTrainingWorkbook(source);
    const candidates = source.phases.map((phase) => ({
      id: phase.items[0].exerciseId, name: phase.items[0].exerciseName, defaultPhase: phase.kind,
      riskLevel: "low", minAge: 6, bodyRegions: [], equipment: [], equipmentRequirements: [], stationCapacity: 8,
    }));
    mocks.planning.mockResolvedValue({ candidates, rules: undefined });
    const data = new Uint8Array(buffer);
    const settings = { age: "mixed", participantCount: 16, location: "outdoor", noObstacles: false } as const;
    const { preview, draft, request } = await reviewTrainingWorkbook(data, "Importierter Roundtrip", settings);
    const main = source.phases[1].items[0];
    expect(draft.session.phases[1].items[0]).toMatchObject({ mainPartTitle: "Ausdauer", programming: main.programming });
    expect(request).toMatchObject({ organizationMode: "team", teamSize: 2 });
    expect(request.mainPartProgramming).toEqual([main.programming]);
    expect(preview.blocks?.[0].en).toContain("15s rest");

    const workbook = new ExcelJS.Workbook();
    await workbook.xlsx.load(buffer as never);
    const blocks = workbook.getWorksheet("Blockplanung")!;
    blocks.getCell("D2").value = -1;
    await expect(reviewTrainingWorkbook(new Uint8Array(await workbook.xlsx.writeBuffer()), "", settings))
      .rejects.toThrow("Blockplanung");
    workbook.removeWorksheet(blocks.id);
    const legacy = await reviewTrainingWorkbook(new Uint8Array(await workbook.xlsx.writeBuffer()), "", settings);
    expect(legacy.preview.blocks).toBeUndefined();
    expect(preview).toMatchObject({ participantCount: 16, minAge: 6, finalMinutes: 5, totalMinutes: 30 });
    expect(preview.rows.map((row) => row.durationMinutes)).toEqual([5,20,5]);
    await expect(importTrainingWorkbook(data, "Importierter Roundtrip", { ...settings, participantCount: 18 }, preview.revision)).rejects.toThrow("erneut prüfen");
    const result = await importTrainingWorkbook(data, "Importierter Roundtrip", settings, preview.revision);
    mocks.planning.mockResolvedValue({ candidates: candidates.slice(1), rules: undefined });
    await expect(reviewTrainingWorkbook(data, "", settings)).rejects.toThrow("Laufen");
    expect(result).toEqual({ sessionId: "imported-session", matchedExercises: 3, phaseCount: 3 });
    expect(mocks.persistTrainingDraftMock).toHaveBeenCalledOnce();
  });
});
