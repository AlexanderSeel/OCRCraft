BEGIN TRANSACTION;

-- AI-assisted vector sequences and route diagrams from scripts/station-diagrams.mjs.
-- Retain all existing work and review decisions. Source-linked imports are optional.
INSERT INTO exercise_media_assets (
  exercise_id,media_type,source_type,provider,model,style_profile,generation_prompt,
  generated_at,review_status,generation_status,storage_provider,storage_key,storage_uri,
  content_type,width,height,sha256,illustration_format,license_label,source_reference,
  usage_note,rights_status,biomechanics_review,text_match_review,is_primary
)
SELECT e.id,'image','ai_generated','OCRCraft','SVG v1','station-diagram',
  'Vector coaching diagram based on the steps for '||e.canonical_name,
  current_timestamp,'pending','generated','filesystem',m.file_name,'/generated/exercises/'||m.file_name,
  'image/png',1200,640,m.digest,'exercise_sequence','OCRCraft','scripts/station-diagrams.mjs#'||m.seed_key,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false
FROM (SELECT *, 'named/stations/'||seed_key||'-v1.png' AS file_name FROM (VALUES
  ('circuit-heel','6c889123939f91cda35fd0b668e3568a901d548a6e35416ec7fdabd4904c2242',NULL,NULL),
  ('circuit-jack','547af87eba331419e7fcc55d09bd119d8cc87fb4fbc704ffa568817cbe9ef6a1',NULL,NULL),
  ('circuit-lunge','5c4e7f09c37b6382ea12e3dd16d12be54153a9c8cd27121d327e7878394fd006',NULL,NULL),
  ('circuit-press','e6d4be77319220da9b73691e305d2a2458aa12c4e68a09a9d44f8fe239cf8ca1',NULL,NULL),
  ('club-sheet-chase','997d43de8a915f681e65cbc63be4906e9961de07bff684e165355a39f6f64e6e',NULL,NULL),
  ('club-sheet-flip','8c3387ae19223498da5648846b29d19a08a92939adad081c8aefcf2246b65477',NULL,NULL),
  ('club-sheet-mobile','0ab2c400a509d1e73286bde2e90d1093dfc3d3c59d79160a05e3367b379b3a2c',NULL,NULL),
  ('import-bear-crawl','6520195f01b3ace180a030f0353f1ab9311f6996369aab4e187f31f4f98218d2','alternating bear crawl','https://oss.exercisedb.dev/docs#gTGciXz'),
  ('import-dead-bug','61129f69531de22f67f944293bd930a8decc79baf2cc3e46a8aceb1055b7e8ea','dead bug','https://github.com/hasaneyldrm/exercises-dataset#0276'),
  ('import-rope','0de07ba296db546e619321b421e20e9333ef1833ed2e5ef89b578f494fe5b642','jump rope','https://github.com/hasaneyldrm/exercises-dataset#2612'),
  ('import-skater','b60e1ec93af434538913f6f9f640f656b5b8b4a8def43c06c3bcdee6dd198314','skater hops','https://github.com/hasaneyldrm/exercises-dataset#3361'),
  ('mixed6-bend','2fe4d76e55a45524a2a529dcfec1f58a567c03ab20918afabfd5bd2c67536356',NULL,NULL),
  ('mixed6-echo','93372caca886cb27149d65974a1a8efb35cd0e2df10b4a716a801976fdbfebd8',NULL,NULL),
  ('mixed6-hinge','0b7ee98509cb4897d9b44430cf83a2fcf69ae9b720aa861bc05a2d4eba27b0e7',NULL,NULL),
  ('mixed6-island','4dbdcd0cfa3c708d2b3e723698cdf132e4a70b8acdf4ea968108b1f548badc7f',NULL,NULL),
  ('mixed6-lift','0326be9700a946773ec10084c7e2b6798ff8713b523b8ab9a94180780153c01a',NULL,NULL),
  ('mixed6-march','50ae3ebd55eb1f4b9140c9cc70d2bbc3d9a1ebe6993a54536ec0cc30a01e2a38',NULL,NULL),
  ('mixed6-post','f9d34828436c721a5c4fc392382a38ac69ac9abe20546a9d1722d8876c7d6f4a',NULL,NULL),
  ('mixed6-ridge','13ea5e6e716f71a925863102ec3275ad7c203394c907e62f9d206244561ac527',NULL,NULL),
  ('mixed6-river','13ad835734b6a09aa2c387a7ce391eb18ee22c81c15db28bddbc4a3e81e8901b',NULL,NULL),
  ('mixed6-star','e84d3ebdad295b1bb8ca9e498d0c2975d7762aeec8bdef1aa74d27baca64c594',NULL,NULL),
  ('mixed6-traffic','e668d0cc25c4000bdcf04f2b44d01fd1b23e2cf5e0147f8163b1e0484f2f2e62',NULL,NULL),
  ('mixed6-wave','d1b611041789939bde6ac224ae6b72537461883f78b132a27b642264c1620e02',NULL,NULL)
) v(seed_key,digest,import_name,source_url)) m
JOIN exercises e ON (e.seed_key=m.seed_key AND m.import_name IS NULL)
  OR (e.seed_key IS NULL AND e.canonical_name=m.import_name)
WHERE (m.source_url IS NULL OR EXISTS (SELECT 1 FROM exercise_source_references r
  WHERE r.exercise_id=e.id AND r.source_url=m.source_url)) AND NOT e.archived AND NOT EXISTS (
  SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND
    (a.storage_key=m.file_name OR (a.generation_status='generated' AND a.media_type IN ('image','illustration') AND a.review_status<>'rejected'))
);
INSERT INTO schema_migrations(version,name) VALUES (97,'station_diagrams');
COMMIT;
