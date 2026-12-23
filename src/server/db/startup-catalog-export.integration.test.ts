import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";
import { describe, expect, it } from "vitest";

async function fixture(file: string, incomplete = false) {
  const db = await DuckDBInstance.create(file); const c = await db.connect();
  try {
    const tables = ["exercises", "ai_exercise_drafts", "training_saved_templates", "training_generation_history", "training_session_versions", "training_items", "training_phases", "training_sessions", "user_exercise_favorites", "exercise_image_generation_jobs", "app_user_roles", "app_role_permissions", "app_roles", "audit_events", "app_task_queue", "ai_provider_assignments", "ai_provider_instances", "ai_provider_usage_events", "ai_provider_settings", "app_users"];
    for (const table of tables) {
      if (incomplete && table === "app_task_queue") continue;
      if (table === "audit_events") {
        await c.run("CREATE TABLE audit_events(entity_id VARCHAR,entity_type VARCHAR,action VARCHAR)");
        continue;
      }
      await c.run(`CREATE TABLE ${table}(marker VARCHAR)`);
      await c.run(`INSERT INTO ${table} VALUES ('fixture')`);
    }
    await c.run("CREATE TABLE schema_migrations AS SELECT range AS version FROM range(1,1000)");
    await c.run("CREATE TABLE app_auth_settings(club_access_code VARCHAR,updated_at TIMESTAMP)");
    await c.run("INSERT INTO app_auth_settings VALUES ('not-a-real-secret',current_timestamp)");
    await c.run("CREATE TABLE external_import_sources(provider VARCHAR,base_url VARCHAR,encrypted_api_key VARCHAR,enabled BOOLEAN,last_import_at TIMESTAMP,last_import_result VARCHAR,updated_at TIMESTAMP)");
    await c.run("INSERT INTO external_import_sources VALUES ('fixture','https://example.invalid/?token=test-only','test-only',true,current_timestamp,'private history',current_timestamp)");
    await c.run("ALTER TABLE exercises ADD COLUMN seed_key VARCHAR");
    // The child sorts before its parent. A blind alphabetical copy violates the FK.
    await c.run("CREATE TABLE zones(id INTEGER PRIMARY KEY)");
    await c.run("CREATE TABLE areas(zone_id INTEGER REFERENCES zones(id))");
    await c.run("INSERT INTO zones VALUES (1)");
    await c.run("INSERT INTO areas VALUES (1), (1)");
    await c.run("CREATE TABLE training_sheet_sources(id VARCHAR)");
    await c.run("CREATE TABLE training_station_cards(id VARCHAR)");
    await c.run("CREATE TABLE exercise_environment_reviews(reviewed_by VARCHAR)");
    await c.run("CREATE TABLE club_obstacle_review_state(reviewed_by VARCHAR)");
    await c.run("CREATE TABLE exercise_media_assets(provider VARCHAR,storage_key VARCHAR,storage_provider VARCHAR,storage_uri VARCHAR,sha256 VARCHAR,reviewed_by VARCHAR,review_status VARCHAR,generation_status VARCHAR)");
    const key = "named/startup/bear-crawl-v1.webp";
    const hash = createHash("sha256").update(await readFile(path.resolve("public/generated/exercises", key))).digest("hex");
    const webp = "named/seed-cards/arm-circles-v1.webp";
    const webpHash = createHash("sha256").update(await readFile(path.resolve("public/generated/exercises", webp))).digest("hex");
    await c.run(`INSERT INTO exercise_media_assets
      SELECT 'openai',k,'filesystem','/generated/exercises/'||k,digest,'fixture',review,'generated'
      FROM (VALUES ($key,'pending',$hash), ($key,'rejected',$hash), ('private/file.png','pending',$hash),
        ($webp,'pending',$webpHash), ('named/seed-cards/invalid.webp.png.exe','pending',$hash)) AS assets(k,review,digest)`,
      { key, hash, webp, webpHash });
    await c.run("CHECKPOINT");
  } finally { c.closeSync(); db.closeSync(); }
}
const build = (source: string, output: string) => execFileSync(process.execPath, [path.resolve("scripts/build-initial-database.mjs")], {
  env: { ...process.env, OCRCRAFT_INITIAL_SOURCE_DB_PATH: source, OCRCRAFT_INITIAL_OUTPUT_DB_PATH: output }, stdio: "pipe",
});

describe("startup catalog export", () => {
  it("strips credentials and transient data without changing the source", async () => {
    const dir = await mkdtemp(path.join(os.tmpdir(), "ocrcraft-startup-"));
    const source = path.join(dir,"source.duckdb"); const output = path.join(dir,"output.duckdb");
    try {
      await fixture(source); build(source, output);
      for (const [file, expected] of [[source,1],[output,0]] as const) {
        const db = await DuckDBInstance.create(file,{access_mode:"READ_ONLY"});const c=await db.connect();
        try {
          const result=await c.runAndReadAll("SELECT (SELECT count(*) FROM app_users),(SELECT count(*) FROM training_sessions),(SELECT count(*) FROM app_auth_settings WHERE club_access_code IS NOT NULL),(SELECT count(*) FROM external_import_sources WHERE encrypted_api_key IS NOT NULL OR enabled OR base_url LIKE '%token=%'),(SELECT count(*) FROM exercises)");
          const images = await c.runAndReadAll("SELECT count(*),count(reviewed_by) FROM exercise_media_assets");
          expect(images.getRows()[0].map(Number)).toEqual(expected ? [5,5] : [2,0]);
          if (file === output) {
            const layout = await c.runAndReadAll("SELECT block_size FROM pragma_database_size()");
            expect(Number(layout.getRows()[0][0])).toBe(16384);
            expect((await c.runAndReadAll("SELECT zone_id FROM areas")).getRows()).toEqual([[1], [1]]);
            const keys = await c.runAndReadAll(`
              SELECT count(*) FROM duckdb_constraints()
              WHERE table_name='areas' AND referenced_table='zones' AND constraint_type='FOREIGN KEY'`);
            expect(Number(keys.getRows()[0][0])).toBe(1);
          }
          expect(result.getRows()[0].map(Number)).toEqual([expected,expected,expected,expected,1]);
        } finally {c.closeSync();db.closeSync();}
      }
    } finally { await rm(dir,{recursive:true,force:true}); }
  });
  it("rejects a private club sheet before publishing", async () => {
    const dir = await mkdtemp(path.join(os.tmpdir(), "ocrcraft-private-"));
    try {
      const source = path.join(dir, "source.duckdb");
      await fixture(source);
      const db = await DuckDBInstance.create(source);
      const c = await db.connect();
      try { await c.run("INSERT INTO training_sheet_sources VALUES ('private')"); }
      finally { c.closeSync(); db.closeSync(); }
      expect(() => build(source, path.join(dir, "output.duckdb"))).toThrow(/private club sheets/);
    } finally { await rm(dir, { recursive: true, force: true }); }
  });
  it("leaves an existing startup snapshot intact when sanitization fails", async () => {
    const dir=await mkdtemp(path.join(os.tmpdir(),"ocrcraft-startup-fail-"));
    try {
      const source=path.join(dir,"source.duckdb"),output=path.join(dir,"output.duckdb");
      await fixture(source,true);await writeFile(output,"previous snapshot sentinel");
      expect(()=>build(source,output)).toThrow();
      expect(await readFile(output,"utf8")).toBe("previous snapshot sentinel");
    } finally {await rm(dir,{recursive:true,force:true});}
  });
});
