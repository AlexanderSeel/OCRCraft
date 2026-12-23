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
  ('deep push up','715cf6b3ea6595f81da71d8e5ab29a35ebdad19b0295abb37ad02eab1818204f','1274','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell around pullover','7e02cd5e6d75cc1b7d534a48f441647b3e7eaef58e73d3569ee0512d3bb32c36','0288','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell around pullover - intensive variation','5d5c2f2b3db4caa7e9443358681480f42d6f2802385a81823cfcca328743920f','Xd65M9w','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell bench seated press','650a45e8be2533fdf5021d04b504cc38350ebdaeab693a4d834e312605fb68b7','0290','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell close grip press','b6009ea70dd49411a9fdb5b3e79a67bcbbe533ed05599313e2906287e6b8fb4f','1731','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell incline hammer press on exercise ball','263bcc84be8cb2bdf06e880f4cc4e7b83fbdbefc2fea4efa97113d1120a89926','1618','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell incline one arm press on exercise ball with extended','35a83525e93dc485212b4d68a11a969e3db0af079408c62035cde4efb26b65d6','qlZUaZ8','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying hammer press','92cfc0a5aeb937242f473603bdcbd1e71da982bac2ee3f5649de55ea6911b39d','0340','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying one arm press','2f42aef54ede1201ba2a4838790c197de2daee3645b0289d1b1eea7a230870be','0343','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying pullover on exercise ball','c3a26b19547dd40cbf88018bef5ffcd3b7bbc153d814f38953393d149effaf9f','1284','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell neutral grip bench press','015684212ef582a0e0fb5c5e6e71c0311673a4e592b503a1f159a8243e8c1e3c','0352','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm bench fly','312315b312f897ea286dfca2e421eef741b849ec5e53a2caba683bd4fc0fed9e','1285','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm chest fly on exercise ball','d89a82dd97cb5a98481e4aff92c14b0e932265a29a1b61a0600d2bc0a014fc32','1286','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm press on exercise ball','257900c702aef3a0290c2b06d2567bf7d836bfaa302c7d6b4c78949c739caf8e','1290','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm pullover on exercise ball','0ea45b76e09ec674b6c4c07bf25c4364858824a34d3b8aed1c578bf737ce1279','1291','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm reverse grip press','c2c0b612b8e3b79b02af0d61c4574cfe00d238dfff3cdd19679c72ce5c2e94b5','1622','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell press on exercise ball','33713d989bf7abd37150b3cf6d00a112aa8cf1084c30f61aef640dd02e0cae0d','1283','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell pullover','1a7750e2385ddafba59fcfed93a5eb5aea1dd251bebc775c8dd00454714934ef','0375','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell pullover hip extension on exercise ball','f3019435f54abd15bd093eb23fb5ac9c6f45795e8db3c4cadddba6115bd2755e','1294','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell pullover on exercise ball','052ef77b0bb5a63878c2410affae536a2cd3f2521664422d885ecb928ce3ca85','1295','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse bench press','8a9ebf904a0e4c6174f07d8860aa4f07642f1d118b293f077175603f94a8bf8d','0289','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell straight arm pullover','a059f48361e107d6bc665586541dd5ffb011e711e8443e66900b9f00dd53499c','0433','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell twisting bench press','733465b440d2b8c0262afd64d2348f7cf8002eb749dfb0dc0d73b83f6040a209','1743','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('gentle style dumbbell one leg fly on exercise ball','6ea3c88a66ef5f7f4d8abb9496bb8e7a67499a11282014184586bda8df99cc93','1292','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('hyght dumbbell fly','5132c53e1e6f1c74c93a006414d2eb033429d9f886b9538a20ff85ef201f7fc5','0308','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('push-up close-grip off dumbbell','1c45c9191887e9b27a6bc66b68557774497c9421a6bb96f6d3b0313b73c61afa','0660','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('Push-up','a2ec6c1ae927ff16c9697c481e1b96ddbd0da0cfd66d1dcee54cf7540423d542','pushup',10,'external-body-weight')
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
  ('Push-up','deep push up','Die Anleitung nennt den normalen Bodenliegestütz mit etwas mehr als schulterbreitem Handabstand. Kein Defizit und keine erhöhte Auflage beschrieben.'),
  ('dumbbell straight arm pullover','dumbbell around pullover','Beide Anleitungen beschreiben den Überzug auf der Flachbank mit einer Hantel in beiden Händen und langem Arm.'),
  ('dumbbell straight arm pullover','dumbbell around pullover - intensive variation','Der Zusatz zur Intensität verändert weder den Griff noch den Bewegungsweg des langarmigen Überzugs.'),
  ('dumbbell neutral grip bench press','dumbbell lying hammer press','Hammergriff und Neutralgriff beschreiben dieselbe Stellung der Handflächen beim beidarmigen Drücken auf der Flachbank.')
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
  ('heel','1292','gentle style dumbbell one leg fly on exercise ball','6ea3c88a66ef5f7f4d8abb9496bb8e7a67499a11282014184586bda8df99cc93',12,'main','skill','balance-agility','balance,coordination','balance,brace','core,shoulders,upper-back,hip-flexors','unilateral','multiplanar',1,'external-stability-ball,wall','low','medium','low'),
  ('high','1290','dumbbell one arm press on exercise ball','257900c702aef3a0290c2b06d2567bf7d836bfaa302c7d6b4c78949c739caf8e',12,'main','skill','balance-agility','balance,coordination','push,balance','shoulders,triceps,core','unilateral','sagittal',1,'external-stability-ball,soft-play-ball,wall','low','medium','low'),
  ('higharc','1291','dumbbell one arm pullover on exercise ball','0ea45b76e09ec674b6c4c07bf25c4364858824a34d3b8aed1c578bf737ce1279',12,'main','skill','balance-agility','balance,coordination','mobility,balance','shoulders,lats,core','unilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('towel','1295','dumbbell pullover on exercise ball','052ef77b0bb5a63878c2410affae536a2cd3f2521664422d885ecb928ce3ca85',12,'main','skill','balance-agility','balance,coordination','mobility,balance','shoulders,lats,core','bilateral','sagittal',1,'external-stability-ball,wall,hand-towel','low','medium','low'),
  ('seat','0290','dumbbell bench seated press','650a45e8be2533fdf5021d04b504cc38350ebdaeab693a4d834e312605fb68b7',14,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'box,wall,soft-play-ball','low','medium','low'),
  ('slant','1618','dumbbell incline hammer press on exercise ball','263bcc84be8cb2bdf06e880f4cc4e7b83fbdbefc2fea4efa97113d1120a89926',16,'main','skill','balance-agility','balance,coordination','push,balance','chest,shoulders,triceps,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('slantone','qlZUaZ8','dumbbell incline one arm press on exercise ball with extended','35a83525e93dc485212b4d68a11a969e3db0af079408c62035cde4efb26b65d6',16,'main','skill','balance-agility','balance,coordination','push,brace,balance','chest,triceps,shoulders,core','unilateral','sagittal',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('over','1284','dumbbell lying pullover on exercise ball','c3a26b19547dd40cbf88018bef5ffcd3b7bbc153d814f38953393d149effaf9f',16,'main','skill','balance-agility','balance,coordination','mobility,brace,balance','lats,chest,shoulders,core','bilateral','sagittal',1,'external-stability-ball,wall,hand-towel','low','medium','low'),
  ('open','1286','dumbbell one arm chest fly on exercise ball','d89a82dd97cb5a98481e4aff92c14b0e932265a29a1b61a0600d2bc0a014fc32',16,'main','skill','balance-agility','balance,coordination','push,brace,balance','chest,shoulders,core','unilateral','transverse',1,'external-stability-ball,wall','low','medium','low'),
  ('ball','1283','dumbbell press on exercise ball','33713d989bf7abd37150b3cf6d00a112aa8cf1084c30f61aef640dd02e0cae0d',16,'main','skill','balance-agility','balance,coordination','push,balance','chest,shoulders,triceps,core','bilateral','sagittal',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('bridge','1294','dumbbell pullover hip extension on exercise ball','f3019435f54abd15bd093eb23fb5ac9c6f45795e8db3c4cadddba6115bd2755e',18,'main','strength','core','strength_endurance,strength','hinge,brace,balance','glutes,core,hamstrings,lats,shoulders','bilateral','sagittal',1,'external-stability-ball,wall','low','high','low'),
  ('bent','0375','dumbbell pullover','1a7750e2385ddafba59fcfed93a5eb5aea1dd251bebc775c8dd00454714934ef',14,'main','strength','strength','strength','pull,brace','lats,chest,shoulders,core','bilateral','sagittal',1,'mat,soft-play-ball','low','medium','low'),
  ('long','0433','dumbbell straight arm pullover','a059f48361e107d6bc665586541dd5ffb011e711e8443e66900b9f00dd53499c',16,'main','strength','strength','strength','pull,brace','lats,chest,shoulders,core','bilateral','sagittal',1,'flat-bench,soft-play-ball','low','medium','low'),
  ('seated','1622','dumbbell one arm reverse grip press','c2c0b612b8e3b79b02af0d61c4574cfe00d238dfff3cdd19679c72ce5c2e94b5',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','unilateral','sagittal',1,'box,external-dumbbell','low','medium','low'),
  ('close','1731','dumbbell close grip press','b6009ea70dd49411a9fdb5b3e79a67bcbbe533ed05599313e2906287e6b8fb4f',16,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'mat,external-dumbbell','low','medium','low'),
  ('one','0343','dumbbell lying one arm press','2f42aef54ede1201ba2a4838790c197de2daee3645b0289d1b1eea7a230870be',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'mat,external-dumbbell','low','medium','low'),
  ('hammer','0352','dumbbell neutral grip bench press','015684212ef582a0e0fb5c5e6e71c0311673a4e592b503a1f159a8243e8c1e3c',16,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'flat-bench,external-dumbbell','low','medium','low'),
  ('standard','0289','dumbbell reverse bench press','8a9ebf904a0e4c6174f07d8860aa4f07642f1d118b293f077175603f94a8bf8d',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'flat-bench,external-dumbbell','low','high','low'),
  ('twist','1743','dumbbell twisting bench press','733465b440d2b8c0262afd64d2348f7cf8002eb749dfb0dc0d73b83f6040a209',18,'main','strength','strength','strength','push,rotate','chest,triceps,shoulders','bilateral','multiplanar',1,'flat-bench,external-dumbbell','low','high','low'),
  ('singlefly','1285','dumbbell one arm bench fly','312315b312f897ea286dfca2e421eef741b849ec5e53a2caba683bd4fc0fed9e',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','unilateral','transverse',1,'flat-bench,external-dumbbell','low','high','low'),
  ('fly','0308','hyght dumbbell fly','5132c53e1e6f1c74c93a006414d2eb033429d9f886b9538a20ff85ef201f7fc5',18,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'flat-bench,external-dumbbell','low','high','low'),
  ('handle','0660','push-up close-grip off dumbbell','1c45c9191887e9b27a6bc66b68557774497c9421a6bb96f6d3b0313b73c61afa',18,'main','strength','strength','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'external-dumbbell','low','high','low')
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
  ('heel','de','Armöffnung im Ballsitz mit Fersenkontakt','Im Sitzen die Balance beim Öffnen der Arme halten','Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen. Ein Fuß steht fest, die andere Ferse liegt weiter vorn auf. Beide Hände vor die Brust führen.','Mit langem Rücken leicht vorbeugen und die Arme ohne Gewichte seitlich öffnen.','Die Hände wieder nach vorn führen, aufrichten und die Fußstellung wechseln.','Beide Füße behalten Bodenkontakt','Erst nach stabilem Ballsitz unter direkter Aufsicht üben und bei rollendem Ball stoppen','Beide Füße flach aufstellen','Die geöffnete Position kurz halten'),
  ('heel','en','Seated ball arm opening with heel contact','Maintain seated balance while opening the arms','Sit on a stability ball secured against a wall by the coach. Plant one foot and rest the other heel further forward. Reach both hands in front of the chest.','Lean forward slightly with a long back and open the arms sideways without weights.','Bring the hands forward, sit tall and switch the foot position.','Keep both feet in contact with the ground','Require direct supervision and a stable ball seat first and stop if the ball rolls','Plant both feet flat','Pause briefly with arms open'),
  ('high','de','Einarmiges Softballdrücken im Ballsitz','Beim einarmigen Hochdrücken aufrecht sitzen bleiben','Auf einem an der Wand gesicherten Gymnastikball sitzen. Beide Füße breit aufstellen und einen kleinen Softball in einer Hand an der Schulter halten.','Den Softball mit einer Hand gerade über die Schulter führen und den Oberkörper mittig lassen.','Die Hand zur Schulter senken und nach dem Durchgang den Arm wechseln.','Beide Füße gleichmäßig belasten','Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Seitneigung stoppen','Mit leerer Hand nach oben greifen','Den Rückweg verlangsamen'),
  ('high','en','Single-arm soft ball press on a stability ball','Stay upright during a one-arm overhead reach','Sit on a stability ball secured against a wall. Plant the feet wide and hold a small soft ball in one hand at the shoulder.','Press the small ball straight above the shoulder with one hand and keep the trunk centred.','Lower to the shoulder and switch hands after the set.','Press evenly through both feet','Require direct supervision and a stable ball seat first and stop if leaning sideways','Reach up with an empty hand','Slow the return'),
  ('higharc','de','Einarmiger Überzug im Ballsitz ohne Last','Die Schulter im langen Bogen bewegen und das Becken ruhig halten','Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße fest aufstellen. Einen Arm nach vorn strecken und die freie Hand am Oberschenkel ablegen.','Die leere Hand in einem Bogen bis höchstens neben das Ohr heben, ohne den Rücken zu überstrecken.','Den Arm nach vorn zurückführen und die Seite wechseln.','Den Ellenbogen leicht gebeugt lassen','Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Hohlkreuz stoppen','Nur bis auf Augenhöhe heben','Die Hand gleichmäßig langsamer zurückführen'),
  ('higharc','en','Unloaded single-arm pullover arc on a stability ball','Move the shoulder in a long arc while keeping the pelvis still','Sit on a stability ball secured against a wall and plant both feet. Reach one arm forward and rest the free hand on the thigh.','Sweep the empty hand up no further than beside the ear without arching the back.','Return the arm forward and change sides.','Keep a slight bend in the elbow','Require direct supervision and a stable seat first and stop if the back arches','Raise only to eye level','Slow the return evenly'),
  ('towel','de','Handtuchbogen im Ballsitz','Beide Schultern im aufrechten Ballsitz gemeinsam mobilisieren','Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen. Die Füße breit aufstellen und ein Handtuch mit beiden Händen vor der Brust nach vorn strecken.','Das Tuch mit langen Armen in einem Bogen bis bequem über den Kopf führen.','Das Handtuch im selben Bogen zurück vor die Brust bringen.','Den Nacken lang lassen und frei atmen','Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Rücklage stoppen','Nur bis Augenhöhe heben','Den Rückweg langsamer führen'),
  ('towel','en','Seated towel arc on a stability ball','Mobilise both shoulders together while sitting tall','Sit tall on a stability ball secured against a wall. Plant the feet wide and hold a towel out in front of the chest with both hands.','Sweep the towel up on long arms to a comfortable overhead position.','Return the towel to chest level along the same arc.','Keep a long neck and breathe freely','Require direct supervision and a steady ball seat first and stop if leaning back','Raise only to eye level','Bring the towel back more slowly'),
  ('seat','de','Schräges Softballdrücken im Sitz an der Wand','Den Brustdruck schräg nach vorn mit leichter Rückenstütze führen','Auf einem festen Kasten sitzen, den oberen Rücken leicht an die Wand lehnen und die Füße aufstellen. Einen Softball zwischen den Händen vor der Brust halten.','Beide Hände sanft zusammendrücken und den Ball schräg nach vorn oben bis auf Augenhöhe führen.','Die Ellenbogen beugen und den Ball wieder vor die Brust holen.','Die Schultern bleiben tief','Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Verrutschen stoppen','Den Ball nur ein Stück vorschieben','Den leichten Druck beim Zurückholen halten'),
  ('seat','en','Seated diagonal soft ball press against a wall','Press diagonally forward with light back support','Sit on a firm box with the upper back resting lightly against a wall and feet planted. Hold a soft ball between the hands at the chest.','Squeeze gently and press the ball diagonally forward and up to eye height.','Bend the elbows and bring the ball back to the chest.','Keep the shoulders low','Require direct supervision and a stable seat first and stop if sliding','Move the ball forward only a short way','Keep gentle pressure on the return'),
  ('slant','de','Schrägdrücken im Neutralgriff am Gymnastikball ohne Last','Bei schräg gestütztem Rücken beide Arme parallel strecken','Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Füße fest aufstellen und die leeren Hände mit Handflächen zueinander neben die Brust nehmen.','Beide Hände parallel schräg nach vorn oben führen, ohne die Beine zu strecken.','Die Hände zur Brust holen und mit Hilfe der Aufsicht vom Ball lösen.','Den Kopf in Verlängerung der Wirbelsäule halten','Nur unter direkter Aufsicht nach stabilem Anlehnen und bei rollendem Ball sofort stoppen','Weniger weit anlehnen','Die Streckung kurz halten'),
  ('slant','en','Unloaded neutral-grip incline press against a stability ball','Extend both arms in parallel with the upper back supported at an angle','Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet and hold empty hands beside the chest with palms facing each other.','Reach both hands diagonally forward and up in parallel without straightening the legs.','Return the hands to the chest and step away with the coach assisting.','Keep the head in line with the spine','Require direct supervision and a stable supported lean first and stop immediately if the ball rolls','Reduce the lean','Hold the reach briefly'),
  ('slantone','de','Einarmiges Schrägdrücken mit Softball am Gymnastikball','Eine Hand schräg nach vorn führen und die Drehung des Rumpfs verhindern','Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Beide Füße fest aufstellen und einen kleinen Softball neben einer Schulter halten.','Den Softball einarmig schräg nach vorn oben führen und das Becken mittig halten.','Die Hand zur Schulter zurückführen, mit Hilfe aufrichten und danach die Seite wechseln.','Der Brustkorb zeigt gerade nach vorn','Erst nach beidarmiger Probe ohne Last unter direkter Aufsicht üben und bei Drehung stoppen','Die leere Hand vorschieben','Die Hand langsamer zurückführen'),
  ('slantone','en','Single-arm diagonal soft ball press against a stability ball','Reach one hand diagonally forward while resisting trunk rotation','Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet firmly and hold a small soft ball beside one shoulder.','Press the small ball diagonally forward and up with one hand while keeping the pelvis centred.','Return to the shoulder, stand with assistance and then change sides.','Keep the chest facing forward','Require direct supervision and a two-arm unloaded rehearsal first and stop if the trunk turns','Reach with an empty hand','Slow the return'),
  ('over','de','Handtuchüberzug in Rückenlage am Gymnastikball','Die Schultern im Überzug bewegen und die Hüfte ruhig halten','Auf einem an der Wand gesicherten Gymnastikball mit Hilfe Kopf und oberen Rücken ablegen, Füße fest aufstellen und Hüfte stabil halten. Ein Handtuch mit beiden Händen über die Brust strecken.','Das Tuch mit leicht gebeugten Armen in einem kurzen Bogen Richtung Stirn führen.','Das Tuch über die Brust zurückführen und mit Hilfe wieder aufsetzen.','Kopf und Schultern bleiben unterstützt','Erst nach sicherem Halten der Rückenlage unter direkter Aufsicht üben und bei sinkender Hüfte stoppen','Mit leeren Händen einen kleinen Bogen führen','Den Rückweg langsamer führen'),
  ('over','en','Supine towel pullover on a stability ball','Move the shoulders through a pullover while holding the hips steady','With assistance rest the head and upper back on a stability ball secured against a wall, plant both feet and steady the hips. Reach a towel above the chest in both hands.','With slightly bent arms sweep the towel a short way towards the forehead.','Return the towel above the chest and sit up with assistance.','Keep the head and shoulders supported','Require direct supervision and a stable supine hold first and stop if the hips drop','Make a small arc with empty hands','Slow the return'),
  ('open','de','Einarmiges Brustöffnen am Gymnastikball ohne Last','Die Brust einseitig öffnen und den Rumpf gegen Drehen sichern','Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen und eine leere Hand über die Brust strecken. Die andere liegt am Bauch.','Den langen Arm seitlich nur ein kleines Stück öffnen, ohne dass sich das Becken dreht.','Den Arm über die Brust zurückführen und nach einer Pause die Seite wechseln.','Die Hüften bleiben auf gleicher Höhe','Erst nach stabiler Rückenlage unter direkter Aufsicht üben und bei rollendem Ball sofort stoppen','Den Ellenbogen stärker beugen','Die Rückkehr verlangsamen'),
  ('open','en','Unloaded single-arm chest fly on a stability ball','Open one side of the chest while resisting trunk rotation','With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide and reach one empty hand over the chest. Rest the other on the abdomen.','Open the long arm a short way out to the side without turning the pelvis.','Return the hand above the chest and change sides after a rest.','Keep the hips level','Require direct supervision and a stable supine position first and stop immediately if the ball rolls','Bend the elbow further','Slow the return'),
  ('ball','de','Beidarmiges Softballdrücken in Rückenlage am Gymnastikball','Den Ball über der Brust führen und die Hüfte stabil halten','Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Füße fest aufstellen und einen Softball mit beiden Händen vor der Brust halten.','Die Arme senkrecht strecken und den kleinen Ball über der Brust halten.','Den Softball zur Brust senken und mit Hilfe wieder aufsetzen.','Die Knie bleiben über den Füßen','Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei sinkender Hüfte abbrechen','Die Hände ohne Softball heben','Den Ball oben kurz stabilisieren'),
  ('ball','en','Two-hand soft ball chest press on a stability ball','Guide a ball above the chest while keeping the hips steady','With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet and hold a soft ball at the chest with both hands.','Extend the arms vertically and steady the small ball above the chest.','Lower the soft ball to the chest and sit up with assistance.','Keep the knees above the feet','Require direct supervision and a steady supine hold first and stop if the hips drop','Raise the hands without the small ball','Pause briefly at the top'),
  ('bridge','de','Kurzer Überzug und Hüftheben am Gymnastikball','Armbewegung und Hüftstreckung nacheinander kontrollieren','Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen, die Hüfte leicht absenken und die leeren Hände über der Brust zusammenführen.','Beide Hände in einem kleinen Bogen Richtung Stirn und wieder über die Brust führen.','Erst jetzt die Hüfte bis zur Linie von Schultern und Knien anheben und wieder leicht senken. Mit Hilfe aufsetzen.','Den Rücken beim Anheben lang halten','Nur für Erwachsene mit sicherer Brücke am Ball unter direkter Aufsicht und bei wegrutschenden Füßen sofort stoppen','Die Hüfte ohne Armbewegung heben','Die Hüfte vor dem Absenken kurz halten'),
  ('bridge','en','Short pullover and hip lift on a stability ball','Control the arm arc and hip extension in sequence','With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide, lower the hips slightly and join empty hands over the chest.','Sweep both hands a short way towards the forehead and back over the chest.','Only then raise the hips into line with shoulders and knees and lower slightly again. Sit up with assistance.','Keep the back long as the hips rise','Only for adults with a stable ball bridge under direct supervision and stop immediately if the feet slip','Lift the hips without the arm action','Pause briefly before lowering the hips'),
  ('bent','de','Kurzer Überzug mit Softball auf der Matte','Mit gebeugten Armen die Rückführung aus dem Überzug üben','Auf der Matte in Rückenlage die Füße aufstellen und einen Softball mit beiden Händen über der Brust halten. Die Ellenbogen deutlich beugen.','Den Ball bei gleichbleibendem Ellenbogenwinkel ein Stück in Richtung Scheitel führen.','Den Ball im selben Bogen über die Brust zurückholen.','Die unteren Rippen bleiben ruhig','Erst nach sicherer Rückenlage unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren','Die Hände ohne Ball bewegen','Den Rückweg verlangsamen'),
  ('bent','en','Short bent-arm soft ball pullover on a mat','Practise the return from a pullover with bent arms','Lie on the back on a mat with feet planted and hold a soft ball in both hands above the chest. Keep a clear bend in the elbows.','Guide the ball a short distance towards the crown of the head without changing the elbow angle.','Draw the ball back along the same arc to above the chest.','Keep the lower ribs still','Require direct supervision and a stable supine position first and turn back before the back arches','Move the hands without a ball','Slow the return'),
  ('long','de','Langarmiger Softballüberzug auf der Flachbank','Den längeren Hebel bei kontrollierter Schulterbewegung führen','Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen und die Füße fest aufstellen. Einen Softball mit beiden Händen an langen Armen über der Brust halten.','Den Ball in einem Bogen Richtung Kopf führen, höchstens bis die Arme neben den Ohren sind.','Den Ball über die Brust zurückführen und vor dem Aufsetzen abgeben.','Die Ellenbogen bleiben leicht gebeugt','Erst nach stabilem kurzem Überzug unter direkter Aufsicht üben und bei Rückenspannung stoppen','Die Ellenbogen stärker beugen','Den Bogen langsamer zurückführen'),
  ('long','en','Long-arm soft ball pullover on a flat bench','Control shoulder movement with a longer lever','Lie face up on a stable flat bench with head and back supported and feet planted. Hold a soft ball with both hands on long arms above the chest.','Sweep the ball towards the head no further than the arms reaching beside the ears.','Return the ball above the chest and hand it off before sitting up.','Keep the elbows slightly bent','Require direct supervision and a steady short pullover first and stop if the back tenses','Bend the elbows further','Slow the return arc'),
  ('seated','de','Einarmiges Schulterdrücken im Sitz mit Handfläche zum Körper','Eine Hantel vor der Schulter mit engem Ellenbogen führen','Auf einem festen Kasten aufrecht sitzen und beide Füße aufstellen. Eine leichte Kurzhantel vor einer Schulter halten, Handfläche zum Gesicht und Ellenbogen vorn.','Die Hantel mit geradem Handgelenk bequem über die Schulter drücken. Die Handfläche bleibt zum Körper gerichtet.','Kontrolliert zur Schulter zurückführen, abgeben und die Seite wechseln.','Den Oberkörper aufrecht halten','Erst nach sicherem Drücken ohne Gewicht unter direkter Aufsicht üben und bei erzwungenem Griff stoppen','Mit leerer Hand nach oben greifen','Den Rückweg langsamer führen'),
  ('seated','en','Seated single-arm palm-inward front press','Guide one weight in front of the shoulder with the elbow tucked in','Sit tall on a solid box and plant both feet. Hold a light dumbbell in front of one shoulder with palm towards the face and elbow forward.','Press comfortably above the shoulder with a straight wrist. Keep the palm facing the body.','Lower under control to the shoulder, hand off the weight and switch sides.','Stay upright','Require direct supervision and a steady unloaded press first and stop if the grip feels forced','Reach overhead with an empty hand','Slow the return'),
  ('close','de','Enges Kurzhanteldrücken am Boden','Den Trizeps beim Drücken mit körpernahen Ellenbogen einsetzen','Auf einer Matte in Rückenlage die Füße aufstellen und zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen. Die Handflächen zeigen zu den Füßen, die Hände stehen knapp schulterbreit.','Beide Ellenbogen dicht am Rumpf beugen, bis die Oberarme sanft die Matte berühren.','Die Hanteln gerade über die Brust drücken und nach dem Satz abgeben.','Die Handgelenke bleiben über den Ellenbogen','Erst nach sicherer Probe ohne Last unter direkter Aufsicht mit Hilfestellung üben und bei Kippen der Hanteln abbrechen','Mit leeren Händen drücken','Die Oberarme auf der Matte kurz ruhig halten'),
  ('close','en','Close-grip dumbbell floor press','Use the triceps to press with elbows near the ribs','Lie face up on a mat with feet planted and receive two light dumbbells above the chest with assistance. Point palms towards the feet and space hands just inside shoulder width.','Bend both elbows close to the ribs until the upper arms touch the mat gently.','Press straight up above the chest and hand off the weights after the set.','Keep wrists over elbows','Require direct spotting and a sound unloaded rehearsal first and stop if the weights tilt','Press with empty hands','Rest the upper arms briefly on the mat'),
  ('one','de','Einarmiges Brustdrücken am Boden','Beim einseitigen Drücken die Drehung des Rumpfs verhindern','Auf der Matte in Rückenlage beide Füße breit aufstellen. Eine leichte Kurzhantel neben der Brust übernehmen, Handfläche zu den Füßen und Oberarm auf der Matte.','Die Hantel über die Schulter drücken, während beide Schulterblätter aufliegen.','Den Oberarm sanft auf der Matte ablegen und die Hantel vor dem Wechsel abgeben.','Das Becken bleibt ruhig','Unter direkter Aufsicht mit Hilfestellung erst nach stabilem beidarmigem Drücken üben und bei Drehung stoppen','Mit leerer Hand drücken','Vor dem Absenken kurz stabilisieren'),
  ('one','en','Single-arm dumbbell floor press','Resist trunk rotation during a one-sided press','Lie face up on a mat with feet planted wide. Receive a light dumbbell beside the chest with palm facing the feet and upper arm on the mat.','Press the weight above the shoulder while keeping both shoulder blades down.','Rest the upper arm gently on the mat and hand off the weight before switching.','Keep the pelvis still','Require direct spotting and a steady two-arm press first and stop if the trunk turns','Press with an empty hand','Steady the weight briefly before lowering'),
  ('hammer','de','Bankdrücken mit Kurzhanteln im Neutralgriff','Die Brust mit paralleler Handstellung kräftigen','Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen, beide Füße aufstellen und mit Hilfe zwei leichte Kurzhanteln über der Brust übernehmen. Die Handflächen zeigen zueinander.','Die Ellenbogen dicht am Körper beugen und die Hanteln bis höchstens auf Brusthöhe senken.','Die Hanteln parallel hochdrücken und nach dem Satz abgeben.','Die Unterarme bleiben senkrecht','Erst nach sicherem Bodendrücken unter direkter Aufsicht mit Hilfestellung üben und bei Schulterdruck stoppen','Den Weg ohne Gewicht üben','Die Abwärtsbewegung verlangsamen'),
  ('hammer','en','Neutral-grip dumbbell bench press','Strengthen the chest with parallel grips','Lie face up on a stable flat bench with head and back supported, feet planted and two light dumbbells handed over above the chest. Face the palms towards each other.','Bend the elbows close to the body and lower the weights no further than chest height.','Press the weights up in parallel and hand them off after the set.','Keep the forearms vertical','Require direct spotting and a secure floor press first and stop for shoulder pressure','Rehearse without weights','Slow the lowering phase'),
  ('standard','de','Bankdrücken mit Kurzhanteln im Obergriff','Beide Hanteln mit den Handflächen zu den Füßen führen','In Rückenlage auf einer stabilen Flachbank Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.','Die Hanteln neben die Brust senken und die Oberarme schräg zum Rumpf halten, höchstens bis auf Rumpfhöhe.','Beide Hanteln gleichmäßig hochdrücken und nach dem Satz abgeben.','Die Unterarme bleiben unter den Gewichten','Nur für Erwachsene mit sicherem Bankdrücken unter direkter Aufsicht mit Hilfestellung und bei Schulterschmerz stoppen','Ohne Gewichte drücken','Langsamer absenken'),
  ('standard','en','Overhand dumbbell bench press','Guide both weights with palms towards the feet','Lie face up on a stable flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms facing the feet.','Lower beside the chest with the upper arms at an angle to the trunk and no lower than torso level.','Press both weights up evenly and hand them off after the set.','Keep the forearms beneath the weights','Only for adults with a secure bench press and direct spotting and stop for shoulder pain','Press without weights','Slow the descent'),
  ('twist','de','Kurzhantelbankdrücken mit Griffwechsel','Das Drücken mit einer kleinen Unterarmdrehung verbinden','Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.','Die Hanteln neben die Brust senken und die Unterarme bis zum Neutralgriff drehen. Die Oberarme bleiben mindestens auf Rumpfhöhe.','Beim Hochdrücken die Handflächen zurück zu den Füßen drehen und nach dem Satz beide Hanteln abgeben.','Die Handgelenke bleiben gerade','Nur für Erwachsene mit sicherem Ober- und Neutralgriff unter direkter Aufsicht mit Hilfestellung und bei erzwungener Drehung stoppen','Im Neutralgriff bleiben','Die Griffdrehung langsamer ausführen'),
  ('twist','en','Rotating dumbbell bench press','Coordinate the press with a small forearm turn','Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms towards the feet.','Lower beside the chest while turning the forearms into a neutral grip. Keep upper arms at or above torso height.','Turn the palms back towards the feet as the weights rise and hand both off after the set.','Keep wrists straight','Only for adults confident with both overhand and neutral grips with direct spotting and stop if rotation feels forced','Keep a neutral grip throughout','Slow down the grip turn'),
  ('singlefly','de','Einarmiges Brustöffnen auf der Flachbank','Die Brust einseitig kräftigen und den Rumpf gegen Drehen stabilisieren','Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße breit aufstellen. Eine leichte Kurzhantel mit Hilfe über der Schulter übernehmen, die freie Hand am Bauch ablegen.','Den leicht gebeugten Arm in einem kurzen Bogen seitlich öffnen. Der Oberarm bleibt über Rumpfhöhe.','Die Hantel über die Schulter zurückführen und vor dem Seitenwechsel abgeben.','Beide Schultern bleiben auf der Bank','Nur für Erwachsene mit kontrolliertem beidarmigem Öffnen unter direkter Aufsicht mit Hilfestellung und bei Drehung abbrechen','Den Weg ohne Last üben','Den Rückweg langsam führen'),
  ('singlefly','en','Single-arm chest fly on a flat bench','Work one side of the chest while resisting trunk rotation','Lie face up on a firm flat bench with head and back supported and both feet planted wide. Receive a light dumbbell above one shoulder with assistance and rest the free hand on the abdomen.','Open the slightly bent arm sideways in a short arc. Keep the upper arm above torso level.','Guide the weight above the shoulder and hand it off before switching sides.','Keep both shoulders on the bench','Only for adults with a controlled two-arm fly and direct spotting and stop if the trunk turns','Practise without a weight','Slow the return'),
  ('fly','de','Beidarmiges Brustöffnen auf der Flachbank','Beide Arme aus einer kontrollierten Öffnung zusammenführen','Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße fest aufstellen. Zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen, Handflächen zueinander.','Die Arme mit leicht gebeugten Ellenbogen seitlich öffnen. Beide Oberarme bleiben über Rumpfhöhe.','Die Hanteln in einem Bogen über der Brust zusammenführen und nach dem Satz abgeben.','Der Ellenbogenwinkel bleibt gleich','Nur für Erwachsene mit stabiler Schulterführung unter direkter Aufsicht mit Hilfestellung und bei Schulterdruck stoppen','Beide Hände ohne Last öffnen','Die Öffnung verlangsamen'),
  ('fly','en','Two-arm chest fly on a flat bench','Bring both arms together from a controlled opening','Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with assistance and palms facing each other.','Open both arms sideways with elbows slightly bent. Keep both upper arms above torso level.','Sweep the weights together above the chest and hand them off after the set.','Keep the elbow angle steady','Only for adults with stable shoulder control and direct spotting and stop for shoulder pressure','Open both hands without weights','Slow the opening'),
  ('handle','de','Enger Liegestütz an gesicherten Sechskanthanteln','Bei neutralen Handgelenken mit engen Ellenbogen drücken','Zwei rutschfeste Sechskanthanteln schulterbreit parallel auf festem Boden gegen Rollen sichern. Die Griffe prüfen und im hohen Stütz umfassen.','Die Ellenbogen körpernah beugen und die Brust bis höchstens auf Griffhöhe senken.','Gleichmäßig in den hohen Stütz drücken und vor dem Loslassen die Knie absetzen.','Den Körper vom Kopf bis zu den Fersen in einer Linie halten','Nur für Erwachsene mit sicherem engem Liegestütz unter direkter Aufsicht und bei jeder Griffbewegung sofort abbrechen','Ohne Hanteln auf den Handflächen stützen','Den Abstieg verlangsamen'),
  ('handle','en','Narrow push-up on secured hex dumbbells','Press with neutral wrists and tucked elbows','Secure two non-slip hex dumbbells parallel at shoulder width on firm ground against rolling. Check the handles and grasp them in a high plank.','Bend the elbows close to the ribs and lower the chest no further than handle height.','Press evenly back to the high plank and lower the knees before releasing the handles.','Hold a line from head to heels','Only for adults with a steady narrow push-up under direct supervision and stop immediately if either handle moves','Use palms on the ground without weights','Slow the descent')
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
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('close','hammer','standard','twist','fly','handle') THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('close','hammer','standard','twist','fly','handle') THEN 2
    ELSE 1 END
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
  ('named/larch/heel-v1.png','a71717e5ffe0741272650b195837bf8e6959a0b638db0f2d7466bf6990132bd8',2149,732,'gentle style dumbbell one leg fly on exercise ball','1292','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 723dd325-0538-4e73-98b7-506ee9d3290f

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Armöffnung im Ballsitz mit Fersenkontakt
Summary: Im Sitzen die Balance beim Öffnen der Arme halten
Purpose: Im Sitzen die Balance beim Öffnen der Arme halten
Setup: Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen. Ein Fuß steht fest, die andere Ferse liegt weiter vorn auf. Beide Hände vor die Brust führen.
Starting position: Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen. Ein Fuß steht fest, die andere Ferse liegt weiter vorn auf. Beide Hände vor die Brust führen.
Ordered execution: 1. Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen. Ein Fuß steht fest, die andere Ferse liegt weiter vorn auf. Beide Hände vor die Brust führen.
2. Mit langem Rücken leicht vorbeugen und die Arme ohne Gewichte seitlich öffnen.
3. Die Hände wieder nach vorn führen, aufrichten und die Fußstellung wechseln.
Finish and reset: Die Hände wieder nach vorn führen, aufrichten und die Fußstellung wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße behalten Bodenkontakt; Erst nach stabilem Ballsitz unter direkter Aufsicht üben und bei rollendem Ball stoppen
Quality criteria: Beide Füße behalten Bodenkontakt. Erst nach stabilem Ballsitz unter direkter Aufsicht üben und bei rollendem Ball stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße behalten Bodenkontakt. Beide Füße flach aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Ballsitz unter direkter Aufsicht üben und bei rollendem Ball stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Ballsitz unter direkter Aufsicht üben und bei rollendem Ball stoppen.
Fallback: Beide Füße flach aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated ball arm opening with heel contact
Summary: Maintain seated balance while opening the arms
Purpose: Maintain seated balance while opening the arms
Setup: Sit on a stability ball secured against a wall by the coach. Plant one foot and rest the other heel further forward. Reach both hands in front of the chest.
Starting position: Sit on a stability ball secured against a wall by the coach. Plant one foot and rest the other heel further forward. Reach both hands in front of the chest.
Ordered execution: 1. Sit on a stability ball secured against a wall by the coach. Plant one foot and rest the other heel further forward. Reach both hands in front of the chest.
2. Lean forward slightly with a long back and open the arms sideways without weights.
3. Bring the hands forward, sit tall and switch the foot position.
Finish and reset: Bring the hands forward, sit tall and switch the foot position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet in contact with the ground; Require direct supervision and a stable ball seat first and stop if the ball rolls
Quality criteria: Keep both feet in contact with the ground. Require direct supervision and a stable ball seat first and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep both feet in contact with the ground. Plant both feet flat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable ball seat first and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision and a stable ball seat first and stop if the ball rolls.
Fallback: Plant both feet flat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upright on large stability ball against wall, one heel extended on ground throughout. Empty arms reach forward, open out, return.'),
  ('named/larch/high-v1.png','8eafe51ec0fd1272a7fe6ccd4ba972938ec8b2797d601cb0587ad10f3dc2274a',2172,724,'dumbbell one arm press on exercise ball','1290','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 60a33f71-bb21-4ee7-8ff9-34e8366c6ce6

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Einarmiges Softballdrücken im Ballsitz
Summary: Beim einarmigen Hochdrücken aufrecht sitzen bleiben
Purpose: Beim einarmigen Hochdrücken aufrecht sitzen bleiben
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen. Beide Füße breit aufstellen und einen kleinen Softball in einer Hand an der Schulter halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen. Beide Füße breit aufstellen und einen kleinen Softball in einer Hand an der Schulter halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen. Beide Füße breit aufstellen und einen kleinen Softball in einer Hand an der Schulter halten.
2. Den Softball mit einer Hand gerade über die Schulter führen und den Oberkörper mittig lassen.
3. Die Hand zur Schulter senken und nach dem Durchgang den Arm wechseln.
Finish and reset: Die Hand zur Schulter senken und nach dem Durchgang den Arm wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße gleichmäßig belasten; Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Seitneigung stoppen
Quality criteria: Beide Füße gleichmäßig belasten. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Seitneigung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße gleichmäßig belasten. Mit leerer Hand nach oben greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Seitneigung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Seitneigung stoppen.
Fallback: Mit leerer Hand nach oben greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm soft ball press on a stability ball
Summary: Stay upright during a one-arm overhead reach
Purpose: Stay upright during a one-arm overhead reach
Setup: Sit on a stability ball secured against a wall. Plant the feet wide and hold a small soft ball in one hand at the shoulder.
Starting position: Sit on a stability ball secured against a wall. Plant the feet wide and hold a small soft ball in one hand at the shoulder.
Ordered execution: 1. Sit on a stability ball secured against a wall. Plant the feet wide and hold a small soft ball in one hand at the shoulder.
2. Press the small ball straight above the shoulder with one hand and keep the trunk centred.
3. Lower to the shoulder and switch hands after the set.
Finish and reset: Lower to the shoulder and switch hands after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press evenly through both feet; Require direct supervision and a stable ball seat first and stop if leaning sideways
Quality criteria: Press evenly through both feet. Require direct supervision and a stable ball seat first and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Press evenly through both feet. Reach up with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable ball seat first and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a stable ball seat first and stop if leaning sideways.
Fallback: Reach up with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright on large ball at wall throughout. One small red soft ball in right hand by shoulder, overhead, back to shoulder.'),
  ('named/larch/higharc-v1.png','d8fa9b25ab92c5293c88c9e204364a29e331fb8edf507725b9e4bd2984f85487',2172,724,'dumbbell one arm pullover on exercise ball','1291','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e5c77b69-633d-438d-a782-151e6bf99b08

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Balancieren / Balance, Mobilisieren / Mobility

German exercise reference
Name: Einarmiger Überzug im Ballsitz ohne Last
Summary: Die Schulter im langen Bogen bewegen und das Becken ruhig halten
Purpose: Die Schulter im langen Bogen bewegen und das Becken ruhig halten
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße fest aufstellen. Einen Arm nach vorn strecken und die freie Hand am Oberschenkel ablegen.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße fest aufstellen. Einen Arm nach vorn strecken und die freie Hand am Oberschenkel ablegen.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße fest aufstellen. Einen Arm nach vorn strecken und die freie Hand am Oberschenkel ablegen.
2. Die leere Hand in einem Bogen bis höchstens neben das Ohr heben, ohne den Rücken zu überstrecken.
3. Den Arm nach vorn zurückführen und die Seite wechseln.
Finish and reset: Den Arm nach vorn zurückführen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Ellenbogen leicht gebeugt lassen; Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Hohlkreuz stoppen
Quality criteria: Den Ellenbogen leicht gebeugt lassen. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Ellenbogen leicht gebeugt lassen. Nur bis auf Augenhöhe heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Hohlkreuz stoppen.
Fallback: Nur bis auf Augenhöhe heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded single-arm pullover arc on a stability ball
Summary: Move the shoulder in a long arc while keeping the pelvis still
Purpose: Move the shoulder in a long arc while keeping the pelvis still
Setup: Sit on a stability ball secured against a wall and plant both feet. Reach one arm forward and rest the free hand on the thigh.
Starting position: Sit on a stability ball secured against a wall and plant both feet. Reach one arm forward and rest the free hand on the thigh.
Ordered execution: 1. Sit on a stability ball secured against a wall and plant both feet. Reach one arm forward and rest the free hand on the thigh.
2. Sweep the empty hand up no further than beside the ear without arching the back.
3. Return the arm forward and change sides.
Finish and reset: Return the arm forward and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a slight bend in the elbow; Require direct supervision and a stable seat first and stop if the back arches
Quality criteria: Keep a slight bend in the elbow. Require direct supervision and a stable seat first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep a slight bend in the elbow. Raise only to eye level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable seat first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable seat first and stop if the back arches.
Fallback: Raise only to eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated tall on large ball against wall. Right empty hand forward, overhead, forward. Left hand rests on thigh.'),
  ('named/larch/towel-v1.png','c1b98bbe6114fe95d6b3fa57f2d6e6b7e1196f96cf4027f01c44194bf29e2920',2149,732,'dumbbell pullover on exercise ball','1295','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 97cd1fd0-5995-46bc-991c-b1a9c811ed22

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Handtuch / Hand towel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Balancieren / Balance, Mobilisieren / Mobility

German exercise reference
Name: Handtuchbogen im Ballsitz
Summary: Beide Schultern im aufrechten Ballsitz gemeinsam mobilisieren
Purpose: Beide Schultern im aufrechten Ballsitz gemeinsam mobilisieren
Setup: Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen. Die Füße breit aufstellen und ein Handtuch mit beiden Händen vor der Brust nach vorn strecken.
Starting position: Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen. Die Füße breit aufstellen und ein Handtuch mit beiden Händen vor der Brust nach vorn strecken.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen. Die Füße breit aufstellen und ein Handtuch mit beiden Händen vor der Brust nach vorn strecken.
2. Das Tuch mit langen Armen in einem Bogen bis bequem über den Kopf führen.
3. Das Handtuch im selben Bogen zurück vor die Brust bringen.
Finish and reset: Das Handtuch im selben Bogen zurück vor die Brust bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen und frei atmen; Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Rücklage stoppen
Quality criteria: Den Nacken lang lassen und frei atmen. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen und frei atmen. Nur bis Augenhöhe heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Ballsitz üben und bei Rücklage stoppen.
Fallback: Nur bis Augenhöhe heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated towel arc on a stability ball
Summary: Mobilise both shoulders together while sitting tall
Purpose: Mobilise both shoulders together while sitting tall
Setup: Sit tall on a stability ball secured against a wall. Plant the feet wide and hold a towel out in front of the chest with both hands.
Starting position: Sit tall on a stability ball secured against a wall. Plant the feet wide and hold a towel out in front of the chest with both hands.
Ordered execution: 1. Sit tall on a stability ball secured against a wall. Plant the feet wide and hold a towel out in front of the chest with both hands.
2. Sweep the towel up on long arms to a comfortable overhead position.
3. Return the towel to chest level along the same arc.
Finish and reset: Return the towel to chest level along the same arc.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long neck and breathe freely; Require direct supervision and a steady ball seat first and stop if leaning back
Quality criteria: Keep a long neck and breathe freely. Require direct supervision and a steady ball seat first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep a long neck and breathe freely. Raise only to eye level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady ball seat first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a steady ball seat first and stop if leaning back.
Fallback: Raise only to eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on large ball against wall. Both hands hold a single short towel in front, overhead, in front.'),
  ('named/larch/seat-v1.png','f15fd18d22f42945cd103c93642a8c32b6c313a3c5aab50141042b7e4e4d2ae3',2172,724,'dumbbell bench seated press','0290','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4677ca6f-e4a0-45e0-88d7-d417c77f6e41

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schräges Softballdrücken im Sitz an der Wand
Summary: Den Brustdruck schräg nach vorn mit leichter Rückenstütze führen
Purpose: Den Brustdruck schräg nach vorn mit leichter Rückenstütze führen
Setup: Auf einem festen Kasten sitzen, den oberen Rücken leicht an die Wand lehnen und die Füße aufstellen. Einen Softball zwischen den Händen vor der Brust halten.
Starting position: Auf einem festen Kasten sitzen, den oberen Rücken leicht an die Wand lehnen und die Füße aufstellen. Einen Softball zwischen den Händen vor der Brust halten.
Ordered execution: 1. Auf einem festen Kasten sitzen, den oberen Rücken leicht an die Wand lehnen und die Füße aufstellen. Einen Softball zwischen den Händen vor der Brust halten.
2. Beide Hände sanft zusammendrücken und den Ball schräg nach vorn oben bis auf Augenhöhe führen.
3. Die Ellenbogen beugen und den Ball wieder vor die Brust holen.
Finish and reset: Die Ellenbogen beugen und den Ball wieder vor die Brust holen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Verrutschen stoppen
Quality criteria: Die Schultern bleiben tief. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Verrutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Den Ball nur ein Stück vorschieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Verrutschen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Sitz üben und bei Verrutschen stoppen.
Fallback: Den Ball nur ein Stück vorschieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated diagonal soft ball press against a wall
Summary: Press diagonally forward with light back support
Purpose: Press diagonally forward with light back support
Setup: Sit on a firm box with the upper back resting lightly against a wall and feet planted. Hold a soft ball between the hands at the chest.
Starting position: Sit on a firm box with the upper back resting lightly against a wall and feet planted. Hold a soft ball between the hands at the chest.
Ordered execution: 1. Sit on a firm box with the upper back resting lightly against a wall and feet planted. Hold a soft ball between the hands at the chest.
2. Squeeze gently and press the ball diagonally forward and up to eye height.
3. Bend the elbows and bring the ball back to the chest.
Finish and reset: Bend the elbows and bring the ball back to the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders low; Require direct supervision and a stable seat first and stop if sliding
Quality criteria: Keep the shoulders low. Require direct supervision and a stable seat first and stop if sliding.
Common mistakes and corrections: Control is lost. → Keep the shoulders low. Move the ball forward only a short way.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable seat first and stop if sliding.
Prerequisites: Understand the stop signal. Require direct supervision and a stable seat first and stop if sliding.
Fallback: Move the ball forward only a short way
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box with upper back leaning against wall. Small ball held in both hands at chest, out diagonally, returns.'),
  ('named/larch/slant-v1.png','b6e84bc9417074abbc16511cdf0c9d741df087db487103bd732329e772fe9ed7',2149,732,'dumbbell incline hammer press on exercise ball','1618','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 25805f43-2b13-45f6-b680-75d209dedeb1

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Schrägdrücken im Neutralgriff am Gymnastikball ohne Last
Summary: Bei schräg gestütztem Rücken beide Arme parallel strecken
Purpose: Bei schräg gestütztem Rücken beide Arme parallel strecken
Setup: Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Füße fest aufstellen und die leeren Hände mit Handflächen zueinander neben die Brust nehmen.
Starting position: Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Füße fest aufstellen und die leeren Hände mit Handflächen zueinander neben die Brust nehmen.
Ordered execution: 1. Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Füße fest aufstellen und die leeren Hände mit Handflächen zueinander neben die Brust nehmen.
2. Beide Hände parallel schräg nach vorn oben führen, ohne die Beine zu strecken.
3. Die Hände zur Brust holen und mit Hilfe der Aufsicht vom Ball lösen.
Finish and reset: Die Hände zur Brust holen und mit Hilfe der Aufsicht vom Ball lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Verlängerung der Wirbelsäule halten; Nur unter direkter Aufsicht nach stabilem Anlehnen und bei rollendem Ball sofort stoppen
Quality criteria: Den Kopf in Verlängerung der Wirbelsäule halten. Nur unter direkter Aufsicht nach stabilem Anlehnen und bei rollendem Ball sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Verlängerung der Wirbelsäule halten. Weniger weit anlehnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Anlehnen und bei rollendem Ball sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Anlehnen und bei rollendem Ball sofort stoppen.
Fallback: Weniger weit anlehnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded neutral-grip incline press against a stability ball
Summary: Extend both arms in parallel with the upper back supported at an angle
Purpose: Extend both arms in parallel with the upper back supported at an angle
Setup: Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet and hold empty hands beside the chest with palms facing each other.
Starting position: Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet and hold empty hands beside the chest with palms facing each other.
Ordered execution: 1. Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet and hold empty hands beside the chest with palms facing each other.
2. Reach both hands diagonally forward and up in parallel without straightening the legs.
3. Return the hands to the chest and step away with the coach assisting.
Finish and reset: Return the hands to the chest and step away with the coach assisting.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the spine; Require direct supervision and a stable supported lean first and stop immediately if the ball rolls
Quality criteria: Keep the head in line with the spine. Require direct supervision and a stable supported lean first and stop immediately if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep the head in line with the spine. Reduce the lean.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable supported lean first and stop immediately if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision and a stable supported lean first and stop immediately if the ball rolls.
Fallback: Reduce the lean
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Large ball pinned between wall and upper back, knees slightly bent, feet in front on ground. Empty hands facing each other at chest, reach diagonally up forward, return.'),
  ('named/larch/slantone-v1.png','3df59d09def3556805fc4c2e34d7f612f8b5f351ae96b1ece38b9b911122b3f2',2172,724,'dumbbell incline one arm press on exercise ball with extended','qlZUaZ8','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 15babe16-c7a5-44cf-8387-93acd468a93d

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schrägdrücken mit Softball am Gymnastikball
Summary: Eine Hand schräg nach vorn führen und die Drehung des Rumpfs verhindern
Purpose: Eine Hand schräg nach vorn führen und die Drehung des Rumpfs verhindern
Setup: Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Beide Füße fest aufstellen und einen kleinen Softball neben einer Schulter halten.
Starting position: Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Beide Füße fest aufstellen und einen kleinen Softball neben einer Schulter halten.
Ordered execution: 1. Den Gymnastikball an der Wand sichern lassen und im hohen Hockstand mit dem oberen Rücken schräg anlehnen. Beide Füße fest aufstellen und einen kleinen Softball neben einer Schulter halten.
2. Den Softball einarmig schräg nach vorn oben führen und das Becken mittig halten.
3. Die Hand zur Schulter zurückführen, mit Hilfe aufrichten und danach die Seite wechseln.
Finish and reset: Die Hand zur Schulter zurückführen, mit Hilfe aufrichten und danach die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Brustkorb zeigt gerade nach vorn; Erst nach beidarmiger Probe ohne Last unter direkter Aufsicht üben und bei Drehung stoppen
Quality criteria: Der Brustkorb zeigt gerade nach vorn. Erst nach beidarmiger Probe ohne Last unter direkter Aufsicht üben und bei Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Brustkorb zeigt gerade nach vorn. Die leere Hand vorschieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach beidarmiger Probe ohne Last unter direkter Aufsicht üben und bei Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach beidarmiger Probe ohne Last unter direkter Aufsicht üben und bei Drehung stoppen.
Fallback: Die leere Hand vorschieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm diagonal soft ball press against a stability ball
Summary: Reach one hand diagonally forward while resisting trunk rotation
Purpose: Reach one hand diagonally forward while resisting trunk rotation
Setup: Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet firmly and hold a small soft ball beside one shoulder.
Starting position: Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet firmly and hold a small soft ball beside one shoulder.
Ordered execution: 1. Have the coach secure a stability ball against a wall and lean the upper back against it in a shallow squat. Plant both feet firmly and hold a small soft ball beside one shoulder.
2. Press the small ball diagonally forward and up with one hand while keeping the pelvis centred.
3. Return to the shoulder, stand with assistance and then change sides.
Finish and reset: Return to the shoulder, stand with assistance and then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest facing forward; Require direct supervision and a two-arm unloaded rehearsal first and stop if the trunk turns
Quality criteria: Keep the chest facing forward. Require direct supervision and a two-arm unloaded rehearsal first and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the chest facing forward. Reach with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a two-arm unloaded rehearsal first and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct supervision and a two-arm unloaded rehearsal first and stop if the trunk turns.
Fallback: Reach with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view standing leaning upper back against large ball pinned to wall with knees bent. One hand with small red ball presses diagonally forward upwards and returns.'),
  ('named/larch/over-v1.png','1bc131b103562d4e1057b7335360bf6e070c9602d6c53193666c86c6965cb9f3',2149,732,'dumbbell lying pullover on exercise ball','1284','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 93fcc29d-6ec1-4532-9796-77a565e498cf

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Handtuch / Hand towel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Handtuchüberzug in Rückenlage am Gymnastikball
Summary: Die Schultern im Überzug bewegen und die Hüfte ruhig halten
Purpose: Die Schultern im Überzug bewegen und die Hüfte ruhig halten
Setup: Auf einem an der Wand gesicherten Gymnastikball mit Hilfe Kopf und oberen Rücken ablegen, Füße fest aufstellen und Hüfte stabil halten. Ein Handtuch mit beiden Händen über die Brust strecken.
Starting position: Auf einem an der Wand gesicherten Gymnastikball mit Hilfe Kopf und oberen Rücken ablegen, Füße fest aufstellen und Hüfte stabil halten. Ein Handtuch mit beiden Händen über die Brust strecken.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball mit Hilfe Kopf und oberen Rücken ablegen, Füße fest aufstellen und Hüfte stabil halten. Ein Handtuch mit beiden Händen über die Brust strecken.
2. Das Tuch mit leicht gebeugten Armen in einem kurzen Bogen Richtung Stirn führen.
3. Das Tuch über die Brust zurückführen und mit Hilfe wieder aufsetzen.
Finish and reset: Das Tuch über die Brust zurückführen und mit Hilfe wieder aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Schultern bleiben unterstützt; Erst nach sicherem Halten der Rückenlage unter direkter Aufsicht üben und bei sinkender Hüfte stoppen
Quality criteria: Kopf und Schultern bleiben unterstützt. Erst nach sicherem Halten der Rückenlage unter direkter Aufsicht üben und bei sinkender Hüfte stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Schultern bleiben unterstützt. Mit leeren Händen einen kleinen Bogen führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Halten der Rückenlage unter direkter Aufsicht üben und bei sinkender Hüfte stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Halten der Rückenlage unter direkter Aufsicht üben und bei sinkender Hüfte stoppen.
Fallback: Mit leeren Händen einen kleinen Bogen führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine towel pullover on a stability ball
Summary: Move the shoulders through a pullover while holding the hips steady
Purpose: Move the shoulders through a pullover while holding the hips steady
Setup: With assistance rest the head and upper back on a stability ball secured against a wall, plant both feet and steady the hips. Reach a towel above the chest in both hands.
Starting position: With assistance rest the head and upper back on a stability ball secured against a wall, plant both feet and steady the hips. Reach a towel above the chest in both hands.
Ordered execution: 1. With assistance rest the head and upper back on a stability ball secured against a wall, plant both feet and steady the hips. Reach a towel above the chest in both hands.
2. With slightly bent arms sweep the towel a short way towards the forehead.
3. Return the towel above the chest and sit up with assistance.
Finish and reset: Return the towel above the chest and sit up with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head and shoulders supported; Require direct supervision and a stable supine hold first and stop if the hips drop
Quality criteria: Keep the head and shoulders supported. Require direct supervision and a stable supine hold first and stop if the hips drop.
Common mistakes and corrections: Control is lost. → Keep the head and shoulders supported. Make a small arc with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable supine hold first and stop if the hips drop.
Prerequisites: Understand the stop signal. Require direct supervision and a stable supine hold first and stop if the hips drop.
Fallback: Make a small arc with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Head and shoulders supported on top of large ball touching wall, bent knees, planted feet, hips raised throughout. Two hands hold one short horizontal towel above chest, toward forehead, above chest.'),
  ('named/larch/open-v3.png','e71e8f10bdc4f00d9719074db987505937ebcc0f85a748e277743620f57c1a35',2172,724,'dumbbell one arm chest fly on exercise ball','1286','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 10fd61d1-fceb-4004-8b30-0d751adfcbd3

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Brustöffnen am Gymnastikball ohne Last
Summary: Die Brust einseitig öffnen und den Rumpf gegen Drehen sichern
Purpose: Die Brust einseitig öffnen und den Rumpf gegen Drehen sichern
Setup: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen und eine leere Hand über die Brust strecken. Die andere liegt am Bauch.
Starting position: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen und eine leere Hand über die Brust strecken. Die andere liegt am Bauch.
Ordered execution: 1. Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen und eine leere Hand über die Brust strecken. Die andere liegt am Bauch.
2. Den langen Arm seitlich nur ein kleines Stück öffnen, ohne dass sich das Becken dreht.
3. Den Arm über die Brust zurückführen und nach einer Pause die Seite wechseln.
Finish and reset: Den Arm über die Brust zurückführen und nach einer Pause die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften bleiben auf gleicher Höhe; Erst nach stabiler Rückenlage unter direkter Aufsicht üben und bei rollendem Ball sofort stoppen
Quality criteria: Die Hüften bleiben auf gleicher Höhe. Erst nach stabiler Rückenlage unter direkter Aufsicht üben und bei rollendem Ball sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften bleiben auf gleicher Höhe. Den Ellenbogen stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Rückenlage unter direkter Aufsicht üben und bei rollendem Ball sofort stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Rückenlage unter direkter Aufsicht üben und bei rollendem Ball sofort stoppen.
Fallback: Den Ellenbogen stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded single-arm chest fly on a stability ball
Summary: Open one side of the chest while resisting trunk rotation
Purpose: Open one side of the chest while resisting trunk rotation
Setup: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide and reach one empty hand over the chest. Rest the other on the abdomen.
Starting position: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide and reach one empty hand over the chest. Rest the other on the abdomen.
Ordered execution: 1. With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide and reach one empty hand over the chest. Rest the other on the abdomen.
2. Open the long arm a short way out to the side without turning the pelvis.
3. Return the hand above the chest and change sides after a rest.
Finish and reset: Return the hand above the chest and change sides after a rest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips level; Require direct supervision and a stable supine position first and stop immediately if the ball rolls
Quality criteria: Keep the hips level. Require direct supervision and a stable supine position first and stop immediately if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep the hips level. Bend the elbow further.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable supine position first and stop immediately if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision and a stable supine position first and stop immediately if the ball rolls.
Fallback: Bend the elbow further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, head and shoulders resting ON large ball at wall, feet planted. One empty hand over chest, opens sideways, returns above chest. Other on belly. Critical: the large ball is at REST ON FLOOR on the left touching the wall beside it, with head AND shoulders lying on TOP of ball, hips level with knees. One straight arm must be visibly pointing straight UP TO SKY, then opens outward halfway, then points UP TO SKY. Free hand always on belly. Mandatory camera change, view FROM FOOT END looking toward head. Show both bent knees facing viewer. Near-vertical extended arm above chest opens to SIDE on viewer''s RIGHT away from the head, ending halfway to horizontal, then vertical. Do not move hand towards wall or behind head. Left hand resting over belly.'),
  ('named/larch/ball-v1.png','ed68edd64a7c78854e4b797ec7e181de6771c3cef38db6a84aa3f1db8ca1e0fe',2172,724,'dumbbell press on exercise ball','1283','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 24bcd6b5-c434-4614-8e5f-534c3da52c04

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Beidarmiges Softballdrücken in Rückenlage am Gymnastikball
Summary: Den Ball über der Brust führen und die Hüfte stabil halten
Purpose: Den Ball über der Brust führen und die Hüfte stabil halten
Setup: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Füße fest aufstellen und einen Softball mit beiden Händen vor der Brust halten.
Starting position: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Füße fest aufstellen und einen Softball mit beiden Händen vor der Brust halten.
Ordered execution: 1. Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Füße fest aufstellen und einen Softball mit beiden Händen vor der Brust halten.
2. Die Arme senkrecht strecken und den kleinen Ball über der Brust halten.
3. Den Softball zur Brust senken und mit Hilfe wieder aufsetzen.
Finish and reset: Den Softball zur Brust senken und mit Hilfe wieder aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben über den Füßen; Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei sinkender Hüfte abbrechen
Quality criteria: Die Knie bleiben über den Füßen. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei sinkender Hüfte abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben über den Füßen. Die Hände ohne Softball heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei sinkender Hüfte abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei sinkender Hüfte abbrechen.
Fallback: Die Hände ohne Softball heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand soft ball chest press on a stability ball
Summary: Guide a ball above the chest while keeping the hips steady
Purpose: Guide a ball above the chest while keeping the hips steady
Setup: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet and hold a soft ball at the chest with both hands.
Starting position: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet and hold a soft ball at the chest with both hands.
Ordered execution: 1. With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet and hold a soft ball at the chest with both hands.
2. Extend the arms vertically and steady the small ball above the chest.
3. Lower the soft ball to the chest and sit up with assistance.
Finish and reset: Lower the soft ball to the chest and sit up with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees above the feet; Require direct supervision and a steady supine hold first and stop if the hips drop
Quality criteria: Keep the knees above the feet. Require direct supervision and a steady supine hold first and stop if the hips drop.
Common mistakes and corrections: Control is lost. → Keep the knees above the feet. Raise the hands without the small ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady supine hold first and stop if the hips drop.
Prerequisites: Understand the stop signal. Require direct supervision and a steady supine hold first and stop if the hips drop.
Fallback: Raise the hands without the small ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view head and shoulders ON large ball at wall. Feet grounded, knees bent. Small red ball in both hands at chest, press straight up above chest, lower.'),
  ('named/larch/bridge-v2.png','5332631b9f690bb580f5ea2541b3f7100b479a487596b9cf2881b5face4e0c2f',2172,724,'dumbbell pullover hip extension on exercise ball','1294','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 102d59e4-f834-4088-a625-72f235cd66d9

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kurzer Überzug und Hüftheben am Gymnastikball
Summary: Armbewegung und Hüftstreckung nacheinander kontrollieren
Purpose: Armbewegung und Hüftstreckung nacheinander kontrollieren
Setup: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen, die Hüfte leicht absenken und die leeren Hände über der Brust zusammenführen.
Starting position: Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen, die Hüfte leicht absenken und die leeren Hände über der Brust zusammenführen.
Ordered execution: 1. Mit Hilfe Kopf und oberen Rücken auf einem an der Wand gesicherten Gymnastikball ablegen. Die Füße breit aufstellen, die Hüfte leicht absenken und die leeren Hände über der Brust zusammenführen.
2. Beide Hände in einem kleinen Bogen Richtung Stirn und wieder über die Brust führen.
3. Erst jetzt die Hüfte bis zur Linie von Schultern und Knien anheben und wieder leicht senken. Mit Hilfe aufsetzen.
Finish and reset: Erst jetzt die Hüfte bis zur Linie von Schultern und Knien anheben und wieder leicht senken. Mit Hilfe aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken beim Anheben lang halten; Nur für Erwachsene mit sicherer Brücke am Ball unter direkter Aufsicht und bei wegrutschenden Füßen sofort stoppen
Quality criteria: Den Rücken beim Anheben lang halten. Nur für Erwachsene mit sicherer Brücke am Ball unter direkter Aufsicht und bei wegrutschenden Füßen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken beim Anheben lang halten. Die Hüfte ohne Armbewegung heben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherer Brücke am Ball unter direkter Aufsicht und bei wegrutschenden Füßen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherer Brücke am Ball unter direkter Aufsicht und bei wegrutschenden Füßen sofort stoppen.
Fallback: Die Hüfte ohne Armbewegung heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short pullover and hip lift on a stability ball
Summary: Control the arm arc and hip extension in sequence
Purpose: Control the arm arc and hip extension in sequence
Setup: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide, lower the hips slightly and join empty hands over the chest.
Starting position: With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide, lower the hips slightly and join empty hands over the chest.
Ordered execution: 1. With assistance rest the head and upper back on a stability ball secured against a wall. Plant the feet wide, lower the hips slightly and join empty hands over the chest.
2. Sweep both hands a short way towards the forehead and back over the chest.
3. Only then raise the hips into line with shoulders and knees and lower slightly again. Sit up with assistance.
Finish and reset: Only then raise the hips into line with shoulders and knees and lower slightly again. Sit up with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long as the hips rise; Only for adults with a stable ball bridge under direct supervision and stop immediately if the feet slip
Quality criteria: Keep the back long as the hips rise. Only for adults with a stable ball bridge under direct supervision and stop immediately if the feet slip.
Common mistakes and corrections: Control is lost. → Keep the back long as the hips rise. Lift the hips without the arm action.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a stable ball bridge under direct supervision and stop immediately if the feet slip.
Prerequisites: Understand the stop signal. Only for adults with a stable ball bridge under direct supervision and stop immediately if the feet slip.
Fallback: Lift the hips without the arm action
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, shoulders and head resting on large stability ball at wall, feet planted. Hands together over chest, towards forehead, over chest with hips lifted in line with knees. Use straight arms visibly extended fully, hands one forearm-length away from face at all times. Large stability ball on floor touching wall and supporting head. Hips start slightly dropped, arc arms towards head, finish with hips raised, both arms still vertical.'),
  ('named/larch/bent-v1.png','2ea4fe8fe9e016c61d9f77d271190ab67be743dc357c607db10707d47f18f99d',2172,724,'dumbbell pullover','0375','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a7b61d28-8bec-469a-bdbf-b949be64d065

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Kurzer Überzug mit Softball auf der Matte
Summary: Mit gebeugten Armen die Rückführung aus dem Überzug üben
Purpose: Mit gebeugten Armen die Rückführung aus dem Überzug üben
Setup: Auf der Matte in Rückenlage die Füße aufstellen und einen Softball mit beiden Händen über der Brust halten. Die Ellenbogen deutlich beugen.
Starting position: Auf der Matte in Rückenlage die Füße aufstellen und einen Softball mit beiden Händen über der Brust halten. Die Ellenbogen deutlich beugen.
Ordered execution: 1. Auf der Matte in Rückenlage die Füße aufstellen und einen Softball mit beiden Händen über der Brust halten. Die Ellenbogen deutlich beugen.
2. Den Ball bei gleichbleibendem Ellenbogenwinkel ein Stück in Richtung Scheitel führen.
3. Den Ball im selben Bogen über die Brust zurückholen.
Finish and reset: Den Ball im selben Bogen über die Brust zurückholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die unteren Rippen bleiben ruhig; Erst nach sicherer Rückenlage unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren
Quality criteria: Die unteren Rippen bleiben ruhig. Erst nach sicherer Rückenlage unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Die unteren Rippen bleiben ruhig. Die Hände ohne Ball bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Rückenlage unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Rückenlage unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Fallback: Die Hände ohne Ball bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short bent-arm soft ball pullover on a mat
Summary: Practise the return from a pullover with bent arms
Purpose: Practise the return from a pullover with bent arms
Setup: Lie on the back on a mat with feet planted and hold a soft ball in both hands above the chest. Keep a clear bend in the elbows.
Starting position: Lie on the back on a mat with feet planted and hold a soft ball in both hands above the chest. Keep a clear bend in the elbows.
Ordered execution: 1. Lie on the back on a mat with feet planted and hold a soft ball in both hands above the chest. Keep a clear bend in the elbows.
2. Guide the ball a short distance towards the crown of the head without changing the elbow angle.
3. Draw the ball back along the same arc to above the chest.
Finish and reset: Draw the ball back along the same arc to above the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the lower ribs still; Require direct supervision and a stable supine position first and turn back before the back arches
Quality criteria: Keep the lower ribs still. Require direct supervision and a stable supine position first and turn back before the back arches.
Common mistakes and corrections: Control is lost. → Keep the lower ribs still. Move the hands without a ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable supine position first and turn back before the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable supine position first and turn back before the back arches.
Fallback: Move the hands without a ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back on mat, feet flat. One small foam ball both hands above chest, toward forehead then back. Elbows clearly bent throughout.'),
  ('named/larch/long-v1.png','e4159d5a673a1a3745f4886e17c16a9f55b2271090f0e0c92040ced3361aab3a',2172,724,'dumbbell straight arm pullover','0433','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 53dcf2a4-8e33-4600-8770-773e0d8d1869

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Langarmiger Softballüberzug auf der Flachbank
Summary: Den längeren Hebel bei kontrollierter Schulterbewegung führen
Purpose: Den längeren Hebel bei kontrollierter Schulterbewegung führen
Setup: Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen und die Füße fest aufstellen. Einen Softball mit beiden Händen an langen Armen über der Brust halten.
Starting position: Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen und die Füße fest aufstellen. Einen Softball mit beiden Händen an langen Armen über der Brust halten.
Ordered execution: 1. Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen und die Füße fest aufstellen. Einen Softball mit beiden Händen an langen Armen über der Brust halten.
2. Den Ball in einem Bogen Richtung Kopf führen, höchstens bis die Arme neben den Ohren sind.
3. Den Ball über die Brust zurückführen und vor dem Aufsetzen abgeben.
Finish and reset: Den Ball über die Brust zurückführen und vor dem Aufsetzen abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben leicht gebeugt; Erst nach stabilem kurzem Überzug unter direkter Aufsicht üben und bei Rückenspannung stoppen
Quality criteria: Die Ellenbogen bleiben leicht gebeugt. Erst nach stabilem kurzem Überzug unter direkter Aufsicht üben und bei Rückenspannung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben leicht gebeugt. Die Ellenbogen stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem kurzem Überzug unter direkter Aufsicht üben und bei Rückenspannung stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem kurzem Überzug unter direkter Aufsicht üben und bei Rückenspannung stoppen.
Fallback: Die Ellenbogen stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-arm soft ball pullover on a flat bench
Summary: Control shoulder movement with a longer lever
Purpose: Control shoulder movement with a longer lever
Setup: Lie face up on a stable flat bench with head and back supported and feet planted. Hold a soft ball with both hands on long arms above the chest.
Starting position: Lie face up on a stable flat bench with head and back supported and feet planted. Hold a soft ball with both hands on long arms above the chest.
Ordered execution: 1. Lie face up on a stable flat bench with head and back supported and feet planted. Hold a soft ball with both hands on long arms above the chest.
2. Sweep the ball towards the head no further than the arms reaching beside the ears.
3. Return the ball above the chest and hand it off before sitting up.
Finish and reset: Return the ball above the chest and hand it off before sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows slightly bent; Require direct supervision and a steady short pullover first and stop if the back tenses
Quality criteria: Keep the elbows slightly bent. Require direct supervision and a steady short pullover first and stop if the back tenses.
Common mistakes and corrections: Control is lost. → Keep the elbows slightly bent. Bend the elbows further.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady short pullover first and stop if the back tenses.
Prerequisites: Understand the stop signal. Require direct supervision and a steady short pullover first and stop if the back tenses.
Fallback: Bend the elbows further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on back on horizontal bench, planted feet. Single soft ball held in both hands above chest, arcs above head with long arms, returns.'),
  ('named/larch/seated-v1.png','a3d5e7d0da03645fb588c34723d42631d7017b3f68416668fa7aed28041f33ff',2172,724,'dumbbell one arm reverse grip press','1622','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 71ecd99d-a0a2-4779-9043-d885466615a5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schulterdrücken im Sitz mit Handfläche zum Körper
Summary: Eine Hantel vor der Schulter mit engem Ellenbogen führen
Purpose: Eine Hantel vor der Schulter mit engem Ellenbogen führen
Setup: Auf einem festen Kasten aufrecht sitzen und beide Füße aufstellen. Eine leichte Kurzhantel vor einer Schulter halten, Handfläche zum Gesicht und Ellenbogen vorn.
Starting position: Auf einem festen Kasten aufrecht sitzen und beide Füße aufstellen. Eine leichte Kurzhantel vor einer Schulter halten, Handfläche zum Gesicht und Ellenbogen vorn.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen und beide Füße aufstellen. Eine leichte Kurzhantel vor einer Schulter halten, Handfläche zum Gesicht und Ellenbogen vorn.
2. Die Hantel mit geradem Handgelenk bequem über die Schulter drücken. Die Handfläche bleibt zum Körper gerichtet.
3. Kontrolliert zur Schulter zurückführen, abgeben und die Seite wechseln.
Finish and reset: Kontrolliert zur Schulter zurückführen, abgeben und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Erst nach sicherem Drücken ohne Gewicht unter direkter Aufsicht üben und bei erzwungenem Griff stoppen
Quality criteria: Den Oberkörper aufrecht halten. Erst nach sicherem Drücken ohne Gewicht unter direkter Aufsicht üben und bei erzwungenem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Mit leerer Hand nach oben greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Drücken ohne Gewicht unter direkter Aufsicht üben und bei erzwungenem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Drücken ohne Gewicht unter direkter Aufsicht üben und bei erzwungenem Griff stoppen.
Fallback: Mit leerer Hand nach oben greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-arm palm-inward front press
Summary: Guide one weight in front of the shoulder with the elbow tucked in
Purpose: Guide one weight in front of the shoulder with the elbow tucked in
Setup: Sit tall on a solid box and plant both feet. Hold a light dumbbell in front of one shoulder with palm towards the face and elbow forward.
Starting position: Sit tall on a solid box and plant both feet. Hold a light dumbbell in front of one shoulder with palm towards the face and elbow forward.
Ordered execution: 1. Sit tall on a solid box and plant both feet. Hold a light dumbbell in front of one shoulder with palm towards the face and elbow forward.
2. Press comfortably above the shoulder with a straight wrist. Keep the palm facing the body.
3. Lower under control to the shoulder, hand off the weight and switch sides.
Finish and reset: Lower under control to the shoulder, hand off the weight and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright; Require direct supervision and a steady unloaded press first and stop if the grip feels forced
Quality criteria: Stay upright. Require direct supervision and a steady unloaded press first and stop if the grip feels forced.
Common mistakes and corrections: Control is lost. → Stay upright. Reach overhead with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded press first and stop if the grip feels forced.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded press first and stop if the grip feels forced.
Fallback: Reach overhead with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting upright on box. Single dumbbell palm facing face and elbow forward, at shoulder, straight up, down. Other hand on thigh.'),
  ('named/larch/close-v1.png','0b1e97eea0201af3eefe8047cb1c1b747890a147b9b70c8fc2d3ed334b17235f',2149,732,'dumbbell close grip press','1731','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 130c27cf-f53e-4d22-b483-814a25553870

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Kurzhanteldrücken am Boden
Summary: Den Trizeps beim Drücken mit körpernahen Ellenbogen einsetzen
Purpose: Den Trizeps beim Drücken mit körpernahen Ellenbogen einsetzen
Setup: Auf einer Matte in Rückenlage die Füße aufstellen und zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen. Die Handflächen zeigen zu den Füßen, die Hände stehen knapp schulterbreit.
Starting position: Auf einer Matte in Rückenlage die Füße aufstellen und zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen. Die Handflächen zeigen zu den Füßen, die Hände stehen knapp schulterbreit.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße aufstellen und zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen. Die Handflächen zeigen zu den Füßen, die Hände stehen knapp schulterbreit.
2. Beide Ellenbogen dicht am Rumpf beugen, bis die Oberarme sanft die Matte berühren.
3. Die Hanteln gerade über die Brust drücken und nach dem Satz abgeben.
Finish and reset: Die Hanteln gerade über die Brust drücken und nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben über den Ellenbogen; Erst nach sicherer Probe ohne Last unter direkter Aufsicht mit Hilfestellung üben und bei Kippen der Hanteln abbrechen
Quality criteria: Die Handgelenke bleiben über den Ellenbogen. Erst nach sicherer Probe ohne Last unter direkter Aufsicht mit Hilfestellung üben und bei Kippen der Hanteln abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben über den Ellenbogen. Mit leeren Händen drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Probe ohne Last unter direkter Aufsicht mit Hilfestellung üben und bei Kippen der Hanteln abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Probe ohne Last unter direkter Aufsicht mit Hilfestellung üben und bei Kippen der Hanteln abbrechen.
Fallback: Mit leeren Händen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip dumbbell floor press
Summary: Use the triceps to press with elbows near the ribs
Purpose: Use the triceps to press with elbows near the ribs
Setup: Lie face up on a mat with feet planted and receive two light dumbbells above the chest with assistance. Point palms towards the feet and space hands just inside shoulder width.
Starting position: Lie face up on a mat with feet planted and receive two light dumbbells above the chest with assistance. Point palms towards the feet and space hands just inside shoulder width.
Ordered execution: 1. Lie face up on a mat with feet planted and receive two light dumbbells above the chest with assistance. Point palms towards the feet and space hands just inside shoulder width.
2. Bend both elbows close to the ribs until the upper arms touch the mat gently.
3. Press straight up above the chest and hand off the weights after the set.
Finish and reset: Press straight up above the chest and hand off the weights after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists over elbows; Require direct spotting and a sound unloaded rehearsal first and stop if the weights tilt
Quality criteria: Keep wrists over elbows. Require direct spotting and a sound unloaded rehearsal first and stop if the weights tilt.
Common mistakes and corrections: Control is lost. → Keep wrists over elbows. Press with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct spotting and a sound unloaded rehearsal first and stop if the weights tilt.
Prerequisites: Understand the stop signal. Require direct spotting and a sound unloaded rehearsal first and stop if the weights tilt.
Fallback: Press with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back on mat. Weights over chest close together, tucked elbows lower to mat, press both up again.'),
  ('named/larch/one-v1.png','9168209cde90d04847b54ab3a4e873ca7de9ebaf89511be4930fcab45c122c82',2172,724,'dumbbell lying one arm press','0343','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 75c274cc-12b2-415a-b5e5-8f6981b06bf3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Brustdrücken am Boden
Summary: Beim einseitigen Drücken die Drehung des Rumpfs verhindern
Purpose: Beim einseitigen Drücken die Drehung des Rumpfs verhindern
Setup: Auf der Matte in Rückenlage beide Füße breit aufstellen. Eine leichte Kurzhantel neben der Brust übernehmen, Handfläche zu den Füßen und Oberarm auf der Matte.
Starting position: Auf der Matte in Rückenlage beide Füße breit aufstellen. Eine leichte Kurzhantel neben der Brust übernehmen, Handfläche zu den Füßen und Oberarm auf der Matte.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße breit aufstellen. Eine leichte Kurzhantel neben der Brust übernehmen, Handfläche zu den Füßen und Oberarm auf der Matte.
2. Die Hantel über die Schulter drücken, während beide Schulterblätter aufliegen.
3. Den Oberarm sanft auf der Matte ablegen und die Hantel vor dem Wechsel abgeben.
Finish and reset: Den Oberarm sanft auf der Matte ablegen und die Hantel vor dem Wechsel abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt ruhig; Unter direkter Aufsicht mit Hilfestellung erst nach stabilem beidarmigem Drücken üben und bei Drehung stoppen
Quality criteria: Das Becken bleibt ruhig. Unter direkter Aufsicht mit Hilfestellung erst nach stabilem beidarmigem Drücken üben und bei Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt ruhig. Mit leerer Hand drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit Hilfestellung erst nach stabilem beidarmigem Drücken üben und bei Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit Hilfestellung erst nach stabilem beidarmigem Drücken üben und bei Drehung stoppen.
Fallback: Mit leerer Hand drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm dumbbell floor press
Summary: Resist trunk rotation during a one-sided press
Purpose: Resist trunk rotation during a one-sided press
Setup: Lie face up on a mat with feet planted wide. Receive a light dumbbell beside the chest with palm facing the feet and upper arm on the mat.
Starting position: Lie face up on a mat with feet planted wide. Receive a light dumbbell beside the chest with palm facing the feet and upper arm on the mat.
Ordered execution: 1. Lie face up on a mat with feet planted wide. Receive a light dumbbell beside the chest with palm facing the feet and upper arm on the mat.
2. Press the weight above the shoulder while keeping both shoulder blades down.
3. Rest the upper arm gently on the mat and hand off the weight before switching.
Finish and reset: Rest the upper arm gently on the mat and hand off the weight before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Require direct spotting and a steady two-arm press first and stop if the trunk turns
Quality criteria: Keep the pelvis still. Require direct spotting and a steady two-arm press first and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Press with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct spotting and a steady two-arm press first and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct spotting and a steady two-arm press first and stop if the trunk turns.
Fallback: Press with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back on mat, one dumbbell with elbow resting on mat, pressed above chest, return. Other hand empty.'),
  ('named/larch/hammer-v1.png','b24e98b01562034032627e48f81eb58b92b30a875b3974030aeadedb1b10f23f',2172,724,'dumbbell neutral grip bench press','0352','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 900e744b-3329-4a08-b3c1-65e7a43dfe07

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Bankdrücken mit Kurzhanteln im Neutralgriff
Summary: Die Brust mit paralleler Handstellung kräftigen
Purpose: Die Brust mit paralleler Handstellung kräftigen
Setup: Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen, beide Füße aufstellen und mit Hilfe zwei leichte Kurzhanteln über der Brust übernehmen. Die Handflächen zeigen zueinander.
Starting position: Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen, beide Füße aufstellen und mit Hilfe zwei leichte Kurzhanteln über der Brust übernehmen. Die Handflächen zeigen zueinander.
Ordered execution: 1. Auf einer festen Flachbank in Rückenlage Kopf und Rücken ablegen, beide Füße aufstellen und mit Hilfe zwei leichte Kurzhanteln über der Brust übernehmen. Die Handflächen zeigen zueinander.
2. Die Ellenbogen dicht am Körper beugen und die Hanteln bis höchstens auf Brusthöhe senken.
3. Die Hanteln parallel hochdrücken und nach dem Satz abgeben.
Finish and reset: Die Hanteln parallel hochdrücken und nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben senkrecht; Erst nach sicherem Bodendrücken unter direkter Aufsicht mit Hilfestellung üben und bei Schulterdruck stoppen
Quality criteria: Die Unterarme bleiben senkrecht. Erst nach sicherem Bodendrücken unter direkter Aufsicht mit Hilfestellung üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben senkrecht. Den Weg ohne Gewicht üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Bodendrücken unter direkter Aufsicht mit Hilfestellung üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Bodendrücken unter direkter Aufsicht mit Hilfestellung üben und bei Schulterdruck stoppen.
Fallback: Den Weg ohne Gewicht üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Neutral-grip dumbbell bench press
Summary: Strengthen the chest with parallel grips
Purpose: Strengthen the chest with parallel grips
Setup: Lie face up on a stable flat bench with head and back supported, feet planted and two light dumbbells handed over above the chest. Face the palms towards each other.
Starting position: Lie face up on a stable flat bench with head and back supported, feet planted and two light dumbbells handed over above the chest. Face the palms towards each other.
Ordered execution: 1. Lie face up on a stable flat bench with head and back supported, feet planted and two light dumbbells handed over above the chest. Face the palms towards each other.
2. Bend the elbows close to the body and lower the weights no further than chest height.
3. Press the weights up in parallel and hand them off after the set.
Finish and reset: Press the weights up in parallel and hand them off after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms vertical; Require direct spotting and a secure floor press first and stop for shoulder pressure
Quality criteria: Keep the forearms vertical. Require direct spotting and a secure floor press first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the forearms vertical. Rehearse without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct spotting and a secure floor press first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct spotting and a secure floor press first and stop for shoulder pressure.
Fallback: Rehearse without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back on flat bench, feet planted. Two weights with palms facing each other, over chest then down beside ribs then up, elbows tucked.'),
  ('named/larch/standard-v1.png','a2004f545f1294df4a7da63066d6d027b4452ca4053426652354f5a78705b717',2172,724,'dumbbell reverse bench press','0289','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 35096973-9f3a-404a-948b-f2f698500cfb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Bankdrücken mit Kurzhanteln im Obergriff
Summary: Beide Hanteln mit den Handflächen zu den Füßen führen
Purpose: Beide Hanteln mit den Handflächen zu den Füßen führen
Setup: In Rückenlage auf einer stabilen Flachbank Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
Starting position: In Rückenlage auf einer stabilen Flachbank Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
Ordered execution: 1. In Rückenlage auf einer stabilen Flachbank Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
2. Die Hanteln neben die Brust senken und die Oberarme schräg zum Rumpf halten, höchstens bis auf Rumpfhöhe.
3. Beide Hanteln gleichmäßig hochdrücken und nach dem Satz abgeben.
Finish and reset: Beide Hanteln gleichmäßig hochdrücken und nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unter den Gewichten; Nur für Erwachsene mit sicherem Bankdrücken unter direkter Aufsicht mit Hilfestellung und bei Schulterschmerz stoppen
Quality criteria: Die Unterarme bleiben unter den Gewichten. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Aufsicht mit Hilfestellung und bei Schulterschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unter den Gewichten. Ohne Gewichte drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Aufsicht mit Hilfestellung und bei Schulterschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Aufsicht mit Hilfestellung und bei Schulterschmerz stoppen.
Fallback: Ohne Gewichte drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand dumbbell bench press
Summary: Guide both weights with palms towards the feet
Purpose: Guide both weights with palms towards the feet
Setup: Lie face up on a stable flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms facing the feet.
Starting position: Lie face up on a stable flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms facing the feet.
Ordered execution: 1. Lie face up on a stable flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms facing the feet.
2. Lower beside the chest with the upper arms at an angle to the trunk and no lower than torso level.
3. Press both weights up evenly and hand them off after the set.
Finish and reset: Press both weights up evenly and hand them off after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms beneath the weights; Only for adults with a secure bench press and direct spotting and stop for shoulder pain
Quality criteria: Keep the forearms beneath the weights. Only for adults with a secure bench press and direct spotting and stop for shoulder pain.
Common mistakes and corrections: Control is lost. → Keep the forearms beneath the weights. Press without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a secure bench press and direct spotting and stop for shoulder pain.
Prerequisites: Understand the stop signal. Only for adults with a secure bench press and direct spotting and stop for shoulder pain.
Fallback: Press without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face up on flat bench, feet grounded. Two parallel horizontal dumbbells raised above chest, lowered to sides of chest with elbows bent, up again.'),
  ('named/larch/twist-v2.png','4a15d490db057c1d88820f47e0ca23f11b896841cdeff518d8e95581fb747674',2172,724,'dumbbell twisting bench press','1743','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21ccceea-3534-4d04-afc5-58eda59ba9f8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Kurzhantelbankdrücken mit Griffwechsel
Summary: Das Drücken mit einer kleinen Unterarmdrehung verbinden
Purpose: Das Drücken mit einer kleinen Unterarmdrehung verbinden
Setup: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
Starting position: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
Ordered execution: 1. Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und die Füße fest aufstellen. Zwei leichte Kurzhanteln über der Brust übernehmen, Handflächen zu den Füßen.
2. Die Hanteln neben die Brust senken und die Unterarme bis zum Neutralgriff drehen. Die Oberarme bleiben mindestens auf Rumpfhöhe.
3. Beim Hochdrücken die Handflächen zurück zu den Füßen drehen und nach dem Satz beide Hanteln abgeben.
Finish and reset: Beim Hochdrücken die Handflächen zurück zu den Füßen drehen und nach dem Satz beide Hanteln abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur für Erwachsene mit sicherem Ober- und Neutralgriff unter direkter Aufsicht mit Hilfestellung und bei erzwungener Drehung stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur für Erwachsene mit sicherem Ober- und Neutralgriff unter direkter Aufsicht mit Hilfestellung und bei erzwungener Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Im Neutralgriff bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem Ober- und Neutralgriff unter direkter Aufsicht mit Hilfestellung und bei erzwungener Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem Ober- und Neutralgriff unter direkter Aufsicht mit Hilfestellung und bei erzwungener Drehung stoppen.
Fallback: Im Neutralgriff bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Rotating dumbbell bench press
Summary: Coordinate the press with a small forearm turn
Purpose: Coordinate the press with a small forearm turn
Setup: Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms towards the feet.
Starting position: Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms towards the feet.
Ordered execution: 1. Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with palms towards the feet.
2. Lower beside the chest while turning the forearms into a neutral grip. Keep upper arms at or above torso height.
3. Turn the palms back towards the feet as the weights rise and hand both off after the set.
Finish and reset: Turn the palms back towards the feet as the weights rise and hand both off after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Only for adults confident with both overhand and neutral grips with direct spotting and stop if rotation feels forced
Quality criteria: Keep wrists straight. Only for adults confident with both overhand and neutral grips with direct spotting and stop if rotation feels forced.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Keep a neutral grip throughout.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults confident with both overhand and neutral grips with direct spotting and stop if rotation feels forced.
Prerequisites: Understand the stop signal. Only for adults confident with both overhand and neutral grips with direct spotting and stop if rotation feels forced.
Fallback: Keep a neutral grip throughout
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face up on bench, feet planted. Both weights over chest palms toward feet, lower with palms facing each other, press back up turning to original grip. Use a LOW camera looking from FOOT END along the bench towards the face, looking between knees. Both weights are horizontal and parallel to ground in all three panels! In panels 1 and 3 wide horizontal weights transverse over chest, in panel 2 fingers facing each other at chest and both weights pointing their circular ends directly towards viewer. Forearms vertical. No vertical dumbbells.'),
  ('named/larch/singlefly-v2.png','0a154c39f04cd458f92ac6b4f1c9d887746e3af39eb7bd0dd8557e88f557ca4f',2172,724,'dumbbell one arm bench fly','1285','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8988cf6f-2eac-4344-83ce-45363741422d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Brustöffnen auf der Flachbank
Summary: Die Brust einseitig kräftigen und den Rumpf gegen Drehen stabilisieren
Purpose: Die Brust einseitig kräftigen und den Rumpf gegen Drehen stabilisieren
Setup: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße breit aufstellen. Eine leichte Kurzhantel mit Hilfe über der Schulter übernehmen, die freie Hand am Bauch ablegen.
Starting position: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße breit aufstellen. Eine leichte Kurzhantel mit Hilfe über der Schulter übernehmen, die freie Hand am Bauch ablegen.
Ordered execution: 1. Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße breit aufstellen. Eine leichte Kurzhantel mit Hilfe über der Schulter übernehmen, die freie Hand am Bauch ablegen.
2. Den leicht gebeugten Arm in einem kurzen Bogen seitlich öffnen. Der Oberarm bleibt über Rumpfhöhe.
3. Die Hantel über die Schulter zurückführen und vor dem Seitenwechsel abgeben.
Finish and reset: Die Hantel über die Schulter zurückführen und vor dem Seitenwechsel abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern bleiben auf der Bank; Nur für Erwachsene mit kontrolliertem beidarmigem Öffnen unter direkter Aufsicht mit Hilfestellung und bei Drehung abbrechen
Quality criteria: Beide Schultern bleiben auf der Bank. Nur für Erwachsene mit kontrolliertem beidarmigem Öffnen unter direkter Aufsicht mit Hilfestellung und bei Drehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern bleiben auf der Bank. Den Weg ohne Last üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit kontrolliertem beidarmigem Öffnen unter direkter Aufsicht mit Hilfestellung und bei Drehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit kontrolliertem beidarmigem Öffnen unter direkter Aufsicht mit Hilfestellung und bei Drehung abbrechen.
Fallback: Den Weg ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm chest fly on a flat bench
Summary: Work one side of the chest while resisting trunk rotation
Purpose: Work one side of the chest while resisting trunk rotation
Setup: Lie face up on a firm flat bench with head and back supported and both feet planted wide. Receive a light dumbbell above one shoulder with assistance and rest the free hand on the abdomen.
Starting position: Lie face up on a firm flat bench with head and back supported and both feet planted wide. Receive a light dumbbell above one shoulder with assistance and rest the free hand on the abdomen.
Ordered execution: 1. Lie face up on a firm flat bench with head and back supported and both feet planted wide. Receive a light dumbbell above one shoulder with assistance and rest the free hand on the abdomen.
2. Open the slightly bent arm sideways in a short arc. Keep the upper arm above torso level.
3. Guide the weight above the shoulder and hand it off before switching sides.
Finish and reset: Guide the weight above the shoulder and hand it off before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders on the bench; Only for adults with a controlled two-arm fly and direct spotting and stop if the trunk turns
Quality criteria: Keep both shoulders on the bench. Only for adults with a controlled two-arm fly and direct spotting and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep both shoulders on the bench. Practise without a weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a controlled two-arm fly and direct spotting and stop if the trunk turns.
Prerequisites: Understand the stop signal. Only for adults with a controlled two-arm fly and direct spotting and stop if the trunk turns.
Fallback: Practise without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face up lying on bench, feet planted. One weight on near side, over chest, wide arc out sideways well above bench, back over shoulder. Empty far hand on belly. Mandatory: view from foot end between knees facing subject head-on. Only one weight in RIGHT hand, left hand stays on belly. Right arm straight up toward sky, opens diagonally sideways halfway towards horizontal away from torso clearly ABOVE chest height, then points skyward. Do not let the arm move toward the head.'),
  ('named/larch/fly-v1.png','44a786a0cfda0615520345e6d9a1d313fe774a9448ffa30d337c09d1d5678b07',2170,725,'hyght dumbbell fly','0308','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 68d84122-aa61-420e-987e-7544b1cbebac

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Brustöffnen auf der Flachbank
Summary: Beide Arme aus einer kontrollierten Öffnung zusammenführen
Purpose: Beide Arme aus einer kontrollierten Öffnung zusammenführen
Setup: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße fest aufstellen. Zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen, Handflächen zueinander.
Starting position: Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße fest aufstellen. Zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen, Handflächen zueinander.
Ordered execution: 1. Auf einer festen Flachbank in Rückenlage Kopf und Rücken auflegen und beide Füße fest aufstellen. Zwei leichte Kurzhanteln mit Hilfe über der Brust übernehmen, Handflächen zueinander.
2. Die Arme mit leicht gebeugten Ellenbogen seitlich öffnen. Beide Oberarme bleiben über Rumpfhöhe.
3. Die Hanteln in einem Bogen über der Brust zusammenführen und nach dem Satz abgeben.
Finish and reset: Die Hanteln in einem Bogen über der Brust zusammenführen und nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt gleich; Nur für Erwachsene mit stabiler Schulterführung unter direkter Aufsicht mit Hilfestellung und bei Schulterdruck stoppen
Quality criteria: Der Ellenbogenwinkel bleibt gleich. Nur für Erwachsene mit stabiler Schulterführung unter direkter Aufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt gleich. Beide Hände ohne Last öffnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit stabiler Schulterführung unter direkter Aufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit stabiler Schulterführung unter direkter Aufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Fallback: Beide Hände ohne Last öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm chest fly on a flat bench
Summary: Bring both arms together from a controlled opening
Purpose: Bring both arms together from a controlled opening
Setup: Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with assistance and palms facing each other.
Starting position: Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with assistance and palms facing each other.
Ordered execution: 1. Lie face up on a firm flat bench with head and back supported and feet planted. Receive two light dumbbells above the chest with assistance and palms facing each other.
2. Open both arms sideways with elbows slightly bent. Keep both upper arms above torso level.
3. Sweep the weights together above the chest and hand them off after the set.
Finish and reset: Sweep the weights together above the chest and hand them off after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle steady; Only for adults with stable shoulder control and direct spotting and stop for shoulder pressure
Quality criteria: Keep the elbow angle steady. Only for adults with stable shoulder control and direct spotting and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the elbow angle steady. Open both hands without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with stable shoulder control and direct spotting and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Only for adults with stable shoulder control and direct spotting and stop for shoulder pressure.
Fallback: Open both hands without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face up lying on bench, feet planted. Two weights over chest, arms open wide sideways above torso, return to above chest. Elbows softly bent.'),
  ('named/larch/handle-v1.png','51f68a2a6f5594c9b2ae541a48f315d7cb8b7f6f1f83b6d9a2860ca27604d0d5',2172,724,'push-up close-grip off dumbbell','0660','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0a214028-3c84-4d5e-9260-49c5ca10f4f3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enger Liegestütz an gesicherten Sechskanthanteln
Summary: Bei neutralen Handgelenken mit engen Ellenbogen drücken
Purpose: Bei neutralen Handgelenken mit engen Ellenbogen drücken
Setup: Zwei rutschfeste Sechskanthanteln schulterbreit parallel auf festem Boden gegen Rollen sichern. Die Griffe prüfen und im hohen Stütz umfassen.
Starting position: Zwei rutschfeste Sechskanthanteln schulterbreit parallel auf festem Boden gegen Rollen sichern. Die Griffe prüfen und im hohen Stütz umfassen.
Ordered execution: 1. Zwei rutschfeste Sechskanthanteln schulterbreit parallel auf festem Boden gegen Rollen sichern. Die Griffe prüfen und im hohen Stütz umfassen.
2. Die Ellenbogen körpernah beugen und die Brust bis höchstens auf Griffhöhe senken.
3. Gleichmäßig in den hohen Stütz drücken und vor dem Loslassen die Knie absetzen.
Finish and reset: Gleichmäßig in den hohen Stütz drücken und vor dem Loslassen die Knie absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper vom Kopf bis zu den Fersen in einer Linie halten; Nur für Erwachsene mit sicherem engem Liegestütz unter direkter Aufsicht und bei jeder Griffbewegung sofort abbrechen
Quality criteria: Den Körper vom Kopf bis zu den Fersen in einer Linie halten. Nur für Erwachsene mit sicherem engem Liegestütz unter direkter Aufsicht und bei jeder Griffbewegung sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper vom Kopf bis zu den Fersen in einer Linie halten. Ohne Hanteln auf den Handflächen stützen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem engem Liegestütz unter direkter Aufsicht und bei jeder Griffbewegung sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem engem Liegestütz unter direkter Aufsicht und bei jeder Griffbewegung sofort abbrechen.
Fallback: Ohne Hanteln auf den Handflächen stützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow push-up on secured hex dumbbells
Summary: Press with neutral wrists and tucked elbows
Purpose: Press with neutral wrists and tucked elbows
Setup: Secure two non-slip hex dumbbells parallel at shoulder width on firm ground against rolling. Check the handles and grasp them in a high plank.
Starting position: Secure two non-slip hex dumbbells parallel at shoulder width on firm ground against rolling. Check the handles and grasp them in a high plank.
Ordered execution: 1. Secure two non-slip hex dumbbells parallel at shoulder width on firm ground against rolling. Check the handles and grasp them in a high plank.
2. Bend the elbows close to the ribs and lower the chest no further than handle height.
3. Press evenly back to the high plank and lower the knees before releasing the handles.
Finish and reset: Press evenly back to the high plank and lower the knees before releasing the handles.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold a line from head to heels; Only for adults with a steady narrow push-up under direct supervision and stop immediately if either handle moves
Quality criteria: Hold a line from head to heels. Only for adults with a steady narrow push-up under direct supervision and stop immediately if either handle moves.
Common mistakes and corrections: Control is lost. → Hold a line from head to heels. Use palms on the ground without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a steady narrow push-up under direct supervision and stop immediately if either handle moves.
Prerequisites: Understand the stop signal. Only for adults with a steady narrow push-up under direct supervision and stop immediately if either handle moves.
Fallback: Use palms on the ground without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Two stationary hexagonal dumbbells on ground as pushup handles. Plank on handles, low push-up with tucked elbows, high plank on handles.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (127,'dumbbell_press');

COMMIT;
