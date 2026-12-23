import "server-only";

import { suggestImportProfile } from "@/domain/exercise/import-profile";
import { open, readFile, unlink } from "node:fs/promises";
import { createHash } from "node:crypto";
import path from "node:path";
import type { DuckDBConnection } from "@duckdb/node-api";
import { ensureDatabaseReady } from "@/server/db/database-ready";
import { getDuckDbPath, withDuckDbConnection } from "@/server/db/duckdb";
import { hasaneyldrmExerciseSchema, adaptHasaneyldrmExercises, importedEquipmentCatalogSeedKey, type ExerciseImportDraft, type HasaneyldrmExercise } from "./hasaneyldrm-exercises-adapter";
import { evaluateExternalContentLicense } from "./external-content-license-policy";
import { findBestSourceCatalogMatch } from "./source-catalog-merge";

export interface HasaneyldrmImportResult {
  readonly imported: number;
  readonly skipped: number;
  readonly sourceIds: readonly string[];
}

function slug(value: string): string {
  return value.normalize("NFKD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
}

function textList(value: string | string[]): string[] {
  return (Array.isArray(value) ? value : value.split(/[,;|]/)).map((item) => item.trim().toLowerCase()).filter(Boolean);
}

function externalMediaUrl(value: string | undefined): string | null {
  if (!value) return null;
  if (value.startsWith("http://") || value.startsWith("https://")) return value;
  return `https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/${value.replace(/^\/+/, "")}`;
}

async function ensureExternalMedia(connection: DuckDBConnection, exerciseId: string, draft: ExerciseImportDraft): Promise<void> {
  const license = evaluateExternalContentLicense(draft.mediaReference.licenseLabel, draft.mediaReference.licenseVerified);
  if (!license.licensedCopyAllowed) return;
  const imageUrl = externalMediaUrl(draft.mediaReference.image ?? draft.mediaReference.gif);
  const videoUrl = externalMediaUrl(draft.mediaReference.video);
  const references = [
    ...(imageUrl ? [{
      mediaType: "image" as const,
      url: imageUrl,
      contentType: draft.mediaReference.gif && !draft.mediaReference.image ? "image/gif" : "image/jpeg",
      thumbnailUrl: null as string | null,
      suffix: draft.mediaReference.gif && !draft.mediaReference.image ? "gif" : "jpg",
    }] : []),
    ...(videoUrl ? [{
      mediaType: "video" as const,
      url: videoUrl,
      contentType: videoUrl.toLowerCase().includes(".webm") ? "video/webm" : "video/mp4",
      thumbnailUrl: imageUrl,
      suffix: videoUrl.toLowerCase().includes(".webm") ? "webm" : "mp4",
    }] : []),
  ];

  for (const reference of references) {
    const existing = await connection.runAndReadAll(
      "SELECT 1 FROM exercise_media_assets WHERE exercise_id=$id AND source_type='external_reference' AND media_type=$mediaType AND storage_uri=$uri LIMIT 1",
      { id: exerciseId, mediaType: reference.mediaType, uri: reference.url },
    );
    if (existing.getRows().length) continue;

    await connection.run(`
      INSERT INTO exercise_media_assets (
        exercise_id,media_type,source_type,provider,illustration_format,
        review_status,generation_status,storage_provider,storage_key,storage_uri,
        content_type,width,height,sha256,generated_at,license_label,source_reference,
        usage_note,thumbnail_uri,attribution_text,rights_status,consent_required,consent_confirmed
      ) VALUES (
        $id,$mediaType,'external_reference',$provider,'legacy_triptych',
        'pending','generated','filesystem',$key,$uri,
        $contentType,NULL,NULL,$sha,current_timestamp,$license,$source,
        $usage,$thumbnail,$attribution,'unreviewed',false,false
      )
    `, {
      id: exerciseId,
      mediaType: reference.mediaType,
      provider: draft.sourceMetadata.provider,
      key: `external-reference/${slug(draft.sourceMetadata.provider)}/${draft.sourceRecordId}-${reference.mediaType}.${reference.suffix}`,
      uri: reference.url,
      contentType: reference.contentType,
      sha: createHash("sha256").update(reference.url).digest("hex"),
      license: license.normalizedLicenseLabel,
      source: draft.sourceReference,
      usage: `Externe Referenz; vor Freigabe Quelle, Lizenzumfang und ggf. Einwilligung prüfen. ${license.normalizedLicenseLabel}.`,
      thumbnail: reference.thumbnailUrl,
      attribution: draft.mediaReference.attribution ?? null,
    });
  }
}

async function enrichExistingEquipment(connection: DuckDBConnection, exerciseId: string, draft: ExerciseImportDraft): Promise<void> {
  // Keep the existing exercise’s trainer-defined purpose and body regions.
  for (const equipmentName of draft.equipmentSeedKeys) {
    const key = importedEquipmentCatalogSeedKey(equipmentName);
    if (!key) continue;
    await connection.run("INSERT OR IGNORE INTO equipment (seed_key,name_de,name_en) VALUES ($key,$de,$en)", { key, de: equipmentName, en: equipmentName });
    const equipment = await connection.runAndReadAll("SELECT id::VARCHAR FROM equipment WHERE seed_key=$key", { key });
    if (equipment.getRows()[0]?.[0]) await connection.run("INSERT OR IGNORE INTO exercise_equipment VALUES ($id::UUID,$equipment,1)", { id: exerciseId, equipment: String(equipment.getRows()[0][0]) });
  }
}

function detailText(locale: "de" | "en"): Record<string, string | number> {
  return {
    purpose: locale === "de" ? "Bewegung nach Anleitung erlernen und kontrolliert wiederholen." : "Learn the movement and repeat it with control.",
    setup: locale === "de" ? "Geräte prüfen und die Trainingsfläche freiräumen." : "Check equipment and clear the training area.",
    startPosition: locale === "de" ? "Eine stabile, schmerzfreie Ausgangsposition einnehmen." : "Start in a stable, pain-free position.",
    finishReset: locale === "de" ? "Kontrolliert zurückkehren und Geräte sicher ablegen." : "Return under control and put equipment away safely.",
    breathingCue: locale === "de" ? "Gleichmäßig weiteratmen." : "Breathe steadily without holding your breath.",
    tempoCue: locale === "de" ? "Das Tempo so wählen, dass die Bewegung kontrolliert bleibt." : "Choose a pace that allows controlled movement.",
    safetyNotes: locale === "de" ? "Bei Schmerzen, Schwindel oder Kontrollverlust abbrechen und die Trainingsleitung informieren." : "Stop for pain, dizziness or loss of control and tell the coach.",
    qualityCriteria: locale === "de" ? "Kontrollierte, schmerzfreie Bewegung mit stabiler Technik." : "Maintain stable technique throughout a pain-free range.",
    beginnerPrescription: locale === "de" ? "Zuerst die einfachste Variante unter Anleitung erproben." : "Try the simplest variation with coaching first.",
    standardPrescription: locale === "de" ? "Die Trainingsleitung legt Dauer oder Wiederholungen passend zum Ziel und zur Gruppe fest." : "The coach sets time or repetitions for the group and its goal.",
    advancedPrescription: locale === "de" ? "Erst steigern, wenn die Technik auch am Ende stabil bleibt." : "Progress only when technique stays consistent through the end.",
    workRestGuidance: locale === "de" ? "Pausieren, bis die nächste Ausführung wieder kontrolliert möglich ist." : "Rest until you can repeat the movement with control.",
    level1: locale === "de" ? "Bewegungsumfang oder Last reduzieren." : "Shorten the range of motion or reduce the load.",
    level2: locale === "de" ? "Die Grundform kontrolliert ausführen." : "Perform the standard version with control.",
    level3: locale === "de" ? "Nur eine Anforderung auf einmal erhöhen." : "Increase only one challenge at a time.",
    childYouthVariant: locale === "de" ? "Erst nach Prüfung von Alter, Können und Aufsicht durch die Trainingsleitung einsetzen." : "Use only after the coach has checked age, ability and supervision.",
    prerequisites: locale === "de" ? "Die Grundbewegung schmerzfrei beherrschen." : "Perform the basic movement without pain.",
    fallbackExercise: locale === "de" ? "Mit der Trainingsleitung eine einfachere Übung für dasselbe Ziel auswählen." : "Ask the coach for a simpler exercise with the same goal.",
    difficulty: "beginner", supervision: "normal", spaceRequirement: "medium", setupSeconds: 60, transitionSeconds: 30, stationCapacity: 4,
  };
}

async function persistDraft(connection: DuckDBConnection, record: HasaneyldrmExercise, draft: ExerciseImportDraft): Promise<"imported" | "skipped"> {
  const sourceUrl = draft.sourceReference;
  const existing = await connection.runAndReadAll("SELECT exercise_id FROM exercise_source_references WHERE source_url=$sourceUrl LIMIT 1", { sourceUrl });
  if (existing.getRows()[0]?.[0]) {
    await ensureExternalMedia(connection, String(existing.getRows()[0][0]), draft);
    return "skipped";
  }
  const existingNames = await connection.runAndReadAll("SELECT e.id::VARCHAR, t.name FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id WHERE e.archived=false AND t.locale='en'", {});
  const existingMatch = findBestSourceCatalogMatch(
    { name: draft.nameEn, category: record.category, bodyPart: record.body_part, equipment: record.equipment, target: record.target, instructions: record.instructions.en, media: record.image ?? record.gif_url },
    existingNames.getRows().map((row) => ({ id: String(row[0]), name: String(row[1]) })),
  );
  if (existingMatch) {
    const existingId = existingMatch.candidate.id;
    await enrichExistingEquipment(connection, existingId, draft);
    await connection.run("INSERT OR IGNORE INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,license_label,notes) VALUES ($id,$provider,$title,$sourceUrl,'dataset',$license,$notes)", { id: existingId, provider: draft.sourceMetadata.provider, title: draft.sourceMetadata.title, sourceUrl, license: draft.mediaReference.licenseLabel, notes: `duplicate_of_existing_name; source_record_id=${draft.sourceRecordId}; content_mode=${draft.mediaReference.licenseVerified ? "licensed_copy" : "reference_only"}` });
    await ensureExternalMedia(connection, existingId, draft);
    return "skipped";
  }

  const profile = suggestImportProfile(
    draft.nameEn, record.target || draft.bodyRegionIds[0] || "", textList(record.secondary_muscles ?? []),
  );
  const exercise = await connection.runAndReadAll(`
    INSERT INTO exercises (canonical_name,category,default_phase,risk_level,indoor,outdoor,archived,min_age,exercise_type,difficulty,impact_level,coordination_complexity,space_requirement,setup_seconds,transition_seconds,station_capacity,suitable_for_kids,suitable_for_youth,suitable_for_adults)
    VALUES ($name,$category,$phase,'low',true,true,false,NULL,$kind,'beginner','low','simple','medium',60,30,4,NULL,NULL,NULL)
    RETURNING id::VARCHAR
  `, { name: draft.nameEn, category: profile.category, phase: profile.phase, kind: profile.type });
  const exerciseId = String(exercise.getRows()[0][0]);
  const deName = draft.nameDe;
  const enSummary = draft.summaryEn;
  const deSummary = draft.summaryDe;
  await connection.run("INSERT INTO exercise_translations (exercise_id,locale,name,summary,instructions) VALUES ($id,'en',$name,$summary,$summary),($id,'de',$deName,$deSummary,$deSummary)", { id: exerciseId, name: draft.nameEn, summary: enSummary, deName, deSummary });
  await connection.run("INSERT INTO exercise_aliases VALUES ($id,'en',$name),($id,'de',$name)", { id: exerciseId, name: draft.nameEn });

  const details = [
    ["en", detailText("en")],
    ["de", detailText("de")],
  ] as const;
  for (const [locale, item] of details) {
    const parameters = {
      id: exerciseId, locale, purpose: item.purpose, setup: item.setup, startPosition: item.startPosition,
      finishReset: item.finishReset, breathingCue: item.breathingCue, tempoCue: item.tempoCue,
      safetyNotes: item.safetyNotes, qualityCriteria: item.qualityCriteria,
      beginnerPrescription: item.beginnerPrescription, standardPrescription: item.standardPrescription,
      advancedPrescription: item.advancedPrescription, workRestGuidance: item.workRestGuidance,
      level1: item.level1, level2: item.level2, level3: item.level3, childYouthVariant: item.childYouthVariant,
      prerequisites: item.prerequisites, fallbackExercise: item.fallbackExercise, difficulty: item.difficulty,
      supervision: item.supervision, spaceRequirement: item.spaceRequirement, setupSeconds: item.setupSeconds,
      transitionSeconds: item.transitionSeconds, stationCapacity: item.stationCapacity,
    };
    await connection.run(`INSERT INTO exercise_details (exercise_id,locale,purpose,setup,start_position,finish_reset,breathing_cue,tempo_cue,safety_notes,quality_criteria,beginner_prescription,standard_prescription,advanced_prescription,work_rest_guidance,level_1,level_2,level_3,child_youth_variant,prerequisites,fallback_exercise,difficulty,supervision,space_requirement,setup_seconds,transition_seconds,station_capacity) VALUES ($id,$locale,$purpose,$setup,$startPosition,$finishReset,$breathingCue,$tempoCue,$safetyNotes,$qualityCriteria,$beginnerPrescription,$standardPrescription,$advancedPrescription,$workRestGuidance,$level1,$level2,$level3,$childYouthVariant,$prerequisites,$fallbackExercise,$difficulty,$supervision,$spaceRequirement,$setupSeconds,$transitionSeconds,$stationCapacity)`, parameters);
  }
  for (const locale of ["en", "de"] as const) {
    const steps = locale === "en" ? draft.executionStepsEn : draft.executionStepsDe;
    for (const [index, instruction] of steps.entries()) await connection.run("INSERT INTO exercise_execution_steps VALUES ($id,$locale,$order,$instruction)", { id: exerciseId, locale, order: index + 1, instruction });
    const cues = [
      locale === "de" ? "Ruhig und kontrolliert bewegen." : "Move calmly and under control.",
      locale === "de" ? "Gleichmäßig weiteratmen." : "Keep breathing.",
    ];
    for (const [index, cue] of cues.entries()) await connection.run("INSERT INTO exercise_coaching_cues VALUES ($id,$locale,$order,$cue)", { id: exerciseId, locale, order: index + 1, cue });
    await connection.run("INSERT INTO exercise_common_mistakes VALUES ($id,$locale,1,$mistake,$correction)", { id: exerciseId, locale, mistake: locale === "de" ? "Zu schnell oder mit Schwung bewegen." : "Moving too quickly or using momentum.", correction: locale === "de" ? "Tempo reduzieren und Bewegungsweg kontrollieren." : "Slow down and control the range of motion." });
  }

  await connection.run("INSERT INTO exercise_training_phases VALUES ($id,$phase)", { id: exerciseId, phase: profile.phase });
  for (const goal of profile.goals) {
    await connection.run("INSERT INTO exercise_training_goals VALUES ($id,$goal)", { id: exerciseId, goal });
  }
  for (const pattern of profile.patterns) {
    await connection.run("INSERT INTO exercise_movement_patterns VALUES ($id,$pattern)", { id: exerciseId, pattern });
  }
  const regions = [profile.primary, ...profile.secondary, ...(profile.primary ? [] : draft.bodyRegionIds)].filter(Boolean);
  await connection.run(`
    INSERT INTO exercise_body_regions
    SELECT $id, id, IF(row_number() OVER (ORDER BY list_position(string_split($regions, ','),id))=1,'primary','secondary')
    FROM body_regions WHERE list_contains(string_split($regions, ','),id)
  `, { id: exerciseId, regions: regions.join(",") });
  for (const equipmentName of draft.equipmentSeedKeys) {
    const key = importedEquipmentCatalogSeedKey(equipmentName);
    if (!key) continue;
    await connection.run("INSERT OR IGNORE INTO equipment (seed_key,name_de,name_en) VALUES ($key,$de,$en)", { key, de: equipmentName, en: equipmentName });
    const equipment = await connection.runAndReadAll("SELECT id::VARCHAR FROM equipment WHERE seed_key=$key", { key });
    if (equipment.getRows()[0]?.[0]) await connection.run("INSERT OR IGNORE INTO exercise_equipment VALUES ($id,$equipment,1)", { id: exerciseId, equipment: String(equipment.getRows()[0][0]) });
  }
  await connection.run("INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,license_label,notes) VALUES ($id,$provider,$title,$sourceUrl,'dataset',$license,$notes)", { id: exerciseId, provider: draft.sourceMetadata.provider, title: draft.sourceMetadata.title, sourceUrl, license: draft.mediaReference.licenseLabel, notes: `source_record_id=${draft.sourceRecordId}; content_mode=${draft.mediaReference.licenseLabel ? "licensed_copy" : "reference_only"}; media_usage=${draft.mediaReference.usage}; image=${draft.mediaReference.image ?? ""}; gif=${draft.mediaReference.gif ?? ""}; video=${draft.mediaReference.video ?? ""}` });
  await ensureExternalMedia(connection, exerciseId, draft);
  for (const locale of ["de", "en"] as const) await connection.run(`INSERT OR REPLACE INTO search_documents_${locale} (document_id,entity_type,entity_id,title,aliases,summary,tags,body_regions,equipment,instructions) VALUES ($documentId,'exercise',$id,$title,$title,$summary,'external-import',$regions,$equipment,$instructions)`, { documentId: `exercise:${exerciseId}`, id: exerciseId, title: locale === "de" ? deName : draft.nameEn, summary: locale === "de" ? deSummary : enSummary, regions: regions.join(" "), equipment: draft.equipmentSeedKeys.join(" "), instructions: (locale === "de" ? draft.executionStepsDe : draft.executionStepsEn).join(" ") });
  await connection.run("UPDATE search_index_state SET status='dirty',last_error=NULL WHERE locale IN ('de','en')");
  return "imported";
}

export async function importHasaneyldrmExercises(input: unknown, limit?: number, skipReady = false): Promise<HasaneyldrmImportResult> {
  if (!skipReady) await ensureDatabaseReady();
  const records = adaptHasaneyldrmExercises(input).slice(0, limit ?? Number.POSITIVE_INFINITY);
  const rawRecords = Array.isArray(input) ? input.slice(0, limit ?? Number.POSITIVE_INFINITY).map((value) => hasaneyldrmExerciseSchema.parse(value)) : [];
  const result: { imported: number; skipped: number; sourceIds: string[] } = { imported: 0, skipped: 0, sourceIds: [] };
  const chunkSize = 25;
  for (let offset = 0; offset < records.length; offset += chunkSize) {
    const draftChunk = records.slice(offset, offset + chunkSize);
    const rawChunk = rawRecords.slice(offset, offset + chunkSize);
    const chunkResult = await withDuckDbConnection(async (connection) => {
      await connection.run("BEGIN TRANSACTION");
      try {
        let imported = 0; let skipped = 0; const sourceIds: string[] = [];
        for (const [index, draft] of draftChunk.entries()) {
          const persisted = await persistDraft(connection, rawChunk[index], draft);
          if (persisted === "imported") imported += 1; else skipped += 1;
          sourceIds.push(draft.sourceRecordId);
        }
        await connection.run("COMMIT");
        return { imported, skipped, sourceIds };
      } catch (error) { await connection.run("ROLLBACK"); throw error; }
    });
    result.imported += chunkResult.imported;
    result.skipped += chunkResult.skipped;
    result.sourceIds.push(...chunkResult.sourceIds);
  }
  return result;
}

/** Imports the checked-in metadata catalogue after migrations on a fresh DB. */
export async function seedBundledHasaneyldrmExercises(): Promise<HasaneyldrmImportResult | null> {
  if (process.env.OCRCRAFT_AUTO_IMPORT_EXTERNAL_EXERCISES === "false") return null;
  const seedLockPath = `${getDuckDbPath()}.hasaneyldrm-seed.lock`;
  let lock: Awaited<ReturnType<typeof open>> | undefined;
  try {
    lock = await open(seedLockPath, "wx");
    await lock.writeFile(JSON.stringify({ pid: process.pid, startedAt: Date.now() }), "utf8");
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "EEXIST") {
      try {
        const metadata = JSON.parse(await readFile(seedLockPath, "utf8")) as { pid?: number };
        if (metadata.pid && metadata.pid !== process.pid) {
          process.kill(metadata.pid, 0);
          return null;
        }
      } catch {
        await unlink(seedLockPath).catch(() => undefined);
        return seedBundledHasaneyldrmExercises();
      }
      return null;
    }
    throw error;
  }
  try {
    const file = await readFile(path.join(process.cwd(), "data", "hasaneyldrm-exercises.json"), "utf8");
    const records: unknown = JSON.parse(file);
    const drafts = adaptHasaneyldrmExercises(records);
    const knownSources = await withDuckDbConnection(async (connection) => {
      const result = await connection.runAndReadAll("SELECT DISTINCT source_url FROM exercise_source_references WHERE source_url IS NOT NULL");
      return new Set(result.getRows().map(([url]) => String(url)));
    });
    // Automatic boot only fills missing records. Explicit imports still run
    // the full enrichment/media reconciliation path for existing sources.
    const missing = Array.isArray(records) ? records.filter((_, index) => !knownSources.has(drafts[index].sourceReference)) : [];
    if (!missing.length) return { imported: 0, skipped: drafts.length, sourceIds: drafts.map((draft) => draft.sourceRecordId) };
    const result = await importHasaneyldrmExercises(missing, undefined, true);
    return { ...result, skipped: result.skipped + drafts.length - missing.length, sourceIds: drafts.map((draft) => draft.sourceRecordId) };
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return null;
    throw error;
  } finally {
    await lock.close();
    await unlink(seedLockPath).catch(() => undefined);
  }
}
