import { copyFile, mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";
import { it, expect } from "vitest";
import { CLUB_VENUE_IDS, effectiveTrainingLocation } from "@/domain/training/club-venues";
import { validateTrainingSession, getPlannedDurationMinutes } from "@/domain/training/validation";
import { trainingDraftRequestSchema } from "../training/training-draft-schema";
import { composeSportsTrainingDraft } from "../training/sports-training-composer";
import { composeStructuredSportsTrainingDraft } from "../training/structured-sports-training-composer";
import { composeAiTrainingDraft } from "../training/ai-training-composer";
import { reviewScopes } from "@/domain/exercise/content-review";
import { auditOutdoorCoverage } from "../../../scripts/planning-coverage";
import { runSeedCompletenessQuery } from "./seed-completeness-core";
import { appendExerciseReview, readExerciseReviews } from "./content-review-core";
import { checkSessionCatalog, planningHolds } from "./planning-release-core";
import { runTrainingDraftCandidateQuery } from "../training/training-draft-candidate-core";
import { filterCandidatesForDeclaredEquipment } from "../training/training-candidate-constraints";

it("keeps all 12 proposals out of planning until reviewed and enforces changes at save time", async () => {
  const temp = await mkdtemp(path.join(tmpdir(), "ocr-six-"));
  const file = path.join(temp, "seed.duckdb");
  try {
    await copyFile(path.resolve("data/ocrcraft.initial.duckdb"), file);
    const db = await DuckDBInstance.create(file);
    const c = await db.connect();
    try {
      if (!(await c.runAndReadAll("SELECT 1 FROM schema_migrations WHERE version=94")).getRows().length) {
        await c.run(await readFile("src/server/db/migrations/094_mixed_six_outdoor.sql", "utf8"));
      }
      const proposals = (await runSeedCompletenessQuery(c)).filter(({ seedKey }) => seedKey.startsWith("mixed6-"));
      expect(proposals).toHaveLength(12);
      expect(proposals.flatMap(({ missingFields }) => missingFields)).toEqual([]);
      const ids = proposals.map(({ exerciseId }) => exerciseId);
      const before = await planningHolds(c);
      expect(ids.every((id) => before.has(id))).toBe(true);
      const states = await readExerciseReviews(c, ids);
      const actor = { id: "fixture", displayName: "Test" };
      for (const id of ids) {
        const { revision, lastEvent } = states.get(id)!;
        expect(await appendExerciseReview(c, { exerciseId: id, lastEvent,
          review: { revision, decision: "approved", scopes: [...reviewScopes], reason: "Test only" } }, actor)).toBe(true);
      }
      const coverage = await auditOutdoorCoverage(c);
      const excludedIds = await planningHolds(c);
      for (const locale of ["de","en"] as const) {
        const mixed = coverage.find((row) => row.locale === locale && row.audience === "mixed" && row.minAge === 6)!;
        expect(mixed.withKnownStock.main).toBeGreaterThanOrEqual(17);
        expect(mixed.mainGames).toBeGreaterThanOrEqual(4);
        expect(mixed.mainObstacles).toBeGreaterThanOrEqual(4);
        expect(mixed.mainIds.filter((id) => ids.includes(id))).toHaveLength(12);
        expect(mixed.withoutObstacleStations.main).toBe(mixed.withKnownStock.main - mixed.mainObstacles);
        const pool = await runTrainingDraftCandidateQuery(c, { minAge: 6, audience: "mixed", location: "outdoor", locale });
        const added = pool.filter((item) => ids.includes(item.id));
        const chosen = ["mixed6-traffic","mixed6-star","mixed6-river","mixed6-bend"]
          .map((key) => proposals.find(({ seedKey }) => seedKey === key)!.exerciseId);
        for (const target of [
          { audience: "kids", minAge: 6, maxAge: 9 }, { audience: "youth", minAge: 9, maxAge: 14 },
          { audience: "mixed", minAge: 6 }, { audience: "mixed", minAge: 9, maxAge: 18 },
          { audience: "adults", minAge: 18 },
        ] as const) {
          const eligible = await runTrainingDraftCandidateQuery(c, { ...target, location: "outdoor", locale, excludedIds });
          if (target.audience === "mixed" && target.minAge === 6) {
            expect(eligible).toEqual(pool.filter((item) => !excludedIds.has(item.id)));
          }
          for (const venueId of CLUB_VENUE_IDS) {
            const request = trainingDraftRequestSchema.parse({
              participantCount: 16, ...target, durationMinutes: 75, goals: ["OCR"],
              bodyRegions: [], formats: ["circuit"], intensity: "balanced", venueId,
              mainPartCount: 2, mainPartExerciseCounts: [2,2], locale, preferredExerciseIds: chosen,
            });
            expect(effectiveTrainingLocation(request)).toBe("outdoor");
            const structured = composeStructuredSportsTrainingDraft(request, eligible);
            const proposal = { phases: structured.session.phases.map(({ kind, items }) => ({
              kind, items: kind === "main" ? chosen.map((exerciseId, index) => ({
                exerciseId, format: "circuit", mainPart: index < 2 ? 1 : 2,
              })) : items.map(({ exercise }) => ({ exerciseId: exercise.id })),
            })) };
            const compose = (approvedExercises: typeof pool) => composeAiTrainingDraft({
              request: { ...request, builderMode: "ai" }, approvedExercises, providerId: "test", proposal,
            });
            const ai = compose(eligible);
            for (const draft of [composeSportsTrainingDraft({ ...request, mainPartCount: 1, mainPartExerciseCounts: [4] }, eligible), structured, ai]) {
              expect(draft.session.phases.flatMap((p) => p.items).every((item) => eligible.some((x) => x.id === item.exercise.id && x.minAge != null && x.minAge <= target.minAge))).toBe(true);
              expect(getPlannedDurationMinutes(draft.session)).toBe(75);
              expect(validateTrainingSession(draft.session).filter((issue) => issue.severity === "error")).toEqual([]);
            }
            expect(ai.session.phases[1].items.map((item) => item.mainPartIndex)).toEqual([1,1,2,2]);
            expect(() => compose(eligible.filter((item) => item.id !== chosen[3]))).toThrow();
          }
        }
        const cones = added.flatMap((item) => item.equipmentRequirements);
        expect(cones).toHaveLength(2);
        expect(filterCandidatesForDeclaredEquipment(added, [{ equipmentId: cones[0].equipmentId, quantityAvailable: 7 }])).toHaveLength(10);
        expect(added.every((item) => item.level1 && item.level2 && item.level3 && item.impactLevel === "low")).toBe(true);
        for (const request of [{ minAge: 5, location: "outdoor" }, { minAge: 6, location: "indoor" }] as const) {
          const other = await runTrainingDraftCandidateQuery(c, { ...request, audience: "mixed", locale });
          expect(other.filter(({ id }) => ids.includes(id))).toHaveLength(0);
        }
      }
      const sessionId = String((await c.runAndReadAll("INSERT INTO training_sessions(title,total_duration_minutes) VALUES ('Test',60) RETURNING id::VARCHAR")).getRows()[0][0]);
      await c.run("INSERT INTO training_phases(training_session_id,kind,title,sort_order) VALUES ($sessionId::UUID,'main','Main',1)", { sessionId });
      await c.run("INSERT INTO training_items(training_phase_id,exercise_id,duration_minutes,sort_order) SELECT id,$id::UUID,5,1 FROM training_phases WHERE training_session_id=$sessionId::UUID", { id: ids[0], sessionId });
      await checkSessionCatalog(c, sessionId);
      await c.run("UPDATE exercise_details SET safety_notes='changed' WHERE exercise_id=$id::UUID AND locale='en'", { id: ids[0] });
      await expect(checkSessionCatalog(c, sessionId)).rejects.toThrow("Fachprüfung");
      const legacy = (await runSeedCompletenessQuery(c)).find((item) => item.seedKey === "air-squat")!;
      const current = (await readExerciseReviews(c,[legacy.exerciseId])).get(legacy.exerciseId)!;
      expect(before.has(legacy.exerciseId)).toBe(false);
      await appendExerciseReview(c, { exerciseId: legacy.exerciseId, lastEvent: current.lastEvent,
        review: { revision: current.revision, decision: "needs-work", scopes: ["logistics"], reason: "Test" } }, actor);
      expect((await planningHolds(c)).has(legacy.exerciseId)).toBe(true);
    } finally { c.closeSync(); db.closeSync(); }
  } finally { await rm(temp, { recursive: true, force: true }); }
}, 45000);
