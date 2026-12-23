import { DuckDBInstance, type DuckDBConnection } from "@duckdb/node-api";
import { expect, it, vi } from "vitest";

const database = vi.hoisted(() => ({ connection: null as DuckDBConnection | null }));
vi.mock("server-only", () => ({}));
vi.mock("@/server/db/database-ready", () => ({ ensureDatabaseReady: async () => undefined }));
vi.mock("@/server/db/duckdb", () => ({
  withDuckDbConnection: async (operation: (connection: DuckDBConnection) => Promise<unknown>) => {
    if (!database.connection) throw new Error("Test database not set");
    return operation(database.connection);
  },
}));
import { approveMediaBatch, listExerciseMediaChoices, saveMediaSequenceAssessment, setMediaReviewStatus, setPrimaryExerciseMedia } from "./media-catalog-repository";

it("excludes rejected history from exercise choices and rejects direct primary-selection requests", async () => {
  const instance = await DuckDBInstance.create(":memory:");
  const connection = await instance.connect();
  database.connection = connection;
  const exerciseId = "2a7325a5-c89b-4cad-997f-d6a88d550265";
  const rejectedId = "35b80ab9-27a4-444d-96e4-0e3297957426";
  const pendingId = "6f42f47b-3442-49eb-a6f3-5bc4fb374d18";
  try {
    await connection.run(`CREATE TABLE exercise_media_assets(id UUID PRIMARY KEY,exercise_id UUID,storage_uri VARCHAR,media_type VARCHAR,
      source_type VARCHAR,review_status VARCHAR,generation_status VARCHAR,is_primary BOOLEAN,created_at TIMESTAMP,
      storage_key VARCHAR,rights_status VARCHAR,license_label VARCHAR,source_reference VARCHAR,consent_required BOOLEAN DEFAULT false,
      consent_confirmed BOOLEAN DEFAULT false,biomechanics_review VARCHAR,text_match_review VARCHAR,reviewed_by UUID,reviewed_at TIMESTAMP,
      updated_at TIMESTAMP,review_notes VARCHAR,illustration_format VARCHAR);
      CREATE TABLE exercises(id UUID,canonical_name VARCHAR,seed_key VARCHAR,archived BOOLEAN);
      CREATE TABLE exercise_translations(exercise_id UUID,name VARCHAR,locale VARCHAR);
      CREATE TABLE exercise_image_generation_jobs(asset_id UUID REFERENCES exercise_media_assets(id));`);
    for (const [id, status] of [[rejectedId, "rejected"], [pendingId, "pending"]]) {
      await connection.run("INSERT INTO exercise_media_assets(id,exercise_id,storage_uri,media_type,source_type,review_status,generation_status,is_primary,created_at) VALUES ($id::UUID,$exerciseId::UUID,'/generated/exercises/shared.png','illustration','ai_generated',$status,'generated',false,current_timestamp)", { id, exerciseId, status });
    }
    await connection.run("INSERT INTO exercise_image_generation_jobs VALUES ($id::UUID)", { id: rejectedId });
    const assetId = "ff62186c-888d-4c44-82f6-5020135bc231";
    const reviewerId = "08053727-e91e-4580-aac0-54247411eb4d";
    await connection.run("INSERT INTO exercises VALUES ($exerciseId::UUID,'Test','club-sheet-test',false)", { exerciseId });
    await connection.run(`INSERT INTO exercise_media_assets(id,exercise_id,storage_key,media_type,source_type,review_status,generation_status,source_reference)
      VALUES ($assetId::UUID,$exerciseId::UUID,'club-sheets/test.png','illustration','club_created','pending','generated','Original')`, { assetId,exerciseId });
    expect(await setPrimaryExerciseMedia(exerciseId, assetId)).toBe(false);
    expect(await setMediaReviewStatus(assetId,"approved",reviewerId)).toBe(false);
    const batch = { reviewerId, filters: { sourceType: "club_created" } };
    expect(await approveMediaBatch(batch)).toEqual({ approved: 0 });
    const assessment = { assetId,reviewerId,reviewNotes:"fixture",biomechanicsReview:"pass",textMatchReview:"pass" } as const;
    expect(await saveMediaSequenceAssessment(assessment)).toBe(false);
    expect(await saveMediaSequenceAssessment({ ...assessment, sheetRights: {status:"approved",license:""} })).toBe(false);
    expect(await saveMediaSequenceAssessment({ ...assessment, sheetRights: {status:"unreviewed",license:""} })).toBe(true);
    expect(await approveMediaBatch(batch)).toEqual({ approved: 0 });
    expect((await listExerciseMediaChoices(exerciseId)).map((choice) => choice.id)).toEqual([pendingId]);
    expect(await setPrimaryExerciseMedia(exerciseId, rejectedId)).toBe(false);
    expect((await connection.runAndReadAll("SELECT asset_id::VARCHAR FROM exercise_image_generation_jobs")).getRows()).toEqual([[rejectedId]]);
    expect((await connection.runAndReadAll("SELECT count(*) FROM exercise_media_assets WHERE is_primary")).getRows()[0][0]).toBe(0n);
    const sheetRights = { status:"approved",license:"Test" } as const;
    expect(await saveMediaSequenceAssessment({ ...assessment, sheetRights, textMatchReview:"needs_changes" })).toBe(true);
    expect(await approveMediaBatch(batch)).toEqual({ approved: 0 });
    expect(await saveMediaSequenceAssessment({ ...assessment, sheetRights })).toBe(true);
    expect(await approveMediaBatch(batch)).toEqual({ approved: 1 });
    expect(await saveMediaSequenceAssessment({ ...assessment, sheetRights: { status:"restricted", license:"" } })).toBe(true);
    expect(await setPrimaryExerciseMedia(exerciseId,assetId)).toBe(false);
  } finally {
    database.connection = null;
    connection.closeSync();
    instance.closeSync();
  }
});
