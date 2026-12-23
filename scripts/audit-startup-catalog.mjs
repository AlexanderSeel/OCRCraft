import { planningHolds } from "../src/server/exercises/planning-release-core.ts";
import { buildImportReview } from "./import-review.mjs";
import { auditOutdoorCoverage } from "./planning-coverage.ts";
import { mkdir, readdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { assessPlanningMetadata } from "../src/domain/training/planning-eligibility.ts";
import { auditLocalMediaFiles } from "../src/server/media/local-media-file-audit.ts";
import { DuckDBInstance } from "@duckdb/node-api";
import nextEnv from "@next/env";
const { loadEnvConfig } = nextEnv;

loadEnvConfig(process.cwd());
const outputDirectory = path.resolve("artifacts/startup-catalog-audit");
await mkdir(outputDirectory, { recursive: true });
const paths = [...new Set([path.resolve("data/ocrcraft.initial.duckdb"), path.resolve(process.env.OCRCRAFT_DB_PATH ?? "data/ocrcraft.duckdb")])];
const reports = [];
const auditedAt = new Date().toISOString();
// Match the application's numbered SQL migration convention without executing migrations.
const expectedVersions = (await readdir(path.resolve("src/server/db/migrations")))
  .filter((name) => /^\d{3}_.*\.sql$/.test(name)).map((name) => Number(name.slice(0, 3))).sort((a, b) => a - b);
if (new Set(expectedVersions).size !== expectedVersions.length) throw new Error("Duplicate migration versions in source inventory.");
for (const databasePath of paths) {
  const db = await DuckDBInstance.create(databasePath, { access_mode: "READ_ONLY" });
  const connection = await db.connect();
  const rows = async (sql) => (await connection.runAndReadAll(sql)).getRowObjectsJson();
  try {
    const appliedVersions = (await rows("SELECT version FROM schema_migrations ORDER BY version")).map((row) => Number(row.version));
    const migrationInventory = {
      expectedCount: expectedVersions.length,
      appliedCount: appliedVersions.length,
      missingVersions: expectedVersions.filter((version) => !appliedVersions.includes(version)),
      unexpectedVersions: appliedVersions.filter((version) => !expectedVersions.includes(version)),
    };
    const searchDocuments = [];
    for (const locale of ["de", "en"]) {
      const coverage = (await rows(`SELECT
        (SELECT count(*) FROM search_documents_${locale}) AS documents,
        (SELECT count(*) FROM exercises e WHERE NOT e.archived AND NOT EXISTS (
          SELECT 1 FROM search_documents_${locale} d WHERE d.entity_type='exercise' AND d.entity_id=e.id::VARCHAR
        )) AS active_exercises_without_document`))[0];
      const state = (await rows(`SELECT status,indexed_document_count FROM search_index_state WHERE locale='${locale}'`))[0] ?? null;
      // Do not export last_error, which may contain private runtime details.
      searchDocuments.push({ locale, ...coverage, state });
    }
    const counts = (await rows(`SELECT
      (SELECT count(*) FROM exercises) AS exercises,
      (SELECT count(*) FROM exercises WHERE NOT archived) AS active_exercises,
      (SELECT count(*) FROM app_users) AS users,
      (SELECT count(*) FROM training_sessions) AS sessions,
      (SELECT count(*) FROM club_groups) AS club_groups,
      (SELECT count(*) FROM club_youth_safety_profiles) AS youth_profiles,
      (SELECT count(*) FROM app_auth_settings WHERE COALESCE(club_access_code,'')<>'') AS configured_access_codes,
      (SELECT count(*) FROM external_import_sources WHERE COALESCE(encrypted_api_key,'')<>'') AS external_import_credentials,
      (SELECT count(*) FROM ai_provider_instances) AS provider_instances,
      (SELECT count(*) FROM ai_exercise_drafts) AS ai_drafts,
      (SELECT count(*) FROM app_task_queue) AS tasks,
      (SELECT max(version) FROM schema_migrations) AS migration_version`))[0];
    const inventory = await rows(`SELECT e.id::VARCHAR AS id,e.seed_key,e.canonical_name,t.name AS name_de,e.exercise_type,e.category,e.archived,
      EXISTS (SELECT 1 FROM exercise_source_references ref WHERE ref.exercise_id=e.id AND ref.provider='OCRCraft'
        AND ref.source_url IN ('/exercises/'||e.id::VARCHAR||'#outdoor-import',
          '/exercises/'||e.id::VARCHAR||'#gym-import')) AS import_proposal,
      (SELECT list(q.seed_key ORDER BY q.seed_key) FROM exercise_equipment m JOIN equipment q ON q.id=m.equipment_id
        WHERE m.exercise_id=e.id) AS catalog_equipment,
      EXISTS (SELECT 1 FROM exercise_tags gym WHERE gym.exercise_id=e.id AND gym.tag_id='fitnessstudio'
        AND e.outdoor_suitable IS FALSE) AS gym_only,
      e.min_age,e.risk_level,e.difficulty,e.suitable_for_kids,e.suitable_for_youth,e.suitable_for_adults,e.indoor_suitable,e.outdoor_suitable,
      (SELECT name FROM exercise_translations en WHERE en.exercise_id=e.id AND en.locale='en') AS name_en,
      EXISTS (SELECT 1 FROM exercise_execution_steps de JOIN exercise_execution_steps en
        ON en.exercise_id=de.exercise_id AND en.step_order=de.step_order AND en.locale='en'
        WHERE de.exercise_id=e.id AND de.locale='de' AND lower(trim(de.instruction))=lower(trim(en.instruction))) AS identical_step,
      EXISTS (SELECT 1 FROM exercise_execution_steps s WHERE s.exercise_id=e.id AND s.locale IN ('de','en')
        GROUP BY s.step_order HAVING count(DISTINCT s.locale)<>2 OR min(length(trim(coalesce(s.instruction,''))))=0) AS unpaired_step,
      COALESCE(pd.station_capacity,e.station_capacity) AS station_capacity,e.supervision,e.surface_requirements,
      (SELECT list(g.goal) FROM exercise_training_goals g WHERE g.exercise_id=e.id) AS training_goals,
      (SELECT list(m.movement_pattern_id) FROM exercise_movement_patterns m WHERE m.exercise_id=e.id) AS movement_patterns,
      (SELECT list(b.body_region_id ORDER BY b.body_region_id) FROM exercise_body_regions b
        WHERE b.exercise_id=e.id AND b.emphasis='primary') AS primary_regions,
      (SELECT list(b.body_region_id ORDER BY b.body_region_id) FROM exercise_body_regions b
        WHERE b.exercise_id=e.id AND b.emphasis='secondary') AS supporting_regions,
      -- The catalogue stores instructions as ordered steps. The legacy flat field
      -- and extended coaching details are optional, but each locale needs steps.
      (SELECT count(DISTINCT x.locale) FROM exercise_translations x LEFT JOIN exercise_details d
        ON x.exercise_id=d.exercise_id AND x.locale=d.locale
        WHERE x.exercise_id=e.id AND x.locale IN ('de','en')
        AND length(trim(x.name))>0 AND length(trim(x.summary))>0
        AND NOT regexp_matches(x::VARCHAR || coalesce(d::VARCHAR,''),'Übersetzung (ausstehend|erforderlich)|see German source|в°|�')
        AND EXISTS (SELECT 1 FROM exercise_execution_steps st WHERE st.exercise_id=e.id AND st.locale=x.locale AND length(trim(st.instruction))>0)
      ) < 2 OR EXISTS (
        SELECT 1 FROM (
          SELECT exercise_id,instruction AS phrase FROM exercise_execution_steps
          UNION ALL SELECT exercise_id,cue FROM exercise_coaching_cues
          UNION ALL SELECT exercise_id,mistake||' '||correction FROM exercise_common_mistakes
        ) phrases WHERE phrases.exercise_id=e.id AND regexp_matches(phrase,'Übersetzung (ausstehend|erforderlich)|�')
      ) AS translation_gap,
      (SELECT count(*) FROM exercise_training_goals g WHERE g.exercise_id=e.id) AS goal_count,
      (SELECT count(*) FROM exercise_movement_patterns m WHERE m.exercise_id=e.id) AS movement_count,
      (SELECT count(*) FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.review_status='approved') AS approved_media_count,
      r.disposition AS outdoor_disposition,r.review_status AS outdoor_review_status,
      q.review_status AS content_review_status,q.review_version AS content_review_version
      FROM exercises e LEFT JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='de'
      LEFT JOIN exercise_environment_reviews r ON r.exercise_id=e.id
      LEFT JOIN exercise_details pd ON pd.exercise_id=e.id AND pd.locale='de'
      LEFT JOIN exercise_seed_quality_reviews q ON q.exercise_id=e.id ORDER BY e.seed_key NULLS LAST,e.canonical_name`);
    const media = await rows(`SELECT m.id::VARCHAR AS id,m.exercise_id::VARCHAR AS exercise_id,t.name AS expected_name_de,
      m.media_type,m.generation_status,m.review_status,m.biomechanics_review,m.text_match_review,m.is_primary,m.source_type,m.illustration_format,
      m.storage_provider,m.storage_key,m.storage_uri,m.sha256,m.generation_prompt,m.rights_status,
      d.start_position,d.safety_notes,d.quality_criteria
      FROM exercise_media_assets m LEFT JOIN exercise_translations t ON t.exercise_id=m.exercise_id AND t.locale='de'
      LEFT JOIN exercise_details d ON d.exercise_id=m.exercise_id AND d.locale='de' ORDER BY m.exercise_id,m.id`);
    const localMediaAudit = await auditLocalMediaFiles(media, path.resolve("public"));
    for (const asset of media) {
      Object.assign(asset, localMediaAudit.observations[asset.id]);
      // Export local paths, not potentially credential-bearing remote URLs.
      if (!asset.storage_uri?.startsWith("/generated/exercises/")) asset.storage_uri = null;
    }
    const duplicates = await rows(`SELECT lower(trim(canonical_name)) AS normalized_name,count(*) AS count,list(id::VARCHAR) AS exercise_ids
      FROM exercises WHERE NOT archived GROUP BY 1 HAVING count(*)>1 ORDER BY count(*) DESC,1`);
    const translatedDuplicates = await rows(`SELECT locale,lower(trim(t.name)) AS normalized_name,
      list(e.id::VARCHAR ORDER BY e.id) AS exercise_ids FROM exercises e
      JOIN exercise_translations t ON t.exercise_id=e.id WHERE NOT e.archived
      GROUP BY 1,2 HAVING count(*)>1 ORDER BY 1,2`);
    // Identical instructions can also indicate a translation or variant error.
    const repeatedInstructions = await rows(`SELECT t.locale, count(*) AS entries,
      string_agg(e.canonical_name,' / ' ORDER BY e.id) AS exercises,
      string_agg(e.id::VARCHAR,', ' ORDER BY e.id) AS exercise_ids
      FROM exercise_translations t JOIN exercises e ON t.exercise_id=e.id
      WHERE NOT e.archived AND length(trim(t.instructions))>60
      GROUP BY t.locale,lower(trim(t.instructions)) HAVING count(*)>1
      ORDER BY 1,2 DESC,3`);
    const similarNames = await rows(`SELECT l.canonical_name AS first_name,r.canonical_name AS second_name,
      d.similarity_score,d.reasons,d.left_exercise_id::VARCHAR AS left_id,d.right_exercise_id::VARCHAR AS right_id
      FROM exercise_duplicate_tasks d JOIN exercises l ON d.left_exercise_id=l.id
      JOIN exercises r ON d.right_exercise_id=r.id
      WHERE d.status='open' AND NOT l.archived AND NOT r.archived
      ORDER BY starts_with(d.reasons,'Outdoor · ') DESC,d.similarity_score DESC,1,2`);
    const orphans = (await rows(`SELECT
      (SELECT count(*) FROM exercise_media_assets m LEFT JOIN exercises e ON e.id=m.exercise_id WHERE e.id IS NULL) AS media,
      (SELECT count(*) FROM exercise_translations t LEFT JOIN exercises e ON e.id=t.exercise_id WHERE e.id IS NULL) AS translations,
      (SELECT count(*) FROM training_items i LEFT JOIN exercises e ON e.id=i.exercise_id WHERE i.exercise_id IS NOT NULL AND e.id IS NULL) AS training_items`))[0];
    for (const item of inventory) {
      item.planning_metadata_issues_mixed = assessPlanningMetadata({
        minAge: item.min_age, riskLevel: item.risk_level,
        suitableForKids: item.suitable_for_kids, suitableForYouth: item.suitable_for_youth, suitableForAdults: item.suitable_for_adults,
        indoorSuitable: item.indoor_suitable, outdoorSuitable: item.outdoor_suitable, stationCapacity: item.station_capacity,
        trainingGoals: item.training_goals ?? [], movementPatterns: item.movement_patterns ?? [],
      }, "mixed", "mixed");
    }
    const active = inventory.filter((item) => !item.archived);
    const nonRejectedMediaIds = new Set(media.filter((item)=>item.review_status!=='rejected').map((item)=>item.id));
    // Pending artwork needs review, not another generation job.
    const pictures = media.filter((asset) =>
      asset.review_status !== "rejected" && asset.generation_status === "generated" &&
      ["image","illustration"].includes(asset.media_type) &&
      ["verified","not_local","missing_recorded_hash"].includes(asset.local_file_integrity)
    );
    const illustrated = new Set(pictures.map((asset) => asset.exercise_id));
    const approved = new Set(pictures.filter((asset) => asset.review_status === "approved").map((asset) => asset.exercise_id));
    const imports = await buildImportReview(rows, active, illustrated, approved, similarNames, repeatedInstructions, await planningHolds(connection));
    const missingImages = active.filter((item) => !illustrated.has(item.id));
    const byType = Object.fromEntries([...new Set(active.map((item) => item.exercise_type))].sort().map((type) => [type,active.filter((item) => item.exercise_type===type).length]));
    const summary = { activeImports: imports.length, importProposals: imports.filter((item) => item.import_proposal).length,
      gymProposals: imports.filter((item) => item.gym_only && item.import_proposal).length,
      gymOnlyImports: imports.filter((item) => item.gym_only).length,
      importsPendingOutdoorReview: imports.filter((item) => item.outdoor_suitable == null).length,
      importsWithConflictingTargets: imports.filter((item) => item.target_conflict).length,
      importsWithUnlistedEquipment: imports.filter((item) => item.unlisted_equipment.length).length,
      importsWithDifferentMuscles: imports.filter((item) => item.muscle_check === "compare source").length,
      importsWithTranslationSignals: imports.filter((item) => item.identical_step || item.unpaired_step || item.translation_gap).length,
      importsWithoutAgeInPlanning: imports.filter((item) => item.min_age == null && !item.planning_hold).length,
      importsMissingAge: imports.filter((item) => item.min_age == null).length,
      importsMissingImage: imports.filter((item) => item.image === "missing").length,
      importsWithUncheckedChildFlag: imports.filter((item) => item.min_age == null && item.suitable_for_kids).length,
      importsByLane: Object.fromEntries([...new Set(imports.map((item) => item.lane))].map((lane) =>
        [lane, imports.filter((item) => item.lane === lane).length])),
      auditedAt, accessMode: "READ_ONLY", databasePath, counts, byType, activeWithoutMinimumAge: active.filter((item)=>item.min_age==null).length,
      activeWithoutGoals: active.filter((item)=>Number(item.goal_count)===0).length,
      activeWithoutPrimaryRegion: active.filter((item)=>!item.primary_regions?.length).length,
      activeTranslationGaps: active.filter((item)=>item.translation_gap).length,
      activeWithoutMovementPatterns: active.filter((item)=>Number(item.movement_count)===0).length,
      activeWithoutImage: missingImages.length,
      seededWithoutImage: missingImages.filter((item) => item.seed_key).length,
      mixedMetadataWithoutImage: missingImages.filter((item) => !item.planning_metadata_issues_mixed.length).length,
      activeWithoutApprovedMedia: active.filter((item)=>Number(item.approved_media_count)===0).length,
      metadataEligibleForMixedPlanning:active.filter((item)=>item.planning_metadata_issues_mixed.length===0).length,
      metadataEligibilityScope:"DE capacity; mixed audience/location; not content approval",
      mediaCount:media.length, pendingMedia:media.filter((item)=>item.review_status==='pending').length,
      approvedMediaWithoutBothChecks:media.filter((item)=>item.review_status==='approved'&&(item.biomechanics_review!=='pass'||item.text_match_review!=='pass')).length,
      missingLocalMediaFiles:media.filter((item)=>item.local_file_exists===false).length,
      localMediaChecksumMismatches:media.filter((item)=>item.local_file_integrity==='checksum_mismatch').length,
      nonRejectedLocalMediaChecksumMismatches:media.filter((item)=>item.local_file_integrity==='checksum_mismatch'&&item.review_status!=='rejected').length,
      retiredLocalMediaChecksumMismatches:media.filter((item)=>item.local_file_integrity==='checksum_mismatch'&&item.review_status==='rejected').length,
      localMediaWithoutRecordedHash:media.filter((item)=>item.local_file_integrity==='missing_recorded_hash').length,
      localMediaInvalidOrUnreadable:media.filter((item)=>['invalid_path','unreadable'].includes(item.local_file_integrity)).length,
      sharedLocalMediaFileGroups:localMediaAudit.sharedLocalFileGroups.length,
      nonRejectedSharedLocalMediaFileGroups:localMediaAudit.sharedLocalFileGroups.filter((group)=>group.assetIds.filter((id)=>nonRejectedMediaIds.has(id)).length>1).length,
      duplicateNameGroups:duplicates.length, translatedDuplicateGroups:translatedDuplicates.length,
      openSimilarityPairs:similarNames.length, repeatedInstructionGroups:repeatedInstructions.length, orphans, migrationInventory, searchDocuments };
    const outdoorCoverage = await auditOutdoorCoverage(connection);
    const name = path.basename(databasePath).replace(/\W/g,"_");
    await writeFile(path.join(outputDirectory,`${name}.json`),JSON.stringify({ summary, outdoorCoverage, inventory, media, duplicates, translatedDuplicates, sharedLocalMediaFiles: localMediaAudit.sharedLocalFileGroups },null,2)+"\n");
    const importColumns = [
      "lane","gym_only","outdoor_suitable","name_de","name_en","canonical_name","age_check","min_age","planning_hold","image","next_check","compare_with","compare_ids","matching_source_steps","repeated_text","open_pairs",
      "risk_level","supervision","difficulty","translation_gap","identical_step","unpaired_step",
      "training_goals","movement_patterns","primary_regions","supporting_regions","source_targets","target_conflict","muscle_check",
      "source_equipment","catalog_equipment","equipment_changed","unlisted_equipment","planning_metadata_issues_mixed","id",
    ];
    await writeReviewCsv(name + "-classifications", active, [
      "name_de","name_en","canonical_name","category","exercise_type","training_goals","movement_patterns",
      "primary_regions","supporting_regions","translation_gap","identical_step","unpaired_step","min_age","id",
    ]);
    await writeReviewCsv(name + "-imports", imports, importColumns);
    const pending = imports.filter((item) => item.image === "missing");
    await writeReviewCsv(name + "-pending-imports", pending, importColumns);
    await writeReviewCsv(name + "-gym-pending", pending.filter((item) => item.gym_only), importColumns);
    await writeReviewCsv(name + "-gym-only", imports.filter((item) => item.gym_only), importColumns);
    await writeReviewCsv(name + "-outdoor-candidates", pending.filter((item) => !item.gym_only), importColumns);
    // Show each candidate separately so a corrected image cannot mask a stale one.
    const recheck = new Map(imports.filter((item) => item.image !== "missing" && item.unlisted_equipment.length)
      .map((item) => [item.id, item]));
    await writeReviewCsv(name + "-illustrated-equipment-check", pictures.filter((asset) =>
      recheck.has(asset.exercise_id)).map((asset) => ({
        ...recheck.get(asset.exercise_id), asset_id: asset.id, review_status: asset.review_status,
        text_match_review: asset.text_match_review, is_primary: asset.is_primary, local_path: asset.storage_uri,
      })), ["asset_id", "review_status", "text_match_review", "is_primary", "local_path", ...importColumns]);
    await writeReviewCsv(name + "-common-bodyweight", pending.filter((item) =>
      item.lane === "1 · Common bodyweight"), importColumns);
    await writeReviewCsv(name + "-movement-review", pending.filter((item) =>
      !item.gym_only && item.next_check === "review setup and age"), importColumns);
    await writeReviewCsv(name + "-outdoor-pairs", similarNames.filter((row) => row.reasons.startsWith("Outdoor · ")),
      ["first_name","second_name","reasons","left_id","right_id"]);
    await writeReviewCsv(name + "-missing-images", missingImages, [
      "name_de", "canonical_name", "exercise_type", "min_age", "planning_metadata_issues_mixed", "seed_key", "id",
    ]);
    await writeReviewCsv(name + "-repeated-instructions", repeatedInstructions, [
      "locale", "entries", "exercises", "exercise_ids",
    ]);
    await writeReviewCsv(name + "-similar-pairs", similarNames, [
      "first_name", "second_name", "similarity_score", "reasons", "left_id", "right_id",
    ]);
    reports.push(summary);
  } finally { connection.closeSync(); db.closeSync(); }
}
await writeFile(path.join(outputDirectory,"summary.json"),JSON.stringify(reports,null,2)+"\n");
console.log(JSON.stringify(reports,null,2));

async function writeReviewCsv(name, entries, keys) {
  function cell(value) {
    const text = Array.isArray(value) ? value.join(", ") : String(value ?? "");
    // Imported names are untrusted when opened in spreadsheet software.
    const safe = /^\s*[=+@-]/.test(text) ? "'" + text : text;
    return '"' + safe.replaceAll('"', '""') + '"';
  }
  const lines = [keys.join(";"), ...entries.map((row) => keys.map((key) => cell(row[key])).join(";"))];
  await writeFile(path.join(outputDirectory, name + ".csv"), "\uFEFF" + lines.join("\r\n") + "\r\n");
}
