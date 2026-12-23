BEGIN TRANSACTION;

-- Do not infer permission from the legacy importer's default audience flags.
-- Preserve local classification changes, explicit age limits and trainer reviews.
CREATE TEMP TABLE raw_imports AS
SELECT e.id,e.canonical_name
FROM exercises e
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
WHERE e.seed_key IS NULL AND e.min_age IS NULL AND NOT e.archived
  AND e.outdoor_suitable IS FALSE AND EXISTS (SELECT 1 FROM exercise_tags g WHERE g.exercise_id=e.id AND g.tag_id='fitnessstudio')
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs j WHERE j.exercise_id=e.id AND j.status NOT IN ('succeeded','failed'))
  AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Bewegungsumfang oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR);

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('deep smith machine reverse decline close grip bench press','5d22623261ded494f430bc2883d90b2f5a01eb116591c2ac906e7f9214014ad4','Gu2ENkm','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('single smith shoulder press','8647723176c79ee19ed8d8901cb3600f1465de05c51fd501df8d7e962ca7f97a','VRBGPHB','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith back shrug','13e95f62c54772510e39db1efd54f8d34f18ede8f3b165d813921f75dd6f3ba2','0746','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith behind neck press','db1cca07b4885fd1f578d12ed9e650784bec4e92fa7fdf306aca902f442c89e9','0747','external-smith-machine',NULL,'approved','resistance-band','high'),
  ('smith bent knee good morning','c1d3eb817de09fac535bb353348b50e9a8748efe1da94d62f665a37e52516202','0749','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith bent over row','6cdbacd23521e932e016b70640e4e605abaccc1e7721cbdbef9b078b3989dd86','1359','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith bent over row with declined','e2c4ae8cf8b97409aea74d90f6249c3411442ab331c00584199018a3b1498525','5lE7XRz','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith chair squat','ecb93e70a8a090dc473a1672beb06e466be179ced2a4b796fb97df3fe72a7b09','0750','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith close-grip bench press','497a038d90177f777b7fb9ceb13a8309b454adb08d39058dcc2715b1d2480025','0751','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith deadlift','632ba4982e86149e304a7e8981e5ed06da55c8f2335b841b8831ce2520d64426','0752','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith decline bench press','b9d7578ef3bebb53775857b3c7ca4818ff7e73a93ffac91ce7c7ecd7b3ff6445','0748','external-decline-bench,external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith front squat (clean grip)','49cc525ba18c8d82c34d010d67fd73797d8ad28f1f3e292b38e6c67967eb7b3f','1433','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith full squat','55fe154d6d251c62a0c967dc6b9f62172f369ee80a27c090bf8a415b0a6dc9ad','3281','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith hack squat','53416807f9c881ef15130b4abc85482c9d66c8fd601c1f1f5726276448970cc3','0755','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith hip raise','9f1eca484df93312c9dc3986bfab77f741e6c4726bdb69d72232baba734dd6a0','0756','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith incline reverse-grip press','9e361582613209f2d71647c7e6e6a88e6c382bdb04ba274d43335c6f8c33bebe','0758','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith incline shoulder raises','42f0a4262eedc6d66c6687906ab2ad57e4b98dd0739974bc1a28ba8bdcf698e1','0759','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith leg press','17fd9c5c256af92070d5088577e57bb23166220d39ac37f458c70f323c27173d','0760','external-smith-machine',NULL,'approved','resistance-band','high'),
  ('smith low bar squat','a31199c6fe7223aa386d437306c73757a40808f97c331a28a106cfdb0f5e1eb6','1434','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith machine bicep curl','53ee353f2046ff7eaf4e745a31281e074a077241ce2fde3c25a38883eb733938','1683','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith machine decline close grip bench press','455fb676405f8c14d574bc142bad641f4d2d606180e412de8a16a0917f3f2cdb','1625','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith machine incline tricep extension','cb9ae7dc2cb948e12d9d5f8f8231c4fc7adc8427bc3aa8dc49a97e874d58897f','1752','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith machine incline tricep extension - straight variation','d427f30c1f70c26ad157073f3f84bd7398a7ba143437ce35d51dcdadbb41ac7e','7WcQgkm','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith narrow row','f64d89935eca55827e39e68c0a7fab619e60dd242cc9af7d2db98d487919abb2','0761','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith one arm row','30edf3ee34a0ffa0a8e58e35ce0fca4f679fbed2dd78355fc9675c7629b9a8e0','1360','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith one leg floor calf raise','e4d513c8d6df61a7d2eba28dc06d4e92524569016ce89be6c47430012d66a2cb','1393','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith rear delt row','56ad0cc738bfcfc9420f190115f80fa35b5b5c64750550b061081b0719f7007a','0762','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith reverse calf raises','77d4af054d7a371fa8fedc5a52bdc50e061996390d537a7966bac4a7825670aa','1394','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith reverse grip bent over row','1a5c2ec29b8a8711704512a8611778f02c973d15efd5690d763788e01a9acf5f','1361','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith seated one leg calf raise','27d381d82d5a2de00dcc6d463c13b9286384f422f7b2e168f71b1eb35daf947c','0S75mYG','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith seated shoulder press','11be4c6e89362a9e4512a005d151de7919d8a65c55a85936d996d292c935c82d','0765','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith seated wrist curl','9122dbbf3549e7fd5c09ade38dfce031908aad570f52c34a5dd7ffd1e40bab05','1426','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith shrug','6ecb7e9c999b34a6b351a8fa16bc0704520abc6e11b4a49fd7625c6551291c17','0767','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith single leg split squat','f0c018bfe30d51e07bb70f17105c475da2bf3c508127ac95dfcdea0d112d9767','0768','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith sprint lunge','76b6c2ef056716624137bc7be237e19dd9dc499ec35beea69f683a8287fc7daa','0769','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith squat','69aa1d6ad9011b97f5f4ad8f50bf5b423c0726fcdde082b5caef27f4ec9e72d9','0770','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith standing back wrist curl','15492999cbf2399a6bff3546f3a7deb27b251917ad6db670201f5301f3f5d55d','0771','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith standing behind head military press','0e1fc3700c95b91fb63c66cd05b935833697ee420b50ad96b3dacdecc83190c0','0772','external-smith-machine',NULL,'approved','resistance-band','high'),
  ('smith standing leg calf raise','7034213567c62d91daaccfd38ee405e048949d9684aff4581b77446e1c767855','0773','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith standing military press','2f5213810cd7b76f1f060a8dfad04eac03dcce5d003f1fcfb3a8fdb27c5d7838','0774','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith sumo squat','3ad9ffe95ce00c422f2930e7d54c3d33a86dc558d45021b891e14283695f51bc','3142','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith toe raise','23f175f58f9c3c7bf9efe7bf0d195eb3297e2d351dc196682abd8d4fb056cd39','1396','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith upright row','b75c71c49385c5bef85d41d19c19a7f099ae34816931a30346c3371671662da4','0775','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('smith wide grip bench press','8f4c1f5d3594d0e46648232ed6c8b68c3a2f46633b60ff5095d1c4f4b6cc10f9','1308','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('targeted style smith close-grip bench press','52f3ed41caf8258d2fc2efbfa78b47f71b3d3e43df7210ecac2e0da50e9e28eb','C8Crfa4','external-smith-machine',NULL,'approved','resistance-band','low'),
  ('upright smith incline bench press','ab6954280fba5d8f60a8b97466cd2859630dc3b6acf570ca4077f95d2d35fb4e','0757','external-smith-machine',NULL,'approved','resistance-band','low')
) x(original,digest,source_id,gear,og,env_status,env_repl,original_risk) ON e.canonical_name=x.original
JOIN exercise_environment_reviews v ON e.id=v.exercise_id AND (v.reviewed_by IS NULL OR
  (v.review_status='approved' AND EXISTS (SELECT 1 FROM exercise_environment_reviews bulk
   WHERE bulk.reviewed_at=v.reviewed_at AND bulk.reviewed_by=v.reviewed_by AND bulk.reason=v.reason
   GROUP BY bulk.reviewed_at HAVING count(*)>=100)))
  AND v.review_status=x.env_status AND v.replacement_equipment=x.env_repl
  AND v.reason=IF(v.review_status='catalog','Kein studioexklusives Equipment erkannt.',
    'Studio-/Provider-Gerät auf portables Outdoor- oder Hallen-Equipment normalisiert.')
JOIN exercises prior ON e.id=prior.id AND prior.risk_level=x.original_risk
  AND prior.difficulty=IF(x.original_risk='high','advanced','beginner')
  AND prior.supervision=IF(x.original_risk='high','direct','normal')
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||coalesce(instructions,''),'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=x.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url=IF(length(x.source_id)=7,'https://oss.exercisedb.dev/docs#','https://github.com/hasaneyldrm/exercises-dataset#')||x.source_id)
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
    FROM exercise_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=e.id),'')=coalesce(x.gear,'')
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m WHERE m.exercise_id=e.id AND m.quantity_required IS DISTINCT FROM 1)
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
    FROM exercise_outdoor_variant_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=e.id),'')=coalesce(x.og,'')
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m WHERE m.exercise_id=e.id AND m.quantity_required IS DISTINCT FROM 1)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id
    AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected')
QUALIFY count(*) OVER (PARTITION BY x.original)=1;

-- A retained club card keeps all coaching, limits, equipment and reviews.
CREATE TEMP TABLE keepers AS
SELECT id,original FROM selected_imports;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('smith machine decline close grip bench press','deep smith machine reverse decline close grip bench press','Die beiden Texte senken den engen Griff auf der Negativbank zur Brust. Ein Untergriff fehlt in beiden Ausführungen. Der Tiefenzusatz rechtfertigt keinen weiteren Bewegungsumfang.'),
  ('smith bent over row','smith bent over row with declined','Gleicher Zug zur unteren Brust mit gleichem Obergriff. Kein Unterschied durch den Intensitätszusatz.'),
  ('smith close-grip bench press','targeted style smith close-grip bench press','Der Zusatz zur gezielten Bewegung ändert weder Griff noch Banklage oder Druckweg.'),
  ('smith machine incline tricep extension','smith machine incline tricep extension - straight variation','Beide Varianten verwenden dieselbe Schrägposition und denselben Ellenbogenweg. Der Zusatz zur geraden Bewegung enthält keine zusätzliche Technik.'),
  ('smith behind neck press','smith standing behind head military press','Beide Quellen beschreiben das Drücken im Stand hinter dem Kopf. Für die Übungsvariante wird vor dem Kopf geführt.'),
  ('smith shrug','smith back shrug','Beide Fassungen zeigen Schulterheben mit langen Armen im Obergriff vor dem Körper.'),
  ('upright smith incline bench press','smith incline reverse-grip press','Der Titel nennt Untergriff, beide Anleitungen beschreiben das gleiche Schrägbankdrücken im Obergriff.'),
  ('smith squat','smith chair squat','Trotz Stuhlangabe im Titel enthalten beide Sprachfassungen dieselbe freie Kniebeuge unter der geführten Stange ohne Sitzkontakt.'),
  ('smith squat','smith full squat','Bei gleicher Griff- und Fußstellung sehen beide Quellen eine kontrollierte Kniebeuge bis zur individuell sicheren Tiefe vor.'),
  ('smith squat','smith low bar squat','Die angekündigte tiefe Ablage kommt in den Anleitungen nicht vor. Beide legen die Stange oben auf dem Trapezmuskel ab.')
) v(keeper,copy_name,reason)
JOIN keepers l ON l.original=v.keeper
JOIN selected_imports r ON r.original=v.copy_name
WHERE l.id<>r.id
  AND EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=r.id AND s.source_type='dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=r.id AND s.source_type<>'dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t WHERE t.status<>'open'
    AND ((t.left_exercise_id=l.id AND t.right_exercise_id=r.id) OR (t.left_exercise_id=r.id AND t.right_exercise_id=l.id)))
  AND NOT EXISTS (SELECT 1 FROM exercise_progression_relations p WHERE r.id IN (p.exercise_id,p.related_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM training_station_cards p WHERE r.id IN (p.exercise_id,p.item_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM ai_exercise_drafts p WHERE r.id=p.approved_exercise_id)
  AND NOT EXISTS (SELECT 1 FROM user_exercise_favorites v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM training_items v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM club_youth_safety_profile_restrictions v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_seed_quality_reviews v WHERE v.exercise_id=r.id);


INSERT OR IGNORE INTO exercise_aliases
SELECT c.winner,t.locale,t.name FROM consolidation c JOIN exercise_translations t ON t.exercise_id=c.loser
UNION SELECT c.winner,a.locale,a.alias FROM consolidation c JOIN exercise_aliases a ON a.exercise_id=c.loser;
UPDATE exercise_source_references SET exercise_id=c.winner FROM consolidation c WHERE exercise_id=c.loser;
UPDATE exercises SET archived=true FROM consolidation c WHERE id=c.loser;
UPDATE exercise_duplicate_tasks SET status='merged',reasons=c.reason,resolution_decision='keep_one',resolved_at=current_timestamp
FROM consolidation c WHERE status='open' AND ((left_exercise_id=c.winner AND right_exercise_id=c.loser)
 OR (left_exercise_id=c.loser AND right_exercise_id=c.winner));
INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons,status,resolution_decision,resolved_at)
SELECT winner,loser,1,'same',c.reason,'merged','keep_one',current_timestamp
FROM consolidation c WHERE NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t
 WHERE (t.left_exercise_id=c.winner AND t.right_exercise_id=c.loser) OR (t.left_exercise_id=c.loser AND t.right_exercise_id=c.winner));
-- Carry forward distinct unresolved comparisons of the archived copies.
-- Map both endpoints, retaining at most one open comparison per pair.
CREATE TEMP TABLE pending_pairs AS
SELECT t.id,coalesce(l.winner,t.left_exercise_id) AS a,coalesce(r.winner,t.right_exercise_id) AS b,
       t.similarity_score,t.classification,t.reasons
FROM exercise_duplicate_tasks t
LEFT JOIN consolidation l ON t.left_exercise_id=l.loser
LEFT JOIN consolidation r ON t.right_exercise_id=r.loser
WHERE t.status='open' AND (l.winner IS NOT NULL OR r.winner IS NOT NULL);

INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons)
SELECT p.a,p.b,p.similarity_score,p.classification,p.reasons
FROM pending_pairs p JOIN exercises a ON a.id=p.a JOIN exercises b ON b.id=p.b
WHERE NOT a.archived AND NOT b.archived AND p.a<>p.b
 AND NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t WHERE
    (t.left_exercise_id=p.a AND t.right_exercise_id=p.b) OR
    (t.left_exercise_id=p.b AND t.right_exercise_id=p.a))
QUALIFY row_number() OVER (PARTITION BY least(p.a,p.b),greatest(p.a,p.b)
  ORDER BY starts_with(p.reasons,'Outdoor · ') DESC,p.similarity_score DESC,p.id)=1;

UPDATE exercise_duplicate_tasks SET status='ignored',resolution_decision='duplicate_comparison',resolved_at=current_timestamp
WHERE id IN (SELECT id FROM pending_pairs);
DROP TABLE pending_pairs;
DELETE FROM raw_imports WHERE id IN (SELECT loser FROM consolidation);
DROP TABLE consolidation;

-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk<>'low','direct','increased') AS supervision,
  CASE p.risk WHEN 'high' THEN 'advanced' WHEN 'medium' THEN 'intermediate' ELSE 'beginner' END AS difficulty,
  IF(p.laterality='locomotion' OR p.risk<>'low','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('support','1394','smith reverse calf raises','77d4af054d7a371fa8fedc5a52bdc50e061996390d537a7966bac4a7825670aa',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('floor','1393','smith one leg floor calf raise','e4d513c8d6df61a7d2eba28dc06d4e92524569016ce89be6c47430012d66a2cb',18,'main','strength','strength','strength','push,balance','calves,ankles-feet,core','unilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('seatcalf','0S75mYG','smith seated one leg calf raise','27d381d82d5a2de00dcc6d463c13b9286384f422f7b2e168f71b1eb35daf947c',18,'main','strength','strength','strength','push','calves,ankles-feet','unilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('calf','0773','smith standing leg calf raise','7034213567c62d91daaccfd38ee405e048949d9684aff4581b77446e1c767855',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('raised','1396','smith toe raise','23f175f58f9c3c7bf9efe7bf0d195eb3297e2d351dc196682abd8d4fb056cd39',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('split','0768','smith single leg split squat','f0c018bfe30d51e07bb70f17105c475da2bf3c508127ac95dfcdea0d112d9767',18,'main','strength','strength','strength','lunge,balance','quadriceps,glutes,hamstrings,core','unilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('step','0769','smith sprint lunge','76b6c2ef056716624137bc7be237e19dd9dc499ec35beea69f683a8287fc7daa',18,'main','strength','strength','strength','lunge,balance','glutes,quadriceps,calves,core','alternating','sagittal',1,'external-smith-machine','low','high','low'),
  ('squat','0770','smith squat','69aa1d6ad9011b97f5f4ad8f50bf5b423c0726fcdde082b5caef27f4ec9e72d9',18,'main','strength','strength','strength','squat,brace','quadriceps,glutes,hamstrings,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('front','1433','smith front squat (clean grip)','49cc525ba18c8d82c34d010d67fd73797d8ad28f1f3e292b38e6c67967eb7b3f',18,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core,upper-back','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('hack','0755','smith hack squat','53416807f9c881ef15130b4abc85482c9d66c8fd601c1f1f5726276448970cc3',18,'main','strength','strength','strength','squat','quadriceps,glutes,hamstrings','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('sumo','3142','smith sumo squat','3ad9ffe95ce00c422f2930e7d54c3d33a86dc558d45021b891e14283695f51bc',18,'main','strength','strength','strength','squat','glutes,quadriceps,adductors','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('hinge','0749','smith bent knee good morning','c1d3eb817de09fac535bb353348b50e9a8748efe1da94d62f665a37e52516202',18,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,lower-back,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('lift','0752','smith deadlift','632ba4982e86149e304a7e8981e5ed06da55c8f2335b841b8831ce2520d64426',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,quadriceps,forearms-grip','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('hip','0756','smith hip raise','9f1eca484df93312c9dc3986bfab77f741e6c4726bdb69d72232baba734dd6a0',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('plate','0760','smith leg press','17fd9c5c256af92070d5088577e57bb23166220d39ac37f458c70f323c27173d',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','bilateral','sagittal',1,'external-smith-machine','low','high','high'),
  ('shrug','0767','smith shrug','6ecb7e9c999b34a6b351a8fa16bc0704520abc6e11b4a49fd7625c6551291c17',18,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('row','1359','smith bent over row','6cdbacd23521e932e016b70640e4e605abaccc1e7721cbdbef9b078b3989dd86',18,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('under','1361','smith reverse grip bent over row','1a5c2ec29b8a8711704512a8611778f02c973d15efd5690d763788e01a9acf5f',18,'main','strength','strength','strength','pull,hinge','lats,biceps,upper-back,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('tight','0761','smith narrow row','f64d89935eca55827e39e68c0a7fab619e60dd242cc9af7d2db98d487919abb2',18,'main','strength','strength','strength','pull,hinge','lats,upper-back,biceps,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('rear','0762','smith rear delt row','56ad0cc738bfcfc9420f190115f80fa35b5b5c64750550b061081b0719f7007a',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,core','bilateral','transverse',1,'external-smith-machine','low','high','low'),
  ('one','1360','smith one arm row','30edf3ee34a0ffa0a8e58e35ce0fca4f679fbed2dd78355fc9675c7629b9a8e0',18,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core','unilateral','sagittal',1,'external-smith-machine,external-dumbbell','low','high','low'),
  ('angled','0759','smith incline shoulder raises','42f0a4262eedc6d66c6687906ab2ad57e4b98dd0739974bc1a28ba8bdcf698e1',18,'main','strength','strength','strength','pull','shoulders,traps,upper-back','bilateral','frontal',1,'external-smith-machine','low','high','low'),
  ('upright','0775','smith upright row','b75c71c49385c5bef85d41d19c19a7f099ae34816931a30346c3371671662da4',18,'main','strength','strength','strength','pull','shoulders,traps,biceps','bilateral','frontal',1,'external-smith-machine','low','high','low'),
  ('curl','1683','smith machine bicep curl','53ee353f2046ff7eaf4e745a31281e074a077241ce2fde3c25a38883eb733938',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('wrist','1426','smith seated wrist curl','9122dbbf3549e7fd5c09ade38dfce031908aad570f52c34a5dd7ffd1e40bab05',18,'main','strength','strength','strength','pull','forearms-grip','bilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('over','0771','smith standing back wrist curl','15492999cbf2399a6bff3546f3a7deb27b251917ad6db670201f5301f3f5d55d',18,'main','strength','strength','strength','pull','forearms-grip','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('bench','0751','smith close-grip bench press','497a038d90177f777b7fb9ceb13a8309b454adb08d39058dcc2715b1d2480025',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('wide','1308','smith wide grip bench press','8f4c1f5d3594d0e46648232ed6c8b68c3a2f46633b60ff5095d1c4f4b6cc10f9',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-smith-machine,flat-bench','low','high','low'),
  ('decline','0748','smith decline bench press','b9d7578ef3bebb53775857b3c7ca4818ff7e73a93ffac91ce7c7ecd7b3ff6445',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-smith-machine,external-decline-bench','low','high','low'),
  ('declinetight','1625','smith machine decline close grip bench press','455fb676405f8c14d574bc142bad641f4d2d606180e412de8a16a0917f3f2cdb',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-smith-machine,external-decline-bench','low','high','low'),
  ('incline','0757','upright smith incline bench press','ab6954280fba5d8f60a8b97466cd2859630dc3b6acf570ca4077f95d2d35fb4e',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-smith-machine,external-incline-bench','low','high','low'),
  ('triceps','1752','smith machine incline tricep extension','cb9ae7dc2cb948e12d9d5f8f8231c4fc7adc8427bc3aa8dc49a97e874d58897f',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-smith-machine,external-incline-bench','low','high','low'),
  ('seated','VRBGPHB','single smith shoulder press','8647723176c79ee19ed8d8901cb3600f1465de05c51fd501df8d7e962ca7f97a',18,'main','strength','strength','strength','push','shoulders,triceps,upper-back','bilateral','sagittal',1,'external-smith-machine,external-incline-bench','low','high','low'),
  ('vertical','0765','smith seated shoulder press','11be4c6e89362a9e4512a005d151de7919d8a65c55a85936d996d292c935c82d',18,'main','strength','strength','strength','push','shoulders,triceps,upper-back','bilateral','sagittal',1,'external-smith-machine,external-incline-bench','low','high','low'),
  ('stand','0774','smith standing military press','2f5213810cd7b76f1f060a8dfad04eac03dcce5d003f1fcfb3a8fdb27c5d7838',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-smith-machine','low','high','low'),
  ('reach','0747','smith behind neck press','db1cca07b4885fd1f578d12ed9e650784bec4e92fa7fdf306aca902f442c89e9',18,'main','skill','balance-agility','balance,coordination','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-smith-machine,hand-towel','low','high','high')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN selected_imports e ON p.original=e.original AND p.digest=e.digest AND p.source_id=e.source_id
WHERE NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(age>=18,IF(locale='de','Nur für Erwachsene. ','Adults only. '),'')||
  IF(locale='de','Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(risk='high',IF(locale='de','Nur Einzelversuche mit voller Erholung und direkter Aufsicht.','Single attempts with full recovery and direct supervision only.'),
    IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.')) AS rest
FROM import_proposals p JOIN (VALUES
  ('support','de','Wadenheben mit festem Stützgriff an der Multipresse','Beide Fersen mit Griffunterstützung anheben','An der verriegelten Multipresse mit flachen Füßen vor den festen Stützgriffen stehen und diese mit beiden Händen fassen.','Die Fersen bei leicht gebeugten Knien gemeinsam vom Boden heben.','Mit gleichmäßigem Druck der Vorfüße langsam zum ganzen Fuß zurückkehren.','Die Stange bleibt verriegelt und unbelastet','Nur einzeln unter direkter Aufsicht nach Prüfung der festen Griffe üben und bei seitlichem Kippen abbrechen','Die Fersen nur wenig anheben','Oben kurz stabilisieren'),
  ('support','en','Calf raise using fixed Smith machine handles','Lift both heels with hand support','Stand flat-footed in front of the fixed support handles of a locked Smith machine and take both handles.','Lift both heels together from the floor with knees slightly bent.','Keep even pressure on the forefeet while returning slowly to the whole foot.','Keep the bar locked and unloaded','Practice individually under direct supervision after checking fixed handles and stop for sideways tilt','Lift the heels just a little','Steady briefly at the top'),
  ('floor','de','Einbeiniges Wadenheben am festen Rahmen der Multipresse','Die belastete Ferse bei stabiler Hüfte heben','Am festen Stützgriff der gesicherten Multipresse auf einem Fuß stehen und den anderen Fuß leicht vom Boden lösen.','Die Standferse bei weichem Knie langsam anheben und das Becken waagerecht halten.','Die Ferse absetzen und vor dem Wechsel beide Füße aufstellen.','Die Stange bleibt verriegelt und frei von Körperkontakt','Nur einzeln unter direkter Aufsicht nach sicherem beidbeinigem Heben üben und bei Schwanken stoppen','Beide Füße belasten','Oben kurz halten'),
  ('floor','en','Single-leg floor calf raise at the Smith frame','Raise the working heel with a steady pelvis','Take the fixed support handle of a secured Smith machine and stand on one foot with the other just off the floor.','Slowly lift the standing heel with a soft knee and level pelvis.','Lower the heel and plant both feet before changing sides.','Keep the bar locked and clear of the body','Practice individually under direct supervision after secure two-leg raises and stop for swaying','Use both feet','Pause briefly at the top'),
  ('seatcalf','de','Einseitiges Wadenheben im Sitz an der gesicherten Multipresse','Die Ferse im Sitzen bei gebeugtem Knie anheben','Auf einer festen Flachbank vor der verriegelten Multipresse sitzen und beide Füße flach aufstellen und die festen Griffe fassen.','Eine Ferse anheben und den Vorfuß sowie die andere Sohle am Boden halten.','Die Ferse ruhig absetzen und die Seite wechseln.','Die verriegelte Stange bleibt außerhalb des Beinwegs','Nur einzeln unter direkter Aufsicht nach Prüfung des Sitzes üben und bei Rutschen abbrechen','Beide Fersen gleichzeitig heben','Den Rückweg verlangsamen'),
  ('seatcalf','en','Seated single-leg calf raise at a secured Smith machine','Raise the heel with a bent knee while seated','Sit on a stable flat bench facing a locked Smith machine with both feet flat and take the fixed grips.','Raise one heel while keeping the forefoot and the other sole grounded.','Lower the heel smoothly and change sides.','Keep the locked bar outside the leg path','Practice individually under direct supervision after checking the seat and stop for sliding','Lift both heels together','Slow the return'),
  ('calf','de','Geführtes Wadenheben im Stand an der Multipresse','Die Fersen unter geführtem Widerstand anheben','An der Multipresse nach Prüfung des Stangengewichts die Stange ohne Scheiben auf dem oberen Trapezmuskel sichern und die Füße schulterbreit aufstellen.','Mit beiden Händen an der Stange und weichen Knien die Fersen leicht vom Boden heben.','Die Fersen gleichmäßig absetzen und beide Haken sichtbar einrasten lassen.','Die Stange liegt frei vom Nacken','Nur einzeln mit direkter Fachsicherung nach sicherer Stützvariante üben und bei Schwanken sofort sichern','Nur mit festem Stützgriff heben','Die Rückkehr verlangsamen'),
  ('calf','en','Guided standing Smith machine calf raise','Raise the heels against guided resistance','After checking Smith machine bar weight secure the unplated bar across the upper traps with feet shoulder-width apart.','Keep both hands on the bar and knees soft while lifting both heels slightly from the ground.','Lower both heels evenly and visually engage both hooks.','Keep the bar clear of the neck','Practice individually with direct specialist spotting after a secure supported raise and secure immediately for swaying','Use only fixed hand support','Slow the return'),
  ('raised','de','Wadenheben auf der Trittfläche der Multipresse','Die Fersen auf einer erhöhten Standfläche steuern','Auf der fest montierten Wadenplattform der Multipresse beide Vorfüße sicher aufsetzen und die festen Griffe fassen und die Stange verriegelt lassen.','Mit leicht gebeugten Knien die Fersen aus neutraler Stellung etwas anheben.','Bis zur neutralen Fußstellung senken und vor dem Abstieg den sicheren Stand prüfen.','Beide Vorfüße bleiben vollständig unterstützt','Nur einzeln unter direkter Fachaufsicht nach Prüfung der zugelassenen Plattform üben und bei Rutschen stoppen','Auf dem Boden üben','Die Fersen oben kurz halten'),
  ('raised','en','Smith frame calf raise on a fixed platform','Control heel elevation on a raised surface','Place both forefeet securely on the built-in Smith machine calf platform and take the fixed handles with the bar locked.','Keep knees slightly bent and lift the heels a little from neutral.','Lower to neutral ankles and check footing before stepping down.','Keep both forefeet fully supported','Practice individually under direct specialist supervision after checking the approved platform and stop for slipping','Practice on the floor','Hold the heels up briefly'),
  ('split','de','Gestützte Schrittkniebeuge mit erhöhtem hinterem Fuß an der Multipresse','Das vordere Bein bei festem Handkontakt kräftigen','Die festen Griffe der gesicherten Multipresse fassen und den hinteren Fuß auf eine niedrige kippsichere Flachbank legen.','Bei fester vorderer Sohle beide Knie etwas beugen und das Becken senkrecht senken.','Über den vorderen Fuß aufrichten und vor dem Wechsel beide Füße absetzen.','Die Stange bleibt verriegelt','Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand am Boden üben und bei Beckenkippen stoppen','Beide Füße am Boden lassen','Das Absenken verlangsamen'),
  ('split','en','Supported rear-foot elevated split squat at the Smith frame','Strengthen the front leg with fixed hand support','Take the fixed handles of a secured Smith machine and rest the rear foot on a low stable flat bench.','Keep the front sole planted and bend both knees a little to lower the pelvis vertically.','Rise through the front foot and plant both feet before switching.','Keep the bar locked','Practice individually under direct specialist supervision after a secure floor split stance and stop for pelvic tilt','Keep both feet on the floor','Slow the descent'),
  ('step','de','Gestützter Rückwärtsschritt mit Kniehub an der Multipresse','Den Wechsel vom Ausfallschritt zum Einbeinstand kontrollieren','Vor der gesicherten Multipresse beide festen Griffe fassen und einen kurzen Schritt zurück auf den Boden setzen.','Die Knie leicht beugen und über den vorderen Fuß aufrichten und das hintere Knie ein kleines Stück anheben.','Den Fuß neben den Standfuß setzen und beim nächsten Versuch wechseln.','Die Füße bleiben frei von der verriegelten Stange','Nur einzeln unter direkter Aufsicht nach sicherem Rückwärtsschritt üben und bei Schwanken abbrechen','Den Kniehub weglassen','Den Einbeinstand kurz halten'),
  ('step','en','Supported reverse step to knee lift at the Smith frame','Control the transition from lunge to one-leg stance','Face a secured Smith machine and take both fixed handles and step a short way back on the floor.','Bend knees slightly then rise through the front foot and bring the rear knee a short way forward and up.','Plant the foot beside the standing foot and alternate on the next attempt.','Keep feet clear of the locked bar','Practice individually under direct supervision after a secure reverse step and stop for swaying','Omit the knee lift','Pause briefly on one leg'),
  ('squat','de','Schulterbreite Kniebeuge an der Multipresse','Knie und Hüfte im geführten Stand gemeinsam strecken','An der Multipresse die leichte Stange ohne Scheiben auf dem oberen Trapezmuskel mit beiden Händen sichern und die Füße schulterbreit aufsetzen.','Ohne Schritt unter der Stange Hüfte und Knie bis zur sicheren Tiefe beugen.','Über beide ganzen Füße aufstehen und beide Haken sichtbar einrasten lassen.','Die Knie folgen den Fußspitzen','Nur einzeln mit direkter Fachsicherung nach sicherer freier Kniebeuge üben und bei Fersenhebung stoppen','Die Tiefe verringern','Die Rückkehr verlangsamen'),
  ('squat','en','Shoulder-width Smith machine squat','Extend the knees and hips together on a guided path','Secure a light unplated Smith bar across the upper traps with both hands and plant the feet shoulder-width apart.','Stay in place under the bar and bend hips and knees to a stable depth.','Stand through both whole feet and visually check both hooks engage.','Track knees toward toes','Practice individually with direct specialist spotting after a secure free squat and stop if heels lift','Reduce depth','Slow the return'),
  ('front','de','Frontkniebeuge im Umsetzgriff an der Multipresse','Die vordere Ablage in einer kurzen Kniebeuge halten','An der Multipresse die leichte Stange ohne Scheiben vorn auf beiden Schultern im geprüften Umsetzgriff halten und die Ellenbogen vorführen.','Mit ruhigen Füßen die Knie und Hüfte ein kurzes Stück beugen und die Brust aufrecht halten.','Gleichmäßig aufstehen und die Stange beidseits sicher einrasten lassen.','Die Stange bleibt frei vom Hals','Nur einzeln mit direkter Fachsicherung nach sicherer Frontablage und Verriegelung üben und bei sinkenden Ellenbogen stoppen','Nur die Ablage proben','Am Umkehrpunkt kurz halten'),
  ('front','en','Clean-grip Smith front squat','Maintain the front rack in a shallow squat','Support a light unplated Smith bar on the front shoulders with a tested clean grip and elbows forward.','Keep feet still and chest tall and bend the knees and hips a short way.','Rise evenly and secure both bar hooks.','Keep the bar clear of the throat','Practice individually with direct specialist spotting after a stable front rack and locking rehearsal and stop if elbows drop','Rehearse just the rack position','Pause at the reversal'),
  ('hack','de','Kniebeuge mit leicht vorversetzten Füßen an der Multipresse','Die Kniestreckung bei aufrechtem Rumpf kräftigen','An der Multipresse nach Prüfung der Schienenrichtung die Füße leicht vor der Stangenlinie aufsetzen und die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern.','Mit aufrechtem Rumpf die Knie kontrolliert beugen und beide Sohlen fest lassen.','Über beide Füße aufstehen und die Stange beidseits verriegeln.','Die Knie folgen den Fußspitzen','Nur einzeln mit direkter Fachsicherung nach sicherem Standardstand üben und bei Rutschen abbrechen','Die Beugung verkleinern','Das Absenken verlangsamen'),
  ('hack','en','Smith squat with feet slightly forward','Strengthen knee extension with the trunk upright','After checking Smith rail direction plant both feet slightly ahead of the bar line and secure a light unplated bar across the upper traps.','Keep the trunk tall and bend knees with control while both soles stay planted.','Stand through both feet and lock the bar on both sides.','Align knees with toes','Practice individually with direct specialist spotting after a stable standard stance and stop for slipping','Reduce the bend','Slow the descent'),
  ('sumo','de','Breite Kniebeuge an der Multipresse','Die Hüfte aus breitem Stand strecken','An der Multipresse die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern und die Füße etwas breiter als die Schultern mit leicht geöffneten Spitzen aufstellen.','Becken kontrolliert senken und die Knie in Fußrichtung beugen.','Über beide Füße aufrichten und beide Haken sicher einrasten lassen.','Die Fersen bleiben am Boden','Nur einzeln mit direkter Fachsicherung nach stabiler breiter Kniebeuge ohne Last üben und bei Einknicken stoppen','Den Stand etwas verengen','Die Beugung verlangsamen'),
  ('sumo','en','Wide Smith machine squat','Extend the hips from a wide stance','Secure a light unplated Smith bar across the upper traps with feet wider than shoulders and toes slightly out.','Lower the pelvis with control and bend the knees in line with the feet.','Stand through both feet and engage both hooks securely.','Keep heels down','Practice individually with direct specialist spotting after a stable unloaded wide squat and stop for knee collapse','Narrow the stance slightly','Slow the bend'),
  ('hinge','de','Gestützter Hüftknick an der gesicherten Multipresse','Die Hüfte bei ruhigem Rücken nach hinten führen','Mit weichen Knien vor der verriegelten Multipresse stehen und die festen Griffe beidseits fassen.','Die Hüfte ein Stück nach hinten schieben und den langen Oberkörper aus der Hüfte nach vorn neigen.','Über die Hüftstreckung zum aufrechten Stand zurückkehren.','Die Stange bleibt verriegelt und frei vom Rücken','Nur einzeln unter direkter Aufsicht nach stabilem Stand üben und bei Rundrücken stoppen','Weniger weit vorbeugen','Die Vorlage kurz halten'),
  ('hinge','en','Supported hip hinge at a locked Smith machine','Send hips back with a steady spine','Stand with soft knees facing the locked Smith machine and take both fixed handles.','Send hips a short way back and lean a long torso forward from the hips.','Extend the hips to return upright.','Keep the bar locked and clear of the back','Practice individually under direct supervision after a stable stance and stop for back rounding','Use a shallower hinge','Pause briefly in the lean'),
  ('lift','de','Kurzes Kreuzheben an der Multipresse','Die Hüfte bei körpernaher Stange strecken','Vor der Multipresse mit der leichten Stange ohne Scheiben knapp oberhalb der Knie die Hüfte beugen und die Stange im schulterbreiten Obergriff fassen.','Mit langen Armen Hüfte und Knie gleichmäßig strecken und aufrecht stehen.','Hüfte zurückführen und die Stange körpernah absenken und beidseits sichern.','Der Rücken bleibt lang','Nur einzeln mit direkter Fachsicherung nach sicherem Hüftknick und Stopp üben und bei Rundrücken abbrechen','Den Weg verkürzen','Das Absenken verlangsamen'),
  ('lift','en','Short-range Smith deadlift','Extend the hips with the bar close','Face the Smith machine with a light unplated bar just above knee height and hinge to take a shoulder-width overhand grip.','Keep arms long and straighten hips and knees evenly to stand upright.','Send hips back and lower the bar close to the legs before securing both sides.','Maintain a long spine','Practice individually with direct specialist spotting after a secure hinge and stop rehearsal and stop if the back rounds','Shorten the range','Slow the descent'),
  ('hip','de','Beckenheben mit Bankstütz an der gesicherten Multipresse','Die Hüfte mit bodenfesten Füßen strecken','Mit dem oberen Rücken an einer standsicheren Flachbank vor der verriegelten Multipresse abstützen und die Füße hüftbreit aufstellen und die Arme vor der Brust kreuzen.','Die Hüfte anheben bis Knie und Schultern mit dem Becken eine Linie bilden.','Langsam absenken und die Füße dabei fest stehen lassen.','Die Stange bleibt gesichert außerhalb des Bewegungswegs','Nur einzeln unter direkter Aufsicht nach Prüfung der Bank üben und bei Verrutschen stoppen','Den Hub verkürzen','Oben kurz halten'),
  ('hip','en','Bench hip raise beside a secured Smith machine','Extend the hips with feet firmly planted','Brace the upper back against a stable flat bench in front of a locked Smith machine and plant feet hip-width apart with arms crossed.','Lift the hips until pelvis and knees align with the shoulders.','Lower slowly keeping both feet planted.','Keep the bar locked outside the movement path','Practice individually under direct supervision after checking bench stability and stop for sliding','Reduce the lift','Pause briefly at the top'),
  ('plate','de','Beinpresse am zugelassenen Fußplattenmodul der Multipresse','Die Beine an einer geführten Druckplatte strecken','Nur am zugelassenen Beinpressenmodul der Multipresse den Sitz einstellen und mit gestütztem Rücken beide Füße schulterbreit auf die breite Fußplatte stellen.','Bei geringem Widerstand die Platte gleichmäßig wegdrücken und die Knie leicht gebeugt lassen.','Bei aufliegendem Becken zur Startposition zurückkehren und das Modul sichern.','Beide Sohlen bleiben auf der Fußplatte und frei von der Stange','Nur einzeln mit direkter Fachsicherung nach Einweisung am Fußplattenmodul üben und bei Kontaktverlust abbrechen','Nur den Aufbau ohne Druck proben','Die Rückkehr verlangsamen'),
  ('plate','en','Leg press on an approved Smith machine footplate module','Extend both legs against a guided footplate','Use only a dedicated approved Smith leg press attachment and adjust the seat with back supported and both feet shoulder-width apart on the broad footplate.','Use light resistance and press the plate away evenly with knees remaining slightly bent.','Keep the pelvis supported while returning to the start and secure the attachment.','Keep both soles on the footplate and clear of the bar','Practice individually with direct specialist spotting after instruction on the footplate module and stop for loss of contact','Rehearse setup only without pressing','Slow the return'),
  ('shrug','de','Geführtes Schulterheben vor dem Körper an der Multipresse','Die Schultern bei langen Armen anheben','An der Multipresse aufrecht stehen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Oberschenkeln halten.','Beide Schultern gerade nach oben ziehen und dabei die Arme lang lassen.','Langsam absenken und die Stange in beide Haken einrasten lassen.','Der Kopf bleibt ruhig','Nur einzeln mit direkter Fachsicherung nach sicherem Griff üben und bei Nackendruck stoppen','Ohne Stange heben','Die Schultern oben kurz halten'),
  ('shrug','en','Front Smith bar shrug','Elevate the shoulders with long arms','Stand tall at a Smith machine holding a light unplated bar in front of the thighs with an overhand grip just outside shoulder width.','Lift both shoulders straight up keeping arms long.','Lower slowly and engage both bar hooks.','Keep the head still','Practice individually with direct specialist spotting after a secure grip and stop for neck pressure','Shrug without the bar','Pause at the top'),
  ('row','de','Vorgebeugtes Rudern im Obergriff an der Multipresse','Den oberen Rücken in stabiler Vorlage kräftigen','An der Multipresse mit weichen Knien aus der Hüfte vorbeugen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff fassen.','Die Ellenbogen nach hinten führen und die Stange in Richtung untere Brust ziehen.','Die Arme langsam senken und die Stange beidseits sicher einhängen.','Der Rücken bleibt lang','Nur einzeln mit direkter Fachsicherung nach stabiler Hüftbeuge üben und bei Aufrichten im Zug stoppen','Weniger weit vorbeugen','Den Zug oben kurz halten'),
  ('row','en','Overhand bent-over Smith row','Strengthen the upper back in a stable hinge','Hinge with soft knees at a Smith machine and take a light unplated bar with an overhand grip just outside shoulder width.','Draw elbows back and pull toward the lower chest.','Lower the arms slowly and engage the hooks securely on both sides.','Keep a long spine','Practice individually with direct specialist spotting after a stable hinge and stop if the trunk rises during the pull','Use a shallower hinge','Pause at the top'),
  ('under','de','Vorgebeugtes Rudern im Untergriff an der Multipresse','Die Ellenbogen nah am Rumpf nach hinten führen','Mit leicht gebeugten Knien an der Multipresse vorbeugen und die leichte Stange ohne Scheiben schulterbreit von unten fassen.','Bei ruhigem Oberkörper beide Ellenbogen eng zurückziehen und die Stange zu den unteren Rippen führen.','Langsam zu langen Armen zurückkehren und die Stange beidseits verriegeln.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Fachsicherung nach stabiler Untergriffprobe üben und bei Zug im Ellenbogen stoppen','Den Zug verkürzen','Das Senken verlangsamen'),
  ('under','en','Underhand bent-over Smith row','Draw the elbows back close to the trunk','Hinge with slightly bent knees at a Smith machine and grasp a light unplated bar from below at shoulder width.','Hold the torso still and draw both elbows back close to the sides toward the lower ribs.','Return slowly to long arms and lock the bar on both sides.','Keep wrists straight','Practice individually with direct specialist spotting after a stable underhand rehearsal and stop for elbow strain','Shorten the pull','Slow the descent'),
  ('tight','de','Enges Rudern im Obergriff an der Multipresse','Den Rücken beim schmalen Zug zum Bauch kräftigen','An der Multipresse mit weichen Knien vorbeugen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.','Die Ellenbogen eng führen und die Stange in Richtung Bauchnabel ziehen.','Die Stange ruhig absenken und in beide Haken einrasten lassen.','Der Rumpf bleibt in der Vorlage','Nur einzeln mit direkter Fachsicherung nach sicherem Schulterbreitgriff üben und bei Handgelenkdruck abbrechen','Den Griff schulterbreit öffnen','Am oberen Punkt kurz halten'),
  ('tight','en','Close overhand Smith row','Strengthen the back during a narrow pull toward the abdomen','Hinge with soft knees at a Smith machine and hold a light unplated bar from above just inside shoulder width.','Keep elbows close and pull the bar toward the navel.','Lower smoothly and engage both bar hooks.','Keep the torso hinged','Practice individually with direct specialist spotting after a secure shoulder-width grip and stop for wrist pressure','Widen to shoulder width','Pause briefly at the top'),
  ('rear','de','Breites Rudern für die hintere Schulter an der Multipresse','Die hinteren Schultern beim offenen Zug kräftigen','An der Multipresse mit langem Rücken vorbeugen und die leichte Stange ohne Scheiben im breiten Obergriff fassen.','Die Ellenbogen schräg nach außen und hinten führen und die Stange zur Brust ziehen.','Die Arme kontrolliert senken und die Stange sicher beidseits verriegeln.','Die Schultern bleiben tief','Nur einzeln mit direkter Fachsicherung nach freier Armöffnung üben und bei Schulterdruck abbrechen','Die Ellenbogen weniger öffnen','Die Rückkehr verlangsamen'),
  ('rear','en','Wide Smith rear delt row','Strengthen the rear shoulders with an open pull','Hinge with a long spine at a Smith machine and hold a light unplated bar in a wide overhand grip.','Guide elbows out diagonally and back and pull the bar toward the chest.','Lower the arms under control and lock the bar securely on both sides.','Keep the shoulders down','Practice individually with direct specialist spotting after free arm opening and stop for shoulder pressure','Open elbows less','Slow the return'),
  ('one','de','Einarmiges Rudern mit festem Stützgriff an der Multipresse','Den Rumpf beim einseitigen Zug stabil halten','Neben der verriegelten Multipresse aus der Hüfte vorbeugen und eine Hand am festen Griff abstützen und die andere mit einer leichten Kurzhantel hängen lassen.','Die Kurzhantel mit körpernahem Ellenbogen zur Hüfte ziehen und die Hüften gerade halten.','Langsam absenken und nach sicherer Ablage wechseln.','Die Stange bleibt verriegelt und frei vom Zugweg','Nur einzeln unter direkter Aufsicht nach sicherem Handstütz üben und bei Drehung stoppen','Ohne Hantel rudern','Die Rückkehr verlangsamen'),
  ('one','en','Single-arm dumbbell row using the Smith frame','Steady the trunk during a one-sided row','Hinge beside a locked Smith machine with one hand braced on a fixed handle and a light dumbbell hanging in the other hand.','Draw the dumbbell toward the hip with elbow tucked and hips square.','Lower slowly and change sides after setting down securely.','Keep the bar locked and clear of the pull path','Practice individually under direct supervision after secure hand support and stop for rotation','Row without a weight','Slow the return'),
  ('angled','de','Kurzer aufrechter Zug an der schräg geführten Multipresse','Die Schultern bei leicht schrägem Schienenweg kontrollieren','An einer Multipresse mit geneigten Schienen nach Einweisung in Zugrichtung stehen und die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Beinen halten.','Mit leicht geöffneten Ellenbogen die Stange an der Führung nur bis zum Bauchnabel ziehen.','Kontrolliert absenken und beide Haken prüfen.','Die Ellenbogen bleiben tief unter den Schultern','Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen','Nur wenige Zentimeter ziehen','Das Senken verlangsamen'),
  ('angled','en','Short upright pull on angled Smith rails','Control shoulder action on a slightly angled rail path','Stand at a slanted Smith machine after instruction on rail direction and hold a light unplated bar before the thighs in a slightly wider overhand grip.','Open the elbows slightly and pull along the guide only to the navel.','Lower under control and check both hooks.','Keep elbows well below shoulders','Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure','Pull only a few centimetres','Slow the descent'),
  ('upright','de','Aufrechtes Rudern bis zum Bauch an der Multipresse','Die Schultern bei begrenzter Zughöhe kräftigen','Aufrecht an der Multipresse mit senkrechten Schienen stehen und die leichte Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit fassen.','Die Ellenbogen seitlich öffnen und die Stange körpernah höchstens zu den unteren Rippen ziehen.','Langsam vor die Oberschenkel senken und beide Haken einrasten lassen.','Die Ellenbogen bleiben deutlich unter Schulterhöhe','Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen','Nur zum Bauchnabel ziehen','Am Umkehrpunkt kurz halten'),
  ('upright','en','Limited-height upright Smith row','Strengthen the shoulders with a limited pull height','Stand upright at a vertical Smith machine with a light unplated bar in an overhand grip just outside shoulder width.','Open elbows sideways and pull close to the torso no higher than the lower ribs.','Lower slowly in front of the thighs and engage both hooks.','Keep elbows well below shoulder height','Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure','Pull only to the navel','Pause at the reversal'),
  ('curl','de','Kurzer Stangencurl im Untergriff an der Multipresse','Die Ellenbogen entlang der Führung beugen','Aufrecht an der Multipresse die leichte Stange ohne Scheiben vor den Oberschenkeln im schulterbreiten Untergriff halten.','Mit nahen leicht nach hinten gleitenden Ellenbogen die Stange nur bis zum Oberbauch ziehen.','Die Arme langsam senken und beide Haken sicher einrasten lassen.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Zug im Ellenbogen stoppen','Den Weg ohne Stange proben','Das Absenken verlangsamen'),
  ('curl','en','Short underhand Smith drag curl','Flex the elbows along the guided path','Stand upright at a Smith machine with a light unplated bar at the thighs in a shoulder-width underhand grip.','Keep elbows close and let them slide slightly back as the bar rises only to the upper abdomen.','Lower the arms slowly and engage both hooks securely.','Keep wrists straight','Practice individually with direct specialist spotting after checking a free path and stop for elbow strain','Rehearse without the bar','Slow the descent'),
  ('wrist','de','Handgelenkbeugen im Sitz an der gesicherten Multipresse','Die Handgelenkbeugung im Untergriff kontrollieren','Auf einer Flachbank vor der verriegelten Multipresse sitzen und die Unterarme mit Handflächen oben auf den Oberschenkeln auflegen und die Hände frei lassen.','Die Finger locker schließen und beide Hände ohne Last etwas nach oben beugen.','Die Handgelenke langsam in die neutrale Stellung zurückführen.','Die Unterarme bleiben auf den Beinen und die Stange verriegelt','Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Kribbeln sofort stoppen','Nur eine Hand bewegen','Die Rückkehr verlangsamen'),
  ('wrist','en','Seated wrist flexion beside a secured Smith machine','Control wrist flexion with palms up','Sit on a flat bench facing a locked Smith machine and rest the forearms palms up on the thighs with hands free.','Close the fingers loosely and flex both empty hands a short way up.','Return the wrists slowly to neutral.','Keep the forearms supported on the legs and bar locked','Practice individually under direct supervision after free hand motion and stop immediately for tingling','Move one hand only','Slow the return'),
  ('over','de','Handgelenkstrecken im Stand vor der Multipresse','Die Handrücken bei ruhigen Unterarmen heben','Vor der gesicherten Multipresse aufrecht stehen und die Unterarme mit Handflächen unten vor den Körper halten.','Beide Handrücken bei lockeren Fingern ohne Last leicht anheben.','Zur neutralen Handstellung zurückkehren und die Arme entspannen.','Die Ellenbogen bleiben nah am Rumpf und die Stange verriegelt','Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Druck im Handgelenk abbrechen','Nur eine Hand bewegen','Den oberen Punkt kurz halten'),
  ('over','en','Standing wrist extension in front of a secured Smith machine','Raise the backs of the hands with quiet forearms','Stand tall facing a secured Smith machine and hold the forearms in front with palms down.','Raise the backs of both empty hands slightly with relaxed fingers.','Return wrists to neutral and relax the arms.','Keep elbows near the trunk and the bar locked','Practice individually under direct supervision after free hand motion and stop for wrist pressure','Move one hand only','Pause briefly at the top'),
  ('bench','de','Enges Bankdrücken an der Multipresse','Die Armstreckung bei nahen Ellenbogen kräftigen','In Rückenlage auf der ausgerichteten Flachbank der Multipresse die Füße fest aufstellen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.','Die Stange mit nahen Ellenbogen bis knapp über die untere Brust senken.','Gleichmäßig nach oben drücken und beide Haken vor dem Loslassen prüfen.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Handgelenkdruck stoppen','Den Griff schulterbreit öffnen','Die Rückkehr verlangsamen'),
  ('bench','en','Close-grip Smith bench press','Strengthen elbow extension with elbows tucked','Lie face up on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar from above just inside shoulder width.','Lower the bar with elbows tucked to just above the lower chest.','Press evenly up and check both hooks before letting go.','Keep wrists straight','Practice individually with direct specialist spotting after testing stops above the chest and stop for wrist pressure','Widen to shoulder width','Slow the return'),
  ('wide','de','Breites Bankdrücken an der Multipresse','Die Brust mit leicht geöffneten Armen kräftigen','Auf einer ausgerichteten Flachbank in der Multipresse mit festen Füßen die leichte Stange ohne Scheiben im breiten Obergriff über der Brust fassen.','Die Ellenbogen schräg öffnen und die Stange kontrolliert bis knapp über die Brust senken.','Ruhig nach oben drücken und beide Haken sichtbar einrasten lassen.','Die Unterarme bleiben unten senkrecht','Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schulterdruck abbrechen','Den Griff etwas verengen','Das Absenken verlangsamen'),
  ('wide','en','Wide Smith bench press','Strengthen the chest with arms slightly open','Lie on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar in a wide overhand grip above the chest.','Open elbows diagonally and lower under control to just above the chest.','Press up smoothly and visually check both hooks engage.','Keep forearms vertical at the bottom','Practice individually with direct specialist spotting after testing stops above the chest and stop for shoulder pressure','Narrow the grip slightly','Slow the descent'),
  ('decline','de','Negativbankdrücken im Obergriff an der Multipresse','Die Brust bei leichter Negativneigung kräftigen','Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse die Füße sichern und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.','Die Stange bei ruhigen Schultern bis knapp über die untere Brust senken.','Gleichmäßig drücken und die Stange vor dem Lösen der Füße beidseits sichern.','Der Kopf bleibt auf dem Polster','Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schwindel stoppen','Die Neigung verringern','Das Absenken verlangsamen'),
  ('decline','en','Overhand Smith decline press','Strengthen the chest on a shallow decline','Secure the feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar from above just outside shoulder width.','Keep shoulders steady and lower the bar to just above the lower chest.','Press evenly and lock both sides before releasing the feet.','Keep the head on the pad','Practice individually with direct specialist spotting after testing stops above the chest and stop for dizziness','Reduce the decline','Slow the descent'),
  ('declinetight','de','Enges Negativbankdrücken an der Multipresse','Die Arme bei leichter Negativneigung eng strecken','Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse beide Füße sichern und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite im Obergriff fassen.','Die Ellenbogen am Körper führen und die Stange vor dem Kontakt mit der unteren Brust anhalten.','Nach oben drücken und vor dem Aufrichten beide Haken prüfen.','Die Handgelenke bleiben über den Ellenbogen','Nur einzeln mit direkter Fachsicherung nach sicherem engem Drücken in flacher Lage üben und bei Schwindel abbrechen','Die Bank flacher einstellen','Den Rückweg verlangsamen'),
  ('declinetight','en','Close-grip Smith decline press','Extend the arms close to the sides at a mild decline','Secure both feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar in an overhand grip just inside shoulder width.','Guide elbows close and stop the bar short of the lower chest.','Press up and check both hooks before sitting up.','Keep wrists above elbows','Practice individually with direct specialist spotting after a secure flat close-grip press and stop for dizziness','Use a shallower angle','Slow the return'),
  ('incline','de','Schrägbankdrücken im Obergriff an der Multipresse','Die obere Brust bei gestütztem Rücken kräftigen','Auf der ausgerichteten Schrägbank in der Multipresse mit festen Füßen zurücklehnen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.','Die Stange mit leicht angelegten Ellenbogen bis knapp über die obere Brust senken.','Gleichmäßig hochdrücken und beide Haken sichtbar einrasten lassen.','Der Kopf bleibt an der Lehne','Nur einzeln mit direkter Fachsicherung nach Prüfung des freien Stangenwegs üben und bei Schulterdruck stoppen','Den Weg verkürzen','Die Rückkehr verlangsamen'),
  ('incline','en','Overhand Smith incline press','Strengthen the upper chest with the back supported','Recline on an aligned incline bench in a Smith machine with feet planted and grasp a light unplated bar from above just outside shoulder width.','Lower with elbows slightly tucked to just above the upper chest.','Press evenly up and visually check both hooks engage.','Keep the head supported','Practice individually with direct specialist spotting after checking bar clearance and stop for shoulder pressure','Reduce the range','Slow the return'),
  ('triceps','de','Kurzer Trizepsdruck im Schrägsitz an der Multipresse','Den oberen Teil der Armstreckung kontrollieren','An die ausgerichtete Schrägbank der Multipresse lehnen und die leichte Stange ohne Scheiben schulterbreit von oben über der Brust fassen.','Die Ellenbogen eng ein kleines Stück beugen und die Stange hoch über der Brust halten.','Die Arme wieder strecken und beide Seiten sicher verriegeln.','Die Stange bleibt weit vom Gesicht entfernt','Nur einzeln mit direkter Fachsicherung nach Prüfung der hohen Anschläge üben und bei Ausweichen der Ellenbogen stoppen','Nur die sichere Startposition proben','Am Umkehrpunkt kurz halten'),
  ('triceps','en','Short incline Smith triceps press','Control the upper part of elbow extension','Recline on the aligned incline bench of a Smith machine and grasp a light unplated bar above the chest with a shoulder-width overhand grip.','Bend elbows a short way close to the sides keeping the bar high above the chest.','Extend the arms again and lock both sides securely.','Keep the bar well clear of the face','Practice individually with direct specialist spotting after testing high stops and stop for elbow flare','Rehearse just the secure start','Pause at the reversal'),
  ('seated','de','Breites Schulterdrücken im Sitz an der Multipresse','Die Arme mit etwas breiterem Griff nach oben drücken','An die steile Schrägbank in der Multipresse lehnen und mit festen Füßen die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Schultern fassen.','Die Stange mit freiem Abstand vor dem Gesicht nach oben drücken.','Bis zur Vorderseite der Schultern zurückführen und beide Haken sichern.','Der Rücken bleibt an der Lehne','Nur einzeln mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Schulterdruck stoppen','Den Weg verkürzen','Oben kurz stabilisieren'),
  ('seated','en','Wide seated Smith shoulder press','Press upward with a slightly wider grip','Recline on a steep incline bench in the Smith machine with feet planted and grasp a light unplated bar in front of the shoulders with a slightly wider overhand grip.','Press upward with clear space in front of the face.','Return to the front of the shoulders and secure both hooks.','Keep the back on the pad','Practice individually with direct specialist spotting after free overhead motion and stop for shoulder pressure','Shorten the path','Steady briefly at the top'),
  ('vertical','de','Schulterbreites Frontdrücken im Sitz an der Multipresse','Die Stange mit gleichmäßiger Armstreckung führen','Mit festen Füßen an der steilen Schrägbank der Multipresse anlehnen und die leichte Stange ohne Scheiben schulterbreit vor den Schultern von oben fassen.','Die Stange mit ruhigem Kopf vor dem Gesicht nach oben führen.','Gleichmäßig zurück zur Schulterlinie senken und beidseits sicher einhängen.','Die Hände bleiben über den Ellenbogen','Nur einzeln mit direkter Fachsicherung nach Prüfung der Gesichtsfreiheit üben und bei Hohlkreuz abbrechen','Die Bewegung ohne Stange proben','Das Absenken verlangsamen'),
  ('vertical','en','Shoulder-width seated Smith front press','Guide the bar with even elbow extension','Recline against the steep incline bench of a Smith machine with feet planted and hold a light unplated bar in front of the shoulders with a shoulder-width overhand grip.','Keep the head still and press upward in front of the face.','Lower evenly to shoulder level and engage both hooks securely.','Keep hands above elbows','Practice individually with direct specialist spotting after checking face clearance and stop if the back arches','Rehearse without the bar','Slow the descent'),
  ('stand','de','Frontdrücken im Stand an der Multipresse','Die Arme bei festem Rumpf nach oben strecken','An der Multipresse mit weichen Knien und festen Füßen die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern fassen.','Ohne Beinschwung die Stange mit freiem Abstand vor dem Gesicht nach oben drücken.','Vor dem Kopf langsam absenken und beide Haken prüfen.','Die unteren Rippen bleiben ruhig','Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Rücklage abbrechen','Ohne Stange strecken','Oben kurz stabilisieren'),
  ('stand','en','Standing Smith front press','Extend the arms upward with the trunk braced','Stand at a Smith machine with soft knees and feet planted and hold a light unplated bar before the shoulders in an overhand grip just outside shoulder width.','Press upward without leg drive keeping clear space in front of the face.','Lower slowly in front of the head and check both hooks.','Keep lower ribs steady','Practice individually with direct specialist spotting after a free path rehearsal and stop for backward lean','Reach without the bar','Steady briefly at the top'),
  ('reach','de','Frontführung mit Handtuch vor der gesicherten Multipresse','Den Druckweg vor dem Gesicht ohne Stangenlast erlernen','Mit freiem Abstand vor der verriegelten Multipresse stehen und ein Handtuch im breiten Griff vor den Schlüsselbeinen spannen.','Das Handtuch gleichmäßig vor dem Gesicht bis knapp über die Stirn schieben.','Mit Blick auf das Tuch langsam zur Ausgangshöhe zurückkehren.','Die Stange bleibt gesichert und das Tuch vor dem Kopf','Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen','Auf Augenhöhe umkehren','Oben kurz halten'),
  ('reach','en','Front towel path beside a secured Smith machine','Learn the pressing path in front of the face without bar load','Stand well clear of the locked Smith machine and stretch a towel in a wide grip in front of the collarbones.','Push the towel evenly in front of the face to just above the forehead.','Keep the towel in view and return slowly to the starting height.','Keep the bar secured and towel in front of the head','Practice individually under direct supervision after free arm elevation and stop for neck pressure','Reverse at eye level','Pause briefly at the top')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk<>'low','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=p.kind<>'endurance',supports_seconds=p.risk<>'high',supports_minutes=p.risk<>'high',supports_rounds=p.risk<>'high',
  supports_metres=false,default_duration_seconds=60,
  suitable_for_kids=p.age<=9,suitable_for_youth=p.age<18,suitable_for_adults=true,
  surface_requirements='Standfestes Studiogerät mit sicherem Zugang.',
  weather_terrain='Nur im Studio.',
  outdoor_suitable=false,updated_at=current_timestamp
FROM import_proposals p WHERE e.id=p.id;

INSERT OR IGNORE INTO exercise_aliases
SELECT t.exercise_id,t.locale,t.name FROM exercise_translations t JOIN import_coaching c
  ON t.exercise_id=c.id AND t.locale=c.locale WHERE t.name<>c.title;
UPDATE exercise_translations t SET name=c.title,summary=c.aim,
  instructions=concat_ws(' ',c.start_pose,c.action_text,c.finish,c.safety),
  coaching_cues=c.cue1||'. '||c.cue2||'.',
  common_mistakes=IF(c.locale='de','Kontrolle verloren. ','Loss of control. ')||c.easy||'.'
FROM import_coaching c WHERE t.exercise_id=c.id AND t.locale=c.locale;

UPDATE exercise_details d SET purpose=c.aim,setup=c.start_pose,start_position=c.start_pose,finish_reset=c.finish,
  breathing_cue=IF(c.locale='de','Ruhig weiteratmen.','Breathe freely.'),
  tempo_cue=IF(c.locale='de','Kontrolliert, ohne Zeitdruck.','Stay controlled without time pressure.'),
  safety_notes=c.safety,quality_criteria=c.cue1||'. '||c.cue2||'.',
  beginner_prescription=c.easy,standard_prescription=c.action_text,advanced_prescription=c.challenge,
  work_rest_guidance=c.rest,level_1=c.easy,level_2=c.action_text,level_3=c.challenge,
  child_youth_variant=IF(c.age>=18,IF(c.locale='de','Nur für Erwachsene.','Adults only.'),IF(c.locale='de','Erst ab der Altersgrenze unter Aufsicht. ','Only from the age threshold under supervision. ')||c.easy),
  prerequisites=IF(c.locale='de','Stoppsignal verstehen. ','Understand the stop signal. ')||c.cue2||'.',
  fallback_exercise=c.easy,difficulty=c.difficulty,supervision=c.supervision,space_requirement=c.space_requirement,
  setup_seconds=c.setup_seconds,transition_seconds=30,station_capacity=c.capacity,
  outdoor_variant=NULL
FROM import_coaching c WHERE d.exercise_id=c.id AND d.locale=c.locale;

DELETE FROM exercise_execution_steps WHERE exercise_id IN (SELECT id FROM import_proposals);
DELETE FROM exercise_coaching_cues WHERE exercise_id IN (SELECT id FROM import_proposals);
DELETE FROM exercise_common_mistakes WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_execution_steps
SELECT id,locale,n,instruction FROM import_coaching,LATERAL (VALUES (1,start_pose),(2,action_text),(3,finish)) v(n,instruction);
INSERT INTO exercise_coaching_cues
SELECT id,locale,n,cue FROM import_coaching,LATERAL (VALUES (1,cue1),(2,cue2)) v(n,cue);
INSERT INTO exercise_common_mistakes
SELECT id,locale,1,IF(locale='de','Kontrolle geht verloren.','Control is lost.'),cue1||'. '||easy||'.' FROM import_coaching;

DELETE FROM exercise_training_phases WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT OR IGNORE INTO exercise_training_phases SELECT id,phase FROM import_proposals;
DELETE FROM exercise_training_goals WHERE exercise_id IN (SELECT id FROM import_proposals);
DELETE FROM exercise_movement_patterns WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT OR IGNORE INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM import_proposals;
INSERT OR IGNORE INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM import_proposals;
DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
  FROM import_proposals,unnest(string_split(regions,',')) v(region);
DELETE FROM exercise_ocr_skills WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_ocr_skills SELECT id,
  CASE WHEN kind='endurance' THEN 'locomotion-transition' WHEN category='balance-agility' THEN 'balance-precision' WHEN category='throw' THEN 'balance-precision' WHEN kind='mobility' THEN 'mobility-coordination'
    WHEN list_contains(string_split(patterns,','),'hang') THEN 'grip-hang' WHEN category='ocr-skill' THEN 'pull-support' WHEN category='grip-rig' THEN 'pull-support'
    WHEN category='carry-lift' THEN 'carry-load' ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,IF(q.seed_key='external-dumbbell' AND p.laterality<>'unilateral',2,1)
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
UPDATE exercise_environment_reviews SET disposition='blocked',review_status='pending',replacement_equipment='',
  reason='Nur am passenden Gerät im Fitnessstudio. Keine Outdoor-Umrüstung.'
WHERE review_status='catalog' AND reviewed_by IS NULL
  AND exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Studio · '||title,'/exercises/'||id::VARCHAR||'#gym-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';


DROP TABLE keepers;
DROP TABLE selected_imports;


-- Retain all existing work and review decisions. Source-linked imports are optional.
INSERT INTO exercise_media_assets (
  exercise_id,media_type,source_type,provider,model,style_profile,generation_prompt,
  generated_at,review_status,generation_status,storage_provider,storage_key,storage_uri,
  content_type,width,height,sha256,illustration_format,license_label,source_reference,
  usage_note,rights_status,biomechanics_review,text_match_review,is_primary,figure_presentation,sequence_step_count
)
SELECT e.id,'illustration','ai_generated','openai','Codex imagegen','ocrcraft-exercise-illustration-v2',
  m.prompt,current_timestamp,'pending','generated','filesystem',m.file_name,'/generated/exercises/'||m.file_name,
  'image/png',m.w,m.h,m.digest,'exercise_sequence','OCRCraft',IF(length(m.source_id)=7,'exercisedb.dev#','hasaneyldrm/exercises-dataset#')||m.source_id,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,3
FROM (VALUES
  ('named/walnut/support-v1.png','e9cb84752fee3d069170016fb1608cc74f713448e396ecb6bcd90e4286e849f8',2149,732,'smith reverse calf raises','1394','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6376ee51-cd12-4270-bbb1-b083e3d77497

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben mit festem Stützgriff an der Multipresse
Summary: Beide Fersen mit Griffunterstützung anheben
Purpose: Beide Fersen mit Griffunterstützung anheben
Setup: An der verriegelten Multipresse mit flachen Füßen vor den festen Stützgriffen stehen und diese mit beiden Händen fassen.
Starting position: An der verriegelten Multipresse mit flachen Füßen vor den festen Stützgriffen stehen und diese mit beiden Händen fassen.
Ordered execution: 1. An der verriegelten Multipresse mit flachen Füßen vor den festen Stützgriffen stehen und diese mit beiden Händen fassen.
2. Die Fersen bei leicht gebeugten Knien gemeinsam vom Boden heben.
3. Mit gleichmäßigem Druck der Vorfüße langsam zum ganzen Fuß zurückkehren.
Finish and reset: Mit gleichmäßigem Druck der Vorfüße langsam zum ganzen Fuß zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt verriegelt und unbelastet; Nur einzeln unter direkter Aufsicht nach Prüfung der festen Griffe üben und bei seitlichem Kippen abbrechen
Quality criteria: Die Stange bleibt verriegelt und unbelastet. Nur einzeln unter direkter Aufsicht nach Prüfung der festen Griffe üben und bei seitlichem Kippen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt verriegelt und unbelastet. Die Fersen nur wenig anheben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach Prüfung der festen Griffe üben und bei seitlichem Kippen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach Prüfung der festen Griffe üben und bei seitlichem Kippen abbrechen.
Fallback: Die Fersen nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf raise using fixed Smith machine handles
Summary: Lift both heels with hand support
Purpose: Lift both heels with hand support
Setup: Stand flat-footed in front of the fixed support handles of a locked Smith machine and take both handles.
Starting position: Stand flat-footed in front of the fixed support handles of a locked Smith machine and take both handles.
Ordered execution: 1. Stand flat-footed in front of the fixed support handles of a locked Smith machine and take both handles.
2. Lift both heels together from the floor with knees slightly bent.
3. Keep even pressure on the forefeet while returning slowly to the whole foot.
Finish and reset: Keep even pressure on the forefeet while returning slowly to the whole foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked and unloaded; Practice individually under direct supervision after checking fixed handles and stop for sideways tilt
Quality criteria: Keep the bar locked and unloaded. Practice individually under direct supervision after checking fixed handles and stop for sideways tilt.
Common mistakes and corrections: Control is lost. → Keep the bar locked and unloaded. Lift the heels just a little.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after checking fixed handles and stop for sideways tilt.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after checking fixed handles and stop for sideways tilt.
Fallback: Lift the heels just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands on fixed handles of Smith frame, bare bar locked well clear. Both feet flat, heels rise, lower.'),
  ('named/walnut/floor-v1.png','06a46affce0c2593579c0513d8cf610f0ce373896c2dd4774a609dd4aefb4e97',2146,733,'smith one leg floor calf raise','1393','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 83b21b24-00bb-46f0-97ac-55992e6a2e46

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Einbeiniges Wadenheben am festen Rahmen der Multipresse
Summary: Die belastete Ferse bei stabiler Hüfte heben
Purpose: Die belastete Ferse bei stabiler Hüfte heben
Setup: Am festen Stützgriff der gesicherten Multipresse auf einem Fuß stehen und den anderen Fuß leicht vom Boden lösen.
Starting position: Am festen Stützgriff der gesicherten Multipresse auf einem Fuß stehen und den anderen Fuß leicht vom Boden lösen.
Ordered execution: 1. Am festen Stützgriff der gesicherten Multipresse auf einem Fuß stehen und den anderen Fuß leicht vom Boden lösen.
2. Die Standferse bei weichem Knie langsam anheben und das Becken waagerecht halten.
3. Die Ferse absetzen und vor dem Wechsel beide Füße aufstellen.
Finish and reset: Die Ferse absetzen und vor dem Wechsel beide Füße aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt verriegelt und frei von Körperkontakt; Nur einzeln unter direkter Aufsicht nach sicherem beidbeinigem Heben üben und bei Schwanken stoppen
Quality criteria: Die Stange bleibt verriegelt und frei von Körperkontakt. Nur einzeln unter direkter Aufsicht nach sicherem beidbeinigem Heben üben und bei Schwanken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt verriegelt und frei von Körperkontakt. Beide Füße belasten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem beidbeinigem Heben üben und bei Schwanken stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem beidbeinigem Heben üben und bei Schwanken stoppen.
Fallback: Beide Füße belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg floor calf raise at the Smith frame
Summary: Raise the working heel with a steady pelvis
Purpose: Raise the working heel with a steady pelvis
Setup: Take the fixed support handle of a secured Smith machine and stand on one foot with the other just off the floor.
Starting position: Take the fixed support handle of a secured Smith machine and stand on one foot with the other just off the floor.
Ordered execution: 1. Take the fixed support handle of a secured Smith machine and stand on one foot with the other just off the floor.
2. Slowly lift the standing heel with a soft knee and level pelvis.
3. Lower the heel and plant both feet before changing sides.
Finish and reset: Lower the heel and plant both feet before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked and clear of the body; Practice individually under direct supervision after secure two-leg raises and stop for swaying
Quality criteria: Keep the bar locked and clear of the body. Practice individually under direct supervision after secure two-leg raises and stop for swaying.
Common mistakes and corrections: Control is lost. → Keep the bar locked and clear of the body. Use both feet.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after secure two-leg raises and stop for swaying.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after secure two-leg raises and stop for swaying.
Fallback: Use both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands on fixed grips of Smith frame. Bar locked away. One foot just off ground while supporting heel rises then lowers.'),
  ('named/walnut/seatcalf-v1.png','f2ec599a45ad2f3f3740b8573dfcdd73eb98956cfec9635715a5d77ae4a8aa92',2149,732,'smith seated one leg calf raise','0S75mYG','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d1435e50-f1de-417a-823b-16c151fc4191

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Einseitiges Wadenheben im Sitz an der gesicherten Multipresse
Summary: Die Ferse im Sitzen bei gebeugtem Knie anheben
Purpose: Die Ferse im Sitzen bei gebeugtem Knie anheben
Setup: Auf einer festen Flachbank vor der verriegelten Multipresse sitzen und beide Füße flach aufstellen und die festen Griffe fassen.
Starting position: Auf einer festen Flachbank vor der verriegelten Multipresse sitzen und beide Füße flach aufstellen und die festen Griffe fassen.
Ordered execution: 1. Auf einer festen Flachbank vor der verriegelten Multipresse sitzen und beide Füße flach aufstellen und die festen Griffe fassen.
2. Eine Ferse anheben und den Vorfuß sowie die andere Sohle am Boden halten.
3. Die Ferse ruhig absetzen und die Seite wechseln.
Finish and reset: Die Ferse ruhig absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die verriegelte Stange bleibt außerhalb des Beinwegs; Nur einzeln unter direkter Aufsicht nach Prüfung des Sitzes üben und bei Rutschen abbrechen
Quality criteria: Die verriegelte Stange bleibt außerhalb des Beinwegs. Nur einzeln unter direkter Aufsicht nach Prüfung des Sitzes üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die verriegelte Stange bleibt außerhalb des Beinwegs. Beide Fersen gleichzeitig heben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach Prüfung des Sitzes üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach Prüfung des Sitzes üben und bei Rutschen abbrechen.
Fallback: Beide Fersen gleichzeitig heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-leg calf raise at a secured Smith machine
Summary: Raise the heel with a bent knee while seated
Purpose: Raise the heel with a bent knee while seated
Setup: Sit on a stable flat bench facing a locked Smith machine with both feet flat and take the fixed grips.
Starting position: Sit on a stable flat bench facing a locked Smith machine with both feet flat and take the fixed grips.
Ordered execution: 1. Sit on a stable flat bench facing a locked Smith machine with both feet flat and take the fixed grips.
2. Raise one heel while keeping the forefoot and the other sole grounded.
3. Lower the heel smoothly and change sides.
Finish and reset: Lower the heel smoothly and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the locked bar outside the leg path; Practice individually under direct supervision after checking the seat and stop for sliding
Quality criteria: Keep the locked bar outside the leg path. Practice individually under direct supervision after checking the seat and stop for sliding.
Common mistakes and corrections: Control is lost. → Keep the locked bar outside the leg path. Lift both heels together.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after checking the seat and stop for sliding.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after checking the seat and stop for sliding.
Fallback: Lift both heels together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on flat bench facing Smith frame, hands on fixed handles, bar locked high. Feet flat, lift one heel then lower.'),
  ('named/walnut/calf-v1.png','00a9541a09ecb75a364c431f55767c9617b85859eb2c2baed2c77dc87741746e',2172,724,'smith standing leg calf raise','0773','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e203446e-0f2f-4fe2-842b-8db52f424a84

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Geführtes Wadenheben im Stand an der Multipresse
Summary: Die Fersen unter geführtem Widerstand anheben
Purpose: Die Fersen unter geführtem Widerstand anheben
Setup: An der Multipresse nach Prüfung des Stangengewichts die Stange ohne Scheiben auf dem oberen Trapezmuskel sichern und die Füße schulterbreit aufstellen.
Starting position: An der Multipresse nach Prüfung des Stangengewichts die Stange ohne Scheiben auf dem oberen Trapezmuskel sichern und die Füße schulterbreit aufstellen.
Ordered execution: 1. An der Multipresse nach Prüfung des Stangengewichts die Stange ohne Scheiben auf dem oberen Trapezmuskel sichern und die Füße schulterbreit aufstellen.
2. Mit beiden Händen an der Stange und weichen Knien die Fersen leicht vom Boden heben.
3. Die Fersen gleichmäßig absetzen und beide Haken sichtbar einrasten lassen.
Finish and reset: Die Fersen gleichmäßig absetzen und beide Haken sichtbar einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange liegt frei vom Nacken; Nur einzeln mit direkter Fachsicherung nach sicherer Stützvariante üben und bei Schwanken sofort sichern
Quality criteria: Die Stange liegt frei vom Nacken. Nur einzeln mit direkter Fachsicherung nach sicherer Stützvariante üben und bei Schwanken sofort sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange liegt frei vom Nacken. Nur mit festem Stützgriff heben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer Stützvariante üben und bei Schwanken sofort sichern.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer Stützvariante üben und bei Schwanken sofort sichern.
Fallback: Nur mit festem Stützgriff heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Guided standing Smith machine calf raise
Summary: Raise the heels against guided resistance
Purpose: Raise the heels against guided resistance
Setup: After checking Smith machine bar weight secure the unplated bar across the upper traps with feet shoulder-width apart.
Starting position: After checking Smith machine bar weight secure the unplated bar across the upper traps with feet shoulder-width apart.
Ordered execution: 1. After checking Smith machine bar weight secure the unplated bar across the upper traps with feet shoulder-width apart.
2. Keep both hands on the bar and knees soft while lifting both heels slightly from the ground.
3. Lower both heels evenly and visually engage both hooks.
Finish and reset: Lower both heels evenly and visually engage both hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar clear of the neck; Practice individually with direct specialist spotting after a secure supported raise and secure immediately for swaying
Quality criteria: Keep the bar clear of the neck. Practice individually with direct specialist spotting after a secure supported raise and secure immediately for swaying.
Common mistakes and corrections: Control is lost. → Keep the bar clear of the neck. Use only fixed hand support.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure supported raise and secure immediately for swaying.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure supported raise and secure immediately for swaying.
Fallback: Use only fixed hand support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith bar on upper traps attached to vertical rails. Feet planted, lift heels slightly then lower.'),
  ('named/walnut/raised-v1.png','d75e3019a6305db82668916eed9106c1b493a9debccf3120084f40da3a436e75',2172,724,'smith toe raise','1396','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a2de9faf-aedf-4fe9-84ad-b7ec4344f307

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben auf der Trittfläche der Multipresse
Summary: Die Fersen auf einer erhöhten Standfläche steuern
Purpose: Die Fersen auf einer erhöhten Standfläche steuern
Setup: Auf der fest montierten Wadenplattform der Multipresse beide Vorfüße sicher aufsetzen und die festen Griffe fassen und die Stange verriegelt lassen.
Starting position: Auf der fest montierten Wadenplattform der Multipresse beide Vorfüße sicher aufsetzen und die festen Griffe fassen und die Stange verriegelt lassen.
Ordered execution: 1. Auf der fest montierten Wadenplattform der Multipresse beide Vorfüße sicher aufsetzen und die festen Griffe fassen und die Stange verriegelt lassen.
2. Mit leicht gebeugten Knien die Fersen aus neutraler Stellung etwas anheben.
3. Bis zur neutralen Fußstellung senken und vor dem Abstieg den sicheren Stand prüfen.
Finish and reset: Bis zur neutralen Fußstellung senken und vor dem Abstieg den sicheren Stand prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Vorfüße bleiben vollständig unterstützt; Nur einzeln unter direkter Fachaufsicht nach Prüfung der zugelassenen Plattform üben und bei Rutschen stoppen
Quality criteria: Beide Vorfüße bleiben vollständig unterstützt. Nur einzeln unter direkter Fachaufsicht nach Prüfung der zugelassenen Plattform üben und bei Rutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Vorfüße bleiben vollständig unterstützt. Auf dem Boden üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach Prüfung der zugelassenen Plattform üben und bei Rutschen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach Prüfung der zugelassenen Plattform üben und bei Rutschen stoppen.
Fallback: Auf dem Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Smith frame calf raise on a fixed platform
Summary: Control heel elevation on a raised surface
Purpose: Control heel elevation on a raised surface
Setup: Place both forefeet securely on the built-in Smith machine calf platform and take the fixed handles with the bar locked.
Starting position: Place both forefeet securely on the built-in Smith machine calf platform and take the fixed handles with the bar locked.
Ordered execution: 1. Place both forefeet securely on the built-in Smith machine calf platform and take the fixed handles with the bar locked.
2. Keep knees slightly bent and lift the heels a little from neutral.
3. Lower to neutral ankles and check footing before stepping down.
Finish and reset: Lower to neutral ankles and check footing before stepping down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both forefeet fully supported; Practice individually under direct specialist supervision after checking the approved platform and stop for slipping
Quality criteria: Keep both forefeet fully supported. Practice individually under direct specialist supervision after checking the approved platform and stop for slipping.
Common mistakes and corrections: Control is lost. → Keep both forefeet fully supported. Practice on the floor.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after checking the approved platform and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after checking the approved platform and stop for slipping.
Fallback: Practice on the floor
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hold fixed frame handles. Locked bar clear. Feet on built-in solid raised platform, lift then lower heels.'),
  ('named/walnut/split-v1.png','cf78e387a0de130682806ec2efba24d9ba6dea61c55220b18606f84ea801ab1b',2172,724,'smith single leg split squat','0768','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aede71c9-5f8a-4e26-a49a-e5180a8c7025

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Gestützte Schrittkniebeuge mit erhöhtem hinterem Fuß an der Multipresse
Summary: Das vordere Bein bei festem Handkontakt kräftigen
Purpose: Das vordere Bein bei festem Handkontakt kräftigen
Setup: Die festen Griffe der gesicherten Multipresse fassen und den hinteren Fuß auf eine niedrige kippsichere Flachbank legen.
Starting position: Die festen Griffe der gesicherten Multipresse fassen und den hinteren Fuß auf eine niedrige kippsichere Flachbank legen.
Ordered execution: 1. Die festen Griffe der gesicherten Multipresse fassen und den hinteren Fuß auf eine niedrige kippsichere Flachbank legen.
2. Bei fester vorderer Sohle beide Knie etwas beugen und das Becken senkrecht senken.
3. Über den vorderen Fuß aufrichten und vor dem Wechsel beide Füße absetzen.
Finish and reset: Über den vorderen Fuß aufrichten und vor dem Wechsel beide Füße absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt verriegelt; Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand am Boden üben und bei Beckenkippen stoppen
Quality criteria: Die Stange bleibt verriegelt. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand am Boden üben und bei Beckenkippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt verriegelt. Beide Füße am Boden lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand am Boden üben und bei Beckenkippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand am Boden üben und bei Beckenkippen stoppen.
Fallback: Beide Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported rear-foot elevated split squat at the Smith frame
Summary: Strengthen the front leg with fixed hand support
Purpose: Strengthen the front leg with fixed hand support
Setup: Take the fixed handles of a secured Smith machine and rest the rear foot on a low stable flat bench.
Starting position: Take the fixed handles of a secured Smith machine and rest the rear foot on a low stable flat bench.
Ordered execution: 1. Take the fixed handles of a secured Smith machine and rest the rear foot on a low stable flat bench.
2. Keep the front sole planted and bend both knees a little to lower the pelvis vertically.
3. Rise through the front foot and plant both feet before switching.
Finish and reset: Rise through the front foot and plant both feet before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked; Practice individually under direct specialist supervision after a secure floor split stance and stop for pelvic tilt
Quality criteria: Keep the bar locked. Practice individually under direct specialist supervision after a secure floor split stance and stop for pelvic tilt.
Common mistakes and corrections: Control is lost. → Keep the bar locked. Keep both feet on the floor.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure floor split stance and stop for pelvic tilt.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure floor split stance and stop for pelvic tilt.
Fallback: Keep both feet on the floor
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands on fixed handles of Smith machine, bar locked clear. Rear foot on low bench behind, shallow split squat then rise.'),
  ('named/walnut/step-v1.png','72d49892ab4d8c3643fb6d1bf7780df4d7921a5456f7fec322bb1c65844f616a',2172,724,'smith sprint lunge','0769','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 275de650-d9cc-497f-b240-158724e3cb37

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Waden / Calves, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Gestützter Rückwärtsschritt mit Kniehub an der Multipresse
Summary: Den Wechsel vom Ausfallschritt zum Einbeinstand kontrollieren
Purpose: Den Wechsel vom Ausfallschritt zum Einbeinstand kontrollieren
Setup: Vor der gesicherten Multipresse beide festen Griffe fassen und einen kurzen Schritt zurück auf den Boden setzen.
Starting position: Vor der gesicherten Multipresse beide festen Griffe fassen und einen kurzen Schritt zurück auf den Boden setzen.
Ordered execution: 1. Vor der gesicherten Multipresse beide festen Griffe fassen und einen kurzen Schritt zurück auf den Boden setzen.
2. Die Knie leicht beugen und über den vorderen Fuß aufrichten und das hintere Knie ein kleines Stück anheben.
3. Den Fuß neben den Standfuß setzen und beim nächsten Versuch wechseln.
Finish and reset: Den Fuß neben den Standfuß setzen und beim nächsten Versuch wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben frei von der verriegelten Stange; Nur einzeln unter direkter Aufsicht nach sicherem Rückwärtsschritt üben und bei Schwanken abbrechen
Quality criteria: Die Füße bleiben frei von der verriegelten Stange. Nur einzeln unter direkter Aufsicht nach sicherem Rückwärtsschritt üben und bei Schwanken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben frei von der verriegelten Stange. Den Kniehub weglassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem Rückwärtsschritt üben und bei Schwanken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem Rückwärtsschritt üben und bei Schwanken abbrechen.
Fallback: Den Kniehub weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported reverse step to knee lift at the Smith frame
Summary: Control the transition from lunge to one-leg stance
Purpose: Control the transition from lunge to one-leg stance
Setup: Face a secured Smith machine and take both fixed handles and step a short way back on the floor.
Starting position: Face a secured Smith machine and take both fixed handles and step a short way back on the floor.
Ordered execution: 1. Face a secured Smith machine and take both fixed handles and step a short way back on the floor.
2. Bend knees slightly then rise through the front foot and bring the rear knee a short way forward and up.
3. Plant the foot beside the standing foot and alternate on the next attempt.
Finish and reset: Plant the foot beside the standing foot and alternate on the next attempt.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet clear of the locked bar; Practice individually under direct supervision after a secure reverse step and stop for swaying
Quality criteria: Keep feet clear of the locked bar. Practice individually under direct supervision after a secure reverse step and stop for swaying.
Common mistakes and corrections: Control is lost. → Keep feet clear of the locked bar. Omit the knee lift.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure reverse step and stop for swaying.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure reverse step and stop for swaying.
Fallback: Omit the knee lift
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Holding fixed handles of Smith frame bar locked clear. Step one foot back on ground, rise lifting knee forward, feet together.'),
  ('named/walnut/squat-v1.png','48daa05dbf1b79981b519880b9c71d20d93211b75d1edd42576a55c3df51c92f',2172,724,'smith squat','0770','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3cc111be-d60e-4069-94ad-06fc32c3956f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Schulterbreite Kniebeuge an der Multipresse
Summary: Knie und Hüfte im geführten Stand gemeinsam strecken
Purpose: Knie und Hüfte im geführten Stand gemeinsam strecken
Setup: An der Multipresse die leichte Stange ohne Scheiben auf dem oberen Trapezmuskel mit beiden Händen sichern und die Füße schulterbreit aufsetzen.
Starting position: An der Multipresse die leichte Stange ohne Scheiben auf dem oberen Trapezmuskel mit beiden Händen sichern und die Füße schulterbreit aufsetzen.
Ordered execution: 1. An der Multipresse die leichte Stange ohne Scheiben auf dem oberen Trapezmuskel mit beiden Händen sichern und die Füße schulterbreit aufsetzen.
2. Ohne Schritt unter der Stange Hüfte und Knie bis zur sicheren Tiefe beugen.
3. Über beide ganzen Füße aufstehen und beide Haken sichtbar einrasten lassen.
Finish and reset: Über beide ganzen Füße aufstehen und beide Haken sichtbar einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen den Fußspitzen; Nur einzeln mit direkter Fachsicherung nach sicherer freier Kniebeuge üben und bei Fersenhebung stoppen
Quality criteria: Die Knie folgen den Fußspitzen. Nur einzeln mit direkter Fachsicherung nach sicherer freier Kniebeuge üben und bei Fersenhebung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen den Fußspitzen. Die Tiefe verringern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer freier Kniebeuge üben und bei Fersenhebung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer freier Kniebeuge üben und bei Fersenhebung stoppen.
Fallback: Die Tiefe verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width Smith machine squat
Summary: Extend the knees and hips together on a guided path
Purpose: Extend the knees and hips together on a guided path
Setup: Secure a light unplated Smith bar across the upper traps with both hands and plant the feet shoulder-width apart.
Starting position: Secure a light unplated Smith bar across the upper traps with both hands and plant the feet shoulder-width apart.
Ordered execution: 1. Secure a light unplated Smith bar across the upper traps with both hands and plant the feet shoulder-width apart.
2. Stay in place under the bar and bend hips and knees to a stable depth.
3. Stand through both whole feet and visually check both hooks engage.
Finish and reset: Stand through both whole feet and visually check both hooks engage.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees toward toes; Practice individually with direct specialist spotting after a secure free squat and stop if heels lift
Quality criteria: Track knees toward toes. Practice individually with direct specialist spotting after a secure free squat and stop if heels lift.
Common mistakes and corrections: Control is lost. → Track knees toward toes. Reduce depth.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure free squat and stop if heels lift.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure free squat and stop if heels lift.
Fallback: Reduce depth
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith machine guided unplated bar on upper traps. Shoulder width feet, shallow squat, stand.'),
  ('named/walnut/front-v1.png','01d29f3489469c10455f3b76851839e218bbf70aae95daf95069fbb1ddb89002',2172,724,'smith front squat (clean grip)','1433','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6867659f-d9f7-44cf-87aa-ae3bd2f178ff

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Frontkniebeuge im Umsetzgriff an der Multipresse
Summary: Die vordere Ablage in einer kurzen Kniebeuge halten
Purpose: Die vordere Ablage in einer kurzen Kniebeuge halten
Setup: An der Multipresse die leichte Stange ohne Scheiben vorn auf beiden Schultern im geprüften Umsetzgriff halten und die Ellenbogen vorführen.
Starting position: An der Multipresse die leichte Stange ohne Scheiben vorn auf beiden Schultern im geprüften Umsetzgriff halten und die Ellenbogen vorführen.
Ordered execution: 1. An der Multipresse die leichte Stange ohne Scheiben vorn auf beiden Schultern im geprüften Umsetzgriff halten und die Ellenbogen vorführen.
2. Mit ruhigen Füßen die Knie und Hüfte ein kurzes Stück beugen und die Brust aufrecht halten.
3. Gleichmäßig aufstehen und die Stange beidseits sicher einrasten lassen.
Finish and reset: Gleichmäßig aufstehen und die Stange beidseits sicher einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt frei vom Hals; Nur einzeln mit direkter Fachsicherung nach sicherer Frontablage und Verriegelung üben und bei sinkenden Ellenbogen stoppen
Quality criteria: Die Stange bleibt frei vom Hals. Nur einzeln mit direkter Fachsicherung nach sicherer Frontablage und Verriegelung üben und bei sinkenden Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt frei vom Hals. Nur die Ablage proben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer Frontablage und Verriegelung üben und bei sinkenden Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer Frontablage und Verriegelung üben und bei sinkenden Ellenbogen stoppen.
Fallback: Nur die Ablage proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Clean-grip Smith front squat
Summary: Maintain the front rack in a shallow squat
Purpose: Maintain the front rack in a shallow squat
Setup: Support a light unplated Smith bar on the front shoulders with a tested clean grip and elbows forward.
Starting position: Support a light unplated Smith bar on the front shoulders with a tested clean grip and elbows forward.
Ordered execution: 1. Support a light unplated Smith bar on the front shoulders with a tested clean grip and elbows forward.
2. Keep feet still and chest tall and bend the knees and hips a short way.
3. Rise evenly and secure both bar hooks.
Finish and reset: Rise evenly and secure both bar hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar clear of the throat; Practice individually with direct specialist spotting after a stable front rack and locking rehearsal and stop if elbows drop
Quality criteria: Keep the bar clear of the throat. Practice individually with direct specialist spotting after a stable front rack and locking rehearsal and stop if elbows drop.
Common mistakes and corrections: Control is lost. → Keep the bar clear of the throat. Rehearse just the rack position.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a stable front rack and locking rehearsal and stop if elbows drop.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a stable front rack and locking rehearsal and stop if elbows drop.
Fallback: Rehearse just the rack position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith machine guided bar on front shoulders, elbows forward. Small front squat, stand.'),
  ('named/walnut/hack-v1.png','744d74347d1a9680e43a1486ef2ef8c7a5477ec4b018a7d191c1788fca67356d',2172,724,'smith hack squat','0755','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fbcb2c7f-dc26-4ff1-abc0-18db0021840a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit leicht vorversetzten Füßen an der Multipresse
Summary: Die Kniestreckung bei aufrechtem Rumpf kräftigen
Purpose: Die Kniestreckung bei aufrechtem Rumpf kräftigen
Setup: An der Multipresse nach Prüfung der Schienenrichtung die Füße leicht vor der Stangenlinie aufsetzen und die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern.
Starting position: An der Multipresse nach Prüfung der Schienenrichtung die Füße leicht vor der Stangenlinie aufsetzen und die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern.
Ordered execution: 1. An der Multipresse nach Prüfung der Schienenrichtung die Füße leicht vor der Stangenlinie aufsetzen und die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern.
2. Mit aufrechtem Rumpf die Knie kontrolliert beugen und beide Sohlen fest lassen.
3. Über beide Füße aufstehen und die Stange beidseits verriegeln.
Finish and reset: Über beide Füße aufstehen und die Stange beidseits verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen den Fußspitzen; Nur einzeln mit direkter Fachsicherung nach sicherem Standardstand üben und bei Rutschen abbrechen
Quality criteria: Die Knie folgen den Fußspitzen. Nur einzeln mit direkter Fachsicherung nach sicherem Standardstand üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen den Fußspitzen. Die Beugung verkleinern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherem Standardstand üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherem Standardstand üben und bei Rutschen abbrechen.
Fallback: Die Beugung verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Smith squat with feet slightly forward
Summary: Strengthen knee extension with the trunk upright
Purpose: Strengthen knee extension with the trunk upright
Setup: After checking Smith rail direction plant both feet slightly ahead of the bar line and secure a light unplated bar across the upper traps.
Starting position: After checking Smith rail direction plant both feet slightly ahead of the bar line and secure a light unplated bar across the upper traps.
Ordered execution: 1. After checking Smith rail direction plant both feet slightly ahead of the bar line and secure a light unplated bar across the upper traps.
2. Keep the trunk tall and bend knees with control while both soles stay planted.
3. Stand through both feet and lock the bar on both sides.
Finish and reset: Stand through both feet and lock the bar on both sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align knees with toes; Practice individually with direct specialist spotting after a stable standard stance and stop for slipping
Quality criteria: Align knees with toes. Practice individually with direct specialist spotting after a stable standard stance and stop for slipping.
Common mistakes and corrections: Control is lost. → Align knees with toes. Reduce the bend.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a stable standard stance and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a stable standard stance and stop for slipping.
Fallback: Reduce the bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith machine bar on upper traps, feet slightly ahead of bar. Upright half squat then stand.'),
  ('named/walnut/sumo-v1.png','562243ad559b977900f7b7d7a430070bac246d09717cc9c056c9f86cff2f2fb7',2172,724,'smith sumo squat','3142','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 829dc951-9be1-463f-bea3-a2c0fcab613a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Breite Kniebeuge an der Multipresse
Summary: Die Hüfte aus breitem Stand strecken
Purpose: Die Hüfte aus breitem Stand strecken
Setup: An der Multipresse die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern und die Füße etwas breiter als die Schultern mit leicht geöffneten Spitzen aufstellen.
Starting position: An der Multipresse die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern und die Füße etwas breiter als die Schultern mit leicht geöffneten Spitzen aufstellen.
Ordered execution: 1. An der Multipresse die leichte Stange ohne Scheiben oben auf dem Trapezmuskel sichern und die Füße etwas breiter als die Schultern mit leicht geöffneten Spitzen aufstellen.
2. Becken kontrolliert senken und die Knie in Fußrichtung beugen.
3. Über beide Füße aufrichten und beide Haken sicher einrasten lassen.
Finish and reset: Über beide Füße aufrichten und beide Haken sicher einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben am Boden; Nur einzeln mit direkter Fachsicherung nach stabiler breiter Kniebeuge ohne Last üben und bei Einknicken stoppen
Quality criteria: Die Fersen bleiben am Boden. Nur einzeln mit direkter Fachsicherung nach stabiler breiter Kniebeuge ohne Last üben und bei Einknicken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben am Boden. Den Stand etwas verengen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach stabiler breiter Kniebeuge ohne Last üben und bei Einknicken stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach stabiler breiter Kniebeuge ohne Last üben und bei Einknicken stoppen.
Fallback: Den Stand etwas verengen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide Smith machine squat
Summary: Extend the hips from a wide stance
Purpose: Extend the hips from a wide stance
Setup: Secure a light unplated Smith bar across the upper traps with feet wider than shoulders and toes slightly out.
Starting position: Secure a light unplated Smith bar across the upper traps with feet wider than shoulders and toes slightly out.
Ordered execution: 1. Secure a light unplated Smith bar across the upper traps with feet wider than shoulders and toes slightly out.
2. Lower the pelvis with control and bend the knees in line with the feet.
3. Stand through both feet and engage both hooks securely.
Finish and reset: Stand through both feet and engage both hooks securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels down; Practice individually with direct specialist spotting after a stable unloaded wide squat and stop for knee collapse
Quality criteria: Keep heels down. Practice individually with direct specialist spotting after a stable unloaded wide squat and stop for knee collapse.
Common mistakes and corrections: Control is lost. → Keep heels down. Narrow the stance slightly.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a stable unloaded wide squat and stop for knee collapse.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a stable unloaded wide squat and stop for knee collapse.
Fallback: Narrow the stance slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith bar supported on upper traps, wide stance, squat then stand.'),
  ('named/walnut/hinge-v1.png','3823262a093c9f3b425bf8132ff8321c131e04ba0e92ed3c53ca5439fc01e12f',2172,724,'smith bent knee good morning','0749','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e06ad0e9-e188-4c43-a7fa-7f9334136dd3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Gestützter Hüftknick an der gesicherten Multipresse
Summary: Die Hüfte bei ruhigem Rücken nach hinten führen
Purpose: Die Hüfte bei ruhigem Rücken nach hinten führen
Setup: Mit weichen Knien vor der verriegelten Multipresse stehen und die festen Griffe beidseits fassen.
Starting position: Mit weichen Knien vor der verriegelten Multipresse stehen und die festen Griffe beidseits fassen.
Ordered execution: 1. Mit weichen Knien vor der verriegelten Multipresse stehen und die festen Griffe beidseits fassen.
2. Die Hüfte ein Stück nach hinten schieben und den langen Oberkörper aus der Hüfte nach vorn neigen.
3. Über die Hüftstreckung zum aufrechten Stand zurückkehren.
Finish and reset: Über die Hüftstreckung zum aufrechten Stand zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt verriegelt und frei vom Rücken; Nur einzeln unter direkter Aufsicht nach stabilem Stand üben und bei Rundrücken stoppen
Quality criteria: Die Stange bleibt verriegelt und frei vom Rücken. Nur einzeln unter direkter Aufsicht nach stabilem Stand üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt verriegelt und frei vom Rücken. Weniger weit vorbeugen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Stand üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Stand üben und bei Rundrücken stoppen.
Fallback: Weniger weit vorbeugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported hip hinge at a locked Smith machine
Summary: Send hips back with a steady spine
Purpose: Send hips back with a steady spine
Setup: Stand with soft knees facing the locked Smith machine and take both fixed handles.
Starting position: Stand with soft knees facing the locked Smith machine and take both fixed handles.
Ordered execution: 1. Stand with soft knees facing the locked Smith machine and take both fixed handles.
2. Send hips a short way back and lean a long torso forward from the hips.
3. Extend the hips to return upright.
Finish and reset: Extend the hips to return upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked and clear of the back; Practice individually under direct supervision after a stable stance and stop for back rounding
Quality criteria: Keep the bar locked and clear of the back. Practice individually under direct supervision after a stable stance and stop for back rounding.
Common mistakes and corrections: Control is lost. → Keep the bar locked and clear of the back. Use a shallower hinge.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable stance and stop for back rounding.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable stance and stop for back rounding.
Fallback: Use a shallower hinge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands on fixed handles of Smith frame, bar locked high away. Stand, hinge hips back with long back, stand.'),
  ('named/walnut/lift-v1.png','da571e4025c420b425487d131b6f6ba4d2fc07611492af22dc40ba027fd4e2d0',2172,724,'smith deadlift','0752','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 257f62d5-73e8-4e0a-ab25-13f0c01a4753

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kurzes Kreuzheben an der Multipresse
Summary: Die Hüfte bei körpernaher Stange strecken
Purpose: Die Hüfte bei körpernaher Stange strecken
Setup: Vor der Multipresse mit der leichten Stange ohne Scheiben knapp oberhalb der Knie die Hüfte beugen und die Stange im schulterbreiten Obergriff fassen.
Starting position: Vor der Multipresse mit der leichten Stange ohne Scheiben knapp oberhalb der Knie die Hüfte beugen und die Stange im schulterbreiten Obergriff fassen.
Ordered execution: 1. Vor der Multipresse mit der leichten Stange ohne Scheiben knapp oberhalb der Knie die Hüfte beugen und die Stange im schulterbreiten Obergriff fassen.
2. Mit langen Armen Hüfte und Knie gleichmäßig strecken und aufrecht stehen.
3. Hüfte zurückführen und die Stange körpernah absenken und beidseits sichern.
Finish and reset: Hüfte zurückführen und die Stange körpernah absenken und beidseits sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt lang; Nur einzeln mit direkter Fachsicherung nach sicherem Hüftknick und Stopp üben und bei Rundrücken abbrechen
Quality criteria: Der Rücken bleibt lang. Nur einzeln mit direkter Fachsicherung nach sicherem Hüftknick und Stopp üben und bei Rundrücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt lang. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherem Hüftknick und Stopp üben und bei Rundrücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherem Hüftknick und Stopp üben und bei Rundrücken abbrechen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range Smith deadlift
Summary: Extend the hips with the bar close
Purpose: Extend the hips with the bar close
Setup: Face the Smith machine with a light unplated bar just above knee height and hinge to take a shoulder-width overhand grip.
Starting position: Face the Smith machine with a light unplated bar just above knee height and hinge to take a shoulder-width overhand grip.
Ordered execution: 1. Face the Smith machine with a light unplated bar just above knee height and hinge to take a shoulder-width overhand grip.
2. Keep arms long and straighten hips and knees evenly to stand upright.
3. Send hips back and lower the bar close to the legs before securing both sides.
Finish and reset: Send hips back and lower the bar close to the legs before securing both sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain a long spine; Practice individually with direct specialist spotting after a secure hinge and stop rehearsal and stop if the back rounds
Quality criteria: Maintain a long spine. Practice individually with direct specialist spotting after a secure hinge and stop rehearsal and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Maintain a long spine. Shorten the range.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure hinge and stop rehearsal and stop if the back rounds.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure hinge and stop rehearsal and stop if the back rounds.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith machine bar above knees, hinge, stand upright arms straight bar at thighs, hinge again.'),
  ('named/walnut/hip-v1.png','fc868be60295beb84dc09c0481b3669d60a2ac2d6a819894be87125d94fb6978',2172,724,'smith hip raise','0756','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4fcd7243-7b78-4802-8606-064c2f059ef7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenheben mit Bankstütz an der gesicherten Multipresse
Summary: Die Hüfte mit bodenfesten Füßen strecken
Purpose: Die Hüfte mit bodenfesten Füßen strecken
Setup: Mit dem oberen Rücken an einer standsicheren Flachbank vor der verriegelten Multipresse abstützen und die Füße hüftbreit aufstellen und die Arme vor der Brust kreuzen.
Starting position: Mit dem oberen Rücken an einer standsicheren Flachbank vor der verriegelten Multipresse abstützen und die Füße hüftbreit aufstellen und die Arme vor der Brust kreuzen.
Ordered execution: 1. Mit dem oberen Rücken an einer standsicheren Flachbank vor der verriegelten Multipresse abstützen und die Füße hüftbreit aufstellen und die Arme vor der Brust kreuzen.
2. Die Hüfte anheben bis Knie und Schultern mit dem Becken eine Linie bilden.
3. Langsam absenken und die Füße dabei fest stehen lassen.
Finish and reset: Langsam absenken und die Füße dabei fest stehen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt gesichert außerhalb des Bewegungswegs; Nur einzeln unter direkter Aufsicht nach Prüfung der Bank üben und bei Verrutschen stoppen
Quality criteria: Die Stange bleibt gesichert außerhalb des Bewegungswegs. Nur einzeln unter direkter Aufsicht nach Prüfung der Bank üben und bei Verrutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt gesichert außerhalb des Bewegungswegs. Den Hub verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach Prüfung der Bank üben und bei Verrutschen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach Prüfung der Bank üben und bei Verrutschen stoppen.
Fallback: Den Hub verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bench hip raise beside a secured Smith machine
Summary: Extend the hips with feet firmly planted
Purpose: Extend the hips with feet firmly planted
Setup: Brace the upper back against a stable flat bench in front of a locked Smith machine and plant feet hip-width apart with arms crossed.
Starting position: Brace the upper back against a stable flat bench in front of a locked Smith machine and plant feet hip-width apart with arms crossed.
Ordered execution: 1. Brace the upper back against a stable flat bench in front of a locked Smith machine and plant feet hip-width apart with arms crossed.
2. Lift the hips until pelvis and knees align with the shoulders.
3. Lower slowly keeping both feet planted.
Finish and reset: Lower slowly keeping both feet planted.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked outside the movement path; Practice individually under direct supervision after checking bench stability and stop for sliding
Quality criteria: Keep the bar locked outside the movement path. Practice individually under direct supervision after checking bench stability and stop for sliding.
Common mistakes and corrections: Control is lost. → Keep the bar locked outside the movement path. Reduce the lift.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after checking bench stability and stop for sliding.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after checking bench stability and stop for sliding.
Fallback: Reduce the lift
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upper back supported on low flat bench in front of Smith rack, bar locked high away, arms crossed. Raise hips then lower.'),
  ('named/walnut/plate-v1.png','6a2e8fc96daa1a4abdbeaa54d342cd9bb8ed60cd5afceac04f6b30cb9c44dd2a',2172,724,'smith leg press','0760','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4498c0b8-d304-4a99-99d8-d46a88bc479e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beinpresse am zugelassenen Fußplattenmodul der Multipresse
Summary: Die Beine an einer geführten Druckplatte strecken
Purpose: Die Beine an einer geführten Druckplatte strecken
Setup: Nur am zugelassenen Beinpressenmodul der Multipresse den Sitz einstellen und mit gestütztem Rücken beide Füße schulterbreit auf die breite Fußplatte stellen.
Starting position: Nur am zugelassenen Beinpressenmodul der Multipresse den Sitz einstellen und mit gestütztem Rücken beide Füße schulterbreit auf die breite Fußplatte stellen.
Ordered execution: 1. Nur am zugelassenen Beinpressenmodul der Multipresse den Sitz einstellen und mit gestütztem Rücken beide Füße schulterbreit auf die breite Fußplatte stellen.
2. Bei geringem Widerstand die Platte gleichmäßig wegdrücken und die Knie leicht gebeugt lassen.
3. Bei aufliegendem Becken zur Startposition zurückkehren und das Modul sichern.
Finish and reset: Bei aufliegendem Becken zur Startposition zurückkehren und das Modul sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sohlen bleiben auf der Fußplatte und frei von der Stange; Nur einzeln mit direkter Fachsicherung nach Einweisung am Fußplattenmodul üben und bei Kontaktverlust abbrechen
Quality criteria: Beide Sohlen bleiben auf der Fußplatte und frei von der Stange. Nur einzeln mit direkter Fachsicherung nach Einweisung am Fußplattenmodul üben und bei Kontaktverlust abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sohlen bleiben auf der Fußplatte und frei von der Stange. Nur den Aufbau ohne Druck proben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach Einweisung am Fußplattenmodul üben und bei Kontaktverlust abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach Einweisung am Fußplattenmodul üben und bei Kontaktverlust abbrechen.
Fallback: Nur den Aufbau ohne Druck proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Leg press on an approved Smith machine footplate module
Summary: Extend both legs against a guided footplate
Purpose: Extend both legs against a guided footplate
Setup: Use only a dedicated approved Smith leg press attachment and adjust the seat with back supported and both feet shoulder-width apart on the broad footplate.
Starting position: Use only a dedicated approved Smith leg press attachment and adjust the seat with back supported and both feet shoulder-width apart on the broad footplate.
Ordered execution: 1. Use only a dedicated approved Smith leg press attachment and adjust the seat with back supported and both feet shoulder-width apart on the broad footplate.
2. Use light resistance and press the plate away evenly with knees remaining slightly bent.
3. Keep the pelvis supported while returning to the start and secure the attachment.
Finish and reset: Keep the pelvis supported while returning to the start and secure the attachment.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both soles on the footplate and clear of the bar; Practice individually with direct specialist spotting after instruction on the footplate module and stop for loss of contact
Quality criteria: Keep both soles on the footplate and clear of the bar. Practice individually with direct specialist spotting after instruction on the footplate module and stop for loss of contact.
Common mistakes and corrections: Control is lost. → Keep both soles on the footplate and clear of the bar. Rehearse setup only without pressing.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after instruction on the footplate module and stop for loss of contact.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after instruction on the footplate module and stop for loss of contact.
Fallback: Rehearse setup only without pressing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Dedicated horizontal leg press seat with large flat rectangular footplate integrated into Smith machine frame. Feet push only on wide plate, both knees extend softly then bend. No feet touching bar.'),
  ('named/walnut/shrug-v1.png','a1ab85abb572e05ef22d44fcbd0035f7bdfcf4954d561dd727f76b79feed2d4f',2172,724,'smith shrug','0767','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 78c521dd-5a60-41a8-b2d5-718ca0027301

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Geführtes Schulterheben vor dem Körper an der Multipresse
Summary: Die Schultern bei langen Armen anheben
Purpose: Die Schultern bei langen Armen anheben
Setup: An der Multipresse aufrecht stehen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Oberschenkeln halten.
Starting position: An der Multipresse aufrecht stehen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Oberschenkeln halten.
Ordered execution: 1. An der Multipresse aufrecht stehen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Oberschenkeln halten.
2. Beide Schultern gerade nach oben ziehen und dabei die Arme lang lassen.
3. Langsam absenken und die Stange in beide Haken einrasten lassen.
Finish and reset: Langsam absenken und die Stange in beide Haken einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt ruhig; Nur einzeln mit direkter Fachsicherung nach sicherem Griff üben und bei Nackendruck stoppen
Quality criteria: Der Kopf bleibt ruhig. Nur einzeln mit direkter Fachsicherung nach sicherem Griff üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt ruhig. Ohne Stange heben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherem Griff üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherem Griff üben und bei Nackendruck stoppen.
Fallback: Ohne Stange heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front Smith bar shrug
Summary: Elevate the shoulders with long arms
Purpose: Elevate the shoulders with long arms
Setup: Stand tall at a Smith machine holding a light unplated bar in front of the thighs with an overhand grip just outside shoulder width.
Starting position: Stand tall at a Smith machine holding a light unplated bar in front of the thighs with an overhand grip just outside shoulder width.
Ordered execution: 1. Stand tall at a Smith machine holding a light unplated bar in front of the thighs with an overhand grip just outside shoulder width.
2. Lift both shoulders straight up keeping arms long.
3. Lower slowly and engage both bar hooks.
Finish and reset: Lower slowly and engage both bar hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head still; Practice individually with direct specialist spotting after a secure grip and stop for neck pressure
Quality criteria: Keep the head still. Practice individually with direct specialist spotting after a secure grip and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the head still. Shrug without the bar.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure grip and stop for neck pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure grip and stop for neck pressure.
Fallback: Shrug without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith bar in front of thighs on rails. Long arms throughout, shrug then release.'),
  ('named/walnut/row-v1.png','7d7fcba2ea9a198bfa864d812f1147aa7f0e8b49e7fc977061e389b7d2b3650d',2172,724,'smith bent over row','1359','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7c281add-80e6-4e2a-afb4-e53f9a826428

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern im Obergriff an der Multipresse
Summary: Den oberen Rücken in stabiler Vorlage kräftigen
Purpose: Den oberen Rücken in stabiler Vorlage kräftigen
Setup: An der Multipresse mit weichen Knien aus der Hüfte vorbeugen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff fassen.
Starting position: An der Multipresse mit weichen Knien aus der Hüfte vorbeugen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff fassen.
Ordered execution: 1. An der Multipresse mit weichen Knien aus der Hüfte vorbeugen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit im Obergriff fassen.
2. Die Ellenbogen nach hinten führen und die Stange in Richtung untere Brust ziehen.
3. Die Arme langsam senken und die Stange beidseits sicher einhängen.
Finish and reset: Die Arme langsam senken und die Stange beidseits sicher einhängen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt lang; Nur einzeln mit direkter Fachsicherung nach stabiler Hüftbeuge üben und bei Aufrichten im Zug stoppen
Quality criteria: Der Rücken bleibt lang. Nur einzeln mit direkter Fachsicherung nach stabiler Hüftbeuge üben und bei Aufrichten im Zug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt lang. Weniger weit vorbeugen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach stabiler Hüftbeuge üben und bei Aufrichten im Zug stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach stabiler Hüftbeuge üben und bei Aufrichten im Zug stoppen.
Fallback: Weniger weit vorbeugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand bent-over Smith row
Summary: Strengthen the upper back in a stable hinge
Purpose: Strengthen the upper back in a stable hinge
Setup: Hinge with soft knees at a Smith machine and take a light unplated bar with an overhand grip just outside shoulder width.
Starting position: Hinge with soft knees at a Smith machine and take a light unplated bar with an overhand grip just outside shoulder width.
Ordered execution: 1. Hinge with soft knees at a Smith machine and take a light unplated bar with an overhand grip just outside shoulder width.
2. Draw elbows back and pull toward the lower chest.
3. Lower the arms slowly and engage the hooks securely on both sides.
Finish and reset: Lower the arms slowly and engage the hooks securely on both sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long spine; Practice individually with direct specialist spotting after a stable hinge and stop if the trunk rises during the pull
Quality criteria: Keep a long spine. Practice individually with direct specialist spotting after a stable hinge and stop if the trunk rises during the pull.
Common mistakes and corrections: Control is lost. → Keep a long spine. Use a shallower hinge.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a stable hinge and stop if the trunk rises during the pull.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a stable hinge and stop if the trunk rises during the pull.
Fallback: Use a shallower hinge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith bar in vertical rails. Bent over from hips. Bar below knees overhand grip, row toward chest then lower.'),
  ('named/walnut/under-v1.png','3bf7c3098cacd41ec3a96a77c3904ee51aa602a7a028ce68b7ab8c52dd6bfc04',2172,724,'smith reverse grip bent over row','1361','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0084e696-a501-40fd-9017-8b813bd1669a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern im Untergriff an der Multipresse
Summary: Die Ellenbogen nah am Rumpf nach hinten führen
Purpose: Die Ellenbogen nah am Rumpf nach hinten führen
Setup: Mit leicht gebeugten Knien an der Multipresse vorbeugen und die leichte Stange ohne Scheiben schulterbreit von unten fassen.
Starting position: Mit leicht gebeugten Knien an der Multipresse vorbeugen und die leichte Stange ohne Scheiben schulterbreit von unten fassen.
Ordered execution: 1. Mit leicht gebeugten Knien an der Multipresse vorbeugen und die leichte Stange ohne Scheiben schulterbreit von unten fassen.
2. Bei ruhigem Oberkörper beide Ellenbogen eng zurückziehen und die Stange zu den unteren Rippen führen.
3. Langsam zu langen Armen zurückkehren und die Stange beidseits verriegeln.
Finish and reset: Langsam zu langen Armen zurückkehren und die Stange beidseits verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Fachsicherung nach stabiler Untergriffprobe üben und bei Zug im Ellenbogen stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Fachsicherung nach stabiler Untergriffprobe üben und bei Zug im Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Zug verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach stabiler Untergriffprobe üben und bei Zug im Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach stabiler Untergriffprobe üben und bei Zug im Ellenbogen stoppen.
Fallback: Den Zug verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand bent-over Smith row
Summary: Draw the elbows back close to the trunk
Purpose: Draw the elbows back close to the trunk
Setup: Hinge with slightly bent knees at a Smith machine and grasp a light unplated bar from below at shoulder width.
Starting position: Hinge with slightly bent knees at a Smith machine and grasp a light unplated bar from below at shoulder width.
Ordered execution: 1. Hinge with slightly bent knees at a Smith machine and grasp a light unplated bar from below at shoulder width.
2. Hold the torso still and draw both elbows back close to the sides toward the lower ribs.
3. Return slowly to long arms and lock the bar on both sides.
Finish and reset: Return slowly to long arms and lock the bar on both sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct specialist spotting after a stable underhand rehearsal and stop for elbow strain
Quality criteria: Keep wrists straight. Practice individually with direct specialist spotting after a stable underhand rehearsal and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Shorten the pull.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a stable underhand rehearsal and stop for elbow strain.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a stable underhand rehearsal and stop for elbow strain.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith bar on rails held palms forward, hip hinge throughout. Pull to ribs then lower.'),
  ('named/walnut/tight-v1.png','56e0d080f7d3249bdd0524471d0fef4229bf8415d33f5be29774cf7c0e90c619',2172,724,'smith narrow row','0761','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 70023afd-244c-476f-945f-997276bd9567

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Enges Rudern im Obergriff an der Multipresse
Summary: Den Rücken beim schmalen Zug zum Bauch kräftigen
Purpose: Den Rücken beim schmalen Zug zum Bauch kräftigen
Setup: An der Multipresse mit weichen Knien vorbeugen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
Starting position: An der Multipresse mit weichen Knien vorbeugen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
Ordered execution: 1. An der Multipresse mit weichen Knien vorbeugen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
2. Die Ellenbogen eng führen und die Stange in Richtung Bauchnabel ziehen.
3. Die Stange ruhig absenken und in beide Haken einrasten lassen.
Finish and reset: Die Stange ruhig absenken und in beide Haken einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rumpf bleibt in der Vorlage; Nur einzeln mit direkter Fachsicherung nach sicherem Schulterbreitgriff üben und bei Handgelenkdruck abbrechen
Quality criteria: Der Rumpf bleibt in der Vorlage. Nur einzeln mit direkter Fachsicherung nach sicherem Schulterbreitgriff üben und bei Handgelenkdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rumpf bleibt in der Vorlage. Den Griff schulterbreit öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherem Schulterbreitgriff üben und bei Handgelenkdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherem Schulterbreitgriff üben und bei Handgelenkdruck abbrechen.
Fallback: Den Griff schulterbreit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close overhand Smith row
Summary: Strengthen the back during a narrow pull toward the abdomen
Purpose: Strengthen the back during a narrow pull toward the abdomen
Setup: Hinge with soft knees at a Smith machine and hold a light unplated bar from above just inside shoulder width.
Starting position: Hinge with soft knees at a Smith machine and hold a light unplated bar from above just inside shoulder width.
Ordered execution: 1. Hinge with soft knees at a Smith machine and hold a light unplated bar from above just inside shoulder width.
2. Keep elbows close and pull the bar toward the navel.
3. Lower smoothly and engage both bar hooks.
Finish and reset: Lower smoothly and engage both bar hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the torso hinged; Practice individually with direct specialist spotting after a secure shoulder-width grip and stop for wrist pressure
Quality criteria: Keep the torso hinged. Practice individually with direct specialist spotting after a secure shoulder-width grip and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep the torso hinged. Widen to shoulder width.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure shoulder-width grip and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure shoulder-width grip and stop for wrist pressure.
Fallback: Widen to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent forward throughout. Guided Smith bar narrow overhand grip, row to navel and lower.'),
  ('named/walnut/rear-v1.png','2fe425961eb86c2188798439818cc3f8e0e0ca72943471ffaeffa0b80a5883d5',2172,724,'smith rear delt row','0762','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: edc6f9b4-2427-4f78-80d4-fd39bedac55e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Breites Rudern für die hintere Schulter an der Multipresse
Summary: Die hinteren Schultern beim offenen Zug kräftigen
Purpose: Die hinteren Schultern beim offenen Zug kräftigen
Setup: An der Multipresse mit langem Rücken vorbeugen und die leichte Stange ohne Scheiben im breiten Obergriff fassen.
Starting position: An der Multipresse mit langem Rücken vorbeugen und die leichte Stange ohne Scheiben im breiten Obergriff fassen.
Ordered execution: 1. An der Multipresse mit langem Rücken vorbeugen und die leichte Stange ohne Scheiben im breiten Obergriff fassen.
2. Die Ellenbogen schräg nach außen und hinten führen und die Stange zur Brust ziehen.
3. Die Arme kontrolliert senken und die Stange sicher beidseits verriegeln.
Finish and reset: Die Arme kontrolliert senken und die Stange sicher beidseits verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Nur einzeln mit direkter Fachsicherung nach freier Armöffnung üben und bei Schulterdruck abbrechen
Quality criteria: Die Schultern bleiben tief. Nur einzeln mit direkter Fachsicherung nach freier Armöffnung üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Die Ellenbogen weniger öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Armöffnung üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Armöffnung üben und bei Schulterdruck abbrechen.
Fallback: Die Ellenbogen weniger öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide Smith rear delt row
Summary: Strengthen the rear shoulders with an open pull
Purpose: Strengthen the rear shoulders with an open pull
Setup: Hinge with a long spine at a Smith machine and hold a light unplated bar in a wide overhand grip.
Starting position: Hinge with a long spine at a Smith machine and hold a light unplated bar in a wide overhand grip.
Ordered execution: 1. Hinge with a long spine at a Smith machine and hold a light unplated bar in a wide overhand grip.
2. Guide elbows out diagonally and back and pull the bar toward the chest.
3. Lower the arms under control and lock the bar securely on both sides.
Finish and reset: Lower the arms under control and lock the bar securely on both sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders down; Practice individually with direct specialist spotting after free arm opening and stop for shoulder pressure
Quality criteria: Keep the shoulders down. Practice individually with direct specialist spotting after free arm opening and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders down. Open elbows less.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after free arm opening and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after free arm opening and stop for shoulder pressure.
Fallback: Open elbows less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Smith rail bar wide overhand grip in hinge, row elbows out then lower.'),
  ('named/walnut/one-v1.png','ed1735e15f647c7a704fb77ae7a72db45e4d912b7bbed0cbba8e5105ff57fde2',2172,724,'smith one arm row','1360','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 813e28d0-ba21-41f9-888a-2f44595ee41a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern mit festem Stützgriff an der Multipresse
Summary: Den Rumpf beim einseitigen Zug stabil halten
Purpose: Den Rumpf beim einseitigen Zug stabil halten
Setup: Neben der verriegelten Multipresse aus der Hüfte vorbeugen und eine Hand am festen Griff abstützen und die andere mit einer leichten Kurzhantel hängen lassen.
Starting position: Neben der verriegelten Multipresse aus der Hüfte vorbeugen und eine Hand am festen Griff abstützen und die andere mit einer leichten Kurzhantel hängen lassen.
Ordered execution: 1. Neben der verriegelten Multipresse aus der Hüfte vorbeugen und eine Hand am festen Griff abstützen und die andere mit einer leichten Kurzhantel hängen lassen.
2. Die Kurzhantel mit körpernahem Ellenbogen zur Hüfte ziehen und die Hüften gerade halten.
3. Langsam absenken und nach sicherer Ablage wechseln.
Finish and reset: Langsam absenken und nach sicherer Ablage wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt verriegelt und frei vom Zugweg; Nur einzeln unter direkter Aufsicht nach sicherem Handstütz üben und bei Drehung stoppen
Quality criteria: Die Stange bleibt verriegelt und frei vom Zugweg. Nur einzeln unter direkter Aufsicht nach sicherem Handstütz üben und bei Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt verriegelt und frei vom Zugweg. Ohne Hantel rudern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem Handstütz üben und bei Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem Handstütz üben und bei Drehung stoppen.
Fallback: Ohne Hantel rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm dumbbell row using the Smith frame
Summary: Steady the trunk during a one-sided row
Purpose: Steady the trunk during a one-sided row
Setup: Hinge beside a locked Smith machine with one hand braced on a fixed handle and a light dumbbell hanging in the other hand.
Starting position: Hinge beside a locked Smith machine with one hand braced on a fixed handle and a light dumbbell hanging in the other hand.
Ordered execution: 1. Hinge beside a locked Smith machine with one hand braced on a fixed handle and a light dumbbell hanging in the other hand.
2. Draw the dumbbell toward the hip with elbow tucked and hips square.
3. Lower slowly and change sides after setting down securely.
Finish and reset: Lower slowly and change sides after setting down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar locked and clear of the pull path; Practice individually under direct supervision after secure hand support and stop for rotation
Quality criteria: Keep the bar locked and clear of the pull path. Practice individually under direct supervision after secure hand support and stop for rotation.
Common mistakes and corrections: Control is lost. → Keep the bar locked and clear of the pull path. Row without a weight.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after secure hand support and stop for rotation.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after secure hand support and stop for rotation.
Fallback: Row without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bent over with one hand braced on fixed Smith frame and a single small dumbbell in other hand. Row to hip, lower. Smith bar locked clear.'),
  ('named/walnut/angled-v1.png','20e6deb9eec3f020f595fd7456528734c00a9c7d8252419f91191edb38048a86',2172,724,'smith incline shoulder raises','0759','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6a490081-d94d-4564-9f91-d6af6c6c3821

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzer aufrechter Zug an der schräg geführten Multipresse
Summary: Die Schultern bei leicht schrägem Schienenweg kontrollieren
Purpose: Die Schultern bei leicht schrägem Schienenweg kontrollieren
Setup: An einer Multipresse mit geneigten Schienen nach Einweisung in Zugrichtung stehen und die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Beinen halten.
Starting position: An einer Multipresse mit geneigten Schienen nach Einweisung in Zugrichtung stehen und die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Beinen halten.
Ordered execution: 1. An einer Multipresse mit geneigten Schienen nach Einweisung in Zugrichtung stehen und die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Beinen halten.
2. Mit leicht geöffneten Ellenbogen die Stange an der Führung nur bis zum Bauchnabel ziehen.
3. Kontrolliert absenken und beide Haken prüfen.
Finish and reset: Kontrolliert absenken und beide Haken prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben tief unter den Schultern; Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen
Quality criteria: Die Ellenbogen bleiben tief unter den Schultern. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben tief unter den Schultern. Nur wenige Zentimeter ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Fallback: Nur wenige Zentimeter ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short upright pull on angled Smith rails
Summary: Control shoulder action on a slightly angled rail path
Purpose: Control shoulder action on a slightly angled rail path
Setup: Stand at a slanted Smith machine after instruction on rail direction and hold a light unplated bar before the thighs in a slightly wider overhand grip.
Starting position: Stand at a slanted Smith machine after instruction on rail direction and hold a light unplated bar before the thighs in a slightly wider overhand grip.
Ordered execution: 1. Stand at a slanted Smith machine after instruction on rail direction and hold a light unplated bar before the thighs in a slightly wider overhand grip.
2. Open the elbows slightly and pull along the guide only to the navel.
3. Lower under control and check both hooks.
Finish and reset: Lower under control and check both hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows well below shoulders; Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure
Quality criteria: Keep elbows well below shoulders. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep elbows well below shoulders. Pull only a few centimetres.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Fallback: Pull only a few centimetres
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Slightly slanted Smith machine rails. Stand with bar at thighs, pull only to navel elbows low, return.'),
  ('named/walnut/upright-v1.png','619221259086cb616c507c5feade94820828c6dbc86714f1c6554a743cbcab92',1920,819,'smith upright row','0775','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 429eb730-953f-4884-88e7-e80130c9efbb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius

Movement patterns: Ziehen / Pull

German exercise reference
Name: Aufrechtes Rudern bis zum Bauch an der Multipresse
Summary: Die Schultern bei begrenzter Zughöhe kräftigen
Purpose: Die Schultern bei begrenzter Zughöhe kräftigen
Setup: Aufrecht an der Multipresse mit senkrechten Schienen stehen und die leichte Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit fassen.
Starting position: Aufrecht an der Multipresse mit senkrechten Schienen stehen und die leichte Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit fassen.
Ordered execution: 1. Aufrecht an der Multipresse mit senkrechten Schienen stehen und die leichte Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit fassen.
2. Die Ellenbogen seitlich öffnen und die Stange körpernah höchstens zu den unteren Rippen ziehen.
3. Langsam vor die Oberschenkel senken und beide Haken einrasten lassen.
Finish and reset: Langsam vor die Oberschenkel senken und beide Haken einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben deutlich unter Schulterhöhe; Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen
Quality criteria: Die Ellenbogen bleiben deutlich unter Schulterhöhe. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben deutlich unter Schulterhöhe. Nur zum Bauchnabel ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Zugprobe üben und bei Schulterdruck sofort abbrechen.
Fallback: Nur zum Bauchnabel ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Limited-height upright Smith row
Summary: Strengthen the shoulders with a limited pull height
Purpose: Strengthen the shoulders with a limited pull height
Setup: Stand upright at a vertical Smith machine with a light unplated bar in an overhand grip just outside shoulder width.
Starting position: Stand upright at a vertical Smith machine with a light unplated bar in an overhand grip just outside shoulder width.
Ordered execution: 1. Stand upright at a vertical Smith machine with a light unplated bar in an overhand grip just outside shoulder width.
2. Open elbows sideways and pull close to the torso no higher than the lower ribs.
3. Lower slowly in front of the thighs and engage both hooks.
Finish and reset: Lower slowly in front of the thighs and engage both hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows well below shoulder height; Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure
Quality criteria: Keep elbows well below shoulder height. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep elbows well below shoulder height. Pull only to the navel.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a free pull rehearsal and stop immediately for shoulder pressure.
Fallback: Pull only to the navel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view standing at vertical Smith rails, bar at thighs, pull to upper belly elbows below shoulders, lower.'),
  ('named/walnut/curl-v1.png','e044f2ad57c82ba5e578c1c9205233f159deb3b197e96625472c32369ef5fb2b',2172,724,'smith machine bicep curl','1683','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cf4ff7d9-55db-4e98-841a-eb0e3e5cd0b5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzer Stangencurl im Untergriff an der Multipresse
Summary: Die Ellenbogen entlang der Führung beugen
Purpose: Die Ellenbogen entlang der Führung beugen
Setup: Aufrecht an der Multipresse die leichte Stange ohne Scheiben vor den Oberschenkeln im schulterbreiten Untergriff halten.
Starting position: Aufrecht an der Multipresse die leichte Stange ohne Scheiben vor den Oberschenkeln im schulterbreiten Untergriff halten.
Ordered execution: 1. Aufrecht an der Multipresse die leichte Stange ohne Scheiben vor den Oberschenkeln im schulterbreiten Untergriff halten.
2. Mit nahen leicht nach hinten gleitenden Ellenbogen die Stange nur bis zum Oberbauch ziehen.
3. Die Arme langsam senken und beide Haken sicher einrasten lassen.
Finish and reset: Die Arme langsam senken und beide Haken sicher einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Zug im Ellenbogen stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Zug im Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Weg ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Zug im Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Zug im Ellenbogen stoppen.
Fallback: Den Weg ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short underhand Smith drag curl
Summary: Flex the elbows along the guided path
Purpose: Flex the elbows along the guided path
Setup: Stand upright at a Smith machine with a light unplated bar at the thighs in a shoulder-width underhand grip.
Starting position: Stand upright at a Smith machine with a light unplated bar at the thighs in a shoulder-width underhand grip.
Ordered execution: 1. Stand upright at a Smith machine with a light unplated bar at the thighs in a shoulder-width underhand grip.
2. Keep elbows close and let them slide slightly back as the bar rises only to the upper abdomen.
3. Lower the arms slowly and engage both hooks securely.
Finish and reset: Lower the arms slowly and engage both hooks securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct specialist spotting after checking a free path and stop for elbow strain
Quality criteria: Keep wrists straight. Practice individually with direct specialist spotting after checking a free path and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Rehearse without the bar.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after checking a free path and stop for elbow strain.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after checking a free path and stop for elbow strain.
Fallback: Rehearse without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight guided Smith bar held palms up in front of thighs, bend elbows and slide bar to upper abdomen, lower.'),
  ('named/walnut/wrist-v1.png','58ebcbc19e2a008f09b6253918111e17e7745f9dd74ab32443c495108f2a81e2',2172,724,'smith seated wrist curl','1426','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9de68c8a-9c0c-4ede-81bc-741313c41dfa

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenkbeugen im Sitz an der gesicherten Multipresse
Summary: Die Handgelenkbeugung im Untergriff kontrollieren
Purpose: Die Handgelenkbeugung im Untergriff kontrollieren
Setup: Auf einer Flachbank vor der verriegelten Multipresse sitzen und die Unterarme mit Handflächen oben auf den Oberschenkeln auflegen und die Hände frei lassen.
Starting position: Auf einer Flachbank vor der verriegelten Multipresse sitzen und die Unterarme mit Handflächen oben auf den Oberschenkeln auflegen und die Hände frei lassen.
Ordered execution: 1. Auf einer Flachbank vor der verriegelten Multipresse sitzen und die Unterarme mit Handflächen oben auf den Oberschenkeln auflegen und die Hände frei lassen.
2. Die Finger locker schließen und beide Hände ohne Last etwas nach oben beugen.
3. Die Handgelenke langsam in die neutrale Stellung zurückführen.
Finish and reset: Die Handgelenke langsam in die neutrale Stellung zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben auf den Beinen und die Stange verriegelt; Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Kribbeln sofort stoppen
Quality criteria: Die Unterarme bleiben auf den Beinen und die Stange verriegelt. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Kribbeln sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben auf den Beinen und die Stange verriegelt. Nur eine Hand bewegen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Kribbeln sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Kribbeln sofort stoppen.
Fallback: Nur eine Hand bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated wrist flexion beside a secured Smith machine
Summary: Control wrist flexion with palms up
Purpose: Control wrist flexion with palms up
Setup: Sit on a flat bench facing a locked Smith machine and rest the forearms palms up on the thighs with hands free.
Starting position: Sit on a flat bench facing a locked Smith machine and rest the forearms palms up on the thighs with hands free.
Ordered execution: 1. Sit on a flat bench facing a locked Smith machine and rest the forearms palms up on the thighs with hands free.
2. Close the fingers loosely and flex both empty hands a short way up.
3. Return the wrists slowly to neutral.
Finish and reset: Return the wrists slowly to neutral.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms supported on the legs and bar locked; Practice individually under direct supervision after free hand motion and stop immediately for tingling
Quality criteria: Keep the forearms supported on the legs and bar locked. Practice individually under direct supervision after free hand motion and stop immediately for tingling.
Common mistakes and corrections: Control is lost. → Keep the forearms supported on the legs and bar locked. Move one hand only.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after free hand motion and stop immediately for tingling.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after free hand motion and stop immediately for tingling.
Fallback: Move one hand only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on flat bench with locked Smith frame behind, forearms on thighs palms up hands empty. Curl hands up then neutral.'),
  ('named/walnut/over-v1.png','0deede302e378850ae237cec09dacaee46525955b833ace738d2076ac270e060',2149,732,'smith standing back wrist curl','0771','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b050abf2-adce-4ffd-97e3-81e69d4beb51

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenkstrecken im Stand vor der Multipresse
Summary: Die Handrücken bei ruhigen Unterarmen heben
Purpose: Die Handrücken bei ruhigen Unterarmen heben
Setup: Vor der gesicherten Multipresse aufrecht stehen und die Unterarme mit Handflächen unten vor den Körper halten.
Starting position: Vor der gesicherten Multipresse aufrecht stehen und die Unterarme mit Handflächen unten vor den Körper halten.
Ordered execution: 1. Vor der gesicherten Multipresse aufrecht stehen und die Unterarme mit Handflächen unten vor den Körper halten.
2. Beide Handrücken bei lockeren Fingern ohne Last leicht anheben.
3. Zur neutralen Handstellung zurückkehren und die Arme entspannen.
Finish and reset: Zur neutralen Handstellung zurückkehren und die Arme entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben nah am Rumpf und die Stange verriegelt; Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Druck im Handgelenk abbrechen
Quality criteria: Die Ellenbogen bleiben nah am Rumpf und die Stange verriegelt. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Druck im Handgelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben nah am Rumpf und die Stange verriegelt. Nur eine Hand bewegen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Druck im Handgelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Handbewegung üben und bei Druck im Handgelenk abbrechen.
Fallback: Nur eine Hand bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing wrist extension in front of a secured Smith machine
Summary: Raise the backs of the hands with quiet forearms
Purpose: Raise the backs of the hands with quiet forearms
Setup: Stand tall facing a secured Smith machine and hold the forearms in front with palms down.
Starting position: Stand tall facing a secured Smith machine and hold the forearms in front with palms down.
Ordered execution: 1. Stand tall facing a secured Smith machine and hold the forearms in front with palms down.
2. Raise the backs of both empty hands slightly with relaxed fingers.
3. Return wrists to neutral and relax the arms.
Finish and reset: Return wrists to neutral and relax the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows near the trunk and the bar locked; Practice individually under direct supervision after free hand motion and stop for wrist pressure
Quality criteria: Keep elbows near the trunk and the bar locked. Practice individually under direct supervision after free hand motion and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep elbows near the trunk and the bar locked. Move one hand only.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after free hand motion and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after free hand motion and stop for wrist pressure.
Fallback: Move one hand only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing in front of locked Smith rack empty hands palms down elbows tucked forearms horizontal. Lift backs of hands then neutral.'),
  ('named/walnut/bench-v1.png','e31a223f905107de492cf61f8f453084afad042fff1dd076090c379f6b69cb39',2172,724,'smith close-grip bench press','0751','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fd3051d9-8b68-4136-ac07-897e71579379

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Bankdrücken an der Multipresse
Summary: Die Armstreckung bei nahen Ellenbogen kräftigen
Purpose: Die Armstreckung bei nahen Ellenbogen kräftigen
Setup: In Rückenlage auf der ausgerichteten Flachbank der Multipresse die Füße fest aufstellen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
Starting position: In Rückenlage auf der ausgerichteten Flachbank der Multipresse die Füße fest aufstellen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
Ordered execution: 1. In Rückenlage auf der ausgerichteten Flachbank der Multipresse die Füße fest aufstellen und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite von oben fassen.
2. Die Stange mit nahen Ellenbogen bis knapp über die untere Brust senken.
3. Gleichmäßig nach oben drücken und beide Haken vor dem Loslassen prüfen.
Finish and reset: Gleichmäßig nach oben drücken und beide Haken vor dem Loslassen prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Handgelenkdruck stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Handgelenkdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Griff schulterbreit öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Handgelenkdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Handgelenkdruck stoppen.
Fallback: Den Griff schulterbreit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip Smith bench press
Summary: Strengthen elbow extension with elbows tucked
Purpose: Strengthen elbow extension with elbows tucked
Setup: Lie face up on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar from above just inside shoulder width.
Starting position: Lie face up on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar from above just inside shoulder width.
Ordered execution: 1. Lie face up on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar from above just inside shoulder width.
2. Lower the bar with elbows tucked to just above the lower chest.
3. Press evenly up and check both hooks before letting go.
Finish and reset: Press evenly up and check both hooks before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct specialist spotting after testing stops above the chest and stop for wrist pressure
Quality criteria: Keep wrists straight. Practice individually with direct specialist spotting after testing stops above the chest and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Widen to shoulder width.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after testing stops above the chest and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after testing stops above the chest and stop for wrist pressure.
Fallback: Widen to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Flat bench under Smith guide rails. Close grip at chest width high above chest, elbows tucked lower above chest then press up.'),
  ('named/walnut/wide-v1.png','3d6fcca20e8c4efbe6bffbfefef594c8ccab9281ff5c846d9e129343adf97546',2172,724,'smith wide grip bench press','1308','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 323ac9e6-2855-490d-b5fd-cf387e81b175

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Breites Bankdrücken an der Multipresse
Summary: Die Brust mit leicht geöffneten Armen kräftigen
Purpose: Die Brust mit leicht geöffneten Armen kräftigen
Setup: Auf einer ausgerichteten Flachbank in der Multipresse mit festen Füßen die leichte Stange ohne Scheiben im breiten Obergriff über der Brust fassen.
Starting position: Auf einer ausgerichteten Flachbank in der Multipresse mit festen Füßen die leichte Stange ohne Scheiben im breiten Obergriff über der Brust fassen.
Ordered execution: 1. Auf einer ausgerichteten Flachbank in der Multipresse mit festen Füßen die leichte Stange ohne Scheiben im breiten Obergriff über der Brust fassen.
2. Die Ellenbogen schräg öffnen und die Stange kontrolliert bis knapp über die Brust senken.
3. Ruhig nach oben drücken und beide Haken sichtbar einrasten lassen.
Finish and reset: Ruhig nach oben drücken und beide Haken sichtbar einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten senkrecht; Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schulterdruck abbrechen
Quality criteria: Die Unterarme bleiben unten senkrecht. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten senkrecht. Den Griff etwas verengen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schulterdruck abbrechen.
Fallback: Den Griff etwas verengen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide Smith bench press
Summary: Strengthen the chest with arms slightly open
Purpose: Strengthen the chest with arms slightly open
Setup: Lie on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar in a wide overhand grip above the chest.
Starting position: Lie on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar in a wide overhand grip above the chest.
Ordered execution: 1. Lie on an aligned flat bench in a Smith machine with feet planted and grasp a light unplated bar in a wide overhand grip above the chest.
2. Open elbows diagonally and lower under control to just above the chest.
3. Press up smoothly and visually check both hooks engage.
Finish and reset: Press up smoothly and visually check both hooks engage.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical at the bottom; Practice individually with direct specialist spotting after testing stops above the chest and stop for shoulder pressure
Quality criteria: Keep forearms vertical at the bottom. Practice individually with direct specialist spotting after testing stops above the chest and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep forearms vertical at the bottom. Narrow the grip slightly.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after testing stops above the chest and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after testing stops above the chest and stop for shoulder pressure.
Fallback: Narrow the grip slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Flat bench under Smith guide rails. Wide grip high above chest, lower toward chest then press up.'),
  ('named/walnut/decline-v1.png','f684c09d19a3666b3601c66e4588d6b0ff1fb6a40aaed478addb8024c631ebd8',2172,724,'smith decline bench press','0748','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0d0c093b-180f-4970-a00e-e781c1f8ee29

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Negativbankdrücken im Obergriff an der Multipresse
Summary: Die Brust bei leichter Negativneigung kräftigen
Purpose: Die Brust bei leichter Negativneigung kräftigen
Setup: Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse die Füße sichern und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Starting position: Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse die Füße sichern und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Ordered execution: 1. Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse die Füße sichern und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
2. Die Stange bei ruhigen Schultern bis knapp über die untere Brust senken.
3. Gleichmäßig drücken und die Stange vor dem Lösen der Füße beidseits sichern.
Finish and reset: Gleichmäßig drücken und die Stange vor dem Lösen der Füße beidseits sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt auf dem Polster; Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schwindel stoppen
Quality criteria: Der Kopf bleibt auf dem Polster. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt auf dem Polster. Die Neigung verringern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherer Anschlagprobe über der Brust üben und bei Schwindel stoppen.
Fallback: Die Neigung verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand Smith decline press
Summary: Strengthen the chest on a shallow decline
Purpose: Strengthen the chest on a shallow decline
Setup: Secure the feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar from above just outside shoulder width.
Starting position: Secure the feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar from above just outside shoulder width.
Ordered execution: 1. Secure the feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar from above just outside shoulder width.
2. Keep shoulders steady and lower the bar to just above the lower chest.
3. Press evenly and lock both sides before releasing the feet.
Finish and reset: Press evenly and lock both sides before releasing the feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head on the pad; Practice individually with direct specialist spotting after testing stops above the chest and stop for dizziness
Quality criteria: Keep the head on the pad. Practice individually with direct specialist spotting after testing stops above the chest and stop for dizziness.
Common mistakes and corrections: Control is lost. → Keep the head on the pad. Reduce the decline.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after testing stops above the chest and stop for dizziness.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after testing stops above the chest and stop for dizziness.
Fallback: Reduce the decline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Decline bench slopes upward from head at lower left to feet at higher right under rollers. Normal grip guided Smith bar above chest lowers to chest then up.'),
  ('named/walnut/declinetight-v1.png','941ae041e4c5c5bb995d9c86881359f70c6d1a3aab12146cc73ea41ef498946e',2172,724,'smith machine decline close grip bench press','1625','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eacd09f9-a4ff-401d-a834-a81e4cce1374

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Negativbankdrücken an der Multipresse
Summary: Die Arme bei leichter Negativneigung eng strecken
Purpose: Die Arme bei leichter Negativneigung eng strecken
Setup: Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse beide Füße sichern und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite im Obergriff fassen.
Starting position: Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse beide Füße sichern und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite im Obergriff fassen.
Ordered execution: 1. Auf der ausgerichteten leicht abfallenden Negativbank der Multipresse beide Füße sichern und die leichte Stange ohne Scheiben knapp innerhalb der Schulterbreite im Obergriff fassen.
2. Die Ellenbogen am Körper führen und die Stange vor dem Kontakt mit der unteren Brust anhalten.
3. Nach oben drücken und vor dem Aufrichten beide Haken prüfen.
Finish and reset: Nach oben drücken und vor dem Aufrichten beide Haken prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben über den Ellenbogen; Nur einzeln mit direkter Fachsicherung nach sicherem engem Drücken in flacher Lage üben und bei Schwindel abbrechen
Quality criteria: Die Handgelenke bleiben über den Ellenbogen. Nur einzeln mit direkter Fachsicherung nach sicherem engem Drücken in flacher Lage üben und bei Schwindel abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben über den Ellenbogen. Die Bank flacher einstellen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach sicherem engem Drücken in flacher Lage üben und bei Schwindel abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach sicherem engem Drücken in flacher Lage üben und bei Schwindel abbrechen.
Fallback: Die Bank flacher einstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip Smith decline press
Summary: Extend the arms close to the sides at a mild decline
Purpose: Extend the arms close to the sides at a mild decline
Setup: Secure both feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar in an overhand grip just inside shoulder width.
Starting position: Secure both feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar in an overhand grip just inside shoulder width.
Ordered execution: 1. Secure both feet on an aligned shallow decline bench in a Smith machine and grasp a light unplated bar in an overhand grip just inside shoulder width.
2. Guide elbows close and stop the bar short of the lower chest.
3. Press up and check both hooks before sitting up.
Finish and reset: Press up and check both hooks before sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists above elbows; Practice individually with direct specialist spotting after a secure flat close-grip press and stop for dizziness
Quality criteria: Keep wrists above elbows. Practice individually with direct specialist spotting after a secure flat close-grip press and stop for dizziness.
Common mistakes and corrections: Control is lost. → Keep wrists above elbows. Use a shallower angle.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a secure flat close-grip press and stop for dizziness.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a secure flat close-grip press and stop for dizziness.
Fallback: Use a shallower angle
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Decline bench slopes upward from head at lower left to feet at higher right under rollers. Narrow grip, guided Smith bar above chest lower with elbows close then press up.'),
  ('named/walnut/incline-v1.png','1ba641cc86eff7903e5ab4ecc3ce8aaffda5a4df3690c97a38fa85d3702be526',2172,724,'upright smith incline bench press','0757','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 57ef79ec-4b2a-40df-b219-d3c5f4674c5f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schrägbankdrücken im Obergriff an der Multipresse
Summary: Die obere Brust bei gestütztem Rücken kräftigen
Purpose: Die obere Brust bei gestütztem Rücken kräftigen
Setup: Auf der ausgerichteten Schrägbank in der Multipresse mit festen Füßen zurücklehnen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Starting position: Auf der ausgerichteten Schrägbank in der Multipresse mit festen Füßen zurücklehnen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Ordered execution: 1. Auf der ausgerichteten Schrägbank in der Multipresse mit festen Füßen zurücklehnen und die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
2. Die Stange mit leicht angelegten Ellenbogen bis knapp über die obere Brust senken.
3. Gleichmäßig hochdrücken und beide Haken sichtbar einrasten lassen.
Finish and reset: Gleichmäßig hochdrücken und beide Haken sichtbar einrasten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt an der Lehne; Nur einzeln mit direkter Fachsicherung nach Prüfung des freien Stangenwegs üben und bei Schulterdruck stoppen
Quality criteria: Der Kopf bleibt an der Lehne. Nur einzeln mit direkter Fachsicherung nach Prüfung des freien Stangenwegs üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt an der Lehne. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach Prüfung des freien Stangenwegs üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach Prüfung des freien Stangenwegs üben und bei Schulterdruck stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand Smith incline press
Summary: Strengthen the upper chest with the back supported
Purpose: Strengthen the upper chest with the back supported
Setup: Recline on an aligned incline bench in a Smith machine with feet planted and grasp a light unplated bar from above just outside shoulder width.
Starting position: Recline on an aligned incline bench in a Smith machine with feet planted and grasp a light unplated bar from above just outside shoulder width.
Ordered execution: 1. Recline on an aligned incline bench in a Smith machine with feet planted and grasp a light unplated bar from above just outside shoulder width.
2. Lower with elbows slightly tucked to just above the upper chest.
3. Press evenly up and visually check both hooks engage.
Finish and reset: Press evenly up and visually check both hooks engage.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head supported; Practice individually with direct specialist spotting after checking bar clearance and stop for shoulder pressure
Quality criteria: Keep the head supported. Practice individually with direct specialist spotting after checking bar clearance and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the head supported. Reduce the range.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after checking bar clearance and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after checking bar clearance and stop for shoulder pressure.
Fallback: Reduce the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Incline bench head high. Overhand guided Smith bar over chest, lower toward chest and press up.'),
  ('named/walnut/triceps-v1.png','3eb4ebd3b10227b956aa64704cfa88f6a1dd31cd02c955a74914c2f9b6d98b2a',2172,724,'smith machine incline tricep extension','1752','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ea941306-cbe4-4087-a795-08741ea96ae8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kurzer Trizepsdruck im Schrägsitz an der Multipresse
Summary: Den oberen Teil der Armstreckung kontrollieren
Purpose: Den oberen Teil der Armstreckung kontrollieren
Setup: An die ausgerichtete Schrägbank der Multipresse lehnen und die leichte Stange ohne Scheiben schulterbreit von oben über der Brust fassen.
Starting position: An die ausgerichtete Schrägbank der Multipresse lehnen und die leichte Stange ohne Scheiben schulterbreit von oben über der Brust fassen.
Ordered execution: 1. An die ausgerichtete Schrägbank der Multipresse lehnen und die leichte Stange ohne Scheiben schulterbreit von oben über der Brust fassen.
2. Die Ellenbogen eng ein kleines Stück beugen und die Stange hoch über der Brust halten.
3. Die Arme wieder strecken und beide Seiten sicher verriegeln.
Finish and reset: Die Arme wieder strecken und beide Seiten sicher verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt weit vom Gesicht entfernt; Nur einzeln mit direkter Fachsicherung nach Prüfung der hohen Anschläge üben und bei Ausweichen der Ellenbogen stoppen
Quality criteria: Die Stange bleibt weit vom Gesicht entfernt. Nur einzeln mit direkter Fachsicherung nach Prüfung der hohen Anschläge üben und bei Ausweichen der Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt weit vom Gesicht entfernt. Nur die sichere Startposition proben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach Prüfung der hohen Anschläge üben und bei Ausweichen der Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach Prüfung der hohen Anschläge üben und bei Ausweichen der Ellenbogen stoppen.
Fallback: Nur die sichere Startposition proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short incline Smith triceps press
Summary: Control the upper part of elbow extension
Purpose: Control the upper part of elbow extension
Setup: Recline on the aligned incline bench of a Smith machine and grasp a light unplated bar above the chest with a shoulder-width overhand grip.
Starting position: Recline on the aligned incline bench of a Smith machine and grasp a light unplated bar above the chest with a shoulder-width overhand grip.
Ordered execution: 1. Recline on the aligned incline bench of a Smith machine and grasp a light unplated bar above the chest with a shoulder-width overhand grip.
2. Bend elbows a short way close to the sides keeping the bar high above the chest.
3. Extend the arms again and lock both sides securely.
Finish and reset: Extend the arms again and lock both sides securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar well clear of the face; Practice individually with direct specialist spotting after testing high stops and stop for elbow flare
Quality criteria: Keep the bar well clear of the face. Practice individually with direct specialist spotting after testing high stops and stop for elbow flare.
Common mistakes and corrections: Control is lost. → Keep the bar well clear of the face. Rehearse just the secure start.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after testing high stops and stop for elbow flare.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after testing high stops and stop for elbow flare.
Fallback: Rehearse just the secure start
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Incline bench head high in Smith machine. Hands shoulder width, arms straight above chest, tiny bend of elbows keeping bar high, straighten.'),
  ('named/walnut/seated-v1.png','5c3d2fa6eb88c401eb3071d19eb31425f6eec4bcefac4618ff848b02b33a634b',2172,724,'single smith shoulder press','VRBGPHB','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a9cd44d3-aac2-4ca9-9bc1-28badccbb0b1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push

German exercise reference
Name: Breites Schulterdrücken im Sitz an der Multipresse
Summary: Die Arme mit etwas breiterem Griff nach oben drücken
Purpose: Die Arme mit etwas breiterem Griff nach oben drücken
Setup: An die steile Schrägbank in der Multipresse lehnen und mit festen Füßen die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Schultern fassen.
Starting position: An die steile Schrägbank in der Multipresse lehnen und mit festen Füßen die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Schultern fassen.
Ordered execution: 1. An die steile Schrägbank in der Multipresse lehnen und mit festen Füßen die leichte Stange ohne Scheiben im etwas breiteren Obergriff vor den Schultern fassen.
2. Die Stange mit freiem Abstand vor dem Gesicht nach oben drücken.
3. Bis zur Vorderseite der Schultern zurückführen und beide Haken sichern.
Finish and reset: Bis zur Vorderseite der Schultern zurückführen und beide Haken sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt an der Lehne; Nur einzeln mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Schulterdruck stoppen
Quality criteria: Der Rücken bleibt an der Lehne. Nur einzeln mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt an der Lehne. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Schulterdruck stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide seated Smith shoulder press
Summary: Press upward with a slightly wider grip
Purpose: Press upward with a slightly wider grip
Setup: Recline on a steep incline bench in the Smith machine with feet planted and grasp a light unplated bar in front of the shoulders with a slightly wider overhand grip.
Starting position: Recline on a steep incline bench in the Smith machine with feet planted and grasp a light unplated bar in front of the shoulders with a slightly wider overhand grip.
Ordered execution: 1. Recline on a steep incline bench in the Smith machine with feet planted and grasp a light unplated bar in front of the shoulders with a slightly wider overhand grip.
2. Press upward with clear space in front of the face.
3. Return to the front of the shoulders and secure both hooks.
Finish and reset: Return to the front of the shoulders and secure both hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back on the pad; Practice individually with direct specialist spotting after free overhead motion and stop for shoulder pressure
Quality criteria: Keep the back on the pad. Practice individually with direct specialist spotting after free overhead motion and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the back on the pad. Shorten the path.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after free overhead motion and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after free overhead motion and stop for shoulder pressure.
Fallback: Shorten the path
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated steep backrest under Smith rail bar, wide grip in front shoulders, press up then lower in front.'),
  ('named/walnut/vertical-v1.png','71817b58bd66c3164be710b6c3ab7693678e6792a9e1051a51c80ef24f644d2f',2172,724,'smith seated shoulder press','0765','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21416d34-14f4-4e28-8dcd-c6f8a88f2b54

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1), Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterbreites Frontdrücken im Sitz an der Multipresse
Summary: Die Stange mit gleichmäßiger Armstreckung führen
Purpose: Die Stange mit gleichmäßiger Armstreckung führen
Setup: Mit festen Füßen an der steilen Schrägbank der Multipresse anlehnen und die leichte Stange ohne Scheiben schulterbreit vor den Schultern von oben fassen.
Starting position: Mit festen Füßen an der steilen Schrägbank der Multipresse anlehnen und die leichte Stange ohne Scheiben schulterbreit vor den Schultern von oben fassen.
Ordered execution: 1. Mit festen Füßen an der steilen Schrägbank der Multipresse anlehnen und die leichte Stange ohne Scheiben schulterbreit vor den Schultern von oben fassen.
2. Die Stange mit ruhigem Kopf vor dem Gesicht nach oben führen.
3. Gleichmäßig zurück zur Schulterlinie senken und beidseits sicher einhängen.
Finish and reset: Gleichmäßig zurück zur Schulterlinie senken und beidseits sicher einhängen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben über den Ellenbogen; Nur einzeln mit direkter Fachsicherung nach Prüfung der Gesichtsfreiheit üben und bei Hohlkreuz abbrechen
Quality criteria: Die Hände bleiben über den Ellenbogen. Nur einzeln mit direkter Fachsicherung nach Prüfung der Gesichtsfreiheit üben und bei Hohlkreuz abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben über den Ellenbogen. Die Bewegung ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach Prüfung der Gesichtsfreiheit üben und bei Hohlkreuz abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach Prüfung der Gesichtsfreiheit üben und bei Hohlkreuz abbrechen.
Fallback: Die Bewegung ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width seated Smith front press
Summary: Guide the bar with even elbow extension
Purpose: Guide the bar with even elbow extension
Setup: Recline against the steep incline bench of a Smith machine with feet planted and hold a light unplated bar in front of the shoulders with a shoulder-width overhand grip.
Starting position: Recline against the steep incline bench of a Smith machine with feet planted and hold a light unplated bar in front of the shoulders with a shoulder-width overhand grip.
Ordered execution: 1. Recline against the steep incline bench of a Smith machine with feet planted and hold a light unplated bar in front of the shoulders with a shoulder-width overhand grip.
2. Keep the head still and press upward in front of the face.
3. Lower evenly to shoulder level and engage both hooks securely.
Finish and reset: Lower evenly to shoulder level and engage both hooks securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hands above elbows; Practice individually with direct specialist spotting after checking face clearance and stop if the back arches
Quality criteria: Keep hands above elbows. Practice individually with direct specialist spotting after checking face clearance and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep hands above elbows. Rehearse without the bar.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after checking face clearance and stop if the back arches.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after checking face clearance and stop if the back arches.
Fallback: Rehearse without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on steep bench under Smith rail bar. Shoulder-width grip in front of shoulders, press overhead then lower in front.'),
  ('named/walnut/stand-v1.png','ec69ce669a1fc9e07643201b0ba84a46289fca4b9792498ca2c93a286657ff15',2172,724,'smith standing military press','0774','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6cc5d0a9-7351-41bb-9d3e-56d80b58d476

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Frontdrücken im Stand an der Multipresse
Summary: Die Arme bei festem Rumpf nach oben strecken
Purpose: Die Arme bei festem Rumpf nach oben strecken
Setup: An der Multipresse mit weichen Knien und festen Füßen die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern fassen.
Starting position: An der Multipresse mit weichen Knien und festen Füßen die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern fassen.
Ordered execution: 1. An der Multipresse mit weichen Knien und festen Füßen die leichte Stange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern fassen.
2. Ohne Beinschwung die Stange mit freiem Abstand vor dem Gesicht nach oben drücken.
3. Vor dem Kopf langsam absenken und beide Haken prüfen.
Finish and reset: Vor dem Kopf langsam absenken und beide Haken prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die unteren Rippen bleiben ruhig; Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Rücklage abbrechen
Quality criteria: Die unteren Rippen bleiben ruhig. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die unteren Rippen bleiben ruhig. Ohne Stange strecken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Fachsicherung nach freier Bahnprobe üben und bei Rücklage abbrechen.
Fallback: Ohne Stange strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing Smith front press
Summary: Extend the arms upward with the trunk braced
Purpose: Extend the arms upward with the trunk braced
Setup: Stand at a Smith machine with soft knees and feet planted and hold a light unplated bar before the shoulders in an overhand grip just outside shoulder width.
Starting position: Stand at a Smith machine with soft knees and feet planted and hold a light unplated bar before the shoulders in an overhand grip just outside shoulder width.
Ordered execution: 1. Stand at a Smith machine with soft knees and feet planted and hold a light unplated bar before the shoulders in an overhand grip just outside shoulder width.
2. Press upward without leg drive keeping clear space in front of the face.
3. Lower slowly in front of the head and check both hooks.
Finish and reset: Lower slowly in front of the head and check both hooks.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep lower ribs steady; Practice individually with direct specialist spotting after a free path rehearsal and stop for backward lean
Quality criteria: Keep lower ribs steady. Practice individually with direct specialist spotting after a free path rehearsal and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep lower ribs steady. Reach without the bar.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually with direct specialist spotting after a free path rehearsal and stop for backward lean.
Prerequisites: Understand the stop signal. Practice individually with direct specialist spotting after a free path rehearsal and stop for backward lean.
Fallback: Reach without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing in Smith machine. Front shoulder grip, press guided bar overhead then lower in front.'),
  ('named/walnut/reach-v1.png','39fcebd83cb6d0e53a98efeaed5bd5048b0f09e81eba63917b3840fd6f30eeee',2172,724,'smith behind neck press','0747','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 07ef3cee-8b74-4ea8-b3ad-0664b4600720

Category and type: balance-agility; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Multipresse / Smith machine (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Frontführung mit Handtuch vor der gesicherten Multipresse
Summary: Den Druckweg vor dem Gesicht ohne Stangenlast erlernen
Purpose: Den Druckweg vor dem Gesicht ohne Stangenlast erlernen
Setup: Mit freiem Abstand vor der verriegelten Multipresse stehen und ein Handtuch im breiten Griff vor den Schlüsselbeinen spannen.
Starting position: Mit freiem Abstand vor der verriegelten Multipresse stehen und ein Handtuch im breiten Griff vor den Schlüsselbeinen spannen.
Ordered execution: 1. Mit freiem Abstand vor der verriegelten Multipresse stehen und ein Handtuch im breiten Griff vor den Schlüsselbeinen spannen.
2. Das Handtuch gleichmäßig vor dem Gesicht bis knapp über die Stirn schieben.
3. Mit Blick auf das Tuch langsam zur Ausgangshöhe zurückkehren.
Finish and reset: Mit Blick auf das Tuch langsam zur Ausgangshöhe zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt gesichert und das Tuch vor dem Kopf; Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen
Quality criteria: Die Stange bleibt gesichert und das Tuch vor dem Kopf. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt gesichert und das Tuch vor dem Kopf. Auf Augenhöhe umkehren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Anschläge beidseits gleich einstellen und Verriegelung prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Fallback: Auf Augenhöhe umkehren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front towel path beside a secured Smith machine
Summary: Learn the pressing path in front of the face without bar load
Purpose: Learn the pressing path in front of the face without bar load
Setup: Stand well clear of the locked Smith machine and stretch a towel in a wide grip in front of the collarbones.
Starting position: Stand well clear of the locked Smith machine and stretch a towel in a wide grip in front of the collarbones.
Ordered execution: 1. Stand well clear of the locked Smith machine and stretch a towel in a wide grip in front of the collarbones.
2. Push the towel evenly in front of the face to just above the forehead.
3. Keep the towel in view and return slowly to the starting height.
Finish and reset: Keep the towel in view and return slowly to the starting height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar secured and towel in front of the head; Practice individually under direct supervision after free arm elevation and stop for neck pressure
Quality criteria: Keep the bar secured and towel in front of the head. Practice individually under direct supervision after free arm elevation and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the bar secured and towel in front of the head. Reverse at eye level.
Safety notes: Adults only. Gym only after machine instruction. Set both safety stops equally and check the locks. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after free arm elevation and stop for neck pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after free arm elevation and stop for neck pressure.
Fallback: Reverse at eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand clear in front of locked Smith rack. Wide grip on white towel, front of collarbones, raise above forehead and return.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (133,'gym_smith');

COMMIT;
