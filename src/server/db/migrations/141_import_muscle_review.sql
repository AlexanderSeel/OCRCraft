BEGIN TRANSACTION;

-- Match the original bilingual movement and classifications, never trainer edits.
CREATE TEMP TABLE muscle_corrections AS
SELECT e.id, m.new_primary, m.new_secondary FROM (VALUES
  ('seated leg raise','99ff57fd8e74932bf43ef665470e9d09eb95bd3d3e87373a22940a147ea25561','hip-flexors','core, quadriceps','quadriceps','core, hip-flexors'),
  ('pull up (neutral grip)','74e1ab36fe8f2870bf9cc60f1335054b7ea6b8e78ee38c393a58b32ebb252f89','lats','biceps, forearms-grip','lats','biceps, core, forearms-grip, upper-back'),
  ('wide grip pull-up','8182976d8acf23b6963bb37258ede2e7883f231005b2530f93416707653df603','lats','forearms-grip, upper-back','lats','biceps, core, forearms-grip, upper-back')
) m(canonical, step_hash, old_primary, old_secondary, new_primary, new_secondary)
JOIN exercises e ON e.canonical_name=m.canonical AND e.seed_key IS NULL AND NOT e.archived
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND (SELECT sha256(string_agg(s.locale||s.step_order::VARCHAR||s.instruction,'' ORDER BY s.locale,s.step_order))
       FROM exercise_execution_steps s WHERE s.exercise_id=e.id)=m.step_hash
  AND (SELECT string_agg(body_region_id,', ' ORDER BY body_region_id) FROM exercise_body_regions
       WHERE exercise_id=e.id AND emphasis='primary')=m.old_primary
  AND (SELECT string_agg(body_region_id,', ' ORDER BY body_region_id) FROM exercise_body_regions
       WHERE exercise_id=e.id AND emphasis='secondary')=m.old_secondary;

UPDATE exercise_body_regions AS b SET emphasis=IF(b.body_region_id=c.new_primary,'primary','secondary')
FROM muscle_corrections c WHERE b.exercise_id=c.id AND b.emphasis IN ('primary','secondary');
INSERT OR IGNORE INTO exercise_body_regions (exercise_id,body_region_id,emphasis)
SELECT id,unnest(string_split(new_secondary,', ')),'secondary' FROM muscle_corrections;
UPDATE search_index_state SET status='dirty',last_error=NULL WHERE EXISTS (SELECT 1 FROM muscle_corrections);
DROP TABLE muscle_corrections;
INSERT INTO schema_migrations(version,name) VALUES (141,'import_muscle_review');
COMMIT;
