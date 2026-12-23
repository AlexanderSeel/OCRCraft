import { DuckDBInstance } from "@duckdb/node-api";
import { describe, expect, it } from "vitest";
import { copyFile, mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";

async function runScript(connection: Awaited<ReturnType<InstanceType<typeof DuckDBInstance>["connect"]>>, sql: string) {
  const statements = await connection.extractStatements(sql);
  for (let index = 0; index < statements.count; index += 1) {
    const statement = await statements.prepare(index);
    await statement.run();
  }
}

describe("database migrations", () => {
  it("redirects only the original packaged PNG revision and its matching thumbnail", async () => {
    const db = await DuckDBInstance.create(":memory:");
    const connection = await db.connect();
    try {
      await runScript(connection, `
        CREATE TABLE schema_migrations(version INTEGER, name VARCHAR);
        CREATE TABLE exercise_media_assets AS
          SELECT 'filesystem' AS storage_provider, 'named/startup/bear-crawl-v1.png' AS storage_key,
            '/generated/exercises/named/startup/bear-crawl-v1.png' AS storage_uri,
            '/generated/exercises/named/startup/bear-crawl-v1.png' AS thumbnail_uri,
            'image/png' AS content_type, hash AS sha256
          FROM (VALUES ('57f5906f453216fb6ceeb662a4c25cdf0fb951de591610a6027b4b0a2398e73d'), ('local-edit')) AS revisions(hash);
      `);
      await runScript(connection, await readFile("src/server/db/migrations/144_packaged_webp.sql", "utf8"));
      const media = await connection.runAndReadAll(`
        SELECT storage_key, content_type, sha256, thumbnail_uri=storage_uri
        FROM exercise_media_assets ORDER BY storage_key
      `);
      expect(media.getRows()).toEqual([
        ["named/startup/bear-crawl-v1.png", "image/png", "local-edit", true],
        ["named/startup/bear-crawl-v1.webp", "image/webp", "c196128784febb24a6c71ebeea063b41b46b7fb05354d12429a6dd8f831be8d7", true],
      ]);
    } finally {
      connection.closeSync();
      db.closeSync();
    }
  });

  it("ships distinct seed storyboards matching both languages and the reviewed muscle assignments", async () => {
    const db = await DuckDBInstance.create(path.resolve("data/ocrcraft.initial.duckdb"), { access_mode: "READ_ONLY" });
    const connection = await db.connect();
    try {
      const packaged = await connection.runAndReadAll(`
        SELECT count(*), count(*) FILTER (WHERE content_type='image/webp'
          AND ends_with(storage_key,'.webp') AND storage_uri='/generated/exercises/'||storage_key
          AND NOT ends_with(coalesce(thumbnail_uri,''),'.png'))
        FROM exercise_media_assets`);
      expect(packaged.getRows()[0].map(Number)).toEqual([1230, 1230]);
      const cards = await connection.runAndReadAll(`
        SELECT count(*), count(DISTINCT a.exercise_id), count(DISTINCT a.sha256),
          count(*) FILTER (WHERE a.content_type='image/webp'
            AND a.storage_key='named/seed-cards/'||e.seed_key||'-v1.webp'
            AND contains(a.generation_prompt,'Exercise ID: '||e.id::VARCHAR)
            AND a.sequence_step_count=(SELECT count(*) FROM exercise_execution_steps s
              WHERE s.exercise_id=e.id AND s.locale='de')
            AND a.sequence_step_count=(SELECT count(*) FROM exercise_execution_steps s
              WHERE s.exercise_id=e.id AND s.locale='en')
            AND NOT EXISTS (SELECT 1 FROM exercise_execution_steps s WHERE s.exercise_id=e.id
              AND s.locale IN ('de','en') AND NOT contains(a.generation_prompt, s.instruction)))
        FROM exercise_media_assets a JOIN exercises e ON e.id=a.exercise_id
        WHERE starts_with(a.storage_key,'named/seed-cards/')`);
      expect(cards.getRows()[0].map(Number)).toEqual([130, 130, 130, 130]);
      const muscles = await connection.runAndReadAll(`
        SELECT e.canonical_name, string_agg(b.body_region_id,',' ORDER BY b.body_region_id)
        FROM exercise_body_regions b JOIN exercises e ON e.id=b.exercise_id
        WHERE NOT e.archived AND e.seed_key IS NULL AND (
          (e.canonical_name='seated leg raise' AND b.emphasis='primary')
          OR (e.canonical_name IN ('pull up (neutral grip)','wide grip pull-up') AND b.emphasis='secondary'))
        GROUP BY e.canonical_name ORDER BY e.canonical_name`);
      expect(muscles.getRows()).toEqual([
        ["pull up (neutral grip)", "biceps,core,forearms-grip,upper-back"],
        ["seated leg raise", "quadriceps"],
        ["wide grip pull-up", "biceps,core,forearms-grip,upper-back"],
      ]);
    } finally {
      connection.closeSync();
      db.closeSync();
    }
  });

  it("upgrades the shipped catalog without importing private data or changing exercise and search coverage", async () => {
    const directory = await mkdtemp(path.join(tmpdir(), "ocrcraft-startup-"));
    const target = path.join(directory, "catalog.duckdb");
    try {
      await copyFile(path.resolve("data/ocrcraft.initial.duckdb"), target);
      const instance = await DuckDBInstance.create(target);
      const connection = await instance.connect();
      try {
        const inventory = async () => (await connection.runAndReadAll(`
          SELECT (SELECT count(*) FROM exercises WHERE NOT archived),
                 (SELECT count(*) FROM exercise_media_assets),
                 (SELECT count(*) FROM search_documents_de),
                 (SELECT count(*) FROM search_documents_en)
        `)).getRows()[0].map(Number);
        const before = await inventory();
        expect(before[0]).toBeGreaterThan(0);
        const applied = await connection.runAndReadAll("SELECT version FROM schema_migrations WHERE version=92");
        if (!applied.getRows().length) {
          await runScript(connection, await readFile(path.resolve("src/server/db/migrations/092_ai_provider_assignment_updates.sql"), "utf8"));
        }
        const retries = await connection.runAndReadAll("SELECT version FROM schema_migrations WHERE version=93");
        if (!retries.getRows().length) {
          await runScript(connection, await readFile(path.resolve("src/server/db/migrations/093_training_save_retries.sql"), "utf8"));
        }
        await connection.run("SELECT save_key FROM training_generation_history LIMIT 1");
        expect(await inventory()).toEqual(before);
        const state = await connection.runAndReadAll(`
          SELECT (SELECT count(*) FROM schema_migrations WHERE version=92),
                 (SELECT count(*) FROM app_users),
                 (SELECT count(*) FROM training_sessions),
                 (SELECT count(*) FROM ai_provider_instances),
                 (SELECT count(*) FROM ai_provider_assignments),
                 (SELECT count(*) FROM app_auth_settings WHERE coalesce(club_access_code, '') <> ''),
                 (SELECT count(*) FROM app_task_queue)
        `);
        expect(state.getRows()[0].map(Number)).toEqual([1, 0, 0, 0, 0, 0, 0]);
      } finally {
        connection.closeSync();
        instance.closeSync();
      }
    } finally {
      await rm(directory, { recursive: true, force: true });
    }
  }, 30_000);

  it("applies the generated v1.0 baseline to a fresh DuckDB database", async () => {
    const instance = await DuckDBInstance.create(":memory:");
    const connection = await instance.connect();

    try {
      const baseline = await readFile(path.join(process.cwd(), "src", "server", "db", "initial-v1.sql"), "utf8");
      await runScript(connection, baseline);

      const migrations = await connection.runAndReadAll("SELECT max(version), count(*) FROM schema_migrations");
      const exercises = await connection.runAndReadAll("SELECT count(*) FROM exercises WHERE seed_key IS NOT NULL");
      const gameCatalog = await connection.runAndReadAll("SELECT count(*) FROM exercises WHERE seed_key LIKE 'game-%'");

      expect(migrations.getRows()[0]?.map(Number)).toEqual([91, 90]);
      expect(Number(exercises.getRows()[0]?.[0])).toBeGreaterThanOrEqual(140);
      expect(Number(gameCatalog.getRows()[0]?.[0])).toBe(13);

      // Upgrade a configured v1 installation, including an inactive route.
      await connection.run(`
        INSERT INTO ai_provider_instances (id,provider_kind,protocol,display_name,enabled)
        VALUES (uuid(),'openai-compatible','openai-compatible','Upgrade fixture',false)
      `);
      await connection.run(`
        INSERT INTO ai_provider_assignments (provider_instance_id,capability,priority,enabled)
        SELECT id,'training',42,false FROM ai_provider_instances WHERE display_name='Upgrade fixture'
      `);
      const upgrade = await readFile(path.join(process.cwd(), "src/server/db/migrations/092_ai_provider_assignment_updates.sql"), "utf8");
      await runScript(connection, upgrade);
      await connection.run("UPDATE ai_provider_instances SET enabled=true, updated_by=NULL WHERE display_name='Upgrade fixture' RETURNING id");
      const routes = await connection.runAndReadAll(`
        SELECT i.enabled, a.capability, a.priority, a.enabled FROM ai_provider_instances i
        JOIN ai_provider_assignments a ON a.provider_instance_id=i.id WHERE i.display_name='Upgrade fixture'
      `);
      expect(routes.getRows()).toEqual([[true, "training", 42, false]]);
    } finally {
      connection.closeSync();
    }
  }, 30_000);

  it("applies the complete migration chain to a fresh DuckDB database", async () => {
    const instance = await DuckDBInstance.create(":memory:", { threads: "1" });
    const connection = await instance.connect();

    try {
      const files = (await readdir(path.join(process.cwd(), "src", "server", "db", "migrations")))
        .filter((fileName) => /^\d{3}_.*\.sql$/.test(fileName))
        .sort();
      expect(files.length).toBeGreaterThanOrEqual(45);
      for (const fileName of files) {
        await runScript(connection, await readFile(path.join(process.cwd(), "src", "server", "db", "migrations", fileName), "utf8"));
      }

      const versions = await connection.runAndReadAll("SELECT count(*) FROM schema_migrations");
      expect(Number(versions.getRows()[0]?.[0])).toBe(files.length);

      const columns = await connection.runAndReadAll(`
        SELECT table_name, column_name
        FROM information_schema.columns
        WHERE (table_name='training_sessions' AND column_name IN ('organization_mode','route_name'))
           OR (table_name='exercise_details' AND column_name IN ('pace_guidance','heart_rate_zone'))
        ORDER BY table_name, column_name
      `);
      expect(columns.getRows()).toEqual([
        ["exercise_details", "heart_rate_zone"],
        ["exercise_details", "pace_guidance"],
        ["training_sessions", "organization_mode"],
        ["training_sessions", "route_name"],
      ]);

      const portability = await connection.runAndReadAll(`
        SELECT table_name FROM information_schema.tables
        WHERE table_name='exercise_environment_reviews'
      `);
      expect(portability.getRows()).toEqual([["exercise_environment_reviews"]]);

      const portabilityGaps = await connection.runAndReadAll(`
        SELECT count(*)
        FROM exercises e
        WHERE e.archived=false
          AND NOT EXISTS (
            SELECT 1 FROM exercise_environment_reviews r WHERE r.exercise_id=e.id
          )
      `);
      expect(Number(portabilityGaps.getRows()[0]?.[0])).toBe(0);

      const fitnessStudioTag = await connection.runAndReadAll(
        "SELECT label_de,label_en FROM tags WHERE id='fitnessstudio'",
      );
      expect(fitnessStudioTag.getRows()).toEqual([["Fitnessstudio", "Gym"]]);

      const reviewColumns = await connection.runAndReadAll(`
        SELECT column_name
        FROM information_schema.columns
        WHERE table_name='exercise_environment_reviews'
          AND column_name IN ('review_status','reviewed_by')
        ORDER BY column_name
      `);
      expect(reviewColumns.getRows()).toEqual([["review_status"], ["reviewed_by"]]);

      const pendingBlockedReviews = await connection.runAndReadAll(`
        SELECT count(*)
        FROM exercise_environment_reviews
        WHERE disposition='blocked' AND review_status='pending'
      `);
      expect(Number(pendingBlockedReviews.getRows()[0]?.[0])).toBe(0);

      const blockedStudioClassification = await connection.runAndReadAll(`
        SELECT
          count(*) FILTER (WHERE r.disposition='blocked'),
          count(*) FILTER (
            WHERE r.disposition='blocked'
              AND e.archived=true
              AND e.outdoor_suitable=false
              AND EXISTS (
                SELECT 1 FROM exercise_tags et
                WHERE et.exercise_id=e.id AND et.tag_id='fitnessstudio'
              )
          )
        FROM exercise_environment_reviews r
        JOIN exercises e ON e.id=r.exercise_id
      `);
      expect(blockedStudioClassification.getRows()[0]?.map(Number)).toEqual(
        [Number(blockedStudioClassification.getRows()[0]?.[0] ?? 0), Number(blockedStudioClassification.getRows()[0]?.[0] ?? 0)],
      );

      const gameCatalog = await connection.runAndReadAll(`
        SELECT count(*), count(*) FILTER (WHERE exercise_type='game')
        FROM exercises
        WHERE seed_key LIKE 'game-%'
      `);
    expect(gameCatalog.getRows()[0]?.map(Number)).toEqual([13, 13]);

      const gameDetails = await connection.runAndReadAll(`
        SELECT count(*) FROM exercise_details d
        JOIN exercises e ON e.id=d.exercise_id
        WHERE e.seed_key LIKE 'game-%'
      `);
    expect(Number(gameDetails.getRows()[0]?.[0])).toBe(26);

      const seedMovementGaps = await connection.runAndReadAll(`
        SELECT count(*)
        FROM exercises e
        WHERE e.seed_key IS NOT NULL
          AND e.archived=false
          AND NOT EXISTS (
            SELECT 1 FROM exercise_movement_patterns p WHERE p.exercise_id=e.id
          )
      `);
      expect(Number(seedMovementGaps.getRows()[0]?.[0])).toBe(0);

      const ocrfraSkillCoverage = await connection.runAndReadAll(`
        SELECT
          count(DISTINCT e.id) FILTER (WHERE e.seed_key LIKE 'club-%' AND e.exercise_type='obstacle'),
          count(DISTINCT s.exercise_id) FILTER (WHERE e.seed_key LIKE 'club-%' AND e.exercise_type='obstacle')
        FROM exercises e
        LEFT JOIN exercise_ocr_skills s ON s.exercise_id=e.id
      `);
      const ocrfraCounts = ocrfraSkillCoverage.getRows()[0]?.map(Number) ?? [];
      expect(ocrfraCounts[1]).toBe(ocrfraCounts[0]);

      const approvedClubDimensions = await connection.runAndReadAll(`
        SELECT
          count(*) FILTER (WHERE dimensions_status='approved'),
          count(*) FILTER (WHERE dimensions_status IN ('unknown','review'))
        FROM club_obstacle_review_state
      `);
      const dimensionCounts = approvedClubDimensions.getRows()[0]?.map(Number) ?? [];
      expect(dimensionCounts[0]).toBe(0);
      expect(dimensionCounts[1]).toBeGreaterThan(0);
    } finally {
      connection.closeSync();
    }
  }, 90_000);

  it("keeps blocked studio exercises archived and classifies them without changing movement type", async () => {
    const instance = await DuckDBInstance.create(":memory:");
    const connection = await instance.connect();

    try {
      await connection.run(`
        CREATE TABLE schema_migrations (version INTEGER PRIMARY KEY, name VARCHAR);
        CREATE TABLE exercises (
          id VARCHAR PRIMARY KEY,
          archived BOOLEAN,
          outdoor_suitable BOOLEAN,
          updated_at TIMESTAMP,
          exercise_type VARCHAR
        );
        CREATE TABLE equipment (id VARCHAR PRIMARY KEY, seed_key VARCHAR);
        CREATE TABLE exercise_equipment (
          exercise_id VARCHAR,
          equipment_id VARCHAR,
          quantity_required INTEGER
        );
        CREATE TABLE tags (id VARCHAR PRIMARY KEY, label_de VARCHAR, label_en VARCHAR);
        CREATE TABLE exercise_tags (
          exercise_id VARCHAR,
          tag_id VARCHAR,
          PRIMARY KEY (exercise_id,tag_id)
        );
        CREATE TABLE exercise_environment_reviews (
          exercise_id VARCHAR PRIMARY KEY,
          disposition VARCHAR,
          reason VARCHAR,
          replacement_equipment VARCHAR,
          reviewed_at TIMESTAMP DEFAULT current_timestamp
        );

        INSERT INTO exercises VALUES
          ('studio-only',false,true,current_timestamp,'strength'),
          ('bodyweight',false,true,current_timestamp,'strength');
        INSERT INTO exercise_environment_reviews
          (exercise_id,disposition,reason,replacement_equipment)
        VALUES ('studio-only','blocked','Studio-only fixture','');
      `);

      const migration = await readFile(
        path.join(process.cwd(), "src", "server", "db", "migrations", "086_portable_catalog_review_completion.sql"),
        "utf8",
      );
      await runScript(connection, migration);

      const studio = await connection.runAndReadAll(`
        SELECT e.archived,e.outdoor_suitable,e.exercise_type,
          EXISTS (
            SELECT 1 FROM exercise_tags et
            WHERE et.exercise_id=e.id AND et.tag_id='fitnessstudio'
          )
        FROM exercises e
        WHERE e.id='studio-only'
      `);
      expect(studio.getRows()).toEqual([[true, false, "strength", true]]);

      const bodyweight = await connection.runAndReadAll(`
        SELECT disposition,reason
        FROM exercise_environment_reviews
        WHERE exercise_id='bodyweight'
      `);
      expect(bodyweight.getRows()).toEqual([[
        "portable",
        "Eigengewichts-, Lauf- oder Mobilitätsübung ohne verpflichtendes Equipment.",
      ]]);
    } finally {
      connection.closeSync();
    }
  });


  it("normalizes portable import aliases and blocks ambiguous generic machines", async () => {
    const instance = await DuckDBInstance.create(":memory:");
    const connection = await instance.connect();

    try {
      await connection.run(`
        CREATE TABLE schema_migrations (version INTEGER PRIMARY KEY, name VARCHAR);
        CREATE TABLE exercises (
          id VARCHAR PRIMARY KEY,
          archived BOOLEAN,
          outdoor_suitable BOOLEAN,
          updated_at TIMESTAMP
        );
        CREATE TABLE equipment (
          id VARCHAR PRIMARY KEY,
          seed_key VARCHAR,
          name_de VARCHAR,
          name_en VARCHAR
        );
        CREATE TABLE exercise_equipment (
          exercise_id VARCHAR,
          equipment_id VARCHAR,
          quantity_required INTEGER,
          PRIMARY KEY (exercise_id,equipment_id)
        );
        CREATE TABLE exercise_outdoor_variant_equipment (
          exercise_id VARCHAR,
          equipment_id VARCHAR,
          quantity_required INTEGER,
          PRIMARY KEY (exercise_id,equipment_id)
        );
        CREATE TABLE tags (id VARCHAR PRIMARY KEY, label_de VARCHAR, label_en VARCHAR);
        CREATE TABLE exercise_tags (
          exercise_id VARCHAR,
          tag_id VARCHAR,
          PRIMARY KEY (exercise_id,tag_id)
        );
        CREATE TABLE exercise_environment_reviews (
          exercise_id VARCHAR PRIMARY KEY,
          disposition VARCHAR,
          reason VARCHAR,
          replacement_equipment VARCHAR,
          reviewed_at TIMESTAMP DEFAULT current_timestamp
        );

        INSERT INTO tags VALUES ('fitnessstudio','Fitnessstudio','Gym');
        INSERT INTO equipment VALUES
          ('box','box','Box','Box'),
          ('mat','mat','Matte','Mat'),
          ('ext-box','external-box','box','box'),
          ('ext-body','external-bodyweight','bodyweight','bodyweight'),
          ('ext-machine','external-machine','machine','machine'),
          ('sandbag','sandbag','Sandbag','Sandbag');
        INSERT INTO exercises VALUES
          ('portable',false,true,current_timestamp),
          ('bodyweight',false,true,current_timestamp),
          ('machine',false,true,current_timestamp),
          ('converted',false,true,current_timestamp);
        INSERT INTO exercise_equipment VALUES
          ('portable','ext-box',1),
          ('bodyweight','ext-body',1),
          ('machine','ext-machine',1),
          ('converted','sandbag',1);
        INSERT INTO exercise_environment_reviews
          (exercise_id,disposition,reason,replacement_equipment)
        VALUES
          ('portable','portable','fixture','external-box'),
          ('bodyweight','portable','fixture','external-bodyweight'),
          ('machine','portable','fixture','external-machine'),
          ('converted','converted','fixture','sandbag');
      `);

      const migration = await readFile(
        path.join(process.cwd(), "src", "server", "db", "migrations", "087_reviewed_outdoor_conversion_policy.sql"),
        "utf8",
      );
      await runScript(connection, migration);

      const portable = await connection.runAndReadAll(`
        SELECT eq.seed_key
        FROM exercise_equipment ee
        JOIN equipment eq ON eq.id=ee.equipment_id
        WHERE ee.exercise_id='portable'
      `);
      expect(portable.getRows()).toEqual([["box"]]);

      const bodyweight = await connection.runAndReadAll(
        "SELECT count(*) FROM exercise_equipment WHERE exercise_id='bodyweight'",
      );
      expect(Number(bodyweight.getRows()[0]?.[0])).toBe(0);

      const machine = await connection.runAndReadAll(`
        SELECT e.archived,e.outdoor_suitable,r.disposition,r.review_status,
          EXISTS (
            SELECT 1 FROM exercise_tags et
            WHERE et.exercise_id=e.id AND et.tag_id='fitnessstudio'
          )
        FROM exercises e
        JOIN exercise_environment_reviews r ON r.exercise_id=e.id
        WHERE e.id='machine'
      `);
      expect(machine.getRows()).toEqual([[true, false, "blocked", "pending", true]]);

      const converted = await connection.runAndReadAll(
        "SELECT review_status,reviewed_by FROM exercise_environment_reviews WHERE exercise_id='converted'",
      );
      expect(converted.getRows()).toEqual([["pending", null]]);
    } finally {
      connection.closeSync();
    }
  });

});
