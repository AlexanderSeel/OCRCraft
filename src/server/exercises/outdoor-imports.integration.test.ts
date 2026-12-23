import { createHash } from "node:crypto";
import { copyFile, mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";
import { it, expect } from "vitest";
import { reviewScopes } from "@/domain/exercise/content-review";
import { appendExerciseReview, readExerciseReviews } from "./content-review-core";
import { planningHolds, releasedForPlanning } from "./planning-release-core";
import { runTrainingDraftCandidateQuery } from "../training/training-draft-candidate-core";

// Includes a full upgrade from the shipped database and hashing every illustration on disk.
it("requires both a minimum age and a current review for imported movements", async () => {
  const temp = await mkdtemp(path.join(tmpdir(), "ocr-imports-"));
  const file = path.join(temp, "seed.duckdb");
  try {
    await copyFile(path.resolve("data/ocrcraft.initial.duckdb"), file);
    // The migration chain runs many small queries. Avoid a full CPU pool per test worker.
    const db = await DuckDBInstance.create(file, { threads: "1" });
    const c = await db.connect();
    try {
      const dir = "src/server/db/migrations";
      const applied = (await c.runAndReadAll("SELECT version FROM schema_migrations")).getRows().map(([v]) => Number(v));
      for (const migration of (await readdir(dir)).filter((name) => /^\d{3}_.*\.sql$/.test(name) && Number(name.slice(0, 3)) >= 92).sort()) {
        if (!applied.includes(Number(migration.slice(0, 3)))) await c.run(await readFile(path.join(dir, migration), "utf8"));
      }
      const proposals = (await c.runAndReadAll(`
        SELECT e.id::VARCHAR,e.min_age,e.canonical_name FROM exercises e
        JOIN exercise_source_references r ON r.exercise_id=e.id
        WHERE ends_with(r.source_url,'#outdoor-import')
      `)).getRows();
      expect(proposals).toHaveLength(694);
      // Editing category and phase must never rewrite a referenced parent row.
      await c.run("BEGIN TRANSACTION");
      await c.run("UPDATE exercises SET category='general', default_phase='cooldown' WHERE id=$id::UUID", { id: String(proposals[0][0]) });
      await c.run("ROLLBACK");
      const ids = proposals.map(([id]) => String(id));
      const six = proposals.filter(([, age]) => Number(age) === 6).map(([id]) => String(id));
      expect(six).toHaveLength(69);
      const held = await planningHolds(c);
      expect(ids.every((id) => held.has(id))).toBe(true);
      const coverage = await c.runAndReadAll(`
        SELECT count(*), count(e.min_age), string_agg(e.canonical_name, '|' ORDER BY e.canonical_name)
          FILTER (WHERE NOT EXISTS (
            SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id
              AND m.media_type IN ('image','illustration') AND m.review_status <> 'rejected'
          ))
        FROM exercises e
        WHERE NOT e.archived AND e.seed_key IS NULL
          AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
      `);
      expect(coverage.getRows()).toEqual([[981n, 981n, null]]);
      const replacements = await c.runAndReadAll(`
        SELECT e.canonical_name, e.outdoor_suitable, e.min_age, string_agg(q.seed_key,',' ORDER BY q.seed_key)
        FROM exercises e JOIN exercise_equipment m ON e.id=m.exercise_id JOIN equipment q ON q.id=m.equipment_id
        WHERE e.canonical_name IN ('cable lateral raise','dumbbell step-up','sled hack squat','stationary bike walk','dumbbell deadlift')
        AND NOT e.archived GROUP BY 1,2,3 ORDER BY 1
      `);
      expect(replacements.getRows()).toEqual([
        ["cable lateral raise", true, 14, "resistance-band"],
        ["dumbbell deadlift", true, 16, "external-dumbbell"],
        ["dumbbell step-up", true, 16, "box,kettlebell"],
        ["sled hack squat", false, 18, "external-sled-machine"],
        ["stationary bike walk", false, 16, "external-stationary-bike"],
      ]);
      const trail = await c.runAndReadAll(`
        SELECT e.min_age, count(*), count(*) FILTER (WHERE e.outdoor_suitable AND e.suitable_for_kids)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key, 'named/trail/') GROUP BY 1 ORDER BY 1
      `);
      expect(trail.getRows()).toEqual([[6,7n,7n],[8,3n,3n],[10,4n,0n],[12,4n,0n],[14,2n,0n]]);
      const equipment = await c.runAndReadAll(`
        SELECT e.canonical_name,e.min_age,e.supervision,string_agg(q.seed_key,',' ORDER BY q.seed_key)
        FROM exercises e JOIN exercise_equipment m ON e.id=m.exercise_id JOIN equipment q ON q.id=m.equipment_id
        WHERE e.canonical_name IN ('wheel run','glute bridge two legs on bench (male)','push-up (wall) with static')
          AND NOT e.archived GROUP BY 1,2,3 ORDER BY 1
      `);
      expect(equipment.getRows()).toEqual([
        ["glute bridge two legs on bench (male)",12,"direct","box,mat"],
        ["push-up (wall) with static",8,"increased","wall"],
        ["wheel run",18,"direct","external-wheel-roller,wall"],
      ]);
      const progressions = await c.runAndReadAll(`
        SELECT e.min_age, count(*), count(*) FILTER (WHERE e.outdoor_suitable AND e.suitable_for_kids)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key, 'named/grove/') GROUP BY 1 ORDER BY 1
      `);
      expect(progressions.getRows()).toEqual([
        [6,9n,9n],[8,4n,4n],[9,1n,1n],[10,8n,0n],[12,4n,0n],[14,2n,0n],
      ]);
      const variants = await c.runAndReadAll(`
        SELECT e.min_age,e.risk_level,count(*),
          count(*) FILTER (WHERE e.suitable_for_kids),count(*) FILTER (WHERE e.suitable_for_youth),
          count(*) FILTER (WHERE e.supervision='direct' AND e.station_capacity=1),
          count(*) FILTER (WHERE e.supports_minutes OR e.supports_seconds OR e.supports_rounds)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key, 'named/park/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(variants.getRows()).toEqual([
        [6,"low",7n,7n,7n,0n,7n],[8,"low",2n,2n,2n,0n,2n],[10,"low",1n,0n,1n,0n,1n],
        [12,"medium",1n,0n,1n,1n,1n],[14,"medium",4n,0n,4n,4n,4n],
        [16,"high",9n,0n,9n,9n,0n],[16,"medium",2n,0n,2n,2n,2n],[18,"high",6n,0n,0n,6n,0n],
      ]);
      const mergedSources = await c.runAndReadAll(`
        SELECT e.canonical_name,count(DISTINCT r.source_url)
        FROM exercises e JOIN exercise_source_references r ON r.exercise_id=e.id AND r.source_type='dataset'
        WHERE NOT e.archived AND e.canonical_name IN ('prisoner half sit-up (male)','side bridge v. 2','low glute bridge on floor')
        GROUP BY 1 ORDER BY 1
      `);
      expect(mergedSources.getRows()).toEqual([
        ["low glute bridge on floor",4n],["prisoner half sit-up (male)",21n],["side bridge v. 2",4n],
      ]);
      const equipmentChecks = await c.runAndReadAll(`
        SELECT e.canonical_name,e.min_age,q.seed_key,b.body_region_id FROM exercises e
        JOIN exercise_body_regions b ON b.exercise_id=e.id AND b.emphasis='primary'
        LEFT JOIN exercise_equipment m ON e.id=m.exercise_id LEFT JOIN equipment q ON q.id=m.equipment_id
        WHERE NOT e.archived AND e.canonical_name IN
          ('balance board','chair leg extended stretch with modified','potty squat','side push neck stretch','otis up')
        ORDER BY 1
      `);
      expect(equipmentChecks.getRows()).toEqual([
        ["balance board",6,null,"ankles-feet"],
        ["chair leg extended stretch with modified",6,"box","hamstrings"],
        ["potty squat",6,"box","quadriceps"],
        ["side push neck stretch",6,null,"neck"],
      ]);
      const repeatedNames = await c.runAndReadAll(`
        SELECT t.locale,lower(trim(t.name)) FROM exercise_translations t JOIN exercises e ON t.exercise_id=e.id
        WHERE NOT e.archived AND e.seed_key IS NULL GROUP BY 1,2 HAVING count(*)>1
      `);
      expect(repeatedNames.getRows()).toEqual([]);
      const gaps = await c.runAndReadAll(`
        SELECT canonical_name FROM exercises e WHERE NOT archived AND (
          NOT EXISTS (SELECT 1 FROM exercise_training_goals WHERE exercise_id=e.id)
          OR NOT EXISTS (SELECT 1 FROM exercise_movement_patterns WHERE exercise_id=e.id)
          OR NOT EXISTS (SELECT 1 FROM exercise_body_regions WHERE exercise_id=e.id AND emphasis='primary')
          OR EXISTS (SELECT 1 FROM exercise_details d WHERE exercise_id=e.id AND contains(d::varchar,'Übersetzung ausstehend'))
        )
      `);
      expect(gaps.getRows()).toEqual([]);
      const invalidFrames = await c.runAndReadAll(`
        SELECT e.canonical_name FROM exercises e
        JOIN exercise_execution_steps s ON s.exercise_id=e.id
        WHERE NOT e.archived AND e.seed_key IS NULL
        GROUP BY e.id,e.canonical_name
        HAVING count(*) FILTER (s.locale='de')<>count(*) FILTER (s.locale='en')
          OR max(step_order) NOT BETWEEN 3 AND 7
      `);
      expect(invalidFrames.getRows()).toEqual([]);
      const rollout = await c.runAndReadAll(`
        SELECT e.category, t.name FROM exercises e
        JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
        JOIN exercise_aliases a ON a.exercise_id=e.id AND a.locale='en' AND a.alias='wheel run'
        WHERE e.canonical_name='wheel run' AND NOT e.archived
      `);
      expect(rollout.getRows()).toEqual([["core","Short ab wheel rollout from plank to a wall stop"]]);
      const merged = await c.runAndReadAll(`
        SELECT e.archived, count(r.id) FROM exercises e LEFT JOIN exercise_source_references r ON r.exercise_id=e.id
        WHERE e.canonical_name='improved sphinx' GROUP BY e.archived
      `);
      expect(merged.getRows()).toEqual([[true, 0n]]);
      const copies = await c.runAndReadAll(`
        SELECT count(*),count(r.id) FROM exercises e LEFT JOIN exercise_source_references r ON r.exercise_id=e.id
        WHERE e.archived AND e.canonical_name IN ('run','all fours squad stretch - elevated variation',
          'iron cross stretch - deep variation','lying leg-hip raise - contracted variation',
          'one leg squat - expanded variation','hanging straight leg raise with elevated',
          'hanging pike weak','suspended abdominal fallout - inclined variation','push-up on lower arms - resistance variation',
          'bodyweight standing one arm row (with towel)','incline push-up (on box) - active variation')
      `);
      expect(copies.getRows()).toEqual([[11n, 0n]]);
      const absorbed = await c.runAndReadAll(`
        SELECT e.canonical_name,e.min_age,count(DISTINCT r.source_url)
        FROM exercises e LEFT JOIN exercise_source_references r ON r.exercise_id=e.id AND r.source_type='dataset'
        WHERE NOT e.archived AND e.canonical_name IN
          ('Push-up','Knee Push-up','incline push-up','air bike','cross body crunch','side bridge hip abduction',
           'standing calf raise (on a staircase)','bodyweight standing close-grip one arm row','peroneals stretch')
        GROUP BY 1,2 ORDER BY 1
      `);
      expect(absorbed.getRows()).toEqual([
        ["Knee Push-up",8,0n],["Push-up",10,8n],["air bike",12,4n],
        ["bodyweight standing close-grip one arm row",16,6n],["cross body crunch",12,6n],
        ["incline push-up",8,5n],["peroneals stretch",10,4n],["side bridge hip abduction",14,4n],
        ["standing calf raise (on a staircase)",12,6n],
      ]);
      const wrongAliases = await c.runAndReadAll(`
        SELECT a.alias FROM exercise_aliases a JOIN exercises e ON e.id=a.exercise_id
        WHERE NOT e.archived AND ((e.seed_key='pushup' AND a.alias='Kneeling push-up')
          OR a.alias='Dehnung des hinteren Schambeins')
      `);
      expect(wrongAliases.getRows()).toEqual([]);
      const mismatchedStock = await c.runAndReadAll(`
        WITH stock AS (
          SELECT exercise_id,equipment_id,quantity_required,'indoor' AS location FROM exercise_equipment
          UNION ALL
          SELECT exercise_id,equipment_id,quantity_required,'outdoor' FROM exercise_outdoor_variant_equipment
        )
        SELECT s.exercise_id, q.seed_key FROM stock s JOIN equipment q ON q.id=s.equipment_id
        JOIN exercise_media_assets m ON m.exercise_id=s.exercise_id WHERE starts_with(m.storage_key,'named/park/') OR starts_with(m.storage_key,'named/birch/')
        GROUP BY 1,2 HAVING count(DISTINCT s.location)<>2 OR min(s.quantity_required)<>max(s.quantity_required)
          OR q.seed_key='external-body-weight' OR (q.seed_key='parallel-bars' AND max(q.quantity_available)<>0)
      `);
      expect(mismatchedStock.getRows()).toEqual([]);
      const corrected = await c.runAndReadAll(`
        SELECT t.name,e.min_age,e.difficulty,e.supervision,b.body_region_id FROM exercises e
        JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
        JOIN exercise_body_regions b ON b.exercise_id=e.id AND b.emphasis='primary'
        WHERE NOT e.archived AND e.canonical_name IN ('snatch pull','dumbbell incline raise','bodyweight standing close-grip one arm row','standing calf raise (on a staircase)') ORDER BY t.name
      `);
      expect(corrected.getRows()).toEqual([
        ["Calf raise on a low step with wall support",12,"intermediate","direct","calves"],
        ["Hang snatch with a squat catch",18,"advanced","direct","quadriceps"],
        ["Incline seated dumbbell overhead press",18,"advanced","direct","shoulders"],
        ["Light single-arm neutral-grip dumbbell row",16,"intermediate","direct","upper-back"],
      ]);
      const corrections = await c.runAndReadAll(`
        SELECT count(*) FROM exercise_media_assets m JOIN exercises e ON e.id=m.exercise_id
        WHERE m.review_status='pending' AND NOT m.is_primary AND m.text_match_review='needs_changes'
          AND e.canonical_name IN ('resistance band seated chest press','resistance band seated shoulder press',
            'dumbbell romanian deadlift','march sit (wall)','weighted tricep dips',
            'dumbbell single arm overhead carry','barbell lateral lunge')
      `);
      expect(corrections.getRows()).toEqual([[8n]]);
      const illustrated = await c.runAndReadAll(`
        SELECT e.min_age,e.risk_level,count(*),
          count(*) FILTER (WHERE e.supervision='direct' AND e.station_capacity=1),
          count(*) FILTER (WHERE e.suitable_for_youth),
          count(*) FILTER (WHERE e.supports_minutes OR e.supports_seconds OR e.supports_rounds)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/birch/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(illustrated.getRows()).toEqual([
        [8,"low",2n,0n,2n,2n],[10,"low",1n,0n,1n,1n],
        [12,"medium",3n,3n,3n,3n],[14,"medium",5n,5n,5n,5n],
        [16,"high",2n,2n,2n,0n],[16,"medium",8n,8n,8n,8n],[18,"high",18n,18n,0n,0n],
      ]);
      const distinctVariants = await c.runAndReadAll(`
        SELECT e.outdoor_suitable,count(*),count(r.id) FROM exercises e
        LEFT JOIN exercise_source_references r ON r.exercise_id=e.id
        WHERE e.archived AND e.canonical_name IN (
          'active style cable pushdown',
          'band underhand pulldown with classic',
          'barbell full squat (back pov)',
          'barbell full squat (side pov)',
          'cable front shoulder raise',
          'cable judo flip with static',
          'cable kneeling crunch - gentle variation',
          'cable one arm incline press with rigid',
          'gentle style cable pulldown (pro lat bar)',
          'cable triceps pushdown (v-bar) (with arm blaster)',
          'dumbbell raise',
          'dumbbell lunge with firm',
          'dumbbell upright row (back pov)',
          'inverted style smith seated shoulder press',
          'kettlebell arnold press - beginner variation')
        GROUP BY 1 ORDER BY 1 NULLS LAST
      `);
      expect(distinctVariants.getRows()).toEqual([[false,8n,0n],[null,7n,0n]]);
      const earlyLoads = await c.runAndReadAll(`
        SELECT e.canonical_name,q.seed_key,m.quantity_required FROM exercises e
        JOIN exercise_equipment m ON e.id=m.exercise_id JOIN equipment q ON q.id=m.equipment_id
        WHERE NOT e.archived AND e.canonical_name IN ('barbell lateral lunge','dumbbell romanian deadlift',
          'dumbbell single arm overhead carry','weighted tricep dips') ORDER BY 1
      `);
      expect(earlyLoads.getRows()).toEqual([
        ["barbell lateral lunge","sandbag",1],["dumbbell romanian deadlift","external-dumbbell",2],
        ["dumbbell single arm overhead carry","external-dumbbell",1],["weighted tricep dips","box",1],
      ]);
      const retained = await c.runAndReadAll(`
        SELECT e.canonical_name,count(DISTINCT r.source_url) FROM exercises e
        JOIN exercise_source_references r ON e.id=r.exercise_id AND r.source_type='dataset'
        WHERE NOT e.archived AND e.canonical_name IN ('triceps dip','kipping muscle up with triple',
          'weighted tricep dips','bench dip (knees bent)') GROUP BY 1 ORDER BY 1
      `);
      expect(retained.getRows()).toEqual([
        ["bench dip (knees bent)",8n],["kipping muscle up with triple",3n],
        ["triceps dip",11n],["weighted tricep dips",6n],
      ]);
      const bodyweight = await c.runAndReadAll(`
        SELECT e.min_age,e.risk_level,count(*),
          count(*) FILTER (WHERE e.supervision='direct' AND e.station_capacity=1),
          count(*) FILTER (WHERE e.suitable_for_youth),
          count(*) FILTER (WHERE e.supports_minutes OR e.supports_seconds OR e.supports_rounds)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/cedar/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(bodyweight.getRows()).toEqual([
        [6,"low",4n,0n,4n,4n],[8,"low",1n,0n,1n,1n],[10,"low",3n,0n,3n,3n],
        [10,"medium",1n,1n,1n,1n],[12,"medium",8n,8n,8n,8n],[14,"medium",10n,10n,10n,10n],
        [16,"high",6n,6n,6n,0n],[16,"medium",5n,5n,5n,5n],[18,"high",22n,22n,0n,0n],
      ]);
      const pendingBodyweight = await c.runAndReadAll(`
        SELECT e.canonical_name FROM exercises e JOIN exercise_equipment m ON e.id=m.exercise_id
        JOIN equipment q ON q.id=m.equipment_id AND q.seed_key='external-body-weight'
        WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
          AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
      `);
      expect(pendingBodyweight.getRows()).toEqual([]);
      const bandsAndBalls = await c.runAndReadAll(`
        SELECT e.min_age,e.supervision,count(*),
          count(*) FILTER (WHERE e.outdoor_suitable AND e.station_capacity=1),
          count(*) FILTER (WHERE e.suitable_for_kids)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/willow/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(bandsAndBalls.getRows()).toEqual([
        [6,"increased",2n,2n,2n],[8,"increased",1n,1n,1n],[10,"increased",1n,1n,0n],
        [12,"direct",10n,10n,0n],[14,"direct",16n,16n,0n],[16,"direct",14n,14n,0n],
        [18,"direct",3n,3n,0n],
      ]);
      for (const table of ["exercise_equipment", "exercise_outdoor_variant_equipment"]) {
        const childSetup = await c.runAndReadAll(`
          SELECT q.seed_key,m.quantity_required,IF(q.seed_key='soft-play-ball',q.quantity_available,NULL) FROM exercises e
          JOIN exercise_media_assets a ON a.exercise_id=e.id AND starts_with(a.storage_key,'named/willow/')
          JOIN ${table} m ON m.exercise_id=e.id JOIN equipment q ON q.id=m.equipment_id
          WHERE e.min_age=6 ORDER BY 1
        `);
        expect(childSetup.getRows()).toEqual([
          ["cones",2,null],["soft-play-ball",1,0],["soft-play-ball",1,0],
        ]);
      }
      const anchors = await c.runAndReadAll(`
        SELECT min(e.min_age),count(*),max(q.quantity_available) FROM exercises e
        JOIN exercise_equipment m ON m.exercise_id=e.id JOIN equipment q ON q.id=m.equipment_id
        WHERE NOT e.archived AND q.seed_key='band-anchor' AND e.supervision='direct'
      `);
      expect(anchors.getRows()).toEqual([[12,12n,0]]);
      const mobility = await c.runAndReadAll(`
        SELECT e.min_age,e.supervision,count(*),
          count(*) FILTER (WHERE e.default_phase='cooldown'),
          count(*) FILTER (WHERE e.suitable_for_kids)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/maple/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(mobility.getRows()).toEqual([
        [6,"increased",4n,2n,4n],[8,"increased",2n,2n,2n],[9,"increased",1n,1n,1n],
        [10,"increased",5n,4n,0n],[12,"direct",5n,4n,0n],[14,"direct",9n,4n,0n],
        [16,"direct",9n,0n,0n],[18,"direct",9n,0n,0n],
      ]);
      const assisted = await c.runAndReadAll(`
        SELECT e.canonical_name,e.min_age,b.body_region_id,string_agg(q.seed_key,',' ORDER BY q.seed_key)
        FROM exercises e JOIN exercise_body_regions b ON b.exercise_id=e.id AND b.emphasis='primary'
        LEFT JOIN exercise_equipment m ON e.id=m.exercise_id LEFT JOIN equipment q ON q.id=m.equipment_id
        WHERE NOT e.archived AND e.canonical_name IN ('assisted standing triceps extension (with towel)',
          'behind head chest stretch','exercise ball hip flexor stretch pointed','flexible assisted prone hamstring',
          'assisted lying calves stretch','exercise ball alternating arm ups')
        GROUP BY 1,2,3 ORDER BY 1
      `);
      expect(assisted.getRows()).toEqual([
        ["assisted lying calves stretch",6,"calves","mat"],
        ["assisted standing triceps extension (with towel)",14,"triceps","hand-towel"],
        ["behind head chest stretch",6,"chest",null],
        ["exercise ball alternating arm ups",12,"shoulders","external-stability-ball,wall"],
        ["exercise ball hip flexor stretch pointed",12,"hip-flexors","external-stability-ball,mat,wall"],
        ["flexible assisted prone hamstring",6,"hamstrings","mat"],
      ]);
      const loads = await c.runAndReadAll(`
        SELECT e.min_age,e.supervision,count(*),count(*) FILTER (WHERE e.suitable_for_kids),
          count(*) FILTER (WHERE e.supports_seconds OR e.supports_minutes OR e.supports_rounds),
          count(*) FILTER (WHERE e.outdoor_suitable AND e.station_capacity=1)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/pine/') GROUP BY 1,2 ORDER BY 1,2
      `);
      expect(loads.getRows()).toEqual([
        [6,"increased",1n,1n,1n,1n],[9,"increased",1n,1n,1n,1n],
        [14,"direct",8n,0n,8n,8n],[16,"direct",13n,0n,13n,13n],[18,"direct",33n,0n,0n,33n],
      ]);
      for (const table of ["exercise_equipment", "exercise_outdoor_variant_equipment"]) {
        const quantities = await c.runAndReadAll(`
          SELECT q.seed_key,m.quantity_required,count(*),min(e.min_age)
          FROM exercises e JOIN exercise_media_assets a ON a.exercise_id=e.id
          JOIN ${table} m ON m.exercise_id=e.id JOIN equipment q ON q.id=m.equipment_id
          WHERE starts_with(a.storage_key,'named/pine/') AND
            (e.suitable_for_kids OR q.seed_key IN ('kettlebell','external-dumbbell','wrist-roller'))
          GROUP BY 1,2 ORDER BY 1,2
        `);
        expect(quantities.getRows()).toEqual([
          ["external-dumbbell",2,3n,14],["kettlebell",1,18n,16],["kettlebell",2,12n,18],
          ["soft-play-ball",1,2n,6],["wrist-roller",1,1n,16],
        ]);
      }
      async function checkImportBatch(
        folder: string,
        ages: readonly [number, string, bigint, bigint, bigint, bigint][],
        equipment: readonly [string, number, bigint, number][],
        gymOnly = false,
      ) {
        const ageCounts = await c.runAndReadAll(`
          SELECT e.min_age,e.supervision,count(*),count(*) FILTER (WHERE e.suitable_for_kids),
            count(*) FILTER (WHERE e.supports_seconds OR e.supports_minutes OR e.supports_rounds),
            count(*) FILTER (WHERE e.supports_metres AND NOT e.supports_reps)
          FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
          WHERE starts_with(m.storage_key,$folder) GROUP BY 1,2 ORDER BY 1,2
        `, { folder });
        expect(ageCounts.getRows()).toEqual(ages);
        for (const table of ["exercise_equipment", "exercise_outdoor_variant_equipment"]) {
          const equipmentCounts = await c.runAndReadAll(`
            SELECT q.seed_key,m.quantity_required,count(*),min(e.min_age)
            FROM exercises e JOIN exercise_media_assets a ON a.exercise_id=e.id
            JOIN ${table} m ON m.exercise_id=e.id JOIN equipment q ON q.id=m.equipment_id
            WHERE starts_with(a.storage_key,$folder)
            GROUP BY 1,2 ORDER BY 1,2
          `, { folder });
          expect(equipmentCounts.getRows()).toEqual(gymOnly && table === "exercise_outdoor_variant_equipment" ? [] : equipment);
        }
      }
      await checkImportBatch("named/elm/", [
        [6,"increased",1n,1n,1n,0n],[12,"direct",1n,0n,1n,0n],[14,"direct",7n,0n,7n,1n],
        [16,"direct",12n,0n,12n,0n],[18,"direct",7n,0n,0n,0n],
      ], [
        ["box",1,6n,14],["box",2,1n,16],["external-dumbbell",1,10n,14],
        ["external-dumbbell",2,14n,14],["external-stability-ball",1,2n,14],
        ["mat",1,1n,6],["soft-play-ball",1,1n,16],["wall",1,4n,14],
      ]);
      await checkImportBatch("named/ash/", [
        [6,"increased",1n,1n,1n,0n],[9,"increased",2n,2n,2n,0n],[14,"direct",9n,0n,9n,0n],
        [16,"direct",14n,0n,14n,0n],[18,"direct",8n,0n,0n,0n],
      ], [
        ["box",1,11n,9],["external-bosu-ball",1,1n,16],["external-dumbbell",1,10n,14],
        ["external-dumbbell",2,21n,14],["external-stability-ball",1,7n,16],["flat-bench",1,3n,18],
        ["hand-towel",1,1n,9],["mat",1,7n,9],["soft-play-ball",1,1n,6],["wall",1,7n,16],
      ]);
      await checkImportBatch("named/oak/", [
        [12,"direct",2n,0n,2n,0n],[14,"direct",6n,0n,6n,0n],
        [16,"direct",7n,0n,7n,0n],[18,"direct",7n,0n,0n,0n],
      ], [
        ["box",1,8n,14],["external-dumbbell",1,6n,14],["external-dumbbell",2,9n,14],
        ["external-stability-ball",1,3n,12],["flat-bench",1,3n,18],["hand-towel",1,4n,14],
        ["mat",1,4n,14],["soft-play-ball",1,2n,12],["wall",1,3n,12],
      ]);
      await checkImportBatch("named/beech/", [
        [9,"increased",4n,4n,4n,0n],[12,"direct",1n,0n,1n,0n],
        [14,"direct",8n,0n,8n,0n],[16,"direct",14n,0n,14n,0n],[18,"direct",9n,0n,0n,0n],
      ], [
        ["box",1,7n,9],["external-dumbbell",1,12n,14],["external-dumbbell",2,18n,14],
        ["flat-bench",1,4n,18],["hand-towel",1,2n,9],["mat",1,4n,9],
        ["soft-play-ball",1,2n,9],["wall",1,2n,14],
      ]);
      await checkImportBatch("named/larch/", [
        [12,"direct",4n,0n,4n,0n],[14,"direct",2n,0n,2n,0n],
        [16,"direct",10n,0n,10n,0n],[18,"direct",6n,0n,0n,0n],
      ], [
        ["box",1,2n,14],["external-dumbbell",1,3n,16],["external-dumbbell",2,6n,16],
        ["external-stability-ball",1,10n,12],["flat-bench",1,6n,16],["hand-towel",1,2n,12],
        ["mat",1,3n,14],["soft-play-ball",1,6n,12],["wall",1,11n,12],
      ]);
      await checkImportBatch("named/alder/", [
        [6,"increased",2n,2n,2n,0n],[9,"increased",2n,2n,2n,0n],
        [12,"direct",5n,0n,5n,0n],[14,"direct",7n,0n,7n,0n],
        [16,"direct",12n,0n,12n,0n],[18,"direct",5n,0n,0n,0n],
      ], [
        ["box",1,5n,9],["external-barbell",1,4n,18],["flat-bench",1,2n,16],
        ["hand-towel",1,5n,6],["kettlebell",1,1n,16],["mat",1,3n,9],
        ["sandbag",1,13n,14],["soft-play-ball",1,5n,12],["wall",1,1n,6],
      ]);
      const impact = await c.runAndReadAll(`
        SELECT canonical_name,impact_level FROM exercises
        WHERE NOT archived AND canonical_name IN (
          'barbell jump squat','barbell squat jump step rear lunge','dumbbell plyo squat','kneeling jump squat'
        ) ORDER BY 1
      `);
      expect(impact.getRows()).toEqual([
        ["barbell jump squat","moderate"],["barbell squat jump step rear lunge","moderate"],
        ["dumbbell plyo squat","moderate"],["kneeling jump squat","low"],
      ]);
      await checkImportBatch("named/spruce/", [
        [9,"increased",1n,1n,1n,0n],[12,"direct",1n,0n,1n,0n],
        [14,"direct",8n,0n,8n,0n],[16,"direct",18n,0n,18n,0n],[18,"direct",6n,0n,0n,0n],
      ], [
        ["box",1,8n,9],["external-barbell",1,7n,16],["external-ez-barbell",1,6n,16],
        ["external-olympic-barbell",1,1n,18],["external-stability-ball",1,1n,14],
        ["flat-bench",1,7n,14],["hand-towel",1,17n,9],["mat",1,5n,14],
        ["soft-play-ball",1,3n,14],["wall",1,3n,14],
      ]);
      await checkImportBatch("named/fir/", [
        [6,"increased",3n,3n,3n,0n],[9,"increased",3n,3n,3n,0n],
        [12,"direct",5n,0n,5n,0n],[14,"direct",5n,0n,5n,0n],
        [16,"direct",15n,0n,15n,0n],[18,"direct",13n,0n,0n,0n],
      ], [
        ["box",1,6n,6],["external-barbell",1,16n,16],["external-dumbbell",1,1n,16],
        ["external-ez-barbell",1,2n,16],["external-stability-ball",1,2n,16],
        ["flat-bench",1,4n,16],["hand-towel",1,10n,6],["mat",1,6n,12],
        ["sandbag",1,1n,18],["soft-play-ball",1,10n,6],["wall",1,2n,16],
      ]);
      await checkImportBatch("named/teak/", [
        [16,"direct",5n,0n,5n,0n],[18,"direct",32n,0n,0n,0n],
      ], [
        ["external-barbell",1,13n,18],["external-decline-bench",1,18n,18],
        ["external-dumbbell",1,7n,16],["external-dumbbell",2,8n,16],
        ["external-ez-barbell",1,4n,18],["external-incline-bench",1,11n,16],
        ["external-preacher-bench",1,8n,16],["external-weighted",1,1n,18],
      ], true);
      await checkImportBatch("named/cypress/", [
        [16,"direct",7n,0n,7n,0n],[18,"direct",29n,0n,0n,0n],
      ], [
        ["external-back-extension",1,1n,18],["external-dumbbell",1,4n,18],
        ["external-dumbbell",2,14n,16],["external-elliptical-machine",1,1n,16],
        ["external-ghd",1,1n,18],["external-incline-bench",1,19n,16],
        ["external-sled-machine",1,12n,18],["external-stability-ball",1,1n,18],
        ["external-stationary-bike",1,1n,16],["external-treadmill",1,1n,16],
      ], true);
      const cardio = await c.runAndReadAll(`
        SELECT e.supports_reps,e.supports_minutes,e.supports_seconds,count(*)
        FROM exercises e JOIN exercise_media_assets m ON m.exercise_id=e.id
        WHERE starts_with(m.storage_key,'named/cypress/') AND e.exercise_type='endurance'
        GROUP BY 1,2,3
      `);
      expect(cardio.getRows()).toEqual([[false,true,true,3n]]);
      await checkImportBatch("named/walnut/", [
        [18,"direct",36n,0n,0n,0n],
      ], [
        ["external-decline-bench",1,2n,18],["external-dumbbell",1,1n,18],
        ["external-incline-bench",1,4n,18],["external-smith-machine",1,36n,18],
        ["flat-bench",1,6n,18],["hand-towel",1,1n,18],
      ], true);
      await checkImportBatch("named/chestnut/", [
        [16,"direct",29n,0n,29n,0n],[18,"direct",30n,0n,0n,0n],
      ], [
        ["external-leverage-machine",1,59n,16],
      ], true);
      await checkImportBatch("named/hazel/", [
        [16,"direct",19n,0n,19n,0n],[18,"direct",13n,0n,0n,0n],
      ], [
        ["cable-bar",1,8n,16],["cable-handle",1,7n,16],["cable-handle",2,4n,16],
        ["cable-lat-bar",1,3n,16],["cable-rope",1,7n,16],["cable-v",1,3n,16],
        ["external-cable",1,32n,16],["external-incline-bench",1,2n,16],
        ["flat-bench",1,1n,16],["mat",1,3n,18],
      ], true);
      const cableLimits = await c.runAndReadAll(`
        SELECT e.min_age,e.difficulty,e.supervision,e.risk_level,d.name,t.name
        FROM exercises e
        JOIN exercise_translations d ON d.exercise_id=e.id AND d.locale='de'
        JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
        WHERE NOT e.archived AND e.canonical_name='cable wide grip rear pulldown behind neck'
      `);
      expect(cableLimits.getRows()).toEqual([[
        18,"advanced","direct","high","Breiter Kabelzug im Obergriff vor die Brust",
        "Wide overhand cable pulldown in front of the chest",
      ]]);
      await checkImportBatch("named/aspen/", [
        [16,"direct",8n,0n,8n,0n],[18,"direct",23n,0n,0n,0n],
      ], [
        ["cable-bar",1,1n,16],["cable-handle",1,10n,16],["cable-handle",2,19n,16],
        ["cable-rope",1,1n,18],["external-cable",1,31n,16],["external-decline-bench",1,2n,18],
        ["external-incline-bench",1,6n,16],["flat-bench",1,7n,16],
      ], true);
      await checkImportBatch("named/poplar/", [
        [16,"direct",15n,0n,15n,0n],[18,"direct",21n,0n,0n,0n],
      ], [
        ["cable-bar",1,14n,16],["cable-handle",1,9n,16],["cable-handle",2,3n,16],
        ["cable-rope",1,9n,16],["cable-v",1,1n,16],["external-cable",1,36n,16],
        ["external-incline-bench",1,2n,18],["external-preacher-bench",1,4n,16],
        ["flat-bench",1,7n,16],["mat",1,2n,18],
      ], true);
      await checkImportBatch("named/juniper/", [
        [16,"direct",4n,0n,4n,0n],[18,"direct",15n,0n,0n,0n],
      ], [
        ["cable-bar",1,1n,18],["cable-cuff",1,2n,16],["cable-cuff",2,1n,18],
        ["cable-handle",1,2n,18],["cable-handle",2,1n,18],["cable-rope",1,10n,18],
        ["external-cable",1,19n,16],["flat-bench",1,2n,18],["mat",1,2n,18],
      ], true);
      const gymCards = (await c.runAndReadAll(`
        SELECT e.id::VARCHAR, e.min_age,e.outdoor_suitable,e.suitable_for_kids,e.supervision,
          EXISTS (SELECT 1 FROM exercise_tags t WHERE t.exercise_id=e.id AND t.tag_id='fitnessstudio'),
          EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment o WHERE o.exercise_id=e.id),
          EXISTS (SELECT 1 FROM exercise_details d WHERE d.exercise_id=e.id AND d.outdoor_variant IS NOT NULL)
        FROM exercises e JOIN exercise_source_references r ON e.id=r.exercise_id
        WHERE NOT e.archived AND ends_with(r.source_url,'#gym-import')
      `)).getRows();
      expect(gymCards).toHaveLength(287);
      const gymIds = gymCards.map(([id, age, ...limits]) => {
        expect(Number(age)).toBeGreaterThanOrEqual(16);
        expect(limits).toEqual([false,false,"direct",true,false,false]);
        expect(held.has(String(id))).toBe(true);
        expect(ids).not.toContain(id);
        return String(id);
      });
      const chair = await c.runAndReadAll(`
        SELECT e.id::VARCHAR,e.min_age,e.outdoor_suitable,q.seed_key,q.quantity_available,v.disposition,
          (SELECT count(*) FROM exercise_outdoor_variant_equipment o WHERE o.exercise_id=e.id)
        FROM exercises e JOIN exercise_equipment m ON e.id=m.exercise_id
        JOIN equipment q ON q.id=m.equipment_id JOIN exercise_environment_reviews v ON e.id=v.exercise_id
        JOIN exercise_tags t ON t.exercise_id=e.id AND t.tag_id='fitnessstudio'
        JOIN exercise_source_references r ON r.exercise_id=e.id AND ends_with(r.source_url,'#gym-import')
        WHERE NOT e.archived AND e.canonical_name='captains chair straight leg raise'
      `);
      expect(chair.getRows()).toEqual([[expect.any(String),18,false,"external-captains-chair",0,"blocked",0n]]);
      const chairId = String(chair.getRows()[0][0]);
      expect(ids).not.toContain(chairId);
      expect(held.has(chairId)).toBe(true);
      const target = { minAge: 6, audience: "mixed", location: "outdoor" } as const;
      for (const locale of ["de", "en"] as const) {
        const pool = await runTrainingDraftCandidateQuery(c, { ...target, locale });
        const imported = pool.filter(({ id }) => ids.includes(id));
        expect(imported.map(({ id }) => id).sort()).toEqual([...six].sort());
        expect(await releasedForPlanning(c, imported)).toEqual([]);
      }
      // Simulate a later import without an age, even when the complete catalog has none.
      const unknownId = gymIds[0];
      await c.run("UPDATE exercises SET min_age=NULL WHERE id=$id::UUID", { id: unknownId });
      const states = await readExerciseReviews(c, [six[0], unknownId]);
      for (const id of [six[0], unknownId]) {
        const { revision, lastEvent } = states.get(id)!;
        expect(await appendExerciseReview(c, { exerciseId: id, lastEvent,
          review: { revision, decision: "approved", scopes: [...reviewScopes], reason: "Test only" } },
        { id: "fixture", displayName: "Test" })).toBe(true);
      }
      const after = await planningHolds(c);
      expect(after.has(unknownId)).toBe(true);
      expect(after.has(six[0])).toBe(false);
      const images = (await c.runAndReadAll(`
        SELECT storage_key,sha256,review_status,is_primary,exercise_id::VARCHAR,generation_prompt,sequence_step_count
        FROM exercise_media_assets
        WHERE regexp_matches(storage_key,'^named/(outdoor|foundations|field|control|meadow|trail|grove|park|birch|cedar|willow|maple|pine|elm|ash|oak|beech|larch|alder|spruce|fir|teak|cypress|walnut|chestnut|hazel|aspen|poplar|juniper|startup)/')
      `)).getRows();
      expect(images).toHaveLength(975);
      expect(new Set(images.map((row) => row[4])).size).toBe(975);
      expect(new Set(images.map((row) => row[1])).size).toBe(975);
      const proposalIds = new Set([...ids, ...gymIds]);
      for (const [key, hash, status, primary, id, prompt, steps] of images) {
        expect(proposalIds.has(String(id))).toBe(true);
        expect(prompt).toContain('Exercise ID: ' + id);
        expect(prompt).toContain('Create exactly 3 sequential frames');
        expect(steps).toBe(3);
        expect([status, primary]).toEqual(["pending", false]);
        const png = await readFile(path.join("public/generated/exercises", String(key)));
        expect(createHash("sha256").update(png).digest("hex")).toBe(hash);
      }
      // Test migration 103 against local sheets separately from the already upgraded bundle.
      await c.run(`
        BEGIN TRANSACTION;
        DELETE FROM schema_migrations WHERE version=103;
        INSERT INTO exercises (seed_key,canonical_name)
        VALUES ('club-sheet-ice','Test ice floes'),('club-sheet-cones','Test cone game');
        INSERT INTO exercise_translations (exercise_id,locale,name,summary)
        SELECT id,'en',canonical_name,IF(seed_key='club-sheet-ice','Club session · see German source before use','Coach wording')
        FROM exercises WHERE canonical_name IN ('Test ice floes','Test cone game');
        COMMIT;
      `);
      await c.run(await readFile(path.join(dir, "103_club_sheet_english.sql"), "utf8"));
      const clubSteps = await c.runAndReadAll(`
        SELECT e.seed_key,t.summary,s.instruction FROM exercises e
        JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
        LEFT JOIN exercise_execution_steps s ON s.exercise_id=e.id AND s.locale='en'
        WHERE e.canonical_name IN ('Test ice floes','Test cone game') ORDER BY e.seed_key
      `);
      expect(clubSteps.getRows()).toEqual([
        ["club-sheet-cones","Coach wording",null],
        ["club-sheet-ice","Communication, balance and planning",expect.stringContaining("Share two mats")],
      ]);
      const priorities = await c.runAndReadAll(`
        SELECT t.id FROM exercise_duplicate_tasks t
        JOIN exercises l ON t.left_exercise_id=l.id JOIN exercises r ON t.right_exercise_id=r.id
        WHERE t.status='open' AND NOT l.archived AND NOT r.archived AND starts_with(t.reasons,'Outdoor · ')
      `);
      expect(priorities.getRows()).toHaveLength(44);
    } finally { c.closeSync(); db.closeSync(); }
  } finally { await rm(temp, { recursive: true, force: true }); }
}, 120_000);
