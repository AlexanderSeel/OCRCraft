import { copyFile, mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";
import { it, expect } from "vitest";
import { reviewScopes, reviewStatus, reviewSubmission } from "@/domain/exercise/content-review";
import { planningHolds } from "./planning-release-core";
import { appendExerciseReview, readExerciseReview } from "./content-review-core";

it("requires a complete review, records the actor and rejects changes from another tab", async () => {
  const temp = await mkdtemp(path.join(tmpdir(), "ocr-review-"));
  const file = path.join(temp, "review.duckdb");
  try {
    await copyFile(path.resolve("data/ocrcraft.initial.duckdb"), file);
    const db = await DuckDBInstance.create(file);
    const c = await db.connect();
    try {
      const row = (await c.runAndReadAll(`SELECT e.id::VARCHAR FROM exercises e
        JOIN exercise_details d ON d.exercise_id=e.id AND d.locale='en'
        JOIN exercise_seed_quality_reviews q ON q.exercise_id=e.id AND q.review_version='compat-v1'
        LIMIT 1`)).getRows()[0];
      const id = String(row[0]);
      const state = (await readExerciseReview(c, id))!;
      expect(reviewStatus(state)).toBe("pending");
      const actor = { id: "fixture", displayName: "Coach" };
      const review = { revision: state.revision, decision: "approved", scopes: [...reviewScopes], reason: "Fixture" };
      const input = reviewSubmission.parse({ exerciseId: id, lastEvent: "", review });
      expect(reviewSubmission.safeParse({ ...input, review: { ...review, scopes: ["logistics"] } }).success).toBe(false);
      expect(reviewSubmission.safeParse({ ...input, review: { ...review, scopes: Array(4).fill("logistics") } }).success).toBe(false);
      expect(reviewSubmission.safeParse({ ...input, review: { ...review, reason: " " } }).success).toBe(false);
      expect(await appendExerciseReview(c, input, actor)).toBe(true);
      expect(await appendExerciseReview(c, input, actor)).toBe(false);
      const accepted = (await readExerciseReview(c, id))!;
      expect(reviewStatus(accepted)).toBe("approved");
      expect(accepted.latest?.reviewer).toBe("Coach");
      await c.run("UPDATE exercise_details SET safety_notes='fixture' WHERE exercise_id=$id::UUID AND locale='en'", { id });
      const changed = (await readExerciseReview(c, id))!;
      expect(reviewStatus(changed)).toBe("changed");
      expect(await appendExerciseReview(c, { ...input, lastEvent: changed.lastEvent }, actor)).toBe(false);
      expect(await appendExerciseReview(c, { ...input, lastEvent: changed.lastEvent, review: {
        ...input.review, decision: "needs-work", scopes: ["logistics"], revision: changed.revision,
      } }, actor)).toBe(true);
      expect(reviewStatus((await readExerciseReview(c, id))!)).toBe("needs-work");
      expect((await c.runAndReadAll("SELECT actor_id FROM audit_events WHERE action='exercise.content-review'")).getRows())
        .toEqual([["fixture"], ["fixture"]]);

      const obstacle = String((await c.runAndReadAll(`
        INSERT INTO exercises (seed_key,canonical_name,exercise_type,category,min_age)
        VALUES ('club-sheet-peg','Test board','obstacle','grip-rig',16) RETURNING id::VARCHAR
      `)).getRows()[0][0]);
      const approve = async () => {
        const card = (await readExerciseReview(c, obstacle))!;
        return appendExerciseReview(c, { exerciseId: obstacle, lastEvent: card.lastEvent,
          review: { ...input.review, revision: card.revision } }, actor);
      };
      expect(await approve()).toBe(false);
      await c.run(`
        INSERT INTO exercise_obstacle_guidance
        SELECT id,l,'setup','test','start','move','stop','skip',1,2
        FROM exercises, (VALUES ('de'),('en')) t(l) WHERE seed_key='club-sheet-peg';
        UPDATE exercises SET club_obstacle_height_cm=140,club_obstacle_span_cm=60 WHERE seed_key='club-sheet-peg';
      `);
      expect(await approve()).toBe(false);
      await c.run("UPDATE exercises SET club_obstacle_reach_cm=20 WHERE seed_key='club-sheet-peg'");
      expect(await approve()).toBe(true);
      expect((await planningHolds(c)).has(obstacle)).toBe(false);
      await c.run("UPDATE exercise_obstacle_guidance SET clear_zone_metres=NULL WHERE exercise_id=$id::UUID", { id: obstacle });
      expect((await planningHolds(c)).has(obstacle)).toBe(true);
    } finally { c.closeSync(); db.closeSync(); }
  } finally { await rm(temp, { recursive: true, force: true }); }
}, 30_000);
