import { access, copyFile, mkdir, readFile, readdir, rename, rm } from "node:fs/promises";
import path from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { require as loadTypeScript } from "tsx/cjs/api";
import { DuckDBInstance } from "@duckdb/node-api";
import { compactStartupCatalog } from "./compact-startup-catalog.mjs";

const projectRoot = process.cwd();
const sourcePath = path.resolve(process.env.OCRCRAFT_INITIAL_SOURCE_DB_PATH ?? path.join(projectRoot, "data", "ocrcraft.initial.duckdb"));
const outputPath = path.resolve(process.env.OCRCRAFT_INITIAL_OUTPUT_DB_PATH ?? path.join(projectRoot, "data", "ocrcraft.initial.duckdb"));
const stagingPath = `${outputPath}.build-${randomUUID()}.tmp`;
const backupPath = `${outputPath.replace(/\.duckdb$/, "")}.backup-${Date.now()}.duckdb`;
const migrationsDirectory = path.join(projectRoot, "src", "server", "db", "migrations");

async function runScript(connection, sql) {
  const statements = await connection.extractStatements(sql);
  for (let index = 0; index < statements.count; index += 1) {
    const statement = await statements.prepare(index);
    await statement.run();
  }
}

// A source with a WAL must be checkpointed by its owner before export.
try { await access(`${sourcePath}.wal`); throw new Error("Checkpoint the source database before exporting its catalog (WAL present)."); }
catch (error) { if (error.code !== "ENOENT") throw error; }
await mkdir(path.dirname(outputPath), { recursive: true });
await copyFile(sourcePath, stagingPath);
const instance = await DuckDBInstance.create(stagingPath);
const connection = await instance.connect();
try {
  const applied = new Set((await connection.runAndReadAll("SELECT version FROM schema_migrations")).getRows().map(([version]) => Number(version)));
  const migrationFiles = (await readdir(migrationsDirectory))
    .filter((fileName) => /^\d{3}_.*\.sql$/.test(fileName))
    .sort();
  for (const fileName of migrationFiles) {
    const version = Number(fileName.slice(0, 3));
    if (applied.has(version)) continue;
    await runScript(connection, await readFile(path.join(migrationsDirectory, fileName), "utf8"));
  }

  // Private PDF imports share IDs and sources with club exercises. Never silently publish them.
  const localSheets = await connection.runAndReadAll(`
    SELECT EXISTS (SELECT 1 FROM exercises WHERE starts_with(seed_key, 'club-sheet-'))
      OR EXISTS (SELECT 1 FROM training_station_cards)
      OR EXISTS (SELECT 1 FROM training_sheet_sources)
  `);
  if (localSheets.getRows()[0][0]) throw new Error("Use a catalog source without private club sheets.");

  // Removing audit history must never silently unblock a rejected or superseded entry.
  const reviewed = (await connection.runAndReadAll(`
    SELECT DISTINCT entity_id FROM audit_events WHERE entity_type='exercise' AND action='exercise.content-review'
  `)).getRows();
  if (reviewed.length) {
    const { planningHolds } = loadTypeScript("../src/server/exercises/planning-release-core.ts", import.meta.url);
    const held = await planningHolds(connection);
    if (reviewed.some(([id]) => held.has(String(id)))) {
      throw new Error("Unresolved content reviews. Resolve changed or rejected items before exporting.");
    }
  }

  // Do not ship local accounts, generated sessions, audit history or provider
  // credentials in the deployable catalog snapshot.
  for (const table of [
    "ai_exercise_drafts", "training_saved_templates", "training_generation_history", "training_session_versions",
    "training_items", "training_phases", "training_sessions", "user_exercise_favorites",
    "exercise_image_generation_jobs",
    "app_user_roles", "app_role_permissions", "app_roles", "audit_events", "app_task_queue", "ai_provider_assignments",
    "ai_provider_instances", "ai_provider_usage_events", "ai_provider_settings", "app_users",
  ]) await connection.run(`DELETE FROM ${table}`);
  await connection.run("UPDATE app_auth_settings SET club_access_code=NULL,updated_at=current_timestamp");
  // Reset endpoints too: a custom local URL may itself contain credentials.
  await connection.run("DELETE FROM external_import_sources");
  await connection.run(`INSERT INTO external_import_sources(provider,base_url,enabled) VALUES
    ('exercisedb','https://edb-with-videos-and-images-by-ascendapi.p.rapidapi.com',false),
    ('hasaneyldrm','https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/data/exercises.json',false)`);
  const credentialCount = await connection.runAndReadAll(`SELECT
    (SELECT count(*) FROM app_auth_settings WHERE club_access_code IS NOT NULL)
    + (SELECT count(*) FROM external_import_sources WHERE encrypted_api_key IS NOT NULL)
    + (SELECT count(*) FROM ai_provider_instances)
    + (SELECT count(*) FROM ai_provider_settings)
    + (SELECT count(*) FROM app_users)`);
  if (Number(credentialCount.getRows()[0][0]) !== 0) throw new Error("Startup snapshot still contains deployment credentials.");
  // The packaged files include both named packages and migration-provided AI drafts.
  // Keep the approval state intact and exclude local images, remote links and accounts.
  await connection.run(`
    DELETE FROM exercise_media_assets WHERE NOT coalesce(
      regexp_full_match(storage_key, 'named/[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+[.](png|webp)')
      AND storage_provider='filesystem' AND storage_uri='/generated/exercises/'||storage_key
      AND review_status IN ('pending','approved') AND generation_status='generated'
      AND provider IN ('OCRCraft named image package','OCRCraft','openai'), false);
    UPDATE exercise_environment_reviews SET reviewed_by=NULL WHERE reviewed_by IS NOT NULL;
    UPDATE club_obstacle_review_state SET reviewed_by=NULL WHERE reviewed_by IS NOT NULL;
    UPDATE exercise_media_assets SET reviewed_by=NULL WHERE reviewed_by IS NOT NULL;
  `);
  const packaged = await connection.runAndReadAll("SELECT storage_key,sha256 FROM exercise_media_assets");
  for (const [key, expected] of packaged.getRows()) {
    const data = await readFile(path.join(projectRoot, "public/generated/exercises", key));
    if (createHash("sha256").update(data).digest("hex") !== expected) {
      throw new Error("Invalid packaged asset: " + key);
    }
  }
  const search = await connection.runAndReadAll("SELECT count(*) FROM information_schema.tables WHERE table_name='search_index_state'");
  if (Number(search.getRows()[0][0])) {
    const { rebuildSearchOnConnection } = loadTypeScript("../src/server/search/search-index-core.ts", import.meta.url);
    for (const locale of ["de", "en"]) await rebuildSearchOnConnection(connection, locale);
  }
  await connection.run("CHECKPOINT");

  const stats = await connection.runAndReadAll(`
    SELECT
      (SELECT count(*) FROM exercises),
      (SELECT count(*) FROM exercise_media_assets),
      (SELECT count(*) FROM exercise_media_assets WHERE provider='OCRCraft named image package'),
      (SELECT count(*) FROM app_users),
      (SELECT count(*) FROM training_sessions),
      (SELECT max(version) FROM schema_migrations)
  `);
  console.log(JSON.stringify({ outputPath, stats: stats.getRows()[0].map(Number) }, null, 2));
} catch (error) {
  connection.closeSync();
  instance.closeSync();
  await rm(stagingPath, { force: true });
  throw error;
}
connection.closeSync();
instance.closeSync();
// Publish only a verified compact copy, retaining the previous snapshot.
const compactPath = `${outputPath}.compact-${randomUUID()}.tmp`;
try {
  await compactStartupCatalog(stagingPath, compactPath);
  try { await copyFile(outputPath, backupPath); }
  catch (error) { if (error.code !== "ENOENT") throw error; }
  await rename(compactPath, outputPath);
} finally {
  await Promise.all([stagingPath, compactPath, compactPath + ".wal"].map((file) => rm(file, { force: true })));
}
console.log(JSON.stringify({ outputPath, backupPath, published: true }));
