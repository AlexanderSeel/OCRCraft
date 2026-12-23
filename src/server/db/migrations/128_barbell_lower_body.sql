BEGIN TRANSACTION;

-- Do not infer permission from the legacy importer's default audience flags.
-- Preserve local classification changes, explicit age limits and trainer reviews.
CREATE TEMP TABLE raw_imports AS
SELECT e.id,e.canonical_name
FROM exercises e
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
WHERE e.seed_key IS NULL AND e.min_age IS NULL AND NOT e.archived
  AND e.outdoor_suitable IS NULL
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
  ('barbell bench squat','ae0d83a3cc8108eb8e1e087ce15fa9152d941b95f1869fa4e250e668b48d492b','0024','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell clean-grip front squat','1034a44cc195d7ca4e831e587bf7e7fc8cb71e57000e92b3b811b9a0424673df','0029','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell deadlift','a115abe2c3198eb101651039c64012d740d453393690e94e98bfe79a5fbd7d00','0032','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell floor calf raise','c26d920d2a9b82ee7d9b1b6aa6b57576d7be47e16e9c9afd68e4e9aeb6dcf236','1370','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell full squat','4b8faf4b6ac74b0e9bca79d610d04f1757ba89b58886deef034ecbc10905e2fb','0043','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell glute bridge','2a9a3ca0b8585228d1bac4545a11a3f1dfd94e7c1bff1215a1d617cd07e92ff6','1409','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell glute bridge two legs on bench (male)','ef710a61bb64929d8b3d895772c49c47214fba238f9442a63cb655fa52859608','3562','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell hack squat','6726c289396aa6d930fb616f249bd0932c47d5d1125847c77e7b96bf46d0d4bc','0046','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell high bar squat','141e00c54147855285da7de9105c0c3094f6ccd79a47b930152f048b302f33c1','1436','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell jefferson squat','bbc6cc14920fe517a670e102382f51e799a1faa697a09e79d51f455cb32021b4','0051','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell jump squat','7c95bc671c7510608fe71b8dd6380e594f3401e752aef09ca46b31e462af8796','0053','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell low bar squat','32031eaddcda779280cf72159230d557174c333312725a836a426c4a9b3043be','1435','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lunge','f73a1dabb895a4343fce3f1ebdbcbbd76ddb9e24e5a4cfd91a42babff58a1066','0054','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lying lifting (on hip)','760f153e44de99843f961a1e71661d690a138dfdafd802b7483f40dc03c6b673','0058','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell narrow stance squat','64b081beac38b0eea1733524f3180c2f3153c0eaef55f77464b5d1c0deecb234','0063','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell one arm side deadlift','ba16755d5b943beca15b8d311deb347057f3f10b0d3c8042e3ba9592b64e0e3e','0066','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell one leg squat','7b80f158a5d7739c0932e7acd345b358bc0dc2810e101b1eaad8f848577f3ef4','0068','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell overhead squat','0a8d828c26694411e92c27b1562607b51cd218b203e79c5784052798599439f4','0069','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rear lunge v. 2','eff87bbbbf0d11c020a906a9264bb84e0bf6f32dc28f3bea919dea765d054d47','0077','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated calf raise','f7cb79e2c8c833c774d2fbd5681c48450358874be6954e0a2e6154d1e130b29a','1371','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated good morning','ba99a75114ed31e52f57ccd3a6ba3e5b681aea98f4d5585ad40fe7750d2126f6','0090','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell side split squat','15edc7b14b935a207a923b8be0c6e7a947846e365b86045f0502a7c82d4a625f','0098','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell single leg deadlift','d52c59084ab000d4040a16f7b48cdf955a90502069b02bc89321d15eee949bff','1756','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell single leg split squat','a51e2ed1078c1ba5435f9d1dbc189740057d38ea4ef147d0cb432dfdb4d14c7d','0099','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell speed squat','8727568b30918eaae7be586528c44148da5acedb668333069ca1bcf973a5cf23','0101','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell split squat v. 2','3d1099c5f3fc748b9e788b0e0b2465e87548173f4e88afd7922e01114383ac26','2810','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell squat (on knees)','692a0ba281345466d8a15d18d8cc5ad98f8cc0a7f18b44a202e5a186caff601a','0102','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell squat (on knees) with pure','943d16e63567a5bdae93ff5cfb37a41518e574b235e92db8abc5edd3cc428ca8','echClj7','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell squat jump step rear lunge','90c5293fc2c5f5e7b71261b03b929eabc32310b47988ffdc39c3e99c5c78cf3c','2798','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing leg calf raise','5c983e5b66022e3a3584e26ccd53183f8b548510ad075a1bf2b69c2d3cee1dd5','0108','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing rocking leg calf raise','d7b933e73259f2c635960f7a055df818f80eee9644e8648b934a9139f33a0785','0111','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell step-up','88d35c899edf569cff35c6b8a690554350c89a538a332e22b036da80e147e1e9','0114','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell stiff leg good morning','446661dfd0bb4444df0c6587e465e16f3629bf63815349e39d8a355d9a372d7e','0115','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell wide squat','dac7ae4ece298c82009771cda9a3b1c7839086d19a5b8b2a8afec5181d6ede76','0124','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell zercher squat','2166ee8f618a1a85c036af9f419174a11298caa0eb0ac578b639df2a66b980ec','0127','external-barbell',NULL,'approved','sandbag','low'),
  ('frankenstein squat','be9fdff9f92eef2b13a3713a59b5aa4ab42f4b1ad5c40df4ef3e8d2570c1790e','3194','external-barbell',NULL,'approved','sandbag','low'),
  ('intense barbell straight leg deadlift','aa0f2e11c06e1e96f05e3c87cb612e6abbad7c3ac1016121486a41780c2f3603','0116','external-barbell',NULL,'approved','sandbag','low'),
  ('kneeling jump squat','253e801085a88a9183595468170abe2666871d054601fd4f670c273b02c1e320','1420','external-barbell',NULL,'approved','sandbag','low'),
  ('micro style barbell speed squat','b84d64f4bdc09f8ac1a45546101f070102b921cbb58aa60966a22dd00cb06364','qFHvMnv','external-barbell',NULL,'approved','sandbag','low')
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
SELECT id,original FROM selected_imports
UNION ALL
SELECT k.id,k.canonical_name FROM exercises k JOIN (VALUES
  ('traditional barbell romanian deadlift','573bdc865c93a6911af46498d830d71b2a35b023e9df7ca6be3ffc884153ad26',NULL,18,'external-barbell')
) w(original,digest,seed,age,gear) ON k.canonical_name=w.original AND k.min_age=w.age
   AND k.seed_key IS NOT DISTINCT FROM w.seed
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||coalesce(instructions,''),'' ORDER BY locale)) digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=k.id AND t.digest=w.digest
WHERE NOT k.archived AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=k.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id=k.id
    AND (v.reviewed_by IS NOT NULL OR v.review_status NOT IN ('catalog','pending'))
    AND NOT (v.review_status='approved' AND v.reason='Studio-/Provider-Gerät auf portables Outdoor- oder Hallen-Equipment normalisiert.'
      AND EXISTS (SELECT 1 FROM exercise_environment_reviews bulk WHERE bulk.reviewed_at=v.reviewed_at
        AND bulk.reviewed_by=v.reviewed_by AND bulk.reason=v.reason GROUP BY bulk.reviewed_at HAVING count(*)>=100)))
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
     FROM exercise_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=k.id),'')=w.gear
QUALIFY count(*) OVER (PARTITION BY k.canonical_name)=1;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('barbell speed squat','micro style barbell speed squat','Der Zusatz zur Mikrovariante beschreibt keine eigene Bewegung oder Last. Beide Anleitungen nennen das gleiche Aufrichten aus der Kniebeuge.'),
  ('barbell squat (on knees)','barbell squat (on knees) with pure','Die reine Intensitätsangabe ergänzt keine Bewegung im Kniestand.'),
  ('barbell standing leg calf raise','barbell standing rocking leg calf raise','Die Vorlage mit Wippen beschreibt nur dieselbe langsame Rückkehr auf die Fersen. Kein zusätzliches Abrollen auf die Fersen beschrieben.'),
  ('barbell wide squat','barbell side split squat','Beide Fassungen zeigen die beidbeinige breite Kniebeuge. Eine seitliche Gewichtsverlagerung fehlt.'),
  ('barbell lunge','barbell split squat v. 2','Beide Texte beschreiben einen vorwärts gesetzten Ausfallschritt mit Rückkehr und Beinwechsel. Der Schrittstand wird nicht gehalten.'),
  ('traditional barbell romanian deadlift','intense barbell straight leg deadlift','Beide Anleitungen beginnen im Stand mit leicht gebeugten Knien, übergreifenden Händen und geführter Hüftbeugung vor den Beinen. Der Intensitätszusatz ändert die Bewegung nicht.')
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
  ('heels','1370','barbell floor calf raise','c26d920d2a9b82ee7d9b1b6aa6b57576d7be47e16e9c9afd68e4e9aeb6dcf236',6,'main','skill','balance-agility','balance,coordination','balance,brace','calves,ankles-feet','bilateral','sagittal',1,'wall','low','low','low'),
  ('reach','3194','frankenstein squat','be9fdff9f92eef2b13a3713a59b5aa4ab42f4b1ad5c40df4ef3e8d2570c1790e',6,'warmup','skill','balance-agility','coordination,strength_endurance','squat,brace','quadriceps,glutes,shoulders,core','bilateral','sagittal',1,'hand-towel','low','low','low'),
  ('sit','0090','barbell seated good morning','ba99a75114ed31e52f57ccd3a6ba3e5b681aea98f4d5585ad40fe7750d2126f6',9,'warmup','skill','balance-agility','coordination,strength_endurance','hinge,brace','glutes,hamstrings,core,lower-back','bilateral','sagittal',1,'box','low','low','low'),
  ('kneel','0102','barbell squat (on knees)','692a0ba281345466d8a15d18d8cc5ad98f8cc0a7f18b44a202e5a186caff601a',9,'main','skill','balance-agility','balance,coordination','hinge,brace','glutes,quadriceps,core','bilateral','sagittal',1,'mat','low','low','low'),
  ('over','0069','barbell overhead squat','0a8d828c26694411e92c27b1562607b51cd218b203e79c5784052798599439f4',12,'main','skill','balance-agility','balance,coordination','squat,brace','quadriceps,glutes,shoulders,core','bilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('jump','0053','barbell jump squat','7c95bc671c7510608fe71b8dd6380e594f3401e752aef09ca46b31e462af8796',12,'main','skill','balance-agility','balance,coordination','squat,jump,land','quadriceps,glutes,calves,ankles-feet','bilateral','sagittal',1,'soft-play-ball','moderate','medium','low'),
  ('up','1420','kneeling jump squat','253e801085a88a9183595468170abe2666871d054601fd4f670c273b02c1e320',12,'main','skill','balance-agility','balance,coordination','lunge,squat,balance','glutes,quadriceps,core,ankles-feet','alternating','sagittal',1,'mat','low','medium','low'),
  ('pistol','0068','barbell one leg squat','7b80f158a5d7739c0932e7acd345b358bc0dc2810e101b1eaad8f848577f3ef4',12,'main','skill','balance-agility','balance,coordination','squat,balance','quadriceps,glutes,core,ankles-feet','unilateral','sagittal',1,'box,soft-play-ball','low','medium','low'),
  ('single','1756','barbell single leg deadlift','d52c59084ab000d4040a16f7b48cdf955a90502069b02bc89321d15eee949bff',12,'main','skill','balance-agility','balance,coordination','hinge,balance','hamstrings,glutes,core,ankles-feet','unilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('hop','2798','barbell squat jump step rear lunge','90c5293fc2c5f5e7b71261b03b929eabc32310b47988ffdc39c3e99c5c78cf3c',14,'main','skill','balance-agility','balance,coordination','jump,land,lunge','quadriceps,glutes,calves,core','alternating','sagittal',1,'','moderate','medium','low'),
  ('split','0051','barbell jefferson squat','bbc6cc14920fe517a670e102382f51e799a1faa697a09e79d51f455cb32021b4',14,'main','strength','strength','strength','squat,balance','quadriceps,glutes,core,forearms-grip','alternating','sagittal',1,'sandbag','low','medium','low'),
  ('narrow','0063','barbell narrow stance squat','64b081beac38b0eea1733524f3180c2f3153c0eaef55f77464b5d1c0deecb234',14,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('long','0099','barbell single leg split squat','a51e2ed1078c1ba5435f9d1dbc189740057d38ea4ef147d0cb432dfdb4d14c7d',14,'main','skill','balance-agility','balance,coordination','lunge,balance','quadriceps,glutes,hip-flexors,core','unilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('seated','1371','barbell seated calf raise','f7cb79e2c8c833c774d2fbd5681c48450358874be6954e0a2e6154d1e130b29a',14,'main','strength','strength','strength','brace','calves,ankles-feet','bilateral','sagittal',1,'box,sandbag','low','medium','low'),
  ('rise','0108','barbell standing leg calf raise','5c983e5b66022e3a3584e26ccd53183f8b548510ad075a1bf2b69c2d3cee1dd5',14,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('bridge','1409','barbell glute bridge','2a9a3ca0b8585228d1bac4545a11a3f1dfd94e7c1bff1215a1d617cd07e92ff6',14,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'mat,sandbag','low','medium','low'),
  ('box','0024','barbell bench squat','ae0d83a3cc8108eb8e1e087ce15fa9152d941b95f1869fa4e250e668b48d492b',16,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core','bilateral','sagittal',1,'box,sandbag','low','medium','low'),
  ('front','0029','barbell clean-grip front squat','1034a44cc195d7ca4e831e587bf7e7fc8cb71e57000e92b3b811b9a0424673df',16,'main','strength','strength','strength','squat,brace','quadriceps,glutes,upper-back,core','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('deep','0043','barbell full squat','4b8faf4b6ac74b0e9bca79d610d04f1757ba89b58886deef034ecbc10905e2fb',16,'main','strength','strength','strength','squat,brace','glutes,quadriceps,adductors,core','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('thrust','3562','barbell glute bridge two legs on bench (male)','ef710a61bb64929d8b3d895772c49c47214fba238f9442a63cb655fa52859608',16,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'flat-bench,sandbag','low','medium','low'),
  ('bench','0058','barbell lying lifting (on hip)','760f153e44de99843f961a1e71661d690a138dfdafd802b7483f40dc03c6b673',16,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'flat-bench,soft-play-ball','low','medium','low'),
  ('forward','0054','barbell lunge','f73a1dabb895a4343fce3f1ebdbcbbd76ddb9e24e5a4cfd91a42babff58a1066',16,'main','strength','strength','strength','lunge,balance','quadriceps,glutes,core','alternating','sagittal',1,'sandbag','low','medium','low'),
  ('back','0077','barbell rear lunge v. 2','eff87bbbbf0d11c020a906a9264bb84e0bf6f32dc28f3bea919dea765d054d47',16,'main','strength','strength','strength','lunge,balance','glutes,quadriceps,core','alternating','sagittal',1,'sandbag','low','medium','low'),
  ('suitcase','0066','barbell one arm side deadlift','ba16755d5b943beca15b8d311deb347057f3f10b0d3c8042e3ba9592b64e0e3e',16,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,obliques,forearms-grip','unilateral','sagittal',1,'kettlebell','low','medium','low'),
  ('speed','0101','barbell speed squat','8727568b30918eaae7be586528c44148da5acedb668333069ca1bcf973a5cf23',16,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('step','0114','barbell step-up','88d35c899edf569cff35c6b8a690554350c89a538a332e22b036da80e147e1e9',16,'main','strength','strength','strength','balance,brace','glutes,quadriceps,calves,core','alternating','sagittal',1,'box,sandbag','low','medium','low'),
  ('wide','0124','barbell wide squat','dac7ae4ece298c82009771cda9a3b1c7839086d19a5b8b2a8afec5181d6ede76',16,'main','strength','strength','strength','squat,brace','adductors,glutes,quadriceps,core','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('elbows','0127','barbell zercher squat','2166ee8f618a1a85c036af9f419174a11298caa0eb0ac578b639df2a66b980ec',16,'main','strength','strength','strength','squat,brace','quadriceps,glutes,upper-back,biceps,core','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('lift','0032','barbell deadlift','a115abe2c3198eb101651039c64012d740d453393690e94e98bfe79a5fbd7d00',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,quadriceps,core,forearms-grip','bilateral','sagittal',1,'external-barbell','low','high','low'),
  ('hack','0046','barbell hack squat','6726c289396aa6d930fb616f249bd0932c47d5d1125847c77e7b96bf46d0d4bc',18,'main','strength','strength','strength','squat,brace','quadriceps,glutes,forearms-grip,core','bilateral','sagittal',1,'hand-towel','low','high','low'),
  ('high','1436','barbell high bar squat','141e00c54147855285da7de9105c0c3094f6ccd79a47b930152f048b302f33c1',18,'main','strength','strength','strength','squat,brace','quadriceps,glutes,upper-back,core','bilateral','sagittal',1,'external-barbell','low','high','low'),
  ('low','1435','barbell low bar squat','32031eaddcda779280cf72159230d557174c333312725a836a426c4a9b3043be',18,'main','strength','strength','strength','squat,brace','glutes,quadriceps,hamstrings,core','bilateral','sagittal',1,'external-barbell','low','high','low'),
  ('hinge','0115','barbell stiff leg good morning','446661dfd0bb4444df0c6587e465e16f3629bf63815349e39d8a355d9a372d7e',18,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,lower-back,core','bilateral','sagittal',1,'external-barbell','low','high','low')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN selected_imports e ON p.original=e.original AND p.digest=e.digest AND p.source_id=e.source_id
WHERE NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(age>=18,IF(locale='de','Nur für Erwachsene. ','Adults only. '),'')||
  IF(locale='de','Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(risk='high',IF(locale='de','Nur Einzelversuche mit voller Erholung und direkter Aufsicht.','Single attempts with full recovery and direct supervision only.'),
    IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.')) AS rest
FROM import_proposals p JOIN (VALUES
  ('heels','de','Fersenheben am Boden mit Wandkontakt','Das Gleichgewicht beim beidbeinigen Fersenheben üben','Mit beiden Händen eine feste Wand berühren und die Füße hüftbreit flach auf den Boden stellen.','Beide Fersen langsam anheben und auf den Fußballen groß werden.','Die Fersen leise absetzen und den ganzen Fuß belasten.','Die Knöchel bleiben über den Füßen','Unter Aufsicht auf festem Boden bleiben und bei Wackeln absetzen','Die Fersen nur wenig anheben','Oben kurz ruhig stehen'),
  ('heels','en','Floor heel raise with wall contact','Practise balance while lifting both heels','Touch a solid wall with both hands and stand with feet flat and hip-width apart.','Lift both heels slowly and stand tall on the balls of the feet.','Lower the heels quietly and settle onto the whole foot.','Keep the ankles aligned over the feet','Stay on firm ground under supervision and lower if unsteady','Lift the heels just a little','Balance briefly at the top'),
  ('reach','de','Kleine Kniebeuge mit Handtuch vor der Brust','Mit vorgestreckten Armen das Gleichgewicht in der Kniebeuge finden','Im schulterbreiten Stand ein Handtuch mit beiden Händen gerade nach vorn auf Brusthöhe halten.','Die Hüfte ein Stück nach hinten schieben und beide Knie beugen. Das Tuch bleibt vor dem Körper.','Über beide Füße aufstehen und die Arme entspannen.','Die Knie zeigen in Richtung der Zehen','Unter Aufsicht mit kleiner Beuge beginnen und bei abhebenden Fersen stoppen','Das Tuch näher an der Brust halten','Unten einen Atemzug verweilen'),
  ('reach','en','Shallow squat with a forward towel reach','Balance in a squat with arms reaching forward','Stand shoulder-width apart holding a towel straight forward in both hands at chest level.','Move the hips back a little and bend both knees. Keep the towel out in front.','Stand through both feet and relax the arms.','Point knees in line with toes','Start shallow under supervision and stop if the heels lift','Hold the towel nearer the chest','Stay low for one breath'),
  ('sit','de','Hüftknick im Sitzen auf dem Kasten','Das Vorneigen aus der Hüfte im Sitzen kennenlernen','Auf einem festen Kasten aufrecht sitzen, Füße breit aufstellen und die Hände an die Hüftfalten legen.','Den langen Oberkörper aus der Hüfte etwas nach vorn neigen. Der Sitz bleibt belastet.','Den Boden mit beiden Füßen drücken und aus der Hüfte aufrichten.','Kopf und Rücken bewegen sich gemeinsam','Unter Aufsicht ohne Last üben und vor dem Rundrücken umkehren','Den Oberkörper nur wenig neigen','Die geneigte Position kurz halten'),
  ('sit','en','Seated hip hinge on a box','Learn to lean from the hips while seated','Sit tall on a solid box with feet planted wide and hands at the hip creases.','Tip the long trunk slightly forward from the hips. Keep weight on the seat.','Press both feet into the ground and straighten from the hips.','Move the head and back together','Practise unloaded under supervision and return before the back rounds','Use a very small forward lean','Pause briefly in the hinge'),
  ('kneel','de','Hüfte aus dem Kniestand zurückschieben','Im Kniestand das Beugen und Strecken der Hüfte steuern','Auf einer weichen Matte hoch knien, die Knie hüftbreit ablegen und beide Arme nach vorn strecken.','Die Hüfte ein kleines Stück Richtung Fersen schieben und den Rücken lang lassen.','Die Hüfte wieder über die Knie bringen und aufrecht anhalten.','Die Knie bleiben weich gepolstert','Nur bei angenehmem Kniestand unter Aufsicht üben und bei Kniedruck sofort aufhören','Die Hüfte nur wenig bewegen','Vor dem Aufrichten kurz innehalten'),
  ('kneel','en','Tall-kneeling hip rock-back','Control hip flexion and extension while kneeling','Kneel tall on a padded mat with knees hip-width apart and both arms reaching forward.','Shift the hips a short way towards the heels with a long back.','Bring the hips over the knees again and stop upright.','Keep the knees cushioned','Require comfortable kneeling under supervision and stop immediately for knee pressure','Move the hips only slightly','Pause briefly before returning'),
  ('over','de','Kniebeuge mit Handtuch über Kopf','Das Gleichgewicht mit erhobenen Armen halten','Schulterbreit stehen und ein Handtuch mit weitem Griff bequem über den Kopf heben.','Mit dem Tuch über der Körpermitte die Knie beugen und die Hüfte etwas nach hinten führen.','Über beide Füße aufrichten und das Tuch vor dem Körper senken.','Die Rippen bleiben über dem Becken','Erst nach stabiler Kniebeuge und freier Armhebung unter direkter Aufsicht üben und bei Hohlkreuz stoppen','Das Tuch vor der Brust halten','Die Position unten kurz halten'),
  ('over','en','Overhead towel squat','Balance with arms raised','Stand shoulder-width apart and lift a towel comfortably overhead with a wide grip.','Keep the towel over the middle of the body while bending both knees and moving the hips slightly back.','Stand through both feet and lower the towel in front.','Keep the ribs over the pelvis','Require direct supervision, a steady squat and free arm elevation first and stop if the back arches','Hold the towel at chest level','Pause briefly at the bottom'),
  ('jump','de','Kleiner Kniebeugensprung mit Softball am Brustbein','Die Landung bei ruhigen Armen kontrollieren','Auf griffigem ebenem Boden einen leichten Softball mit beiden Händen am Brustbein halten und leicht in die Knie gehen.','Mit beiden Füßen gleichzeitig nur wenig abspringen und den Ball am Körper lassen.','Auf beiden Füßen leise landen, die Knie beugen und vollständig ausbalancieren.','Erst nach dem Landestopp neu beginnen','Unter direkter Aufsicht erst nach stabiler Landung ohne Ball üben und bei einknickenden Knien stoppen','Nur auf die Fußballen steigen','Nach der Landung länger ruhig stehen'),
  ('jump','en','Small squat jump with a soft ball at the chest','Control a landing with quiet arms','On grippy level ground hold a light foam ball at the breastbone in both hands and bend the knees slightly.','Make a small two-foot jump with the ball held close to the chest.','Land quietly on both feet, bend the knees and regain full balance.','Reset completely before jumping again','Require direct supervision and a steady landing without the ball first and stop if knees collapse inwards','Rise onto the balls of the feet','Hold the landing longer'),
  ('up','de','Vom Kniestand schrittweise in die kleine Kniebeuge','Den Wechsel vom Boden in den Stand ohne Sprung koordinieren','Am vorderen Rand einer rutschfesten Matte hoch knien. Vor der Matte Platz lassen.','Einen Fuß vor der Matte aufstellen und über den halben Kniestand das zweite Bein in eine kleine Kniebeuge nachholen.','Aufrichten und über den halben Kniestand einzeln auf die Matte zurückkehren. Das Führungsbein wechseln.','Den ganzen Fuß aufsetzen','Erst nach sicherem Aufstehen aus dem halben Kniestand unter direkter Aufsicht üben und bei Knieschmerz stoppen','Im halben Kniestand beginnen','Die kleine Kniebeuge kurz halten'),
  ('up','en','Step from kneeling into a shallow squat','Coordinate a floor-to-stand transition without jumping','Kneel tall near the front edge of a non-slip mat with clear space ahead.','Plant one foot ahead of the mat and move through half kneeling to bring the second foot into a shallow squat.','Stand tall and return one knee at a time through half kneeling onto the mat. Change the leading leg.','Plant the whole foot','Require direct supervision and a steady half-kneeling rise first and stop for knee pain','Begin in half kneeling','Pause briefly in the shallow squat'),
  ('pistol','de','Einbeinige Kniebeuge zur Box mit Softball','Das Standbein mit vorgestrecktem Gegengewicht kontrollieren','Vor einem hohen festen Kasten stehen. Einen Softball mit beiden Händen nach vorn halten und einen Fuß leicht vor dem Boden anheben.','Das Standbein beugen und die Hüfte nach hinten führen, bis sie den Kasten sanft berührt.','Über den ganzen Standfuß aufrichten und nach dem Durchgang das Bein wechseln.','Das Standknie folgt der Fußrichtung','Erst nach stabiler einbeiniger Teilbeuge unter direkter Aufsicht üben und bei Wegkippen absetzen','Die freie Ferse leicht aufstellen','Den Kasten nur kurz berühren'),
  ('pistol','en','Single-leg box squat with a soft ball','Control the standing leg with a forward counterbalance','Stand in front of a high stable box. Hold a soft ball out in both hands and lift one foot just off the ground in front.','Bend the standing leg and reach the hips back to touch the box gently.','Stand through the whole supporting foot and switch legs after the set.','Track the standing knee over the foot','Require direct supervision and a stable partial single-leg squat first and set down if tilting','Rest the free heel lightly on the ground','Touch the box only briefly'),
  ('single','de','Einbeiniger Hüftknick mit Handtuch','Hüfte und Standbein beim Vorneigen ausbalancieren','Ein Handtuch mit beiden Händen vor den Oberschenkeln halten. Das Gewicht auf einen Fuß verlagern und das Standknie leicht beugen.','Die Hüfte beugen und das andere Bein nach hinten strecken. Das Tuch sinkt nah am Standbein bis zum Knie.','Die Hüfte strecken, den freien Fuß abstellen und die Seite wechseln.','Beide Hüftknochen zeigen nach vorn unten','Unter direkter Aufsicht erst nach sicherem Einbeinstand üben und bei Verdrehung stoppen','Die hinteren Zehen am Boden lassen','Vor dem Aufrichten kurz balancieren'),
  ('single','en','Single-leg hip hinge with a towel','Balance the hips over the supporting leg during a hinge','Hold a towel in both hands in front of the thighs. Shift weight to one foot and soften the supporting knee.','Hinge forward and reach the free leg back. Lower the towel close to the standing leg as far as the knee.','Extend the hips, set the free foot down and switch sides.','Keep both hip points facing forward and down','Require direct supervision and a secure single-leg stance first and stop if twisting','Keep the rear toes on the ground','Balance briefly before rising'),
  ('hop','de','Kleiner Sprung mit Landestopp und Rückwärtsschritt','Nach der Landung kontrolliert in den Ausfallschritt wechseln','Auf ebener griffiger Fläche ohne Zusatzlast leicht in die Knie gehen und Platz nach hinten prüfen.','Klein abspringen, beidbeinig weich landen und vollständig anhalten.','Erst nach stabilem Stand einen Fuß nach hinten in einen kurzen Ausfallschritt setzen und zurückholen. Die Seite wechseln.','Der Sprung und der Schritt bleiben getrennt','Erst nach sicheren Landungen und Rückwärtsschritten unter direkter Aufsicht üben und bei Wackeln abbrechen','Vor dem Rückwärtsschritt nur auf die Ballen steigen','Die Landung länger halten'),
  ('hop','en','Small jump with a landing pause and reverse lunge','Control the transition from landing to lunging','On firm level ground bend the knees slightly without weights and check the space behind.','Make a small jump, land softly on both feet and stop completely.','Only once steady step one foot back into a short lunge and return. Change sides.','Separate the jump and the step','Require direct supervision and steady landings and reverse lunges first and stop if unsteady','Rise onto the toes before stepping back','Hold the landing longer'),
  ('split','de','Kniebeuge im versetzten Stand mit tiefem Sandsack','Das Gewicht im versetzten Stand auf beide Füße verteilen','Einen leichten verschlossenen Sandsack mit beiden Händen vor dem Becken halten. Einen Fuß eine halbe Fußlänge vorsetzen und die Füße hüftbreit lassen.','Beide Knie beugen und die Hüfte senken. Der Sack bleibt dicht vor den Oberschenkeln.','Über beide Füße aufrichten und erst im Stand die Fußstellung wechseln.','Das Becken zeigt nach vorn','Erst nach stabilem versetztem Stand ohne Last unter direkter Aufsicht üben und bei Verdrehen stoppen','Den Sack weglassen','In der Beuge kurz halten'),
  ('split','en','Staggered squat with a low sandbag hold','Share the load between the feet in a staggered stance','Hold a light sealed sandbag in both hands in front of the pelvis. Stagger one foot half a foot length ahead while keeping hip-width spacing.','Bend both knees and lower the hips. Keep the bag close to the thighs.','Stand through both feet and only then switch the stagger.','Keep the pelvis facing forward','Require direct supervision and a stable unloaded staggered stance first and stop if twisting','Leave out the bag','Pause briefly in the squat'),
  ('narrow','de','Schmale Kniebeuge mit Softball am Brustbein','Die Knie bei etwas engerem Stand ruhig führen','Die Füße bequem etwas enger als schulterbreit aufstellen und einen Softball mit beiden Händen an die Brust nehmen.','Die Hüfte ein Stück nach hinten unten führen und beide Knie in Fußrichtung beugen.','Über die ganzen Fußsohlen wieder aufstehen und den Ball am Brustbein halten.','Die Fersen bleiben am Boden','Unter direkter Aufsicht erst nach stabiler normaler Kniebeuge üben und bei einknickenden Knien stoppen','Den Stand etwas verbreitern','Den Weg nach unten verlangsamen'),
  ('narrow','en','Narrow squat with a soft ball at the chest','Guide the knees steadily in a slightly narrower stance','Place the feet comfortably just inside shoulder width and hold a soft ball against the chest in both hands.','Shift the hips back and down a little and bend both knees in line with the feet.','Stand through the whole foot on both sides while holding the ball at the breastbone.','Keep the heels grounded','Require direct supervision and a steady regular squat first and stop if knees collapse inwards','Widen the stance slightly','Slow the descent'),
  ('long','de','Langer Schritt nach vorn mit Handtuch','Im langen Schritt das vordere Bein kontrolliert belasten','Hüftbreit stehen und ein Handtuch mit beiden Händen vor der Brust nach vorn halten.','Einen langen bequemen Schritt nach vorn machen und das vordere Knie leicht beugen. Das hintere Bein bleibt lang mit weichem Knie und angehobener Ferse.','Mit dem vorderen Fuß in den Stand zurückdrücken und nach dem Durchgang die Seite wechseln.','Beide Füße behalten seitlichen Abstand','Unter direkter Aufsicht erst nach stabilem Ausfallschritt üben und bei Balanceverlust stoppen','Den Schritt verkürzen','Die Schrittposition kurz halten'),
  ('long','en','Long forward step with a towel reach','Control the load on the front leg during a long step','Stand hip-width apart holding a towel out in both hands at chest height.','Take a comfortable long step forward and bend the front knee slightly. Keep the rear leg long with a soft knee and raised heel.','Push off the front foot to stand and switch sides after the set.','Maintain lateral space between the feet','Require direct supervision and a steady lunge first and stop if balance is lost','Shorten the step','Pause briefly in the split position'),
  ('seated','de','Wadenheben im Sitzen mit Sandsack','Die Waden bei gebeugten Knien kräftigen','Auf einem festen Kasten aufrecht sitzen und beide Füße flach aufstellen. Einen leichten Sandsack quer auf den Oberschenkeln oberhalb der Knie mit beiden Händen sichern.','Beide Fersen anheben und die Fußballen am Boden lassen.','Die Fersen leise absenken und den Sack vor dem Aufstehen abgeben.','Der Sack liegt auf den Oberschenkeln frei von den Kniescheiben','Erst nach sicherem Sitz unter direkter Aufsicht üben und bei Druck am Knie abbrechen','Die Fersen ohne Last heben','Die obere Position kurz halten'),
  ('seated','en','Seated sandbag calf raise','Strengthen the calves with the knees bent','Sit tall on a solid box and plant both feet. Secure a light sandbag across the thighs above the knees with both hands.','Lift both heels while leaving the balls of the feet on the ground.','Lower the heels quietly and hand off the bag before standing.','Keep the bag on the thighs clear of the kneecaps','Require direct supervision and a secure seat first and stop for knee pressure','Raise the heels without a load','Pause briefly at the top'),
  ('rise','de','Beidbeiniges Wadenheben mit Sandsack im Brustgriff','Die Waden unter gleichmäßig verteilter Last kräftigen','Auf ebenem Boden hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen dicht an die Brust nehmen.','Beide Fersen anheben und den Körper gerade nach oben führen.','Die Fersen kontrolliert bis auf den Boden zurückführen und vor dem Absetzen des Sacks sicher stehen.','Die Knöchel bleiben über den Füßen','Unter direkter Aufsicht erst nach sicherem Fersenheben ohne Last üben und bei Wackeln stoppen','Ohne Sack auf die Ballen steigen','Das Absenken verlangsamen'),
  ('rise','en','Standing calf raise with a chest-held sandbag','Strengthen the calves with an evenly balanced load','Stand hip-width apart on level ground and hug a light sealed sandbag close to the chest.','Lift both heels and move the body straight upwards.','Lower the heels under control to the ground and stand securely before setting down the bag.','Keep the ankles aligned over the feet','Require direct supervision and a steady unloaded heel raise first and stop if unsteady','Rise onto the forefeet without the bag','Slow the descent'),
  ('bridge','de','Beckenbrücke mit Sandsack auf der Matte','Die Hüfte vom Boden gegen eine leichte Last strecken','In Rückenlage auf der Matte die Füße hüftbreit aufstellen und einen kleinen weichen Sandsack mit beiden Händen quer über den Hüftfalten sichern.','Beide Füße in den Boden drücken und das Becken bis zur Linie von Knien und Schultern heben.','Das Becken ruhig auf die Matte senken und den Sack vor dem Aufsetzen entfernen.','Der Sack bleibt unterhalb des Bauchs','Unter direkter Aufsicht erst nach stabiler Brücke ohne Last üben und bei Druck oder Rückenschmerz stoppen','Ohne Sandsack üben','Die Hüfte oben kurz ruhig halten'),
  ('bridge','en','Sandbag glute bridge on a mat','Extend the hips from the floor against a light load','Lie face up on a mat with feet hip-width apart and planted. Secure a small soft sandbag across the hip creases with both hands.','Press both feet into the ground and raise the pelvis into line with the knees and shoulders.','Lower the pelvis gently to the mat and remove the bag before sitting up.','Keep the bag below the abdomen','Require direct supervision and a steady unloaded bridge first and stop for pressure or back pain','Practise without the sandbag','Steady the hips briefly at the top'),
  ('box','de','Sandsackkniebeuge bis zum Kasten','Die Tiefe der Kniebeuge mit einem festen Ziel steuern','Vor einem standsicheren Kasten schulterbreit stehen und einen leichten Sandsack mit beiden Armen an die Brust nehmen.','Die Hüfte zurückschieben und beide Knie beugen, bis das Gesäß den Kasten sanft berührt.','Ohne Schwung über beide Füße aufstehen und das Gleichgewicht sichern.','Die Füße bleiben voll belastet','Unter direkter Aufsicht erst nach sicherer Kniebeuge zum Kasten ohne Last üben und bei Fallen auf den Sitz stoppen','Ohne Sandsack zur Box beugen','Beim Berühren kurz innehalten'),
  ('box','en','Sandbag squat to a box','Use a solid target to control squat depth','Stand shoulder-width apart in front of a stable box and hug a light sandbag to the chest.','Send the hips back and bend both knees until the seat brushes the box gently.','Stand through both feet without rocking and regain balance.','Keep pressure through the whole foot','Require direct supervision and a controlled unloaded box squat first and stop if dropping onto the seat','Squat to the box without the bag','Pause briefly on contact'),
  ('front','de','Frontkniebeuge mit Sandsack auf den Unterarmen','Die Last vor den Schultern mit hohen Ellenbogen stabilisieren','Schulterbreit stehen und einen leichten kompakten Sandsack mit Hilfe auf beiden Unterarmen vor den Schultern aufnehmen. Die Ellenbogen zeigen nach vorn.','Die Knie in Fußrichtung beugen und die Hüfte senken, solange der Sack ruhig liegt.','Über beide Füße aufrichten und nach dem Satz den Sack mit Hilfe abgeben.','Sicht und Atmung bleiben frei','Unter direkter Aufsicht erst nach sicherem Frontgriff üben und bei sinkenden Ellenbogen stoppen','Den Frontgriff ohne Last nachstellen','Die Abwärtsbewegung verlangsamen'),
  ('front','en','Front squat with sandbag on the forearms','Stabilise a front load with lifted elbows','Stand shoulder-width apart and receive a light compact sandbag with assistance on both forearms in front of the shoulders. Point the elbows forward.','Track the knees over the feet and lower the hips only while the bag stays steady.','Stand through both feet and hand off the bag with assistance after the set.','Keep vision and breathing clear','Require direct supervision and a secure front hold first and stop if elbows drop','Rehearse the front hold unloaded','Slow the descent'),
  ('deep','de','Tiefe Kniebeuge mit umarmtem Sandsack','Die individuell mögliche Beugetiefe unter leichter Last kontrollieren','Einen kleinen leichten Sandsack eng an die Brust nehmen und die Füße schulterbreit mit leicht geöffneten Spitzen aufstellen.','Hüfte und Knie gemeinsam beugen und nur so tief sinken, wie die Fersen unten und der Rücken stabil bleiben.','Ohne Federn in einer flüssigen Bewegung aufrichten und oben sicher stehen.','Die Knie folgen der Fußrichtung','Unter direkter Aufsicht erst nach sicherer tiefer Kniebeuge ohne Last üben und bei Rundrücken umkehren','Die Beugetiefe reduzieren','Den Abstieg über drei Zählzeiten führen'),
  ('deep','en','Deep squat with a hugged sandbag','Control individual squat depth under a light load','Hug a small light sandbag close to the chest and stand shoulder-width apart with toes slightly turned out.','Bend hips and knees together and go only as deep as heels stay grounded and the back stable.','Rise in one smooth movement without bouncing and stand securely at the top.','Track knees in line with the feet','Require direct supervision and a steady unloaded deep squat first and turn back if the back rounds','Reduce squat depth','Descend over three counts'),
  ('thrust','de','Hüftheben mit Schulterauflage und Sandsack','Die Hüfte aus dem tiefen Sitz mit gestütztem oberen Rücken strecken','Eine feste Flachbank gegen Rutschen sichern. Den oberen Rücken an der Bank auflegen, Füße fest aufstellen und einen kleinen leichten Sandsack mit beiden Händen über den Hüftfalten halten.','Die Füße in den Boden drücken und die Hüfte bis zur Linie von Schultern und Knien heben.','Die Hüfte langsam absenken und den Sack vor dem Aufstehen abgeben.','Die Bank stützt den oberen Rücken unterhalb des Nackens','Unter direkter Aufsicht erst nach stabiler Hüftstreckung ohne Last üben und bei verrutschender Bank abbrechen','Ohne Sandsack heben','Die waagerechte Position kurz halten'),
  ('thrust','en','Bench-supported sandbag hip thrust','Extend the hips from a low seat with upper back support','Secure a firm flat bench against slipping. Rest the upper back against it, plant the feet and hold a small light sandbag over the hip creases in both hands.','Push the feet into the ground and lift the hips into line with the shoulders and knees.','Lower the hips slowly and hand off the bag before standing.','Support the upper back below the neck on the bench','Require direct supervision and a steady unloaded thrust first and stop if the bench moves','Lift without the bag','Pause briefly in the level position'),
  ('bench','de','Kleine Beckenbrücke auf der Flachbank mit Softball','Das Becken von der Bank abheben und den Ball ruhig führen','Auf einer niedrigen festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße sicher auf dem Boden aufstellen. Einen Softball mit beiden Händen am Becken halten.','Die Füße in den Boden drücken und das Becken nur wenige Zentimeter von der Bank lösen.','Das Becken sanft ablegen und den Ball vor dem Aufsetzen abgeben.','Kopf und Schultern bleiben auf der Bank','Unter direkter Aufsicht erst nach stabiler Bodenbrücke üben und bei unsicherem Fußkontakt abbrechen','Ohne Ball nur den Druck unter den Füßen erhöhen','Die kleine Hebung kurz halten'),
  ('bench','en','Small flat bench bridge with a soft ball','Lift the pelvis off the bench while keeping a ball steady','Lie face up on a low stable flat bench with head and back supported and both feet secure on the ground. Hold a soft ball at the pelvis with both hands.','Press the feet into the ground and lift the pelvis just a few centimetres clear of the bench.','Set the pelvis down gently and hand off the ball before sitting up.','Keep head and shoulders supported','Require direct supervision and a stable floor bridge first and stop if foot contact is insecure','Without a ball gently increase foot pressure only','Pause briefly in the small lift'),
  ('forward','de','Vorwärtsausfallschritt mit Sandsack im Brustgriff','Den Schritt nach vorn unter leichter Last abbremsen','Hüftbreit stehen und einen leichten geschlossenen Sandsack eng an die Brust nehmen.','Einen Fuß vorsetzen, beide Knie beugen und das hintere Knie kontrolliert Richtung Boden führen.','Mit dem vorderen Fuß in den Stand zurückdrücken und die Seite wechseln.','Den Oberkörper aufrecht halten','Erst nach stabilem Ausfallschritt ohne Last unter direkter Aufsicht üben und bei seitlichem Wackeln stoppen','Den Sack weglassen','In der Schrittstellung kurz pausieren'),
  ('forward','en','Forward lunge with a chest-held sandbag','Brake a forward step under a light load','Stand hip-width apart hugging a light sealed sandbag to the chest.','Step one foot forward, bend both knees and guide the rear knee towards the ground under control.','Push off the front foot to stand and switch sides.','Keep the trunk tall','Require direct supervision and a stable unloaded lunge first and stop if swaying sideways','Leave out the bag','Pause briefly in the split position'),
  ('back','de','Rückwärtsausfallschritt mit Sandsack im Brustgriff','Das vordere Standbein beim Zurücktreten belasten','Im hüftbreiten Stand einen leichten Sandsack an die Brust nehmen und die Fläche hinter dem Körper prüfen.','Mit einem Fuß nach hinten auf den Ballen treten und beide Knie beugen. Der vordere Fuß bleibt vollständig belastet.','Über das vordere Bein aufrichten, den hinteren Fuß heranholen und die Seite wechseln.','Das vordere Knie folgt der Fußrichtung','Erst nach sicherem Rückwärtsschritt ohne Last unter direkter Aufsicht üben und bei Kontrollverlust stoppen','Nur nach hinten tippen','Das hintere Knie langsamer absenken'),
  ('back','en','Reverse lunge with a chest-held sandbag','Load the front leg while stepping back','Stand hip-width apart hugging a light sandbag to the chest and check the space behind.','Step back onto the ball of one foot and bend both knees. Keep the whole front foot planted.','Stand through the front leg, bring the rear foot in and change sides.','Align the front knee with the foot','Require direct supervision and a secure unloaded back step first and stop if control slips','Tap the foot behind only','Lower the back knee more slowly'),
  ('suitcase','de','Einseitiges Kofferheben mit Kettlebell','Mit einseitiger Last eine seitliche Rumpfneigung verhindern','Eine leichte Kettlebell in einer Hand neben dem Bein halten. Beide Füße stehen hüftbreit und die Schultern auf gleicher Höhe.','Die Hüfte zurückschieben und beide Knie leicht beugen. Die Kugel dicht am äußeren Bein bis etwa Kniehöhe führen.','Hüfte und Knie strecken und das Gewicht vor dem Seitenwechsel sicher absetzen.','Den freien Arm seitlich ausbalancieren lassen','Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Seitneigung stoppen','Mit leerer Hand zum Knie greifen','Auf Kniehöhe kurz halten'),
  ('suitcase','en','Single-sided kettlebell suitcase hinge','Resist side bending under a one-sided load','Hold a light kettlebell in one hand beside the leg. Stand hip-width apart with shoulders level.','Push the hips back and soften both knees. Guide the bell close to the outside of the leg to knee level.','Extend hips and knees and set the weight down securely before switching sides.','Let the free arm balance out to the side','Require direct supervision and a stable hip hinge first and stop for sideways lean','Reach to the knee with an empty hand','Pause briefly at knee level'),
  ('speed','de','Zügig aus der Kniebeuge mit Softball aufrichten','Das Aufstehen beschleunigen und sicher abbremsen','Schulterbreit stehen und einen Softball mit beiden Händen dicht vor der Brust halten.','Die Knie kontrolliert beugen und die Hüfte in eine mittlere Kniebeuge senken.','Zügig aufrichten und auf beiden Füßen ruhig zum Stand kommen. Die Füße bleiben am Boden.','Zwischen den Wiederholungen vollständig anhalten','Unter direkter Aufsicht erst nach stabiler langsamer Kniebeuge üben und bei abhebenden Fersen stoppen','Im gleichmäßigen Tempo üben','Vor dem zügigen Aufrichten kurz halten'),
  ('speed','en','Brisk squat rise with a soft ball','Accelerate the rise and brake into a stable stance','Stand shoulder-width apart holding a soft ball close to the chest in both hands.','Bend the knees under control and lower the hips into a moderate squat.','Stand briskly and come to a steady stop with both feet on the ground throughout.','Reset completely between repetitions','Require direct supervision and a steady slow squat first and stop if heels lift','Use an even pace','Pause briefly before the brisk rise'),
  ('step','de','Aufstieg auf die niedrige Box mit Sandsack','Über ein Bein aufsteigen und den Abstieg kontrollieren','Vor einem niedrigen rutschfesten Kasten einen kleinen leichten Sandsack an der Brust halten und einen Fuß vollständig aufsetzen.','Über den oberen Fuß aufsteigen und den zweiten Fuß auf dem Kasten abstellen.','Mit dem zweiten Fuß zuerst langsam zurück auf den Boden steigen und das Führungsbein wechseln.','Der Blick auf die Kante bleibt frei','Erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht üben und bei wegrutschendem Kasten abbrechen','Ohne Sack aufsteigen','Den Abstieg verlangsamen'),
  ('step','en','Low box step-up with a sandbag','Step up through one leg and control the descent','Stand at a low non-slip box with a small light sandbag at the chest and place one whole foot on top.','Stand through the upper foot and bring the other foot onto the box.','Step down slowly with the second foot first and change the leading leg.','Keep the edge in clear view','Require direct supervision and a secure unloaded step-up first and stop if the box moves','Step up without the bag','Slow the step down'),
  ('wide','de','Breite Kniebeuge mit tief gehaltenem Sandsack','Die Hüfte im breiten Stand beugen und strecken','Etwas weiter als schulterbreit stehen und die Fußspitzen leicht öffnen. Einen leichten Sandsack mit beiden Händen vor dem Becken halten.','Die Knie in Fußrichtung beugen und den Sack zwischen den Beinen absenken. Der Rücken bleibt lang.','Mit beiden Füßen den Boden wegdrücken und aufrichten.','Beide Sohlen bleiben am Boden','Unter direkter Aufsicht erst nach stabilem breitem Stand üben und bei Leistenzug stoppen','Den Stand etwas schmaler wählen','Den Rückweg verlangsamen'),
  ('wide','en','Wide squat with a low sandbag hold','Bend and extend the hips in a wide stance','Stand slightly wider than shoulder width with toes turned out a little. Hold a light sandbag in both hands in front of the pelvis.','Track the knees over the feet and lower the bag between the legs. Keep a long back.','Push the ground away with both feet and stand.','Keep both soles grounded','Require direct supervision and a steady wide stance first and stop for groin discomfort','Narrow the stance a little','Slow the rise'),
  ('elbows','de','Zercher-Kniebeuge mit weichem Sandsack','Die Last in den Armbeugen vor dem Rumpf stabilisieren','Schulterbreit stehen und einen leichten weichen Sandsack quer in beiden Armbeugen aufnehmen. Die Hände vor der Brust zusammenführen.','Mit ruhigem Oberkörper Knie und Hüfte beugen, solange der Sack in den Armbeugen sicher liegt.','Über beide Füße aufstehen und den Sack nach dem Satz abgeben.','Die Ellenbogen bleiben vor dem Körper','Unter direkter Aufsicht erst nach sicherem Halten üben und bei Druck in den Armbeugen stoppen','Die Armhaltung ohne Last üben','Die Beuge langsamer ausführen'),
  ('elbows','en','Soft sandbag Zercher squat','Stabilise a front load in the crooks of the elbows','Stand shoulder-width apart with a light soft sandbag resting across both elbow creases. Bring the hands together at the chest.','Bend the knees and hips with a steady trunk only while the bag stays secure in the arms.','Stand through both feet and hand off the bag after the set.','Keep the elbows in front','Require direct supervision and a secure hold first and stop for pressure at the elbows','Practise the arm position unloaded','Slow the squat'),
  ('lift','de','Kreuzheben mit leichter Übungsstange vom Boden','Knie und Hüfte beim Anheben gemeinsam strecken','Auf fester ebener Fläche eine leichte Übungsstange mit großen leichten Technikscheiben über der Fußmitte ausrichten. Hüfte und Knie beugen und die Stange knapp außerhalb der Beine im Obergriff fassen.','Die Füße in den Boden drücken und die Stange dicht an den Beinen bis zum aufrechten Stand führen.','Die Hüfte zurückschieben, nach Passieren der Knie die Beine beugen und die Stange ruhig absetzen.','Den Rücken lang halten und oben aufrecht enden','Nur für Erwachsene mit sicherer Hebetechnik unter direkter Einzelaufsicht und bei Rundrücken stoppen','Die Bewegung mit leeren Händen üben','Den Rückweg langsamer führen'),
  ('lift','en','Light training bar deadlift from the ground','Extend the knees and hips together while lifting','On firm level ground centre a light practice bar with full-size lightweight technique plates above the midfoot. Bend hips and knees and take an overhand grip just outside the legs.','Press the feet into the ground and keep the bar close to the legs until standing tall.','Send the hips back, bend the knees once the bar clears them and set it down quietly.','Keep a long back and finish upright','Only for adults with secure lifting technique under direct one-to-one supervision and stop if the back rounds','Rehearse with empty hands','Slow the return'),
  ('hack','de','Kurze Kniebeuge mit Handtuch hinter den Beinen','Die Kniebeuge mit hinterer Handposition kontrollieren','Schulterbreit stehen und ein kleines Handtuch locker mit beiden Händen hinter den Oberschenkeln halten.','Beide Knie beugen und die Hüfte ein Stück absenken. Die Hände bleiben nah an der Rückseite der Beine.','Über die ganzen Füße aufrichten und das Tuch loslassen.','Die Schultern bleiben entspannt','Nur für Erwachsene mit freier Schulterbewegung unter direkter Aufsicht und bei Zug in der Schulter stoppen','Die Arme frei neben dem Körper lassen','Den Weg nach unten verlangsamen'),
  ('hack','en','Short squat with a towel behind the legs','Control a squat with the hands behind the body','Stand shoulder-width apart holding a small towel loosely behind the thighs in both hands.','Bend the knees and lower the hips slightly. Keep the hands near the backs of the legs.','Stand through the whole foot on both sides and release the towel.','Keep shoulders relaxed','Only for adults with free shoulder movement under direct supervision and stop for shoulder tension','Let the arms hang freely at the sides','Slow the descent'),
  ('high','de','Kniebeuge mit hoher Übungsstange','Die Kniebeuge bei hoher Stangenauflage aufrecht führen','Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Trapezmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und beide Hände sicher schließen.','Hüfte und Knie gemeinsam beugen und die Stange über der Fußmitte halten.','Gleichmäßig aufrichten und die Stange im sicheren Stand an die Hilfestellung abgeben.','Die Stange liegt auf der Muskulatur und lässt die Halswirbelsäule frei','Nur für Erwachsene nach sicherer Kniebeuge und geprüfter Auflage unter direkter Einzelaufsicht und bei Druck am Hals abbrechen','Die Haltung ohne Stange üben','Die Abwärtsbewegung verlangsamen'),
  ('high','en','High-bar squat with a light practice bar','Maintain an upright squat with a high bar position','With a spotter receive a very light unplated practice bar on the upper trapezius below the neck. Stand shoulder-width apart and close both hands securely.','Bend hips and knees together and keep the bar above the midfoot.','Rise evenly and hand the bar back to the spotter once steady.','Support the bar on muscle clear of the cervical spine','Only for adults with a stable squat and checked placement under direct one-to-one supervision and stop for neck pressure','Rehearse without a bar','Slow the descent'),
  ('low','de','Kniebeuge mit tiefer Übungsstange','Die Hüftbeugung bei tieferer Stangenauflage kontrollieren','Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der hinteren Schultermuskulatur unterhalb der oberen Trapezmuskulatur aufnehmen. Beide Hände sicher schließen und schulterbreit stehen.','Die Hüfte zurückführen und beide Knie beugen. Den langen Oberkörper aus der Hüfte so weit neigen, dass die Stange über der Fußmitte bleibt.','Über beide Füße aufrichten und die Stange im Stand an die Hilfestellung abgeben.','Die Hände sichern die Auflage ohne die Stange zu tragen','Nur für Erwachsene mit geprüfter tiefer Auflage unter direkter Einzelaufsicht und bei Schulterdruck oder Rutschen sofort abbrechen','Die Bewegung ohne Stange üben','Die Beuge langsamer führen'),
  ('low','en','Low-bar squat with a light practice bar','Control hip flexion with a lower bar placement','With a spotter receive a very light unplated practice bar on the rear shoulder muscles below the upper trapezius. Close both hands securely and stand shoulder-width apart.','Send the hips back and bend both knees. Incline the long torso from the hips enough to keep the bar above the midfoot.','Stand through both feet and hand the bar back to the spotter.','Secure the bar position without carrying it in the hands','Only for adults with checked low-bar placement under direct one-to-one supervision and stop immediately for shoulder pressure or slipping','Rehearse without the bar','Slow the descent'),
  ('hinge','de','Hüftbeuge mit leichter Übungsstange am oberen Rücken','Die hinteren Oberschenkel bei stabiler Rumpfhaltung belasten','Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Rückenmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und die Knie leicht beugen.','Die Hüfte nach hinten führen und den langen Oberkörper nur bis zu einem leichten Zug an der Oberschenkelrückseite neigen.','Die Hüfte strecken, aufrecht anhalten und die Stange an die Hilfestellung abgeben.','Der Kniewinkel bleibt annähernd gleich','Nur für Erwachsene nach sicherer unbelasteter Hüftbeuge unter direkter Einzelaufsicht und bei Rundrücken stoppen','Den Hüftknick ohne Stange üben','Vor dem Aufrichten kurz innehalten'),
  ('hinge','en','Good morning with a light practice bar on the upper back','Load the hamstrings with a stable trunk','With a spotter receive a very light unplated practice bar on the upper back muscles below the neck. Stand shoulder-width apart and soften both knees.','Send the hips back and tip the long torso forward only to a gentle stretch in the hamstrings.','Extend the hips, stand still and hand the bar back to the spotter.','Keep the knee angle nearly constant','Only for adults with a sound unloaded hinge under direct one-to-one supervision and stop if the back rounds','Rehearse the hinge without a bar','Pause briefly before rising')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk<>'low','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=true,supports_seconds=p.risk<>'high',supports_minutes=p.risk<>'high',supports_rounds=p.risk<>'high',
  supports_metres=false,default_duration_seconds=60,
  suitable_for_kids=p.age<=9,suitable_for_youth=p.age<18,suitable_for_adults=true,
  surface_requirements='Ebene trockene Fläche und sichere Abstände prüfen.',
  weather_terrain='Bei Nässe, schlechter Sicht oder Gegenverkehr aussetzen.',
  outdoor_suitable=true,updated_at=current_timestamp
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
  outdoor_variant=c.start_pose||' '||c.safety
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
  CASE WHEN category='balance-agility' THEN 'balance-precision' WHEN category='throw' THEN 'balance-precision' WHEN kind='mobility' THEN 'mobility-coordination'
    WHEN list_contains(string_split(patterns,','),'hang') THEN 'grip-hang' WHEN category='ocr-skill' THEN 'pull-support' WHEN category='grip-rig' THEN 'pull-support'
    WHEN category='carry-lift' THEN 'carry-load' ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
UPDATE exercise_environment_reviews v SET review_status='pending',replacement_equipment=p.material,
  reason='Outdoor-Aufbau, Altersgrenze, Material und Kapazität vor Ort prüfen.'
FROM import_proposals p WHERE v.review_status='catalog' AND v.exercise_id=p.id;
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';


DROP TABLE keepers;
DROP TABLE selected_imports;

-- Migration 122 used the risk enum for one impact value. Preserve the
-- original illustration prompt as evidence of what was actually generated.
UPDATE exercises AS e SET impact_level='moderate'
WHERE e.canonical_name='dumbbell plyo squat' AND e.impact_level='medium'
  AND e.min_age=12 AND e.supervision='direct' AND e.risk_level='medium'
  AND NOT e.archived AND e.seed_key IS NULL
  AND (SELECT sha256(string_agg(t.locale||t.name||coalesce(t.instructions,''),'' ORDER BY t.locale))
       FROM exercise_translations t WHERE t.exercise_id=e.id)='064e7f0f96c783afa386e71590d0f124b2f11ef0911dce62546a91d2d81d988c'
  AND EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id
      AND m.storage_key='named/elm/switch-v1.png' AND m.review_status='pending')
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::VARCHAR);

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
  ('named/alder/heels-v1.png','3b57c1044edf024a8eb7c864c84075c0adfe4f0c51ee91d473c249863e1dc125',2172,724,'barbell floor calf raise','1370','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: febdc23d-42dd-4c30-a922-f4621c7d74fe

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Fersenheben am Boden mit Wandkontakt
Summary: Das Gleichgewicht beim beidbeinigen Fersenheben üben
Purpose: Das Gleichgewicht beim beidbeinigen Fersenheben üben
Setup: Mit beiden Händen eine feste Wand berühren und die Füße hüftbreit flach auf den Boden stellen.
Starting position: Mit beiden Händen eine feste Wand berühren und die Füße hüftbreit flach auf den Boden stellen.
Ordered execution: 1. Mit beiden Händen eine feste Wand berühren und die Füße hüftbreit flach auf den Boden stellen.
2. Beide Fersen langsam anheben und auf den Fußballen groß werden.
3. Die Fersen leise absetzen und den ganzen Fuß belasten.
Finish and reset: Die Fersen leise absetzen und den ganzen Fuß belasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knöchel bleiben über den Füßen; Unter Aufsicht auf festem Boden bleiben und bei Wackeln absetzen
Quality criteria: Die Knöchel bleiben über den Füßen. Unter Aufsicht auf festem Boden bleiben und bei Wackeln absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knöchel bleiben über den Füßen. Die Fersen nur wenig anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht auf festem Boden bleiben und bei Wackeln absetzen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht auf festem Boden bleiben und bei Wackeln absetzen.
Fallback: Die Fersen nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Floor heel raise with wall contact
Summary: Practise balance while lifting both heels
Purpose: Practise balance while lifting both heels
Setup: Touch a solid wall with both hands and stand with feet flat and hip-width apart.
Starting position: Touch a solid wall with both hands and stand with feet flat and hip-width apart.
Ordered execution: 1. Touch a solid wall with both hands and stand with feet flat and hip-width apart.
2. Lift both heels slowly and stand tall on the balls of the feet.
3. Lower the heels quietly and settle onto the whole foot.
Finish and reset: Lower the heels quietly and settle onto the whole foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ankles aligned over the feet; Stay on firm ground under supervision and lower if unsteady
Quality criteria: Keep the ankles aligned over the feet. Stay on firm ground under supervision and lower if unsteady.
Common mistakes and corrections: Control is lost. → Keep the ankles aligned over the feet. Lift the heels just a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stay on firm ground under supervision and lower if unsteady.
Prerequisites: Understand the stop signal. Stay on firm ground under supervision and lower if unsteady.
Fallback: Lift the heels just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Two hands touching wall, stand flat then lift both heels then lower on flat ground.'),
  ('named/alder/reach-v2.png','b81bd26feec4934d7048d62e15a39ec7b1f8676f23a8b4f10ead60fb404aedcc',2172,724,'frankenstein squat','3194','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6b44b3e5-cc04-467b-9681-2789325b00e7

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit Handtuch vor der Brust
Summary: Mit vorgestreckten Armen das Gleichgewicht in der Kniebeuge finden
Purpose: Mit vorgestreckten Armen das Gleichgewicht in der Kniebeuge finden
Setup: Im schulterbreiten Stand ein Handtuch mit beiden Händen gerade nach vorn auf Brusthöhe halten.
Starting position: Im schulterbreiten Stand ein Handtuch mit beiden Händen gerade nach vorn auf Brusthöhe halten.
Ordered execution: 1. Im schulterbreiten Stand ein Handtuch mit beiden Händen gerade nach vorn auf Brusthöhe halten.
2. Die Hüfte ein Stück nach hinten schieben und beide Knie beugen. Das Tuch bleibt vor dem Körper.
3. Über beide Füße aufstehen und die Arme entspannen.
Finish and reset: Über beide Füße aufstehen und die Arme entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen in Richtung der Zehen; Unter Aufsicht mit kleiner Beuge beginnen und bei abhebenden Fersen stoppen
Quality criteria: Die Knie zeigen in Richtung der Zehen. Unter Aufsicht mit kleiner Beuge beginnen und bei abhebenden Fersen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen in Richtung der Zehen. Das Tuch näher an der Brust halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht mit kleiner Beuge beginnen und bei abhebenden Fersen stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht mit kleiner Beuge beginnen und bei abhebenden Fersen stoppen.
Fallback: Das Tuch näher an der Brust halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with a forward towel reach
Summary: Balance in a squat with arms reaching forward
Purpose: Balance in a squat with arms reaching forward
Setup: Stand shoulder-width apart holding a towel straight forward in both hands at chest level.
Starting position: Stand shoulder-width apart holding a towel straight forward in both hands at chest level.
Ordered execution: 1. Stand shoulder-width apart holding a towel straight forward in both hands at chest level.
2. Move the hips back a little and bend both knees. Keep the towel out in front.
3. Stand through both feet and relax the arms.
Finish and reset: Stand through both feet and relax the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point knees in line with toes; Start shallow under supervision and stop if the heels lift
Quality criteria: Point knees in line with toes. Start shallow under supervision and stop if the heels lift.
Common mistakes and corrections: Control is lost. → Point knees in line with toes. Hold the towel nearer the chest.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Start shallow under supervision and stop if the heels lift.
Prerequisites: Understand the stop signal. Start shallow under supervision and stop if the heels lift.
Fallback: Hold the towel nearer the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hold one white towel stretched straight forward at chest height. Stand, shallow squat, stand again. Important: in panel THREE the hands MUST STILL hold the same white towel clearly between both hands at waist height. Show towel in all three views, no empty hands.'),
  ('named/alder/sit-v1.png','132c155ef0b3db8388a550106555d14f3fde3516bb7cd3626c8756641775ca56',2172,724,'barbell seated good morning','0090','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 821b0726-10d1-4405-b81e-e1f67fb87f5a

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftknick im Sitzen auf dem Kasten
Summary: Das Vorneigen aus der Hüfte im Sitzen kennenlernen
Purpose: Das Vorneigen aus der Hüfte im Sitzen kennenlernen
Setup: Auf einem festen Kasten aufrecht sitzen, Füße breit aufstellen und die Hände an die Hüftfalten legen.
Starting position: Auf einem festen Kasten aufrecht sitzen, Füße breit aufstellen und die Hände an die Hüftfalten legen.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, Füße breit aufstellen und die Hände an die Hüftfalten legen.
2. Den langen Oberkörper aus der Hüfte etwas nach vorn neigen. Der Sitz bleibt belastet.
3. Den Boden mit beiden Füßen drücken und aus der Hüfte aufrichten.
Finish and reset: Den Boden mit beiden Füßen drücken und aus der Hüfte aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Rücken bewegen sich gemeinsam; Unter Aufsicht ohne Last üben und vor dem Rundrücken umkehren
Quality criteria: Kopf und Rücken bewegen sich gemeinsam. Unter Aufsicht ohne Last üben und vor dem Rundrücken umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Rücken bewegen sich gemeinsam. Den Oberkörper nur wenig neigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht ohne Last üben und vor dem Rundrücken umkehren.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht ohne Last üben und vor dem Rundrücken umkehren.
Fallback: Den Oberkörper nur wenig neigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated hip hinge on a box
Summary: Learn to lean from the hips while seated
Purpose: Learn to lean from the hips while seated
Setup: Sit tall on a solid box with feet planted wide and hands at the hip creases.
Starting position: Sit tall on a solid box with feet planted wide and hands at the hip creases.
Ordered execution: 1. Sit tall on a solid box with feet planted wide and hands at the hip creases.
2. Tip the long trunk slightly forward from the hips. Keep weight on the seat.
3. Press both feet into the ground and straighten from the hips.
Finish and reset: Press both feet into the ground and straighten from the hips.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move the head and back together; Practise unloaded under supervision and return before the back rounds
Quality criteria: Move the head and back together. Practise unloaded under supervision and return before the back rounds.
Common mistakes and corrections: Control is lost. → Move the head and back together. Use a very small forward lean.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise unloaded under supervision and return before the back rounds.
Prerequisites: Understand the stop signal. Practise unloaded under supervision and return before the back rounds.
Fallback: Use a very small forward lean
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box with feet planted, hands on hips. Upright, hinge torso forward from hips, upright. No weights.'),
  ('named/alder/kneel-v1.png','eab310ffdf5062c3fa581e5cd01e5741f8e32d77d77ff9b7553071c5a1ac4f80',2172,724,'barbell squat (on knees)','0102','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c4f0d166-0587-4040-9dca-54a87a6af568

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüfte aus dem Kniestand zurückschieben
Summary: Im Kniestand das Beugen und Strecken der Hüfte steuern
Purpose: Im Kniestand das Beugen und Strecken der Hüfte steuern
Setup: Auf einer weichen Matte hoch knien, die Knie hüftbreit ablegen und beide Arme nach vorn strecken.
Starting position: Auf einer weichen Matte hoch knien, die Knie hüftbreit ablegen und beide Arme nach vorn strecken.
Ordered execution: 1. Auf einer weichen Matte hoch knien, die Knie hüftbreit ablegen und beide Arme nach vorn strecken.
2. Die Hüfte ein kleines Stück Richtung Fersen schieben und den Rücken lang lassen.
3. Die Hüfte wieder über die Knie bringen und aufrecht anhalten.
Finish and reset: Die Hüfte wieder über die Knie bringen und aufrecht anhalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben weich gepolstert; Nur bei angenehmem Kniestand unter Aufsicht üben und bei Kniedruck sofort aufhören
Quality criteria: Die Knie bleiben weich gepolstert. Nur bei angenehmem Kniestand unter Aufsicht üben und bei Kniedruck sofort aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben weich gepolstert. Die Hüfte nur wenig bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei angenehmem Kniestand unter Aufsicht üben und bei Kniedruck sofort aufhören.
Prerequisites: Stoppsignal verstehen. Nur bei angenehmem Kniestand unter Aufsicht üben und bei Kniedruck sofort aufhören.
Fallback: Die Hüfte nur wenig bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall-kneeling hip rock-back
Summary: Control hip flexion and extension while kneeling
Purpose: Control hip flexion and extension while kneeling
Setup: Kneel tall on a padded mat with knees hip-width apart and both arms reaching forward.
Starting position: Kneel tall on a padded mat with knees hip-width apart and both arms reaching forward.
Ordered execution: 1. Kneel tall on a padded mat with knees hip-width apart and both arms reaching forward.
2. Shift the hips a short way towards the heels with a long back.
3. Bring the hips over the knees again and stop upright.
Finish and reset: Bring the hips over the knees again and stop upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees cushioned; Require comfortable kneeling under supervision and stop immediately for knee pressure
Quality criteria: Keep the knees cushioned. Require comfortable kneeling under supervision and stop immediately for knee pressure.
Common mistakes and corrections: Control is lost. → Keep the knees cushioned. Move the hips only slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require comfortable kneeling under supervision and stop immediately for knee pressure.
Prerequisites: Understand the stop signal. Require comfortable kneeling under supervision and stop immediately for knee pressure.
Fallback: Move the hips only slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees resting on mat throughout, arms forward. Tall kneeling, hips back towards heels, tall kneeling.'),
  ('named/alder/over-v1.png','11d012b242aa8e4db47b582a7a5d7ec07932a9963c01261bbe603d9e411cf670',2172,724,'barbell overhead squat','0069','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ac8319cd-4b4e-4f59-bfa8-1df224cabcff

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Handtuch über Kopf
Summary: Das Gleichgewicht mit erhobenen Armen halten
Purpose: Das Gleichgewicht mit erhobenen Armen halten
Setup: Schulterbreit stehen und ein Handtuch mit weitem Griff bequem über den Kopf heben.
Starting position: Schulterbreit stehen und ein Handtuch mit weitem Griff bequem über den Kopf heben.
Ordered execution: 1. Schulterbreit stehen und ein Handtuch mit weitem Griff bequem über den Kopf heben.
2. Mit dem Tuch über der Körpermitte die Knie beugen und die Hüfte etwas nach hinten führen.
3. Über beide Füße aufrichten und das Tuch vor dem Körper senken.
Finish and reset: Über beide Füße aufrichten und das Tuch vor dem Körper senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Erst nach stabiler Kniebeuge und freier Armhebung unter direkter Aufsicht üben und bei Hohlkreuz stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Erst nach stabiler Kniebeuge und freier Armhebung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Das Tuch vor der Brust halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Kniebeuge und freier Armhebung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Kniebeuge und freier Armhebung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Fallback: Das Tuch vor der Brust halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhead towel squat
Summary: Balance with arms raised
Purpose: Balance with arms raised
Setup: Stand shoulder-width apart and lift a towel comfortably overhead with a wide grip.
Starting position: Stand shoulder-width apart and lift a towel comfortably overhead with a wide grip.
Ordered execution: 1. Stand shoulder-width apart and lift a towel comfortably overhead with a wide grip.
2. Keep the towel over the middle of the body while bending both knees and moving the hips slightly back.
3. Stand through both feet and lower the towel in front.
Finish and reset: Stand through both feet and lower the towel in front.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Require direct supervision, a steady squat and free arm elevation first and stop if the back arches
Quality criteria: Keep the ribs over the pelvis. Require direct supervision, a steady squat and free arm elevation first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Hold the towel at chest level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady squat and free arm elevation first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision, a steady squat and free arm elevation first and stop if the back arches.
Fallback: Hold the towel at chest level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Wide grip holding one long towel overhead. Stand, squat with towel still overhead, stand.'),
  ('named/alder/jump-v1.png','9c89c14d2f3db490b5afd825ab9f1c2a08448e86476b7e3fe924ba3e77e09cfe',2172,724,'barbell jump squat','0053','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 93e525d3-fadc-4271-b437-58795b31faaa

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Springen / Jump, Landen / Land, Kniebeuge / Squat

German exercise reference
Name: Kleiner Kniebeugensprung mit Softball am Brustbein
Summary: Die Landung bei ruhigen Armen kontrollieren
Purpose: Die Landung bei ruhigen Armen kontrollieren
Setup: Auf griffigem ebenem Boden einen leichten Softball mit beiden Händen am Brustbein halten und leicht in die Knie gehen.
Starting position: Auf griffigem ebenem Boden einen leichten Softball mit beiden Händen am Brustbein halten und leicht in die Knie gehen.
Ordered execution: 1. Auf griffigem ebenem Boden einen leichten Softball mit beiden Händen am Brustbein halten und leicht in die Knie gehen.
2. Mit beiden Füßen gleichzeitig nur wenig abspringen und den Ball am Körper lassen.
3. Auf beiden Füßen leise landen, die Knie beugen und vollständig ausbalancieren.
Finish and reset: Auf beiden Füßen leise landen, die Knie beugen und vollständig ausbalancieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Erst nach dem Landestopp neu beginnen; Unter direkter Aufsicht erst nach stabiler Landung ohne Ball üben und bei einknickenden Knien stoppen
Quality criteria: Erst nach dem Landestopp neu beginnen. Unter direkter Aufsicht erst nach stabiler Landung ohne Ball üben und bei einknickenden Knien stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Erst nach dem Landestopp neu beginnen. Nur auf die Fußballen steigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Landung ohne Ball üben und bei einknickenden Knien stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Landung ohne Ball üben und bei einknickenden Knien stoppen.
Fallback: Nur auf die Fußballen steigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small squat jump with a soft ball at the chest
Summary: Control a landing with quiet arms
Purpose: Control a landing with quiet arms
Setup: On grippy level ground hold a light foam ball at the breastbone in both hands and bend the knees slightly.
Starting position: On grippy level ground hold a light foam ball at the breastbone in both hands and bend the knees slightly.
Ordered execution: 1. On grippy level ground hold a light foam ball at the breastbone in both hands and bend the knees slightly.
2. Make a small two-foot jump with the ball held close to the chest.
3. Land quietly on both feet, bend the knees and regain full balance.
Finish and reset: Land quietly on both feet, bend the knees and regain full balance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Reset completely before jumping again; Require direct supervision and a steady landing without the ball first and stop if knees collapse inwards
Quality criteria: Reset completely before jumping again. Require direct supervision and a steady landing without the ball first and stop if knees collapse inwards.
Common mistakes and corrections: Control is lost. → Reset completely before jumping again. Rise onto the balls of the feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady landing without the ball first and stop if knees collapse inwards.
Prerequisites: Understand the stop signal. Require direct supervision and a steady landing without the ball first and stop if knees collapse inwards.
Fallback: Rise onto the balls of the feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hold a small red foam ball against sternum. Shallow squat, tiny vertical jump both feet off ground, soft landing.'),
  ('named/alder/up-v1.png','e2c70c8b660cc251ba5832b0560e7bdde677b4a03f0f57c9e664148ec903a3fd',2172,724,'kneeling jump squat','1420','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5681c29e-4cde-4ca8-af2d-96ab7afbb48d

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge, Kniebeuge / Squat

German exercise reference
Name: Vom Kniestand schrittweise in die kleine Kniebeuge
Summary: Den Wechsel vom Boden in den Stand ohne Sprung koordinieren
Purpose: Den Wechsel vom Boden in den Stand ohne Sprung koordinieren
Setup: Am vorderen Rand einer rutschfesten Matte hoch knien. Vor der Matte Platz lassen.
Starting position: Am vorderen Rand einer rutschfesten Matte hoch knien. Vor der Matte Platz lassen.
Ordered execution: 1. Am vorderen Rand einer rutschfesten Matte hoch knien. Vor der Matte Platz lassen.
2. Einen Fuß vor der Matte aufstellen und über den halben Kniestand das zweite Bein in eine kleine Kniebeuge nachholen.
3. Aufrichten und über den halben Kniestand einzeln auf die Matte zurückkehren. Das Führungsbein wechseln.
Finish and reset: Aufrichten und über den halben Kniestand einzeln auf die Matte zurückkehren. Das Führungsbein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den ganzen Fuß aufsetzen; Erst nach sicherem Aufstehen aus dem halben Kniestand unter direkter Aufsicht üben und bei Knieschmerz stoppen
Quality criteria: Den ganzen Fuß aufsetzen. Erst nach sicherem Aufstehen aus dem halben Kniestand unter direkter Aufsicht üben und bei Knieschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den ganzen Fuß aufsetzen. Im halben Kniestand beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Aufstehen aus dem halben Kniestand unter direkter Aufsicht üben und bei Knieschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Aufstehen aus dem halben Kniestand unter direkter Aufsicht üben und bei Knieschmerz stoppen.
Fallback: Im halben Kniestand beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Step from kneeling into a shallow squat
Summary: Coordinate a floor-to-stand transition without jumping
Purpose: Coordinate a floor-to-stand transition without jumping
Setup: Kneel tall near the front edge of a non-slip mat with clear space ahead.
Starting position: Kneel tall near the front edge of a non-slip mat with clear space ahead.
Ordered execution: 1. Kneel tall near the front edge of a non-slip mat with clear space ahead.
2. Plant one foot ahead of the mat and move through half kneeling to bring the second foot into a shallow squat.
3. Stand tall and return one knee at a time through half kneeling onto the mat. Change the leading leg.
Finish and reset: Stand tall and return one knee at a time through half kneeling onto the mat. Change the leading leg.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Plant the whole foot; Require direct supervision and a steady half-kneeling rise first and stop for knee pain
Quality criteria: Plant the whole foot. Require direct supervision and a steady half-kneeling rise first and stop for knee pain.
Common mistakes and corrections: Control is lost. → Plant the whole foot. Begin in half kneeling.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady half-kneeling rise first and stop for knee pain.
Prerequisites: Understand the stop signal. Require direct supervision and a steady half-kneeling rise first and stop for knee pain.
Fallback: Begin in half kneeling
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. No equipment except mat. Tall kneeling at edge of mat, half kneeling with one foot forward, shallow squat on both feet just in front of mat. No jump.'),
  ('named/alder/pistol-v1.png','2efcec5fee234b5f87d1a1a025b098209c14d23ef93e05940b7c02abdeee1c23',2172,724,'barbell one leg squat','0068','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4892d53c-86c9-44a2-a746-5491c000e056

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Einbeinige Kniebeuge zur Box mit Softball
Summary: Das Standbein mit vorgestrecktem Gegengewicht kontrollieren
Purpose: Das Standbein mit vorgestrecktem Gegengewicht kontrollieren
Setup: Vor einem hohen festen Kasten stehen. Einen Softball mit beiden Händen nach vorn halten und einen Fuß leicht vor dem Boden anheben.
Starting position: Vor einem hohen festen Kasten stehen. Einen Softball mit beiden Händen nach vorn halten und einen Fuß leicht vor dem Boden anheben.
Ordered execution: 1. Vor einem hohen festen Kasten stehen. Einen Softball mit beiden Händen nach vorn halten und einen Fuß leicht vor dem Boden anheben.
2. Das Standbein beugen und die Hüfte nach hinten führen, bis sie den Kasten sanft berührt.
3. Über den ganzen Standfuß aufrichten und nach dem Durchgang das Bein wechseln.
Finish and reset: Über den ganzen Standfuß aufrichten und nach dem Durchgang das Bein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Standknie folgt der Fußrichtung; Erst nach stabiler einbeiniger Teilbeuge unter direkter Aufsicht üben und bei Wegkippen absetzen
Quality criteria: Das Standknie folgt der Fußrichtung. Erst nach stabiler einbeiniger Teilbeuge unter direkter Aufsicht üben und bei Wegkippen absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Standknie folgt der Fußrichtung. Die freie Ferse leicht aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler einbeiniger Teilbeuge unter direkter Aufsicht üben und bei Wegkippen absetzen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler einbeiniger Teilbeuge unter direkter Aufsicht üben und bei Wegkippen absetzen.
Fallback: Die freie Ferse leicht aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg box squat with a soft ball
Summary: Control the standing leg with a forward counterbalance
Purpose: Control the standing leg with a forward counterbalance
Setup: Stand in front of a high stable box. Hold a soft ball out in both hands and lift one foot just off the ground in front.
Starting position: Stand in front of a high stable box. Hold a soft ball out in both hands and lift one foot just off the ground in front.
Ordered execution: 1. Stand in front of a high stable box. Hold a soft ball out in both hands and lift one foot just off the ground in front.
2. Bend the standing leg and reach the hips back to touch the box gently.
3. Stand through the whole supporting foot and switch legs after the set.
Finish and reset: Stand through the whole supporting foot and switch legs after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the standing knee over the foot; Require direct supervision and a stable partial single-leg squat first and set down if tilting
Quality criteria: Track the standing knee over the foot. Require direct supervision and a stable partial single-leg squat first and set down if tilting.
Common mistakes and corrections: Control is lost. → Track the standing knee over the foot. Rest the free heel lightly on the ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable partial single-leg squat first and set down if tilting.
Prerequisites: Understand the stop signal. Require direct supervision and a stable partial single-leg squat first and set down if tilting.
Fallback: Rest the free heel lightly on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High box behind athlete. Holds a soft ball forward with both hands. One foot raised a little in front, single-leg squat to box, stand on one leg.'),
  ('named/alder/single-v1.png','d68015e3ced097ab63112946592a57c69584f0ed5920abf3ba05ee2555ab86cc',2172,724,'barbell single leg deadlift','1756','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c033f95e-bd53-4384-99d3-69869655c4aa

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Einbeiniger Hüftknick mit Handtuch
Summary: Hüfte und Standbein beim Vorneigen ausbalancieren
Purpose: Hüfte und Standbein beim Vorneigen ausbalancieren
Setup: Ein Handtuch mit beiden Händen vor den Oberschenkeln halten. Das Gewicht auf einen Fuß verlagern und das Standknie leicht beugen.
Starting position: Ein Handtuch mit beiden Händen vor den Oberschenkeln halten. Das Gewicht auf einen Fuß verlagern und das Standknie leicht beugen.
Ordered execution: 1. Ein Handtuch mit beiden Händen vor den Oberschenkeln halten. Das Gewicht auf einen Fuß verlagern und das Standknie leicht beugen.
2. Die Hüfte beugen und das andere Bein nach hinten strecken. Das Tuch sinkt nah am Standbein bis zum Knie.
3. Die Hüfte strecken, den freien Fuß abstellen und die Seite wechseln.
Finish and reset: Die Hüfte strecken, den freien Fuß abstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hüftknochen zeigen nach vorn unten; Unter direkter Aufsicht erst nach sicherem Einbeinstand üben und bei Verdrehung stoppen
Quality criteria: Beide Hüftknochen zeigen nach vorn unten. Unter direkter Aufsicht erst nach sicherem Einbeinstand üben und bei Verdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hüftknochen zeigen nach vorn unten. Die hinteren Zehen am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Einbeinstand üben und bei Verdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Einbeinstand üben und bei Verdrehung stoppen.
Fallback: Die hinteren Zehen am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg hip hinge with a towel
Summary: Balance the hips over the supporting leg during a hinge
Purpose: Balance the hips over the supporting leg during a hinge
Setup: Hold a towel in both hands in front of the thighs. Shift weight to one foot and soften the supporting knee.
Starting position: Hold a towel in both hands in front of the thighs. Shift weight to one foot and soften the supporting knee.
Ordered execution: 1. Hold a towel in both hands in front of the thighs. Shift weight to one foot and soften the supporting knee.
2. Hinge forward and reach the free leg back. Lower the towel close to the standing leg as far as the knee.
3. Extend the hips, set the free foot down and switch sides.
Finish and reset: Extend the hips, set the free foot down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hip points facing forward and down; Require direct supervision and a secure single-leg stance first and stop if twisting
Quality criteria: Keep both hip points facing forward and down. Require direct supervision and a secure single-leg stance first and stop if twisting.
Common mistakes and corrections: Control is lost. → Keep both hip points facing forward and down. Keep the rear toes on the ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure single-leg stance first and stop if twisting.
Prerequisites: Understand the stop signal. Require direct supervision and a secure single-leg stance first and stop if twisting.
Fallback: Keep the rear toes on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands hold a small towel at thighs, stand with one foot slightly raised, hinge over stance leg with opposite leg back and towel at knee height, return.'),
  ('named/alder/hop-v2.png','e9ce21fd7a1ab97ff7ad2690c6ea319c4a223644e2008d2d4a1626b7695926a3',2172,724,'barbell squat jump step rear lunge','2798','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a42c9c4e-d1d0-4134-b5c8-9d2481bcec71

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Springen / Jump, Landen / Land, Ausfallschritt / Lunge

German exercise reference
Name: Kleiner Sprung mit Landestopp und Rückwärtsschritt
Summary: Nach der Landung kontrolliert in den Ausfallschritt wechseln
Purpose: Nach der Landung kontrolliert in den Ausfallschritt wechseln
Setup: Auf ebener griffiger Fläche ohne Zusatzlast leicht in die Knie gehen und Platz nach hinten prüfen.
Starting position: Auf ebener griffiger Fläche ohne Zusatzlast leicht in die Knie gehen und Platz nach hinten prüfen.
Ordered execution: 1. Auf ebener griffiger Fläche ohne Zusatzlast leicht in die Knie gehen und Platz nach hinten prüfen.
2. Klein abspringen, beidbeinig weich landen und vollständig anhalten.
3. Erst nach stabilem Stand einen Fuß nach hinten in einen kurzen Ausfallschritt setzen und zurückholen. Die Seite wechseln.
Finish and reset: Erst nach stabilem Stand einen Fuß nach hinten in einen kurzen Ausfallschritt setzen und zurückholen. Die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Sprung und der Schritt bleiben getrennt; Erst nach sicheren Landungen und Rückwärtsschritten unter direkter Aufsicht üben und bei Wackeln abbrechen
Quality criteria: Der Sprung und der Schritt bleiben getrennt. Erst nach sicheren Landungen und Rückwärtsschritten unter direkter Aufsicht üben und bei Wackeln abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Sprung und der Schritt bleiben getrennt. Vor dem Rückwärtsschritt nur auf die Ballen steigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Landungen und Rückwärtsschritten unter direkter Aufsicht üben und bei Wackeln abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Landungen und Rückwärtsschritten unter direkter Aufsicht üben und bei Wackeln abbrechen.
Fallback: Vor dem Rückwärtsschritt nur auf die Ballen steigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small jump with a landing pause and reverse lunge
Summary: Control the transition from landing to lunging
Purpose: Control the transition from landing to lunging
Setup: On firm level ground bend the knees slightly without weights and check the space behind.
Starting position: On firm level ground bend the knees slightly without weights and check the space behind.
Ordered execution: 1. On firm level ground bend the knees slightly without weights and check the space behind.
2. Make a small jump, land softly on both feet and stop completely.
3. Only once steady step one foot back into a short lunge and return. Change sides.
Finish and reset: Only once steady step one foot back into a short lunge and return. Change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Separate the jump and the step; Require direct supervision and steady landings and reverse lunges first and stop if unsteady
Quality criteria: Separate the jump and the step. Require direct supervision and steady landings and reverse lunges first and stop if unsteady.
Common mistakes and corrections: Control is lost. → Separate the jump and the step. Rise onto the toes before stepping back.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady landings and reverse lunges first and stop if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and steady landings and reverse lunges first and stop if unsteady.
Fallback: Rise onto the toes before stepping back
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. No equipment. Start small jump both feet just above ground, land in shallow squat, then step into reverse lunge. Crucial landing pause: show airborne figure ONLY in first frame. Second pose is a still shallow squat on landing with BOTH SOLES FLAT. Third pose steps back into a reverse lunge. No jump directly into lunge.'),
  ('named/alder/split-v1.png','273c0c747e180d7082aa8a1acc43a3afeb5a32f6b61fc39cc3f17e0f15c82633',2172,724,'barbell jefferson squat','0051','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 25034721-5705-4012-92db-556d77b1ba1d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge im versetzten Stand mit tiefem Sandsack
Summary: Das Gewicht im versetzten Stand auf beide Füße verteilen
Purpose: Das Gewicht im versetzten Stand auf beide Füße verteilen
Setup: Einen leichten verschlossenen Sandsack mit beiden Händen vor dem Becken halten. Einen Fuß eine halbe Fußlänge vorsetzen und die Füße hüftbreit lassen.
Starting position: Einen leichten verschlossenen Sandsack mit beiden Händen vor dem Becken halten. Einen Fuß eine halbe Fußlänge vorsetzen und die Füße hüftbreit lassen.
Ordered execution: 1. Einen leichten verschlossenen Sandsack mit beiden Händen vor dem Becken halten. Einen Fuß eine halbe Fußlänge vorsetzen und die Füße hüftbreit lassen.
2. Beide Knie beugen und die Hüfte senken. Der Sack bleibt dicht vor den Oberschenkeln.
3. Über beide Füße aufrichten und erst im Stand die Fußstellung wechseln.
Finish and reset: Über beide Füße aufrichten und erst im Stand die Fußstellung wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken zeigt nach vorn; Erst nach stabilem versetztem Stand ohne Last unter direkter Aufsicht üben und bei Verdrehen stoppen
Quality criteria: Das Becken zeigt nach vorn. Erst nach stabilem versetztem Stand ohne Last unter direkter Aufsicht üben und bei Verdrehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken zeigt nach vorn. Den Sack weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem versetztem Stand ohne Last unter direkter Aufsicht üben und bei Verdrehen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem versetztem Stand ohne Last unter direkter Aufsicht üben und bei Verdrehen stoppen.
Fallback: Den Sack weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Staggered squat with a low sandbag hold
Summary: Share the load between the feet in a staggered stance
Purpose: Share the load between the feet in a staggered stance
Setup: Hold a light sealed sandbag in both hands in front of the pelvis. Stagger one foot half a foot length ahead while keeping hip-width spacing.
Starting position: Hold a light sealed sandbag in both hands in front of the pelvis. Stagger one foot half a foot length ahead while keeping hip-width spacing.
Ordered execution: 1. Hold a light sealed sandbag in both hands in front of the pelvis. Stagger one foot half a foot length ahead while keeping hip-width spacing.
2. Bend both knees and lower the hips. Keep the bag close to the thighs.
3. Stand through both feet and only then switch the stagger.
Finish and reset: Stand through both feet and only then switch the stagger.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis facing forward; Require direct supervision and a stable unloaded staggered stance first and stop if twisting
Quality criteria: Keep the pelvis facing forward. Require direct supervision and a stable unloaded staggered stance first and stop if twisting.
Common mistakes and corrections: Control is lost. → Keep the pelvis facing forward. Leave out the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable unloaded staggered stance first and stop if twisting.
Prerequisites: Understand the stop signal. Require direct supervision and a stable unloaded staggered stance first and stop if twisting.
Fallback: Leave out the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single sealed sandbag in both hands low against thighs. Small staggered stance, bend both knees, rise.'),
  ('named/alder/narrow-v1.png','f8ff8ee2ced5b59a4f5840f660a35bec88fc0bf4254daf7a5401e0f7e13252fe',1920,819,'barbell narrow stance squat','0063','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 55e33352-ba96-4036-8ece-3ea19fd7f84e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Schmale Kniebeuge mit Softball am Brustbein
Summary: Die Knie bei etwas engerem Stand ruhig führen
Purpose: Die Knie bei etwas engerem Stand ruhig führen
Setup: Die Füße bequem etwas enger als schulterbreit aufstellen und einen Softball mit beiden Händen an die Brust nehmen.
Starting position: Die Füße bequem etwas enger als schulterbreit aufstellen und einen Softball mit beiden Händen an die Brust nehmen.
Ordered execution: 1. Die Füße bequem etwas enger als schulterbreit aufstellen und einen Softball mit beiden Händen an die Brust nehmen.
2. Die Hüfte ein Stück nach hinten unten führen und beide Knie in Fußrichtung beugen.
3. Über die ganzen Fußsohlen wieder aufstehen und den Ball am Brustbein halten.
Finish and reset: Über die ganzen Fußsohlen wieder aufstehen und den Ball am Brustbein halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben am Boden; Unter direkter Aufsicht erst nach stabiler normaler Kniebeuge üben und bei einknickenden Knien stoppen
Quality criteria: Die Fersen bleiben am Boden. Unter direkter Aufsicht erst nach stabiler normaler Kniebeuge üben und bei einknickenden Knien stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben am Boden. Den Stand etwas verbreitern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler normaler Kniebeuge üben und bei einknickenden Knien stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler normaler Kniebeuge üben und bei einknickenden Knien stoppen.
Fallback: Den Stand etwas verbreitern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow squat with a soft ball at the chest
Summary: Guide the knees steadily in a slightly narrower stance
Purpose: Guide the knees steadily in a slightly narrower stance
Setup: Place the feet comfortably just inside shoulder width and hold a soft ball against the chest in both hands.
Starting position: Place the feet comfortably just inside shoulder width and hold a soft ball against the chest in both hands.
Ordered execution: 1. Place the feet comfortably just inside shoulder width and hold a soft ball against the chest in both hands.
2. Shift the hips back and down a little and bend both knees in line with the feet.
3. Stand through the whole foot on both sides while holding the ball at the breastbone.
Finish and reset: Stand through the whole foot on both sides while holding the ball at the breastbone.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the heels grounded; Require direct supervision and a steady regular squat first and stop if knees collapse inwards
Quality criteria: Keep the heels grounded. Require direct supervision and a steady regular squat first and stop if knees collapse inwards.
Common mistakes and corrections: Control is lost. → Keep the heels grounded. Widen the stance slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady regular squat first and stop if knees collapse inwards.
Prerequisites: Understand the stop signal. Require direct supervision and a steady regular squat first and stop if knees collapse inwards.
Fallback: Widen the stance slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Narrow stance with soft ball at chest, shallow squat with feet close, stand.'),
  ('named/alder/long-v1.png','2cb62421af6745f624758ca8170a242931684d37eb43637f4033f846d63b9a08',2172,724,'barbell single leg split squat','0099','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 268c2a02-a678-4238-9a14-fe0e04b546b3

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Langer Schritt nach vorn mit Handtuch
Summary: Im langen Schritt das vordere Bein kontrolliert belasten
Purpose: Im langen Schritt das vordere Bein kontrolliert belasten
Setup: Hüftbreit stehen und ein Handtuch mit beiden Händen vor der Brust nach vorn halten.
Starting position: Hüftbreit stehen und ein Handtuch mit beiden Händen vor der Brust nach vorn halten.
Ordered execution: 1. Hüftbreit stehen und ein Handtuch mit beiden Händen vor der Brust nach vorn halten.
2. Einen langen bequemen Schritt nach vorn machen und das vordere Knie leicht beugen. Das hintere Bein bleibt lang mit weichem Knie und angehobener Ferse.
3. Mit dem vorderen Fuß in den Stand zurückdrücken und nach dem Durchgang die Seite wechseln.
Finish and reset: Mit dem vorderen Fuß in den Stand zurückdrücken und nach dem Durchgang die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße behalten seitlichen Abstand; Unter direkter Aufsicht erst nach stabilem Ausfallschritt üben und bei Balanceverlust stoppen
Quality criteria: Beide Füße behalten seitlichen Abstand. Unter direkter Aufsicht erst nach stabilem Ausfallschritt üben und bei Balanceverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße behalten seitlichen Abstand. Den Schritt verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Ausfallschritt üben und bei Balanceverlust stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Ausfallschritt üben und bei Balanceverlust stoppen.
Fallback: Den Schritt verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long forward step with a towel reach
Summary: Control the load on the front leg during a long step
Purpose: Control the load on the front leg during a long step
Setup: Stand hip-width apart holding a towel out in both hands at chest height.
Starting position: Stand hip-width apart holding a towel out in both hands at chest height.
Ordered execution: 1. Stand hip-width apart holding a towel out in both hands at chest height.
2. Take a comfortable long step forward and bend the front knee slightly. Keep the rear leg long with a soft knee and raised heel.
3. Push off the front foot to stand and switch sides after the set.
Finish and reset: Push off the front foot to stand and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain lateral space between the feet; Require direct supervision and a steady lunge first and stop if balance is lost
Quality criteria: Maintain lateral space between the feet. Require direct supervision and a steady lunge first and stop if balance is lost.
Common mistakes and corrections: Control is lost. → Maintain lateral space between the feet. Shorten the step.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady lunge first and stop if balance is lost.
Prerequisites: Understand the stop signal. Require direct supervision and a steady lunge first and stop if balance is lost.
Fallback: Shorten the step
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands hold a small towel straight ahead. Stand, long forward step with rear leg nearly straight, stand.'),
  ('named/alder/seated-v1.png','eb3ae11f3a0e1d3d61af5a8bf42f4ea30dcc639e5537a4b9cd35bbcd98e86024',2172,724,'barbell seated calf raise','1371','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 17e20cc8-d543-4450-abab-8e0adeb7ec7f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Wadenheben im Sitzen mit Sandsack
Summary: Die Waden bei gebeugten Knien kräftigen
Purpose: Die Waden bei gebeugten Knien kräftigen
Setup: Auf einem festen Kasten aufrecht sitzen und beide Füße flach aufstellen. Einen leichten Sandsack quer auf den Oberschenkeln oberhalb der Knie mit beiden Händen sichern.
Starting position: Auf einem festen Kasten aufrecht sitzen und beide Füße flach aufstellen. Einen leichten Sandsack quer auf den Oberschenkeln oberhalb der Knie mit beiden Händen sichern.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen und beide Füße flach aufstellen. Einen leichten Sandsack quer auf den Oberschenkeln oberhalb der Knie mit beiden Händen sichern.
2. Beide Fersen anheben und die Fußballen am Boden lassen.
3. Die Fersen leise absenken und den Sack vor dem Aufstehen abgeben.
Finish and reset: Die Fersen leise absenken und den Sack vor dem Aufstehen abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Sack liegt auf den Oberschenkeln frei von den Kniescheiben; Erst nach sicherem Sitz unter direkter Aufsicht üben und bei Druck am Knie abbrechen
Quality criteria: Der Sack liegt auf den Oberschenkeln frei von den Kniescheiben. Erst nach sicherem Sitz unter direkter Aufsicht üben und bei Druck am Knie abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Sack liegt auf den Oberschenkeln frei von den Kniescheiben. Die Fersen ohne Last heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Sitz unter direkter Aufsicht üben und bei Druck am Knie abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Sitz unter direkter Aufsicht üben und bei Druck am Knie abbrechen.
Fallback: Die Fersen ohne Last heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated sandbag calf raise
Summary: Strengthen the calves with the knees bent
Purpose: Strengthen the calves with the knees bent
Setup: Sit tall on a solid box and plant both feet. Secure a light sandbag across the thighs above the knees with both hands.
Starting position: Sit tall on a solid box and plant both feet. Secure a light sandbag across the thighs above the knees with both hands.
Ordered execution: 1. Sit tall on a solid box and plant both feet. Secure a light sandbag across the thighs above the knees with both hands.
2. Lift both heels while leaving the balls of the feet on the ground.
3. Lower the heels quietly and hand off the bag before standing.
Finish and reset: Lower the heels quietly and hand off the bag before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bag on the thighs clear of the kneecaps; Require direct supervision and a secure seat first and stop for knee pressure
Quality criteria: Keep the bag on the thighs clear of the kneecaps. Require direct supervision and a secure seat first and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep the bag on the thighs clear of the kneecaps. Raise the heels without a load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure seat first and stop for knee pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a secure seat first and stop for knee pressure.
Fallback: Raise the heels without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box. Light sandbag held across thighs, feet flat then heels lifted with toes grounded, lower.'),
  ('named/alder/rise-v1.png','2144d427894bfda84eef283abf105d26400981d643fb5c678414f9c76471f07f',2172,724,'barbell standing leg calf raise','0108','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 23dfbc3c-2ede-4a49-9b31-f8eb923f624a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Beidbeiniges Wadenheben mit Sandsack im Brustgriff
Summary: Die Waden unter gleichmäßig verteilter Last kräftigen
Purpose: Die Waden unter gleichmäßig verteilter Last kräftigen
Setup: Auf ebenem Boden hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen dicht an die Brust nehmen.
Starting position: Auf ebenem Boden hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen dicht an die Brust nehmen.
Ordered execution: 1. Auf ebenem Boden hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen dicht an die Brust nehmen.
2. Beide Fersen anheben und den Körper gerade nach oben führen.
3. Die Fersen kontrolliert bis auf den Boden zurückführen und vor dem Absetzen des Sacks sicher stehen.
Finish and reset: Die Fersen kontrolliert bis auf den Boden zurückführen und vor dem Absetzen des Sacks sicher stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knöchel bleiben über den Füßen; Unter direkter Aufsicht erst nach sicherem Fersenheben ohne Last üben und bei Wackeln stoppen
Quality criteria: Die Knöchel bleiben über den Füßen. Unter direkter Aufsicht erst nach sicherem Fersenheben ohne Last üben und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knöchel bleiben über den Füßen. Ohne Sack auf die Ballen steigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Fersenheben ohne Last üben und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Fersenheben ohne Last üben und bei Wackeln stoppen.
Fallback: Ohne Sack auf die Ballen steigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing calf raise with a chest-held sandbag
Summary: Strengthen the calves with an evenly balanced load
Purpose: Strengthen the calves with an evenly balanced load
Setup: Stand hip-width apart on level ground and hug a light sealed sandbag close to the chest.
Starting position: Stand hip-width apart on level ground and hug a light sealed sandbag close to the chest.
Ordered execution: 1. Stand hip-width apart on level ground and hug a light sealed sandbag close to the chest.
2. Lift both heels and move the body straight upwards.
3. Lower the heels under control to the ground and stand securely before setting down the bag.
Finish and reset: Lower the heels under control to the ground and stand securely before setting down the bag.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ankles aligned over the feet; Require direct supervision and a steady unloaded heel raise first and stop if unsteady
Quality criteria: Keep the ankles aligned over the feet. Require direct supervision and a steady unloaded heel raise first and stop if unsteady.
Common mistakes and corrections: Control is lost. → Keep the ankles aligned over the feet. Rise onto the forefeet without the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded heel raise first and stop if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded heel raise first and stop if unsteady.
Fallback: Rise onto the forefeet without the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand hugging a small sandbag at chest, lift heels, lower heels.'),
  ('named/alder/bridge-v1.png','404f5c6892495ef7d350523819bd27767e250dacca31cbf7ebc034d9ebb2126b',2172,724,'barbell glute bridge','1409','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f3442e38-8850-44f3-9de2-674d0d4a5241

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke mit Sandsack auf der Matte
Summary: Die Hüfte vom Boden gegen eine leichte Last strecken
Purpose: Die Hüfte vom Boden gegen eine leichte Last strecken
Setup: In Rückenlage auf der Matte die Füße hüftbreit aufstellen und einen kleinen weichen Sandsack mit beiden Händen quer über den Hüftfalten sichern.
Starting position: In Rückenlage auf der Matte die Füße hüftbreit aufstellen und einen kleinen weichen Sandsack mit beiden Händen quer über den Hüftfalten sichern.
Ordered execution: 1. In Rückenlage auf der Matte die Füße hüftbreit aufstellen und einen kleinen weichen Sandsack mit beiden Händen quer über den Hüftfalten sichern.
2. Beide Füße in den Boden drücken und das Becken bis zur Linie von Knien und Schultern heben.
3. Das Becken ruhig auf die Matte senken und den Sack vor dem Aufsetzen entfernen.
Finish and reset: Das Becken ruhig auf die Matte senken und den Sack vor dem Aufsetzen entfernen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Sack bleibt unterhalb des Bauchs; Unter direkter Aufsicht erst nach stabiler Brücke ohne Last üben und bei Druck oder Rückenschmerz stoppen
Quality criteria: Der Sack bleibt unterhalb des Bauchs. Unter direkter Aufsicht erst nach stabiler Brücke ohne Last üben und bei Druck oder Rückenschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Sack bleibt unterhalb des Bauchs. Ohne Sandsack üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Brücke ohne Last üben und bei Druck oder Rückenschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Brücke ohne Last üben und bei Druck oder Rückenschmerz stoppen.
Fallback: Ohne Sandsack üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sandbag glute bridge on a mat
Summary: Extend the hips from the floor against a light load
Purpose: Extend the hips from the floor against a light load
Setup: Lie face up on a mat with feet hip-width apart and planted. Secure a small soft sandbag across the hip creases with both hands.
Starting position: Lie face up on a mat with feet hip-width apart and planted. Secure a small soft sandbag across the hip creases with both hands.
Ordered execution: 1. Lie face up on a mat with feet hip-width apart and planted. Secure a small soft sandbag across the hip creases with both hands.
2. Press both feet into the ground and raise the pelvis into line with the knees and shoulders.
3. Lower the pelvis gently to the mat and remove the bag before sitting up.
Finish and reset: Lower the pelvis gently to the mat and remove the bag before sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bag below the abdomen; Require direct supervision and a steady unloaded bridge first and stop for pressure or back pain
Quality criteria: Keep the bag below the abdomen. Require direct supervision and a steady unloaded bridge first and stop for pressure or back pain.
Common mistakes and corrections: Control is lost. → Keep the bag below the abdomen. Practise without the sandbag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded bridge first and stop for pressure or back pain.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded bridge first and stop for pressure or back pain.
Fallback: Practise without the sandbag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on mat, feet flat, hands securing a small soft sandbag across hip crease. Hips down, hips raised, down.'),
  ('named/alder/box-v1.png','b3f3d0dfa2d72023542cf340766e2689d312c9576faf89eac125eabee3d8fc77',2172,724,'barbell bench squat','0024','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0eec4af8-fa58-4fce-a493-dc5fed73538b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Sandsackkniebeuge bis zum Kasten
Summary: Die Tiefe der Kniebeuge mit einem festen Ziel steuern
Purpose: Die Tiefe der Kniebeuge mit einem festen Ziel steuern
Setup: Vor einem standsicheren Kasten schulterbreit stehen und einen leichten Sandsack mit beiden Armen an die Brust nehmen.
Starting position: Vor einem standsicheren Kasten schulterbreit stehen und einen leichten Sandsack mit beiden Armen an die Brust nehmen.
Ordered execution: 1. Vor einem standsicheren Kasten schulterbreit stehen und einen leichten Sandsack mit beiden Armen an die Brust nehmen.
2. Die Hüfte zurückschieben und beide Knie beugen, bis das Gesäß den Kasten sanft berührt.
3. Ohne Schwung über beide Füße aufstehen und das Gleichgewicht sichern.
Finish and reset: Ohne Schwung über beide Füße aufstehen und das Gleichgewicht sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben voll belastet; Unter direkter Aufsicht erst nach sicherer Kniebeuge zum Kasten ohne Last üben und bei Fallen auf den Sitz stoppen
Quality criteria: Die Füße bleiben voll belastet. Unter direkter Aufsicht erst nach sicherer Kniebeuge zum Kasten ohne Last üben und bei Fallen auf den Sitz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben voll belastet. Ohne Sandsack zur Box beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Kniebeuge zum Kasten ohne Last üben und bei Fallen auf den Sitz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Kniebeuge zum Kasten ohne Last üben und bei Fallen auf den Sitz stoppen.
Fallback: Ohne Sandsack zur Box beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sandbag squat to a box
Summary: Use a solid target to control squat depth
Purpose: Use a solid target to control squat depth
Setup: Stand shoulder-width apart in front of a stable box and hug a light sandbag to the chest.
Starting position: Stand shoulder-width apart in front of a stable box and hug a light sandbag to the chest.
Ordered execution: 1. Stand shoulder-width apart in front of a stable box and hug a light sandbag to the chest.
2. Send the hips back and bend both knees until the seat brushes the box gently.
3. Stand through both feet without rocking and regain balance.
Finish and reset: Stand through both feet without rocking and regain balance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep pressure through the whole foot; Require direct supervision and a controlled unloaded box squat first and stop if dropping onto the seat
Quality criteria: Keep pressure through the whole foot. Require direct supervision and a controlled unloaded box squat first and stop if dropping onto the seat.
Common mistakes and corrections: Control is lost. → Keep pressure through the whole foot. Squat to the box without the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a controlled unloaded box squat first and stop if dropping onto the seat.
Prerequisites: Understand the stop signal. Require direct supervision and a controlled unloaded box squat first and stop if dropping onto the seat.
Fallback: Squat to the box without the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand with box immediately behind athlete. Hug one sandbag at chest, squat to touch box, stand.'),
  ('named/alder/front-v1.png','50fedd4553015e8ebc22542fe749975e83300e9bfb595667b3d6901833b904f1',2172,724,'barbell clean-grip front squat','0029','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5f600e7c-f2a8-452f-866c-883b5c2d977d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Frontkniebeuge mit Sandsack auf den Unterarmen
Summary: Die Last vor den Schultern mit hohen Ellenbogen stabilisieren
Purpose: Die Last vor den Schultern mit hohen Ellenbogen stabilisieren
Setup: Schulterbreit stehen und einen leichten kompakten Sandsack mit Hilfe auf beiden Unterarmen vor den Schultern aufnehmen. Die Ellenbogen zeigen nach vorn.
Starting position: Schulterbreit stehen und einen leichten kompakten Sandsack mit Hilfe auf beiden Unterarmen vor den Schultern aufnehmen. Die Ellenbogen zeigen nach vorn.
Ordered execution: 1. Schulterbreit stehen und einen leichten kompakten Sandsack mit Hilfe auf beiden Unterarmen vor den Schultern aufnehmen. Die Ellenbogen zeigen nach vorn.
2. Die Knie in Fußrichtung beugen und die Hüfte senken, solange der Sack ruhig liegt.
3. Über beide Füße aufrichten und nach dem Satz den Sack mit Hilfe abgeben.
Finish and reset: Über beide Füße aufrichten und nach dem Satz den Sack mit Hilfe abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Sicht und Atmung bleiben frei; Unter direkter Aufsicht erst nach sicherem Frontgriff üben und bei sinkenden Ellenbogen stoppen
Quality criteria: Sicht und Atmung bleiben frei. Unter direkter Aufsicht erst nach sicherem Frontgriff üben und bei sinkenden Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Sicht und Atmung bleiben frei. Den Frontgriff ohne Last nachstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Frontgriff üben und bei sinkenden Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Frontgriff üben und bei sinkenden Ellenbogen stoppen.
Fallback: Den Frontgriff ohne Last nachstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front squat with sandbag on the forearms
Summary: Stabilise a front load with lifted elbows
Purpose: Stabilise a front load with lifted elbows
Setup: Stand shoulder-width apart and receive a light compact sandbag with assistance on both forearms in front of the shoulders. Point the elbows forward.
Starting position: Stand shoulder-width apart and receive a light compact sandbag with assistance on both forearms in front of the shoulders. Point the elbows forward.
Ordered execution: 1. Stand shoulder-width apart and receive a light compact sandbag with assistance on both forearms in front of the shoulders. Point the elbows forward.
2. Track the knees over the feet and lower the hips only while the bag stays steady.
3. Stand through both feet and hand off the bag with assistance after the set.
Finish and reset: Stand through both feet and hand off the bag with assistance after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep vision and breathing clear; Require direct supervision and a secure front hold first and stop if elbows drop
Quality criteria: Keep vision and breathing clear. Require direct supervision and a secure front hold first and stop if elbows drop.
Common mistakes and corrections: Control is lost. → Keep vision and breathing clear. Rehearse the front hold unloaded.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure front hold first and stop if elbows drop.
Prerequisites: Understand the stop signal. Require direct supervision and a secure front hold first and stop if elbows drop.
Fallback: Rehearse the front hold unloaded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One short soft sandbag supported on forearms at shoulder level with elbows pointed forward. Stand, squat, rise.'),
  ('named/alder/deep-v1.png','bfa869aa3136882d3f468639426e4413337e4bd23991d729cda28ab6b531c082',2172,724,'barbell full squat','0043','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d9a2319-252a-4a15-a331-f42b5793aa8c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Tiefe Kniebeuge mit umarmtem Sandsack
Summary: Die individuell mögliche Beugetiefe unter leichter Last kontrollieren
Purpose: Die individuell mögliche Beugetiefe unter leichter Last kontrollieren
Setup: Einen kleinen leichten Sandsack eng an die Brust nehmen und die Füße schulterbreit mit leicht geöffneten Spitzen aufstellen.
Starting position: Einen kleinen leichten Sandsack eng an die Brust nehmen und die Füße schulterbreit mit leicht geöffneten Spitzen aufstellen.
Ordered execution: 1. Einen kleinen leichten Sandsack eng an die Brust nehmen und die Füße schulterbreit mit leicht geöffneten Spitzen aufstellen.
2. Hüfte und Knie gemeinsam beugen und nur so tief sinken, wie die Fersen unten und der Rücken stabil bleiben.
3. Ohne Federn in einer flüssigen Bewegung aufrichten und oben sicher stehen.
Finish and reset: Ohne Federn in einer flüssigen Bewegung aufrichten und oben sicher stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen der Fußrichtung; Unter direkter Aufsicht erst nach sicherer tiefer Kniebeuge ohne Last üben und bei Rundrücken umkehren
Quality criteria: Die Knie folgen der Fußrichtung. Unter direkter Aufsicht erst nach sicherer tiefer Kniebeuge ohne Last üben und bei Rundrücken umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen der Fußrichtung. Die Beugetiefe reduzieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer tiefer Kniebeuge ohne Last üben und bei Rundrücken umkehren.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer tiefer Kniebeuge ohne Last üben und bei Rundrücken umkehren.
Fallback: Die Beugetiefe reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Deep squat with a hugged sandbag
Summary: Control individual squat depth under a light load
Purpose: Control individual squat depth under a light load
Setup: Hug a small light sandbag close to the chest and stand shoulder-width apart with toes slightly turned out.
Starting position: Hug a small light sandbag close to the chest and stand shoulder-width apart with toes slightly turned out.
Ordered execution: 1. Hug a small light sandbag close to the chest and stand shoulder-width apart with toes slightly turned out.
2. Bend hips and knees together and go only as deep as heels stay grounded and the back stable.
3. Rise in one smooth movement without bouncing and stand securely at the top.
Finish and reset: Rise in one smooth movement without bouncing and stand securely at the top.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees in line with the feet; Require direct supervision and a steady unloaded deep squat first and turn back if the back rounds
Quality criteria: Track knees in line with the feet. Require direct supervision and a steady unloaded deep squat first and turn back if the back rounds.
Common mistakes and corrections: Control is lost. → Track knees in line with the feet. Reduce squat depth.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded deep squat first and turn back if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded deep squat first and turn back if the back rounds.
Fallback: Reduce squat depth
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hug small sandbag against chest. Stand, deep squat with heels flat, stand.'),
  ('named/alder/thrust-v1.png','4889eb8bdb1ec55868e5eaed056da37ce0fdbf2978439b2e4b50f7363437fc9f',2146,733,'barbell glute bridge two legs on bench (male)','3562','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c46e8947-7ea8-42c7-864b-4fa91384bd15

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftheben mit Schulterauflage und Sandsack
Summary: Die Hüfte aus dem tiefen Sitz mit gestütztem oberen Rücken strecken
Purpose: Die Hüfte aus dem tiefen Sitz mit gestütztem oberen Rücken strecken
Setup: Eine feste Flachbank gegen Rutschen sichern. Den oberen Rücken an der Bank auflegen, Füße fest aufstellen und einen kleinen leichten Sandsack mit beiden Händen über den Hüftfalten halten.
Starting position: Eine feste Flachbank gegen Rutschen sichern. Den oberen Rücken an der Bank auflegen, Füße fest aufstellen und einen kleinen leichten Sandsack mit beiden Händen über den Hüftfalten halten.
Ordered execution: 1. Eine feste Flachbank gegen Rutschen sichern. Den oberen Rücken an der Bank auflegen, Füße fest aufstellen und einen kleinen leichten Sandsack mit beiden Händen über den Hüftfalten halten.
2. Die Füße in den Boden drücken und die Hüfte bis zur Linie von Schultern und Knien heben.
3. Die Hüfte langsam absenken und den Sack vor dem Aufstehen abgeben.
Finish and reset: Die Hüfte langsam absenken und den Sack vor dem Aufstehen abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Bank stützt den oberen Rücken unterhalb des Nackens; Unter direkter Aufsicht erst nach stabiler Hüftstreckung ohne Last üben und bei verrutschender Bank abbrechen
Quality criteria: Die Bank stützt den oberen Rücken unterhalb des Nackens. Unter direkter Aufsicht erst nach stabiler Hüftstreckung ohne Last üben und bei verrutschender Bank abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Bank stützt den oberen Rücken unterhalb des Nackens. Ohne Sandsack heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Hüftstreckung ohne Last üben und bei verrutschender Bank abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Hüftstreckung ohne Last üben und bei verrutschender Bank abbrechen.
Fallback: Ohne Sandsack heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bench-supported sandbag hip thrust
Summary: Extend the hips from a low seat with upper back support
Purpose: Extend the hips from a low seat with upper back support
Setup: Secure a firm flat bench against slipping. Rest the upper back against it, plant the feet and hold a small light sandbag over the hip creases in both hands.
Starting position: Secure a firm flat bench against slipping. Rest the upper back against it, plant the feet and hold a small light sandbag over the hip creases in both hands.
Ordered execution: 1. Secure a firm flat bench against slipping. Rest the upper back against it, plant the feet and hold a small light sandbag over the hip creases in both hands.
2. Push the feet into the ground and lift the hips into line with the shoulders and knees.
3. Lower the hips slowly and hand off the bag before standing.
Finish and reset: Lower the hips slowly and hand off the bag before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Support the upper back below the neck on the bench; Require direct supervision and a steady unloaded thrust first and stop if the bench moves
Quality criteria: Support the upper back below the neck on the bench. Require direct supervision and a steady unloaded thrust first and stop if the bench moves.
Common mistakes and corrections: Control is lost. → Support the upper back below the neck on the bench. Lift without the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded thrust first and stop if the bench moves.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded thrust first and stop if the bench moves.
Fallback: Lift without the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Shoulder blades supported on side edge of flat bench, feet firmly on ground, small sandbag held on hips. Hips low, lift until torso horizontal, lower.'),
  ('named/alder/bench-v1.png','d54c55ffb12ab8053c54891097ebc718cf638dae2361468f723038f46707a352',2172,724,'barbell lying lifting (on hip)','0058','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e5e3d0b-7c23-4dbd-8278-7ef3caf8ed26

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kleine Beckenbrücke auf der Flachbank mit Softball
Summary: Das Becken von der Bank abheben und den Ball ruhig führen
Purpose: Das Becken von der Bank abheben und den Ball ruhig führen
Setup: Auf einer niedrigen festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße sicher auf dem Boden aufstellen. Einen Softball mit beiden Händen am Becken halten.
Starting position: Auf einer niedrigen festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße sicher auf dem Boden aufstellen. Einen Softball mit beiden Händen am Becken halten.
Ordered execution: 1. Auf einer niedrigen festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße sicher auf dem Boden aufstellen. Einen Softball mit beiden Händen am Becken halten.
2. Die Füße in den Boden drücken und das Becken nur wenige Zentimeter von der Bank lösen.
3. Das Becken sanft ablegen und den Ball vor dem Aufsetzen abgeben.
Finish and reset: Das Becken sanft ablegen und den Ball vor dem Aufsetzen abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Schultern bleiben auf der Bank; Unter direkter Aufsicht erst nach stabiler Bodenbrücke üben und bei unsicherem Fußkontakt abbrechen
Quality criteria: Kopf und Schultern bleiben auf der Bank. Unter direkter Aufsicht erst nach stabiler Bodenbrücke üben und bei unsicherem Fußkontakt abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Schultern bleiben auf der Bank. Ohne Ball nur den Druck unter den Füßen erhöhen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Bodenbrücke üben und bei unsicherem Fußkontakt abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Bodenbrücke üben und bei unsicherem Fußkontakt abbrechen.
Fallback: Ohne Ball nur den Druck unter den Füßen erhöhen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small flat bench bridge with a soft ball
Summary: Lift the pelvis off the bench while keeping a ball steady
Purpose: Lift the pelvis off the bench while keeping a ball steady
Setup: Lie face up on a low stable flat bench with head and back supported and both feet secure on the ground. Hold a soft ball at the pelvis with both hands.
Starting position: Lie face up on a low stable flat bench with head and back supported and both feet secure on the ground. Hold a soft ball at the pelvis with both hands.
Ordered execution: 1. Lie face up on a low stable flat bench with head and back supported and both feet secure on the ground. Hold a soft ball at the pelvis with both hands.
2. Press the feet into the ground and lift the pelvis just a few centimetres clear of the bench.
3. Set the pelvis down gently and hand off the ball before sitting up.
Finish and reset: Set the pelvis down gently and hand off the ball before sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head and shoulders supported; Require direct supervision and a stable floor bridge first and stop if foot contact is insecure
Quality criteria: Keep head and shoulders supported. Require direct supervision and a stable floor bridge first and stop if foot contact is insecure.
Common mistakes and corrections: Control is lost. → Keep head and shoulders supported. Without a ball gently increase foot pressure only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable floor bridge first and stop if foot contact is insecure.
Prerequisites: Understand the stop signal. Require direct supervision and a stable floor bridge first and stop if foot contact is insecure.
Fallback: Without a ball gently increase foot pressure only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying lengthwise on LOW flat bench with head and entire back supported, both feet on ground either side. Both hands hold a soft ball at hips. Small pelvic lift, then hips touch bench again.'),
  ('named/alder/forward-v1.png','81b00948cb4c533f4e56fc8b977c098d18aedccf49b47795bf6979e19f457339',2172,724,'barbell lunge','0054','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fb24b454-96e2-4c77-893b-551e87ae4e13

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Vorwärtsausfallschritt mit Sandsack im Brustgriff
Summary: Den Schritt nach vorn unter leichter Last abbremsen
Purpose: Den Schritt nach vorn unter leichter Last abbremsen
Setup: Hüftbreit stehen und einen leichten geschlossenen Sandsack eng an die Brust nehmen.
Starting position: Hüftbreit stehen und einen leichten geschlossenen Sandsack eng an die Brust nehmen.
Ordered execution: 1. Hüftbreit stehen und einen leichten geschlossenen Sandsack eng an die Brust nehmen.
2. Einen Fuß vorsetzen, beide Knie beugen und das hintere Knie kontrolliert Richtung Boden führen.
3. Mit dem vorderen Fuß in den Stand zurückdrücken und die Seite wechseln.
Finish and reset: Mit dem vorderen Fuß in den Stand zurückdrücken und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Erst nach stabilem Ausfallschritt ohne Last unter direkter Aufsicht üben und bei seitlichem Wackeln stoppen
Quality criteria: Den Oberkörper aufrecht halten. Erst nach stabilem Ausfallschritt ohne Last unter direkter Aufsicht üben und bei seitlichem Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Den Sack weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Ausfallschritt ohne Last unter direkter Aufsicht üben und bei seitlichem Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Ausfallschritt ohne Last unter direkter Aufsicht üben und bei seitlichem Wackeln stoppen.
Fallback: Den Sack weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward lunge with a chest-held sandbag
Summary: Brake a forward step under a light load
Purpose: Brake a forward step under a light load
Setup: Stand hip-width apart hugging a light sealed sandbag to the chest.
Starting position: Stand hip-width apart hugging a light sealed sandbag to the chest.
Ordered execution: 1. Stand hip-width apart hugging a light sealed sandbag to the chest.
2. Step one foot forward, bend both knees and guide the rear knee towards the ground under control.
3. Push off the front foot to stand and switch sides.
Finish and reset: Push off the front foot to stand and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk tall; Require direct supervision and a stable unloaded lunge first and stop if swaying sideways
Quality criteria: Keep the trunk tall. Require direct supervision and a stable unloaded lunge first and stop if swaying sideways.
Common mistakes and corrections: Control is lost. → Keep the trunk tall. Leave out the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable unloaded lunge first and stop if swaying sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a stable unloaded lunge first and stop if swaying sideways.
Fallback: Leave out the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single sandbag hugged at chest, stand, forward lunge toward right of page with both knees bent, return.'),
  ('named/alder/back-v1.png','8c49fda49596e5b2e6ae54af4219fb3607132c6ed8daaba918d027274e86dba3',2172,724,'barbell rear lunge v. 2','0077','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a725f450-746e-4265-ade7-2e72554e43f1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Rückwärtsausfallschritt mit Sandsack im Brustgriff
Summary: Das vordere Standbein beim Zurücktreten belasten
Purpose: Das vordere Standbein beim Zurücktreten belasten
Setup: Im hüftbreiten Stand einen leichten Sandsack an die Brust nehmen und die Fläche hinter dem Körper prüfen.
Starting position: Im hüftbreiten Stand einen leichten Sandsack an die Brust nehmen und die Fläche hinter dem Körper prüfen.
Ordered execution: 1. Im hüftbreiten Stand einen leichten Sandsack an die Brust nehmen und die Fläche hinter dem Körper prüfen.
2. Mit einem Fuß nach hinten auf den Ballen treten und beide Knie beugen. Der vordere Fuß bleibt vollständig belastet.
3. Über das vordere Bein aufrichten, den hinteren Fuß heranholen und die Seite wechseln.
Finish and reset: Über das vordere Bein aufrichten, den hinteren Fuß heranholen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie folgt der Fußrichtung; Erst nach sicherem Rückwärtsschritt ohne Last unter direkter Aufsicht üben und bei Kontrollverlust stoppen
Quality criteria: Das vordere Knie folgt der Fußrichtung. Erst nach sicherem Rückwärtsschritt ohne Last unter direkter Aufsicht üben und bei Kontrollverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie folgt der Fußrichtung. Nur nach hinten tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Rückwärtsschritt ohne Last unter direkter Aufsicht üben und bei Kontrollverlust stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Rückwärtsschritt ohne Last unter direkter Aufsicht üben und bei Kontrollverlust stoppen.
Fallback: Nur nach hinten tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse lunge with a chest-held sandbag
Summary: Load the front leg while stepping back
Purpose: Load the front leg while stepping back
Setup: Stand hip-width apart hugging a light sandbag to the chest and check the space behind.
Starting position: Stand hip-width apart hugging a light sandbag to the chest and check the space behind.
Ordered execution: 1. Stand hip-width apart hugging a light sandbag to the chest and check the space behind.
2. Step back onto the ball of one foot and bend both knees. Keep the whole front foot planted.
3. Stand through the front leg, bring the rear foot in and change sides.
Finish and reset: Stand through the front leg, bring the rear foot in and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the front knee with the foot; Require direct supervision and a secure unloaded back step first and stop if control slips
Quality criteria: Align the front knee with the foot. Require direct supervision and a secure unloaded back step first and stop if control slips.
Common mistakes and corrections: Control is lost. → Align the front knee with the foot. Tap the foot behind only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure unloaded back step first and stop if control slips.
Prerequisites: Understand the stop signal. Require direct supervision and a secure unloaded back step first and stop if control slips.
Fallback: Tap the foot behind only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hug one sandbag at chest, stand facing right, rear foot steps back to left, return.'),
  ('named/alder/suitcase-v2.png','2511f9a279064722c371a03bac2781377eaefe8273e3ce475966489579dd2c98',2172,724,'barbell one arm side deadlift','0066','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 251ea016-41f5-4fe4-a246-ffd7e2a1d831

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Einseitiges Kofferheben mit Kettlebell
Summary: Mit einseitiger Last eine seitliche Rumpfneigung verhindern
Purpose: Mit einseitiger Last eine seitliche Rumpfneigung verhindern
Setup: Eine leichte Kettlebell in einer Hand neben dem Bein halten. Beide Füße stehen hüftbreit und die Schultern auf gleicher Höhe.
Starting position: Eine leichte Kettlebell in einer Hand neben dem Bein halten. Beide Füße stehen hüftbreit und die Schultern auf gleicher Höhe.
Ordered execution: 1. Eine leichte Kettlebell in einer Hand neben dem Bein halten. Beide Füße stehen hüftbreit und die Schultern auf gleicher Höhe.
2. Die Hüfte zurückschieben und beide Knie leicht beugen. Die Kugel dicht am äußeren Bein bis etwa Kniehöhe führen.
3. Hüfte und Knie strecken und das Gewicht vor dem Seitenwechsel sicher absetzen.
Finish and reset: Hüfte und Knie strecken und das Gewicht vor dem Seitenwechsel sicher absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den freien Arm seitlich ausbalancieren lassen; Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Seitneigung stoppen
Quality criteria: Den freien Arm seitlich ausbalancieren lassen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Seitneigung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den freien Arm seitlich ausbalancieren lassen. Mit leerer Hand zum Knie greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Seitneigung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Seitneigung stoppen.
Fallback: Mit leerer Hand zum Knie greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-sided kettlebell suitcase hinge
Summary: Resist side bending under a one-sided load
Purpose: Resist side bending under a one-sided load
Setup: Hold a light kettlebell in one hand beside the leg. Stand hip-width apart with shoulders level.
Starting position: Hold a light kettlebell in one hand beside the leg. Stand hip-width apart with shoulders level.
Ordered execution: 1. Hold a light kettlebell in one hand beside the leg. Stand hip-width apart with shoulders level.
2. Push the hips back and soften both knees. Guide the bell close to the outside of the leg to knee level.
3. Extend hips and knees and set the weight down securely before switching sides.
Finish and reset: Extend hips and knees and set the weight down securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let the free arm balance out to the side; Require direct supervision and a stable hip hinge first and stop for sideways lean
Quality criteria: Let the free arm balance out to the side. Require direct supervision and a stable hip hinge first and stop for sideways lean.
Common mistakes and corrections: Control is lost. → Let the free arm balance out to the side. Reach to the knee with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hip hinge first and stop for sideways lean.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hip hinge first and stop for sideways lean.
Fallback: Reach to the knee with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One kettlebell in near hand at side, hinge slightly to lower it outside thigh to knee, stand tall. CRITICAL: weight must stay firmly GRIPPED in right hand in ALL THREE views. Never drop or release the weight, show the standing return with the weight at the thigh, just like first view. Use three-quarter side view, show upright, hips hinge with bell near knee, upright.'),
  ('named/alder/speed-v1.png','faf8e8f054e72110b5ae963d8186f3a14c6f26906fbbae3e27bbe2fc618a5b76',2172,724,'barbell speed squat','0101','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4e3e6a2a-7e3e-4b27-99b9-e090300934cf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Zügig aus der Kniebeuge mit Softball aufrichten
Summary: Das Aufstehen beschleunigen und sicher abbremsen
Purpose: Das Aufstehen beschleunigen und sicher abbremsen
Setup: Schulterbreit stehen und einen Softball mit beiden Händen dicht vor der Brust halten.
Starting position: Schulterbreit stehen und einen Softball mit beiden Händen dicht vor der Brust halten.
Ordered execution: 1. Schulterbreit stehen und einen Softball mit beiden Händen dicht vor der Brust halten.
2. Die Knie kontrolliert beugen und die Hüfte in eine mittlere Kniebeuge senken.
3. Zügig aufrichten und auf beiden Füßen ruhig zum Stand kommen. Die Füße bleiben am Boden.
Finish and reset: Zügig aufrichten und auf beiden Füßen ruhig zum Stand kommen. Die Füße bleiben am Boden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Zwischen den Wiederholungen vollständig anhalten; Unter direkter Aufsicht erst nach stabiler langsamer Kniebeuge üben und bei abhebenden Fersen stoppen
Quality criteria: Zwischen den Wiederholungen vollständig anhalten. Unter direkter Aufsicht erst nach stabiler langsamer Kniebeuge üben und bei abhebenden Fersen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Zwischen den Wiederholungen vollständig anhalten. Im gleichmäßigen Tempo üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler langsamer Kniebeuge üben und bei abhebenden Fersen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler langsamer Kniebeuge üben und bei abhebenden Fersen stoppen.
Fallback: Im gleichmäßigen Tempo üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Brisk squat rise with a soft ball
Summary: Accelerate the rise and brake into a stable stance
Purpose: Accelerate the rise and brake into a stable stance
Setup: Stand shoulder-width apart holding a soft ball close to the chest in both hands.
Starting position: Stand shoulder-width apart holding a soft ball close to the chest in both hands.
Ordered execution: 1. Stand shoulder-width apart holding a soft ball close to the chest in both hands.
2. Bend the knees under control and lower the hips into a moderate squat.
3. Stand briskly and come to a steady stop with both feet on the ground throughout.
Finish and reset: Stand briskly and come to a steady stop with both feet on the ground throughout.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Reset completely between repetitions; Require direct supervision and a steady slow squat first and stop if heels lift
Quality criteria: Reset completely between repetitions. Require direct supervision and a steady slow squat first and stop if heels lift.
Common mistakes and corrections: Control is lost. → Reset completely between repetitions. Use an even pace.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady slow squat first and stop if heels lift.
Prerequisites: Understand the stop signal. Require direct supervision and a steady slow squat first and stop if heels lift.
Fallback: Use an even pace
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One soft ball against chest, stand, medium squat, brisk return to stand with no jump.'),
  ('named/alder/step-v1.png','ead0d33a924e579884724cf4a32675ae11ae31629a4c35e86f16df29f8b72864',2172,724,'barbell step-up','0114','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 747618b4-6ff0-4670-8629-c3baf96e5a04

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Waden / Calves, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Aufstieg auf die niedrige Box mit Sandsack
Summary: Über ein Bein aufsteigen und den Abstieg kontrollieren
Purpose: Über ein Bein aufsteigen und den Abstieg kontrollieren
Setup: Vor einem niedrigen rutschfesten Kasten einen kleinen leichten Sandsack an der Brust halten und einen Fuß vollständig aufsetzen.
Starting position: Vor einem niedrigen rutschfesten Kasten einen kleinen leichten Sandsack an der Brust halten und einen Fuß vollständig aufsetzen.
Ordered execution: 1. Vor einem niedrigen rutschfesten Kasten einen kleinen leichten Sandsack an der Brust halten und einen Fuß vollständig aufsetzen.
2. Über den oberen Fuß aufsteigen und den zweiten Fuß auf dem Kasten abstellen.
3. Mit dem zweiten Fuß zuerst langsam zurück auf den Boden steigen und das Führungsbein wechseln.
Finish and reset: Mit dem zweiten Fuß zuerst langsam zurück auf den Boden steigen und das Führungsbein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Blick auf die Kante bleibt frei; Erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht üben und bei wegrutschendem Kasten abbrechen
Quality criteria: Der Blick auf die Kante bleibt frei. Erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht üben und bei wegrutschendem Kasten abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Blick auf die Kante bleibt frei. Ohne Sack aufsteigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht üben und bei wegrutschendem Kasten abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht üben und bei wegrutschendem Kasten abbrechen.
Fallback: Ohne Sack aufsteigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low box step-up with a sandbag
Summary: Step up through one leg and control the descent
Purpose: Step up through one leg and control the descent
Setup: Stand at a low non-slip box with a small light sandbag at the chest and place one whole foot on top.
Starting position: Stand at a low non-slip box with a small light sandbag at the chest and place one whole foot on top.
Ordered execution: 1. Stand at a low non-slip box with a small light sandbag at the chest and place one whole foot on top.
2. Stand through the upper foot and bring the other foot onto the box.
3. Step down slowly with the second foot first and change the leading leg.
Finish and reset: Step down slowly with the second foot first and change the leading leg.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the edge in clear view; Require direct supervision and a secure unloaded step-up first and stop if the box moves
Quality criteria: Keep the edge in clear view. Require direct supervision and a secure unloaded step-up first and stop if the box moves.
Common mistakes and corrections: Control is lost. → Keep the edge in clear view. Step up without the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure unloaded step-up first and stop if the box moves.
Prerequisites: Understand the stop signal. Require direct supervision and a secure unloaded step-up first and stop if the box moves.
Fallback: Step up without the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Carry a soft sandbag against chest. Whole leading foot on low box, both feet on top, step down.'),
  ('named/alder/wide-v1.png','05625b9c13ddd3384be82186fa3ec257969e3c956b6bbd19db63569dddf917c2',2172,724,'barbell wide squat','0124','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c23939aa-4476-4408-b8b1-68b883036ade

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Breite Kniebeuge mit tief gehaltenem Sandsack
Summary: Die Hüfte im breiten Stand beugen und strecken
Purpose: Die Hüfte im breiten Stand beugen und strecken
Setup: Etwas weiter als schulterbreit stehen und die Fußspitzen leicht öffnen. Einen leichten Sandsack mit beiden Händen vor dem Becken halten.
Starting position: Etwas weiter als schulterbreit stehen und die Fußspitzen leicht öffnen. Einen leichten Sandsack mit beiden Händen vor dem Becken halten.
Ordered execution: 1. Etwas weiter als schulterbreit stehen und die Fußspitzen leicht öffnen. Einen leichten Sandsack mit beiden Händen vor dem Becken halten.
2. Die Knie in Fußrichtung beugen und den Sack zwischen den Beinen absenken. Der Rücken bleibt lang.
3. Mit beiden Füßen den Boden wegdrücken und aufrichten.
Finish and reset: Mit beiden Füßen den Boden wegdrücken und aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sohlen bleiben am Boden; Unter direkter Aufsicht erst nach stabilem breitem Stand üben und bei Leistenzug stoppen
Quality criteria: Beide Sohlen bleiben am Boden. Unter direkter Aufsicht erst nach stabilem breitem Stand üben und bei Leistenzug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sohlen bleiben am Boden. Den Stand etwas schmaler wählen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem breitem Stand üben und bei Leistenzug stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem breitem Stand üben und bei Leistenzug stoppen.
Fallback: Den Stand etwas schmaler wählen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide squat with a low sandbag hold
Summary: Bend and extend the hips in a wide stance
Purpose: Bend and extend the hips in a wide stance
Setup: Stand slightly wider than shoulder width with toes turned out a little. Hold a light sandbag in both hands in front of the pelvis.
Starting position: Stand slightly wider than shoulder width with toes turned out a little. Hold a light sandbag in both hands in front of the pelvis.
Ordered execution: 1. Stand slightly wider than shoulder width with toes turned out a little. Hold a light sandbag in both hands in front of the pelvis.
2. Track the knees over the feet and lower the bag between the legs. Keep a long back.
3. Push the ground away with both feet and stand.
Finish and reset: Push the ground away with both feet and stand.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both soles grounded; Require direct supervision and a steady wide stance first and stop for groin discomfort
Quality criteria: Keep both soles grounded. Require direct supervision and a steady wide stance first and stop for groin discomfort.
Common mistakes and corrections: Control is lost. → Keep both soles grounded. Narrow the stance a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady wide stance first and stop for groin discomfort.
Prerequisites: Understand the stop signal. Require direct supervision and a steady wide stance first and stop for groin discomfort.
Fallback: Narrow the stance a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Wide stance, single small sandbag held low in front of hips, squat with bag between legs, stand.'),
  ('named/alder/elbows-v1.png','9c4366859e5630b71dbd91666e39ebb9ee4cfa7327a01e50c42c2546c1c31cc8',2172,724,'barbell zercher squat','0127','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 905f40c8-edb3-4dd3-8221-85355c70f4d8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Zercher-Kniebeuge mit weichem Sandsack
Summary: Die Last in den Armbeugen vor dem Rumpf stabilisieren
Purpose: Die Last in den Armbeugen vor dem Rumpf stabilisieren
Setup: Schulterbreit stehen und einen leichten weichen Sandsack quer in beiden Armbeugen aufnehmen. Die Hände vor der Brust zusammenführen.
Starting position: Schulterbreit stehen und einen leichten weichen Sandsack quer in beiden Armbeugen aufnehmen. Die Hände vor der Brust zusammenführen.
Ordered execution: 1. Schulterbreit stehen und einen leichten weichen Sandsack quer in beiden Armbeugen aufnehmen. Die Hände vor der Brust zusammenführen.
2. Mit ruhigem Oberkörper Knie und Hüfte beugen, solange der Sack in den Armbeugen sicher liegt.
3. Über beide Füße aufstehen und den Sack nach dem Satz abgeben.
Finish and reset: Über beide Füße aufstehen und den Sack nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben vor dem Körper; Unter direkter Aufsicht erst nach sicherem Halten üben und bei Druck in den Armbeugen stoppen
Quality criteria: Die Ellenbogen bleiben vor dem Körper. Unter direkter Aufsicht erst nach sicherem Halten üben und bei Druck in den Armbeugen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben vor dem Körper. Die Armhaltung ohne Last üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Halten üben und bei Druck in den Armbeugen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Halten üben und bei Druck in den Armbeugen stoppen.
Fallback: Die Armhaltung ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft sandbag Zercher squat
Summary: Stabilise a front load in the crooks of the elbows
Purpose: Stabilise a front load in the crooks of the elbows
Setup: Stand shoulder-width apart with a light soft sandbag resting across both elbow creases. Bring the hands together at the chest.
Starting position: Stand shoulder-width apart with a light soft sandbag resting across both elbow creases. Bring the hands together at the chest.
Ordered execution: 1. Stand shoulder-width apart with a light soft sandbag resting across both elbow creases. Bring the hands together at the chest.
2. Bend the knees and hips with a steady trunk only while the bag stays secure in the arms.
3. Stand through both feet and hand off the bag after the set.
Finish and reset: Stand through both feet and hand off the bag after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows in front; Require direct supervision and a secure hold first and stop for pressure at the elbows
Quality criteria: Keep the elbows in front. Require direct supervision and a secure hold first and stop for pressure at the elbows.
Common mistakes and corrections: Control is lost. → Keep the elbows in front. Practise the arm position unloaded.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure hold first and stop for pressure at the elbows.
Prerequisites: Understand the stop signal. Require direct supervision and a secure hold first and stop for pressure at the elbows.
Fallback: Practise the arm position unloaded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Soft cylindrical sandbag across crooks of both elbows hands together in front of chest. Stand, squat, stand.'),
  ('named/alder/lift-v1.png','66faa5ffe80a260ffab5e65e6da72726754bd1cdc8bb702a08df4eb895430e46',2172,724,'barbell deadlift','0032','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6baf31f6-9061-49f5-95b7-5aa8ec6216ad

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kreuzheben mit leichter Übungsstange vom Boden
Summary: Knie und Hüfte beim Anheben gemeinsam strecken
Purpose: Knie und Hüfte beim Anheben gemeinsam strecken
Setup: Auf fester ebener Fläche eine leichte Übungsstange mit großen leichten Technikscheiben über der Fußmitte ausrichten. Hüfte und Knie beugen und die Stange knapp außerhalb der Beine im Obergriff fassen.
Starting position: Auf fester ebener Fläche eine leichte Übungsstange mit großen leichten Technikscheiben über der Fußmitte ausrichten. Hüfte und Knie beugen und die Stange knapp außerhalb der Beine im Obergriff fassen.
Ordered execution: 1. Auf fester ebener Fläche eine leichte Übungsstange mit großen leichten Technikscheiben über der Fußmitte ausrichten. Hüfte und Knie beugen und die Stange knapp außerhalb der Beine im Obergriff fassen.
2. Die Füße in den Boden drücken und die Stange dicht an den Beinen bis zum aufrechten Stand führen.
3. Die Hüfte zurückschieben, nach Passieren der Knie die Beine beugen und die Stange ruhig absetzen.
Finish and reset: Die Hüfte zurückschieben, nach Passieren der Knie die Beine beugen und die Stange ruhig absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten und oben aufrecht enden; Nur für Erwachsene mit sicherer Hebetechnik unter direkter Einzelaufsicht und bei Rundrücken stoppen
Quality criteria: Den Rücken lang halten und oben aufrecht enden. Nur für Erwachsene mit sicherer Hebetechnik unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten und oben aufrecht enden. Die Bewegung mit leeren Händen üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherer Hebetechnik unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherer Hebetechnik unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Fallback: Die Bewegung mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light training bar deadlift from the ground
Summary: Extend the knees and hips together while lifting
Purpose: Extend the knees and hips together while lifting
Setup: On firm level ground centre a light practice bar with full-size lightweight technique plates above the midfoot. Bend hips and knees and take an overhand grip just outside the legs.
Starting position: On firm level ground centre a light practice bar with full-size lightweight technique plates above the midfoot. Bend hips and knees and take an overhand grip just outside the legs.
Ordered execution: 1. On firm level ground centre a light practice bar with full-size lightweight technique plates above the midfoot. Bend hips and knees and take an overhand grip just outside the legs.
2. Press the feet into the ground and keep the bar close to the legs until standing tall.
3. Send the hips back, bend the knees once the bar clears them and set it down quietly.
Finish and reset: Send the hips back, bend the knees once the bar clears them and set it down quietly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long back and finish upright; Only for adults with secure lifting technique under direct one-to-one supervision and stop if the back rounds
Quality criteria: Keep a long back and finish upright. Only for adults with secure lifting technique under direct one-to-one supervision and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep a long back and finish upright. Rehearse with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with secure lifting technique under direct one-to-one supervision and stop if the back rounds.
Prerequisites: Understand the stop signal. Only for adults with secure lifting technique under direct one-to-one supervision and stop if the back rounds.
Fallback: Rehearse with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One barbell with a single thin full diameter training disc at each end. Side angle. Hinge with hands on bar on ground over midfoot, stand with bar at thighs, lower back to ground.'),
  ('named/alder/hack-v2.png','1f8e1743ec21e949011a4531f34e9c9bc259fab2a23ed4579a93076fb2835447',2172,724,'barbell hack squat','0046','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f7267ed8-9bfe-4652-8ebb-469ec685292d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kurze Kniebeuge mit Handtuch hinter den Beinen
Summary: Die Kniebeuge mit hinterer Handposition kontrollieren
Purpose: Die Kniebeuge mit hinterer Handposition kontrollieren
Setup: Schulterbreit stehen und ein kleines Handtuch locker mit beiden Händen hinter den Oberschenkeln halten.
Starting position: Schulterbreit stehen und ein kleines Handtuch locker mit beiden Händen hinter den Oberschenkeln halten.
Ordered execution: 1. Schulterbreit stehen und ein kleines Handtuch locker mit beiden Händen hinter den Oberschenkeln halten.
2. Beide Knie beugen und die Hüfte ein Stück absenken. Die Hände bleiben nah an der Rückseite der Beine.
3. Über die ganzen Füße aufrichten und das Tuch loslassen.
Finish and reset: Über die ganzen Füße aufrichten und das Tuch loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben entspannt; Nur für Erwachsene mit freier Schulterbewegung unter direkter Aufsicht und bei Zug in der Schulter stoppen
Quality criteria: Die Schultern bleiben entspannt. Nur für Erwachsene mit freier Schulterbewegung unter direkter Aufsicht und bei Zug in der Schulter stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben entspannt. Die Arme frei neben dem Körper lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit freier Schulterbewegung unter direkter Aufsicht und bei Zug in der Schulter stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit freier Schulterbewegung unter direkter Aufsicht und bei Zug in der Schulter stoppen.
Fallback: Die Arme frei neben dem Körper lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short squat with a towel behind the legs
Summary: Control a squat with the hands behind the body
Purpose: Control a squat with the hands behind the body
Setup: Stand shoulder-width apart holding a small towel loosely behind the thighs in both hands.
Starting position: Stand shoulder-width apart holding a small towel loosely behind the thighs in both hands.
Ordered execution: 1. Stand shoulder-width apart holding a small towel loosely behind the thighs in both hands.
2. Bend the knees and lower the hips slightly. Keep the hands near the backs of the legs.
3. Stand through the whole foot on both sides and release the towel.
Finish and reset: Stand through the whole foot on both sides and release the towel.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders relaxed; Only for adults with free shoulder movement under direct supervision and stop for shoulder tension
Quality criteria: Keep shoulders relaxed. Only for adults with free shoulder movement under direct supervision and stop for shoulder tension.
Common mistakes and corrections: Control is lost. → Keep shoulders relaxed. Let the arms hang freely at the sides.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with free shoulder movement under direct supervision and stop for shoulder tension.
Prerequisites: Understand the stop signal. Only for adults with free shoulder movement under direct supervision and stop for shoulder tension.
Fallback: Let the arms hang freely at the sides
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Rear oblique view. Hands hold a loose short towel behind thighs throughout. Standing, shallow squat, stand. Critical correction: do not show dropping the towel. Frame 3 shows the returned standing position BEFORE releasing towel. The towel stays in both hands behind the thighs in every panel. Nothing lying on ground.'),
  ('named/alder/high-v1.png','c44e6d798c32b09e1805ddd48da757013601b01b44195c53e9814c1f155120b4',2172,724,'barbell high bar squat','1436','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1251e77b-dd5b-4f2d-9721-57aed3c60d69

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit hoher Übungsstange
Summary: Die Kniebeuge bei hoher Stangenauflage aufrecht führen
Purpose: Die Kniebeuge bei hoher Stangenauflage aufrecht führen
Setup: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Trapezmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und beide Hände sicher schließen.
Starting position: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Trapezmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und beide Hände sicher schließen.
Ordered execution: 1. Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Trapezmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und beide Hände sicher schließen.
2. Hüfte und Knie gemeinsam beugen und die Stange über der Fußmitte halten.
3. Gleichmäßig aufrichten und die Stange im sicheren Stand an die Hilfestellung abgeben.
Finish and reset: Gleichmäßig aufrichten und die Stange im sicheren Stand an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange liegt auf der Muskulatur und lässt die Halswirbelsäule frei; Nur für Erwachsene nach sicherer Kniebeuge und geprüfter Auflage unter direkter Einzelaufsicht und bei Druck am Hals abbrechen
Quality criteria: Die Stange liegt auf der Muskulatur und lässt die Halswirbelsäule frei. Nur für Erwachsene nach sicherer Kniebeuge und geprüfter Auflage unter direkter Einzelaufsicht und bei Druck am Hals abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange liegt auf der Muskulatur und lässt die Halswirbelsäule frei. Die Haltung ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach sicherer Kniebeuge und geprüfter Auflage unter direkter Einzelaufsicht und bei Druck am Hals abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach sicherer Kniebeuge und geprüfter Auflage unter direkter Einzelaufsicht und bei Druck am Hals abbrechen.
Fallback: Die Haltung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High-bar squat with a light practice bar
Summary: Maintain an upright squat with a high bar position
Purpose: Maintain an upright squat with a high bar position
Setup: With a spotter receive a very light unplated practice bar on the upper trapezius below the neck. Stand shoulder-width apart and close both hands securely.
Starting position: With a spotter receive a very light unplated practice bar on the upper trapezius below the neck. Stand shoulder-width apart and close both hands securely.
Ordered execution: 1. With a spotter receive a very light unplated practice bar on the upper trapezius below the neck. Stand shoulder-width apart and close both hands securely.
2. Bend hips and knees together and keep the bar above the midfoot.
3. Rise evenly and hand the bar back to the spotter once steady.
Finish and reset: Rise evenly and hand the bar back to the spotter once steady.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Support the bar on muscle clear of the cervical spine; Only for adults with a stable squat and checked placement under direct one-to-one supervision and stop for neck pressure
Quality criteria: Support the bar on muscle clear of the cervical spine. Only for adults with a stable squat and checked placement under direct one-to-one supervision and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Support the bar on muscle clear of the cervical spine. Rehearse without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a stable squat and checked placement under direct one-to-one supervision and stop for neck pressure.
Prerequisites: Understand the stop signal. Only for adults with a stable squat and checked placement under direct one-to-one supervision and stop for neck pressure.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Rear three-quarter view. Very light bare practice bar held across high traps, clearly below neck. Stand, squat, stand. No plates.'),
  ('named/alder/low-v2.png','c74962588bac2bb2741db7e70279063bd98c5bbab825a628ecd211cf57660a08',2172,724,'barbell low bar squat','1435','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c454e1a6-dc1f-43c4-be6e-ac90de2acd67

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit tiefer Übungsstange
Summary: Die Hüftbeugung bei tieferer Stangenauflage kontrollieren
Purpose: Die Hüftbeugung bei tieferer Stangenauflage kontrollieren
Setup: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der hinteren Schultermuskulatur unterhalb der oberen Trapezmuskulatur aufnehmen. Beide Hände sicher schließen und schulterbreit stehen.
Starting position: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der hinteren Schultermuskulatur unterhalb der oberen Trapezmuskulatur aufnehmen. Beide Hände sicher schließen und schulterbreit stehen.
Ordered execution: 1. Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der hinteren Schultermuskulatur unterhalb der oberen Trapezmuskulatur aufnehmen. Beide Hände sicher schließen und schulterbreit stehen.
2. Die Hüfte zurückführen und beide Knie beugen. Den langen Oberkörper aus der Hüfte so weit neigen, dass die Stange über der Fußmitte bleibt.
3. Über beide Füße aufrichten und die Stange im Stand an die Hilfestellung abgeben.
Finish and reset: Über beide Füße aufrichten und die Stange im Stand an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände sichern die Auflage ohne die Stange zu tragen; Nur für Erwachsene mit geprüfter tiefer Auflage unter direkter Einzelaufsicht und bei Schulterdruck oder Rutschen sofort abbrechen
Quality criteria: Die Hände sichern die Auflage ohne die Stange zu tragen. Nur für Erwachsene mit geprüfter tiefer Auflage unter direkter Einzelaufsicht und bei Schulterdruck oder Rutschen sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände sichern die Auflage ohne die Stange zu tragen. Die Bewegung ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit geprüfter tiefer Auflage unter direkter Einzelaufsicht und bei Schulterdruck oder Rutschen sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit geprüfter tiefer Auflage unter direkter Einzelaufsicht und bei Schulterdruck oder Rutschen sofort abbrechen.
Fallback: Die Bewegung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low-bar squat with a light practice bar
Summary: Control hip flexion with a lower bar placement
Purpose: Control hip flexion with a lower bar placement
Setup: With a spotter receive a very light unplated practice bar on the rear shoulder muscles below the upper trapezius. Close both hands securely and stand shoulder-width apart.
Starting position: With a spotter receive a very light unplated practice bar on the rear shoulder muscles below the upper trapezius. Close both hands securely and stand shoulder-width apart.
Ordered execution: 1. With a spotter receive a very light unplated practice bar on the rear shoulder muscles below the upper trapezius. Close both hands securely and stand shoulder-width apart.
2. Send the hips back and bend both knees. Incline the long torso from the hips enough to keep the bar above the midfoot.
3. Stand through both feet and hand the bar back to the spotter.
Finish and reset: Stand through both feet and hand the bar back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Secure the bar position without carrying it in the hands; Only for adults with checked low-bar placement under direct one-to-one supervision and stop immediately for shoulder pressure or slipping
Quality criteria: Secure the bar position without carrying it in the hands. Only for adults with checked low-bar placement under direct one-to-one supervision and stop immediately for shoulder pressure or slipping.
Common mistakes and corrections: Control is lost. → Secure the bar position without carrying it in the hands. Rehearse without the bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with checked low-bar placement under direct one-to-one supervision and stop immediately for shoulder pressure or slipping.
Prerequisites: Understand the stop signal. Only for adults with checked low-bar placement under direct one-to-one supervision and stop immediately for shoulder pressure or slipping.
Fallback: Rehearse without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Rear three-quarter view. Short unweighted practice bar on REAR DELTOIDS across back of shoulders below high trap shelf, both hands secure. Stand, squat leaning forward slightly, stand. Camera from directly behind, clearly show LOW BAR placement BELOW THE RIDGE OF THE SHOULDER BLADES across back of upper arms on posterior deltoids. Bar below shoulder tops, not touching neck. Keep elbows bent and pointing back. Chest inclined forward in squat.'),
  ('named/alder/hinge-v1.png','64bc99c65e71358243158ef718ec6f2e9ebbde926b5462292366585112617456',2172,724,'barbell stiff leg good morning','0115','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fe3ba3c7-e9b6-4ac9-be4f-b3fe95e51f31

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit leichter Übungsstange am oberen Rücken
Summary: Die hinteren Oberschenkel bei stabiler Rumpfhaltung belasten
Purpose: Die hinteren Oberschenkel bei stabiler Rumpfhaltung belasten
Setup: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Rückenmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und die Knie leicht beugen.
Starting position: Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Rückenmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und die Knie leicht beugen.
Ordered execution: 1. Mit direkter Hilfestellung eine sehr leichte Übungsstange ohne Scheiben auf der oberen Rückenmuskulatur unterhalb des Nackens aufnehmen. Schulterbreit stehen und die Knie leicht beugen.
2. Die Hüfte nach hinten führen und den langen Oberkörper nur bis zu einem leichten Zug an der Oberschenkelrückseite neigen.
3. Die Hüfte strecken, aufrecht anhalten und die Stange an die Hilfestellung abgeben.
Finish and reset: Die Hüfte strecken, aufrecht anhalten und die Stange an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kniewinkel bleibt annähernd gleich; Nur für Erwachsene nach sicherer unbelasteter Hüftbeuge unter direkter Einzelaufsicht und bei Rundrücken stoppen
Quality criteria: Der Kniewinkel bleibt annähernd gleich. Nur für Erwachsene nach sicherer unbelasteter Hüftbeuge unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kniewinkel bleibt annähernd gleich. Den Hüftknick ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach sicherer unbelasteter Hüftbeuge unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach sicherer unbelasteter Hüftbeuge unter direkter Einzelaufsicht und bei Rundrücken stoppen.
Fallback: Den Hüftknick ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Good morning with a light practice bar on the upper back
Summary: Load the hamstrings with a stable trunk
Purpose: Load the hamstrings with a stable trunk
Setup: With a spotter receive a very light unplated practice bar on the upper back muscles below the neck. Stand shoulder-width apart and soften both knees.
Starting position: With a spotter receive a very light unplated practice bar on the upper back muscles below the neck. Stand shoulder-width apart and soften both knees.
Ordered execution: 1. With a spotter receive a very light unplated practice bar on the upper back muscles below the neck. Stand shoulder-width apart and soften both knees.
2. Send the hips back and tip the long torso forward only to a gentle stretch in the hamstrings.
3. Extend the hips, stand still and hand the bar back to the spotter.
Finish and reset: Extend the hips, stand still and hand the bar back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee angle nearly constant; Only for adults with a sound unloaded hinge under direct one-to-one supervision and stop if the back rounds
Quality criteria: Keep the knee angle nearly constant. Only for adults with a sound unloaded hinge under direct one-to-one supervision and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the knee angle nearly constant. Rehearse the hinge without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a sound unloaded hinge under direct one-to-one supervision and stop if the back rounds.
Prerequisites: Understand the stop signal. Only for adults with a sound unloaded hinge under direct one-to-one supervision and stop if the back rounds.
Fallback: Rehearse the hinge without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Thin unweighted practice bar on upper back, knees slightly bent. Stand, hinge hips back with long flat spine, stand. No plates.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (128,'barbell_lower_body');

COMMIT;
