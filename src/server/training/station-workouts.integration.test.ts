import { createHash } from "node:crypto";
import { copyFile, mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";
import { expect, it } from "vitest";
import { formatAgeRange, normalizeTrainingDraftRequest } from "@/components/training/quick-create-draft-client";
import { TRAINING_TEMPLATES } from "@/domain/training/training-template-catalog";
import { getPlannedDurationMinutes, validateTrainingSession } from "@/domain/training/validation";
import { analyzeMainPartProgramming } from "@/domain/training/programming-math";
import { planningHolds, releasedForPlanning } from "../exercises/planning-release-core";
import { runSeedCompletenessQuery } from "../exercises/seed-completeness-core";
import { filterCandidatesForClubRules } from "@/domain/training/club-rules";
import { DEFAULT_CLUB_TRAINING_RULES } from "@/domain/training/validation";
import { runTrainingEquipmentOptionsQuery } from "./training-draft-catalog-core";
import { filterCandidatesForDeclaredEquipment } from "./training-candidate-constraints";
import { runTrainingDraftCandidateQuery } from "./training-draft-candidate-core";
import { trainingDraftRequestSchema } from "./training-draft-schema";
import { composeStructuredSportsTrainingDraft } from "./structured-sports-training-composer";
import { applyMainPartProgramming } from "./main-part-programming";

it("keeps station proposals pending and builds the workouts with eligible stations in both languages", async () => {
  const temp = await mkdtemp(path.join(tmpdir(), "ocr-stations-"));
  const file = path.join(temp, "seed.duckdb");
  try {
    await copyFile(path.resolve("data/ocrcraft.initial.duckdb"), file);
    const db = await DuckDBInstance.create(file, { threads: "1" });
    const c = await db.connect();
    try {
      const current = Number((await c.runAndReadAll("SELECT max(version) FROM schema_migrations")).getRows()[0][0]);
      const dir = "src/server/db/migrations";
      for (const name of (await readdir(dir)).sort()) {
        if (Number(name.slice(0,3)) > current) await c.run(await readFile(path.join(dir,name), "utf8"));
      }
      const proposals = (await runSeedCompletenessQuery(c)).filter(({ seedKey }) => seedKey.startsWith("circuit-"));
      expect(proposals).toHaveLength(4);
      expect(proposals.flatMap(({ missingFields }) => missingFields)).toEqual([]);
      const held = await planningHolds(c);
      expect(proposals.every(({ exerciseId }) => held.has(exerciseId))).toBe(true);
      const images = await c.runAndReadAll(`
        SELECT storage_uri, sha256, review_status, is_primary FROM exercise_media_assets
        WHERE starts_with(storage_key,'named/stations/')
      `);
      expect(images.getRows().length).toBeGreaterThanOrEqual(16);
      for (const [uri, hash, status, primary] of images.getRows()) {
        expect([status,primary]).toEqual(["pending",false]);
        expect(createHash("sha256").update(await readFile("public" + uri)).digest("hex")).toBe(hash);
      }

      for (const locale of ["de", "en"] as const) {
        const stock = (await runTrainingEquipmentOptionsQuery(c,locale)).flatMap((option) =>
          option.quantityAvailable == null ? [] : [{ equipmentId: option.id, quantityAvailable: option.quantityAvailable }]);
        for (const t of TRAINING_TEMPLATES) {
          const w = t.workout;
          if (!w) continue;
          const request = trainingDraftRequestSchema.parse(normalizeTrainingDraftRequest({
            ...t, templateKey: t.key, locale, groupType: t.audience, ageRange: formatAgeRange(t.minAge,t.maxAge),
            participantCount: t.defaultParticipants, preferredExerciseIds: [], mainPartCount: w.counts.length,
            mainPartExerciseCounts: w.counts, mainPartProgramming: w.counts.map(() => w.programming),
          }));
          const candidates = await releasedForPlanning(c, await runTrainingDraftCandidateQuery(c, request));
          const pool = filterCandidatesForDeclaredEquipment(
            filterCandidatesForClubRules(request, candidates, DEFAULT_CLUB_TRAINING_RULES), stock);

          const draft = composeStructuredSportsTrainingDraft(request, pool);
          const { session } = applyMainPartProgramming(request, draft);
          const main = session.phases[1].items;
          const keys = new Map(pool.map((candidate) => [candidate.id,candidate.seedKey]));
          expect(main.map((item) => keys.get(item.exercise.id)), t.key).toEqual(w.stations);
          expect(main.every((item) => item.format === t.formats[0])).toBe(true);
          expect(getPlannedDurationMinutes(session)).toBe(t.durationMinutes);
          expect(validateTrainingSession(session, DEFAULT_CLUB_TRAINING_RULES, stock).filter((issue) => issue.severity === "error")).toEqual([]);
          if (t.formats[0] === "tabata") {
            expect(main.map((item) => item.mainPartIndex)).toEqual([1,2,3,4]);
            for (const item of main) {
              expect(item.durationMinutes).toBe(5);
              expect(analyzeMainPartProgramming(item.programming!, item.durationMinutes * 60, 1).summary).toContain("8 vollständige Zyklen");
            }
          }
          const preferred = pool.find((candidate) => candidate.seedKey === w.stations[2])!;
          const custom = composeStructuredSportsTrainingDraft({ ...request, preferredExerciseIds: [preferred.id] }, pool);
          expect(custom.session.phases[1].items[0].exercise.id).toBe(preferred.id);
          const eligible = pool.filter((candidate) => candidate.seedKey !== w.stations[0]);
          const alternative = composeStructuredSportsTrainingDraft(request, eligible);
          expect(alternative.session.phases[1].items.every((item) =>
            item.exercise.riskLevel === "low" && keys.get(item.exercise.id) !== w.stations[0])).toBe(true);
        }
      }
    } finally { c.closeSync(); db.closeSync(); }
  } finally { await rm(temp, { recursive: true, force: true }); }
}, 120_000);
