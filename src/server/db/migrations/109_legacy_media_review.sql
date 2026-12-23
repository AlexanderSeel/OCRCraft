-- Local visual inspection of legacy images against the seated, loaded and wall variants.
-- Preserve files, checksums and any individual review or correction made by a trainer.
BEGIN TRANSACTION;

UPDATE exercise_media_assets m SET
  review_status='pending', is_primary=false, text_match_review='needs_changes', review_notes=v.note
FROM (VALUES
  ('979275ec-6996-4ffa-aa95-75e59f637f41','named/979275ec-6996-4ffa-aa95-75e59f637f41/65-wall-sit.png','51072e8da0e178913fa835b188e9dbf1af02fab3e62ede4420693e4ab332a6a0','pending','Die Person sitzt auf einer Bank. Für den Wandsitz fehlen Wandkontakt und wechselseitiges Knieheben.'),
  ('5aaa8302-a8e1-4f19-998c-7e7bfbd5a4f0','named/5aaa8302-a8e1-4f19-998c-7e7bfbd5a4f0/04-resistance-band-chest-press.png','0fa38f4e8ca0a53d56e5816eb4de8552e75259547945527cc8d636690186cbe9','approved','Das Bild zeigt eine stehende Person mit Band unter den Füßen. Die Anleitung beschreibt Brustdrücken im Sitzen. Sitz und Bandverlauf prüfen.'),
  ('7bfa6743-4407-4957-a121-2d30fe29d07a','named/7bfa6743-4407-4957-a121-2d30fe29d07a/11-resistance-band-overhead-press.png','3a461d75f558e957ab933abf882069277f95677d0ad847de20203307e539e135','approved','Beide Füße stehen auf dem Band, die Person steht. Die Anleitung beschreibt Schulterdrücken im Sitzen.'),
  ('219caf49-6101-4445-86fa-e91498d5c820','named/219caf49-6101-4445-86fa-e91498d5c820/63-lateral-lunges.png','bdef568053f2c7c5a61cc6a5deb3ced9526ccf379358af4f0c131f307307b18a','pending','Das Bild zeigt einen seitlichen Ausfallschritt ohne Last. Die Anleitung nennt eine Langhantel, die Geräteliste einen Sandsack.'),
  ('f78dea7e-040a-46f5-a496-fb92d5cf3874','named/f78dea7e-040a-46f5-a496-fb92d5cf3874/03-sandbag-romanian-deadlift.png','b63373e0baaefebc8c71364062de25a5f1fefe4e37f56ca3c157ff273df3f9fb','approved','Im Bild ist ein Sandsack. Die Anleitung nennt zwei Kurzhanteln, die Geräteliste eine Kettlebell.'),
  ('0e0075a3-de48-412a-8b65-ac521b6b8849','named/0e0075a3-de48-412a-8b65-ac521b6b8849/80-overhead-carry.png','0ade6c1856738d315d0f09665cd730939248c2e5e4332a4ae772c98960b90cf6','pending','Im Bild sind beide Hände an einer Stange. Die Anleitung beschreibt einarmiges Überkopftragen mit Kurzhantel.'),
  ('6044f6f6-abd3-4a38-a279-ed248d844255','named/6044f6f6-abd3-4a38-a279-ed248d844255/66-tricep-dips.png','2cca9e2c68e52ed0cf96731e1aa180e2afcbf9d28df98bdba2435b848756b1a7','pending','Das Bild zeigt gebeugte Knie und keine Zusatzlast. Die Anleitung beschreibt gestreckte Beine. Titel und Geräteliste nennen eine Last, die in den Schritten fehlt.')
) v(exercise_id,file_name,digest,status_before,note)
JOIN exercises e ON e.id::VARCHAR=v.exercise_id AND NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
WHERE m.exercise_id=e.id AND m.storage_key=v.file_name AND m.sha256=v.digest
  AND m.source_type='club_created' AND m.review_status=v.status_before
  AND m.text_match_review='unreviewed' AND m.biomechanics_review='unreviewed'
  AND m.reviewed_at IS NULL AND m.reviewed_by IS NULL AND coalesce(m.review_notes,'')=''
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id IN (m.id::VARCHAR,e.id::VARCHAR));

-- The kipping muscle-up has an unreviewed picture. Its previous beginner default is misleading.
CREATE TEMP TABLE technique_review AS
SELECT e.id,e.canonical_name FROM (VALUES
  ('kipping muscle up with triple','9ba004ea9c98faf4735382a9f6c8ea85d5587b9eaade192866ce53fd30af001f')
) v(original,fingerprint) JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::varchar AND a.entity_type='exercise')
 AND e.difficulty='beginner' AND e.risk_level='low' AND e.supervision='normal'
 AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.review_status='approved');
UPDATE exercises SET risk_level='high',difficulty='advanced',
 coordination_complexity='complex',progression_required=true,supervision='direct',
 impact_level=IF(regexp_matches(canonical_name,'jump|plyo|drop push'),'high',impact_level)
WHERE id IN (SELECT id FROM technique_review);
UPDATE exercise_details SET difficulty='advanced',supervision='direct',
 child_youth_variant=CASE WHEN locale='de' THEN 'Keine Altersfreigabe. Voraussetzungen, Aufsicht und Aufbau zuerst fachlich prüfen.'
 ELSE 'No age clearance. Review prerequisites, supervision and setup first.' END
WHERE exercise_id IN (SELECT id FROM technique_review)
 AND child_youth_variant IN ('Erst nach Prüfung von Alter, Können und Aufsicht durch die Trainingsleitung einsetzen.',
 'Use only after the coach has checked age, ability and supervision.');
DROP TABLE technique_review;

UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (109,'legacy_media_review');
COMMIT;
