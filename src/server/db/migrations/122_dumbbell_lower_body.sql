-- DuckDB rewrites referenced rows when an indexed column changes. Temporarily
-- remove only the two non-unique lookup indexes, leaving all keys intact.
DROP INDEX IF EXISTS exercises_category_idx;
DROP INDEX IF EXISTS exercises_default_phase_idx;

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
  ('advanced dumbbell stiff leg deadlift','849412e3117a1c44d6604725583e3ba2109ec5d33c06501975b84a2820d3b4da','0432','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell bicep curl lunge with bowling motion','b9cf5ca90e71325dbd20348cbe7ec1fd663c10238ee09b112002f05cd690fc08','1651','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell biceps curl squat','af3bdcd55d5d3132af8b7956ab7ea8dc442feb0c4f2aa6e642056a4faefa8391','0285','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell burpee','85e20fea172309bea93350674759b20d2902f81fc2f7c93b181260f083797240','0JtKWum','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell clean','50d3574f888a8e6685ebe8b28b4aeb8ad8f7fa015f41e519cc0435b8b47d1261','0295','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell contralateral forward lunge','48727516d620fcb408de686031876786e83c2b6ae69849889def95510ee12694','3635','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell deadlift','9332ab1382692a8198a81e66e1c3476e20228871ca4bebc3e2643c6b400ad446','0300','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell forward lunge triceps extension','2ed2dfcbd5964329fe1087b095eafcbbf0b108348dc342375fb15949f6776691','1732','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell goblet squat','7905f28d6ed683372250f57f9d3532c3f4bfdfdd37e177b6b376aa6be469ac6b','0413','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lunge','0c8e4497f8197d7da03a901e34aab8752674f348da0cd2b933e7595eb639f72a','0336','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lunge with bicep curl','fe61e8e6763e6cb60429909ba972827637c0bf8cb550306f0e3148f11092db6d','1658','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying femoral','a9080ed0e85e74a51994b33dd93ffaa7305bf3e5cf2e89d1aa3f685e6f5e8ff0','0339','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell plyo squat','b3df813f98fbb4189d3e5e21e55a6c6ace4504b16543a24322a72d45af0fff17','0371','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell push press','4677059a1a81f874cd3b6c413d8b200c2382a5d850a6fe219741bd67e1be5928','1700','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell rear delt raise','fe614974256f711cc7745b891ebae818062220af2d2adbbb4570cd1bb7f9c553','2292','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell rear lateral raise (support head)','da5d1b556bed3c0071dd2cbf94a990e0cf1c7c8b0da57d81c39cda851eaf25ad','0379','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse fly','85dc406bd79dc44b963544a15b3cab4961539255406ddd2b27d60faaf5685e34','0383','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated calf raise','fc1e167ed1509c76cb5f6a1695ca7bc00bbb1fec880717952b758531613c400f','1379','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated one leg calf raise - hammer grip deep','be19e46591a107036dfab461facc4415cb8e074ad7231157cc575dfd11e6229a','UoX77uR','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated one leg calf raise - palm up','dc3ad74f65a81c0746c90ebe048390c948c4746d0aa12ce27da50aeb16d4cd45','0400','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell single leg calf raise','db182d5e05ea60d4ffda01c1973459e8464da704d1322188ee7110b83e96d8d5','0409','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell single leg deadlift with stepbox support','c3c607ce4ed4925ff83966da382f68f2baab3df3a4b3dda58e21ce3bb3fe2d52','2805','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell single leg squat','97a25b296ef08c06fdf718b2a826b64906c8f35d2da364b5c9647a849bb0de84','0410','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing calf raise','937ef892c27f621c2ca868533eaa473d4a188e86e92618fd8a382edc85cbf051','0417','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell step up single leg balance with bicep curl - chair variation','ee15ee5d51502a4b450cf10c7b8696c4fa9e2d4de4a671bb1f9556039f3b884d','1684','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell step-up split squat','8a9e33e937251cd476dcd04ec5ca3750712e8e7791f68574d73dd52b27d3f0f3','2812','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell straight leg deadlift','e41bd98f9a5317c5c054d629a70671b361678716ae7947fa08915fb3e6fdd6b4','0434','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell sumo pull through','5b115a442cf5db833ecc19947b7ef4fa05e46d9971ede3a96ec799dce1b27ccf','2808','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell supported squat','07342ef8cdb4d659b8d47f31f5394b216a996c5c95a9565eb610d04adcb1a39b','2803','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('exercise ball on the wall calf raise','758702c2254f652dc0964e5be4bf2e2f64cd56b7b8601fab85c591dabc4466f3','1382','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('exercise ball on the wall calf raise (tennis ball between knees)','d6453cfba776cf954c0530fef1818cec111789a085c472818c58643462fc0b9f','3240','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('farmers walk','4d20f12f8d2d2e947afe8790a4a63eeb0d65650a04a75601e97c755023f76589','2133','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('sharp style dumbbell sumo pull through','373286c69da5db757325006eeaa73dc6ea140387146414f7975c4396cd109ab5','LFIOery','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('spell caster','46c41dd1397ef8aabcec572689accd6169f7396658c64357edc35b2001917159','0777','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('targeted style single leg calf raise (on a dumbbell)','65bbc335689e52d4130a3f7e20f1c1806d799d26fcf0cc87a2ea5a3190a01b54','DICPHtq','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('dumbbell rear fly','b7b755b20cd2097d2cbf1ec6e0f6955f3042df7ea207e08570bcec74182181c2',NULL,16,'external-dumbbell'),
  ('dumbbell standing biceps curl','9a4ac81b61fa73d113097f7c809e09e925042fa7bf8c115026c7d7ccae0699d1',NULL,14,'external-dumbbell')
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
  ('dumbbell lunge','dumbbell contralateral forward lunge','Beide Fassungen halten eine Kurzhantel in jeder Hand und wechseln den vorderen Fuß. Die im Titel angekündigte einseitige Last kommt im Ablauf nicht vor.'),
  ('dumbbell sumo pull through','sharp style dumbbell sumo pull through','Gleicher breiter Stand, eine Hantel in beiden Händen, gleiche Hüftstreckung. Der Zusatz scharf liefert keine weitere Bewegung.'),
  ('dumbbell rear fly','dumbbell rear delt raise','Vorgebeugtes Seitheben mit zwei Hanteln und weichen Ellenbogen. Ausgangslage und Armweg entsprechen dem vorhandenen Rückwärtsfliegen.'),
  ('dumbbell rear fly','dumbbell rear lateral raise (support head)','Beide Sprachfassungen beschreiben freies vorgebeugtes Seitheben. Nur der Titel erwähnt eine Kopfstütze.'),
  ('dumbbell rear fly','dumbbell reverse fly','Die Hanteln hängen unter den Schultern und werden mit leicht gebeugten Armen zur Seite geführt. Kein anderer Griff oder Aufbau.'),
  ('dumbbell straight leg deadlift','advanced dumbbell stiff leg deadlift','Beide Beschreibungen lassen die Knie weich und führen je eine Kurzhantel eng an den Beinen abwärts. Der Hinweis fortgeschritten benennt keine weitere Technik.'),
  ('dumbbell standing biceps curl','dumbbell biceps curl squat','Beide Anleitungen beschreiben ausschließlich das gleichzeitige Beugen der Arme im Stand mit nach vorne zeigenden Handflächen. Eine Kniebeuge steht nur im Titel.')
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
  ('heels','0339','dumbbell lying femoral','a9080ed0e85e74a51994b33dd93ffaa7305bf3e5cf2e89d1aa3f685e6f5e8ff0',6,'warmup','skill','balance-agility','coordination,strength_endurance','pull,brace','hamstrings,hip-flexors,core','alternating','sagittal',1,'mat','low','low','low'),
  ('switch','0371','dumbbell plyo squat','b3df813f98fbb4189d3e5e21e55a6c6ace4504b16543a24322a72d45af0fff17',12,'main','skill','balance-agility','balance,coordination','jump,land,balance','quadriceps,glutes,calves,ankles-feet','alternating','sagittal',1,'','medium','medium','low'),
  ('goblet','0413','dumbbell goblet squat','7905f28d6ed683372250f57f9d3532c3f4bfdfdd37e177b6b376aa6be469ac6b',14,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core,upper-back','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('sidehold','2803','dumbbell supported squat','07342ef8cdb4d659b8d47f31f5394b216a996c5c95a9565eb610d04adcb1a39b',14,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('lift','0300','dumbbell deadlift','9332ab1382692a8198a81e66e1c3476e20228871ca4bebc3e2643c6b400ad446',16,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,quadriceps,core,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('pause','0434','dumbbell straight leg deadlift','e41bd98f9a5317c5c054d629a70671b361678716ae7947fa08915fb3e6fdd6b4',16,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,core,lower-back,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('sumo','2808','dumbbell sumo pull through','5b115a442cf5db833ecc19947b7ef4fa05e46d9971ede3a96ec799dce1b27ccf',16,'main','strength','strength','strength','hinge,squat','glutes,adductors,quadriceps,hamstrings,core','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('lunge','0336','dumbbell lunge','0c8e4497f8197d7da03a901e34aab8752674f348da0cd2b933e7595eb639f72a',16,'main','strength','strength','strength','lunge,balance','glutes,quadriceps,hamstrings,core','alternating','sagittal',1,'external-dumbbell','low','medium','low'),
  ('farmer','2133','farmers walk','4d20f12f8d2d2e947afe8790a4a63eeb0d65650a04a75601e97c755023f76589',14,'main','strength','carry-lift','grip,strength_endurance','carry,walk,brace','forearms-grip,core,upper-back,quadriceps,glutes','locomotion','sagittal',1,'external-dumbbell','low','medium','low'),
  ('raise','0417','dumbbell standing calf raise','937ef892c27f621c2ca868533eaa473d4a188e86e92618fd8a382edc85cbf051',14,'main','strength','strength','strength','balance,brace','calves,ankles-feet,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('sitboth','1379','dumbbell seated calf raise','fc1e167ed1509c76cb5f6a1695ca7bc00bbb1fec880717952b758531613c400f',14,'main','strength','strength','strength','brace','calves,ankles-feet','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('sitsingle','0400','dumbbell seated one leg calf raise - palm up','dc3ad74f65a81c0746c90ebe048390c948c4746d0aa12ce27da50aeb16d4cd45',14,'main','strength','strength','strength','brace','calves,ankles-feet','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('sitstep','UoX77uR','dumbbell seated one leg calf raise - hammer grip deep','be19e46591a107036dfab461facc4415cb8e074ad7231157cc575dfd11e6229a',16,'main','strength','strength','strength','brace','calves,ankles-feet','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('stepheel','0409','dumbbell single leg calf raise','db182d5e05ea60d4ffda01c1973459e8464da704d1322188ee7110b83e96d8d5',16,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','unilateral','sagittal',1,'external-dumbbell,box,wall','low','medium','low'),
  ('floorheel','DICPHtq','targeted style single leg calf raise (on a dumbbell)','65bbc335689e52d4130a3f7e20f1c1806d799d26fcf0cc87a2ea5a3190a01b54',16,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','unilateral','sagittal',1,'external-dumbbell,wall','low','medium','low'),
  ('wallroll','1382','exercise ball on the wall calf raise','758702c2254f652dc0964e5be4bf2e2f64cd56b7b8601fab85c591dabc4466f3',14,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('wallhold','3240','exercise ball on the wall calf raise (tennis ball between knees)','d6453cfba776cf954c0530fef1818cec111789a085c472818c58643462fc0b9f',16,'main','strength','strength','strength','balance,brace','calves,adductors,ankles-feet,core','bilateral','sagittal',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('hingebox','2805','dumbbell single leg deadlift with stepbox support','c3c607ce4ed4925ff83966da382f68f2baab3df3a4b3dda58e21ce3bb3fe2d52',16,'main','strength','strength','strength','hinge,balance','glutes,hamstrings,core,lower-back','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('onesquat','0410','dumbbell single leg squat','97a25b296ef08c06fdf718b2a826b64906c8f35d2da364b5c9647a849bb0de84',18,'main','strength','strength','strength','squat,balance','quadriceps,glutes,core,ankles-feet','unilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('stepknee','2812','dumbbell step-up split squat','8a9e33e937251cd476dcd04ec5ca3750712e8e7791f68574d73dd52b27d3f0f3',16,'main','strength','strength','strength','climb,balance,brace','glutes,quadriceps,hip-flexors,core','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('stepcurl','1684','dumbbell step up single leg balance with bicep curl - chair variation','ee15ee5d51502a4b450cf10c7b8696c4fa9e2d4de4a671bb1f9556039f3b884d',18,'main','strength','strength','strength','climb,balance,pull','glutes,quadriceps,biceps,hip-flexors,core','alternating','sagittal',1,'external-dumbbell,box','low','high','low'),
  ('curl','1658','dumbbell lunge with bicep curl','fe61e8e6763e6cb60429909ba972827637c0bf8cb550306f0e3148f11092db6d',16,'main','strength','strength','strength','lunge,pull','glutes,quadriceps,biceps,core','alternating','sagittal',1,'external-dumbbell','low','medium','low'),
  ('bowling','1651','dumbbell bicep curl lunge with bowling motion','b9cf5ca90e71325dbd20348cbe7ec1fd663c10238ee09b112002f05cd690fc08',18,'main','strength','strength','strength','lunge,pull,rotate','glutes,quadriceps,biceps,obliques,core','alternating','multiplanar',1,'external-dumbbell','low','high','low'),
  ('extend','1732','dumbbell forward lunge triceps extension','2ed2dfcbd5964329fe1087b095eafcbbf0b108348dc342375fb15949f6776691',18,'main','strength','strength','strength','lunge,push','triceps,shoulders,glutes,quadriceps,core','unilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('cross','0777','spell caster','46c41dd1397ef8aabcec572689accd6169f7396658c64357edc35b2001917159',16,'main','strength','core','strength_endurance,strength','hinge,rotate','obliques,core,glutes,hamstrings','unilateral','multiplanar',1,'external-dumbbell','low','medium','low'),
  ('burpee','0JtKWum','dumbbell burpee','85e20fea172309bea93350674759b20d2902f81fc2f7c93b181260f083797240',18,'main','strength','strength','strength','squat,brace,hinge','full-body,quadriceps,glutes,shoulders,core','bilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('clean','0295','dumbbell clean','50d3574f888a8e6685ebe8b28b4aeb8ad8f7fa015f41e519cc0435b8b47d1261',18,'main','strength','strength','strength','hinge,pull,catch','glutes,quadriceps,hamstrings,traps,shoulders,core','bilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('drive','1700','dumbbell push press','4677059a1a81f874cd3b6c413d8b200c2382a5d850a6fe219741bd67e1be5928',18,'main','strength','strength','strength','push,squat','shoulders,triceps,glutes,quadriceps,core','bilateral','sagittal',1,'external-dumbbell','low','high','low')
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
  ('heels','de','Fersen im Liegen einzeln heranziehen','Die Beinrückseite im Wechsel aktivieren','Auf dem Rücken auf einer Matte liegen, beide Beine lang und die Arme neben dem Körper.','Eine Ferse langsam zum Gesäß ziehen und dabei das Knie zur Decke führen. Die Ferse bleibt auf der Matte.','Den Fuß wieder vorschieben und das andere Bein bewegen.','Das Becken bleibt liegen','Ohne Zusatzlast arbeiten und bei stockender Bewegung den Weg verkürzen','Die Ferse nur eine Handbreit bewegen','Die Rückbewegung verlangsamen'),
  ('heels','en','Alternating supine heel slides','Activate the backs of the legs in turn','Lie on the back on a mat with both legs long and arms by the sides.','Slowly slide one heel towards the hips with the knee pointing up. Keep the heel on the mat.','Slide the foot back out and change legs.','Keep the pelvis down','Use no added weight and shorten the slide if it catches','Move the heel just a hand span','Slow the return'),
  ('switch','de','Kleiner Wechselsprung in den Schrittstand','Nach einem Fußwechsel leise und stabil landen','Auf griffigem ebenem Boden ohne Gewicht einen kurzen Schrittstand einnehmen und beide Knie leicht beugen.','Niedrig abspringen und in der Luft den vorderen Fuß wechseln.','Mit weichen Knien im neuen Schrittstand landen und vor dem nächsten Versuch stehen bleiben.','Die Füße halten seitlichen Abstand','Nur unter direkter Aufsicht nach sicherer beidbeiniger Landung üben und bei Wackeln zum Schritt wechseln','Die Füße nacheinander umsetzen','Die Landung länger halten'),
  ('switch','en','Low split-stance switch jump','Land softly and steadily after changing the lead foot','Take a short split stance on level grippy ground without weights and soften both knees.','Make a small jump and switch the lead foot in the air.','Land with soft knees in the new split stance and settle before the next attempt.','Keep space between the feet sideways','Require direct supervision and a steady two-foot landing first and switch to stepping if unsteady','Move one foot at a time','Hold the landing longer'),
  ('goblet','de','Kniebeuge mit einer Kurzhantel vor der Brust','Die Kniebeuge mit körpernaher Last stabilisieren','Eine leichte Kurzhantel mit beiden Händen senkrecht vor der Brust sichern und die Füße schulterbreit aufstellen.','Knie und Hüften beugen und das Becken nur so weit absenken, wie beide Füße flach stehen.','Den Boden gleichmäßig wegdrücken und wieder aufrichten.','Die Knie folgen den Fußspitzen','Nur nach stabiler freier Kniebeuge und mit sicherem Griff unter direkter Aufsicht üben','Die Arme ohne Gewicht vor der Brust halten','Unten kurz innehalten'),
  ('goblet','en','Dumbbell goblet squat','Keep a squat stable with a load close to the body','Secure one light dumbbell vertically at the chest in both hands and stand with feet shoulder width apart.','Bend knees and hips and lower only as far as both feet stay flat.','Press evenly into the ground and stand tall again.','Track knees over toes','Require a steady unloaded squat, a secure grip and direct supervision','Hold the arms at chest height without a weight','Pause briefly at the bottom'),
  ('sidehold','de','Kniebeuge mit zwei Kurzhanteln an den Seiten','Die Beine bei gleichmäßiger Last kräftigen','Aufrecht stehen und in jeder Hand eine leichte Kurzhantel außen neben dem Oberschenkel halten.','Beide Knie beugen und das Becken kontrolliert senken, während die Hanteln neben den Beinen bleiben.','Beide Füße gleich belasten und aufstehen.','Die Arme lang lassen','Erst nach sicherer Kniebeuge ohne Last unter direkter Aufsicht beginnen und bei Kontakt mit den Knien stoppen','Nur wenig in die Knie gehen','Langsamer absenken'),
  ('sidehold','en','Squat with two dumbbells at the sides','Strengthen the legs under an even load','Stand tall holding one light dumbbell in each hand outside the thighs.','Bend both knees and lower the hips smoothly with the weights beside the legs.','Keep pressure even through both feet and stand up.','Keep the arms long','Require a steady unloaded squat and direct supervision and stop if the weights contact the knees','Use a shallow bend','Lower more slowly'),
  ('lift','de','Kreuzheben mit zwei Kurzhanteln und Kniebeugung','Knie und Hüften beim Heben gemeinsam strecken','Hüftbreit stehen und zwei leichte Kurzhanteln seitlich neben den Oberschenkeln halten.','Die Hüfte zurückführen und beide Knie beugen, bis die Hanteln neben den Knien hängen.','Beine und Hüften gemeinsam strecken und aufrecht enden.','Den Rücken ruhig und lang halten','Nur unter direkter Aufsicht nach sicherer Hüftbeugung ohne Last trainieren und bei rundem Rücken abbrechen','Nur bis zur Mitte der Oberschenkel absenken','Mit gleichmäßigem Tempo heben und senken'),
  ('lift','en','Two-dumbbell deadlift with knee bend','Extend knees and hips together while lifting','Stand with feet hip width apart holding two light dumbbells at the sides of the thighs.','Send hips back and bend both knees until the weights hang beside the knees.','Extend knees and hips together to finish upright.','Keep the back long and steady','Require direct supervision and a steady unloaded hinge and stop if the back rounds','Lower only to mid-thigh','Match the lifting and lowering tempo'),
  ('pause','de','Hüftbeuge mit Kurzhanteln und Haltepunkt','Die Beinrückseite bei gleichbleibendem Kniewinkel belasten','Zwei leichte Kurzhanteln vor den Oberschenkeln halten und die Knie leicht beugen.','Die Hüfte nach hinten führen, die Hanteln eng an den Beinen bis knapp über die Knie senken und kurz anhalten.','Aus der Hüfte in den Stand zurückkehren.','Die Knie bleiben weich und ändern ihren Winkel kaum','Unter direkter Aufsicht erst nach sicherer Hüftbeugung üben und vor starkem Zug umkehren','Den Haltepunkt höher setzen','Etwas langsamer zum Haltepunkt gehen'),
  ('pause','en','Paused dumbbell hip hinge','Load the hamstrings with a nearly constant knee angle','Hold two light dumbbells in front of the thighs and soften the knees.','Send the hips back, slide the weights close to the legs to just above knee level and pause briefly.','Extend the hips to return to standing.','Keep the knees soft with very little change in angle','Require direct supervision and a steady hinge first and reverse before a strong stretch','Pause higher up','Move more slowly into the pause'),
  ('sumo','de','Breites Kreuzheben mit einer Kurzhantel','Die Hüfte aus dem breiten Stand strecken','Mit leicht ausgedrehten Füßen breit stehen und eine leichte Kurzhantel mit beiden Händen mittig vor dem Körper halten.','Knie in Fußrichtung beugen, die Hüfte zurückführen und die Hantel mit langen Armen zwischen die Knie senken.','Die Hüfte strecken und die Hantel ruhig unter den Händen hängen lassen.','Die Hantel bleibt zwischen den Beinen','Unter direkter Aufsicht erst nach sicherem breitem Stand üben und bei Pendeln anhalten','Den Weg verkürzen','Die untere Position kurz halten'),
  ('sumo','en','Wide-stance single-dumbbell deadlift','Extend the hips from a wide stance','Stand wide with toes slightly turned out and hold one light dumbbell centrally in both hands.','Bend knees in line with toes, send hips back and lower the weight between the knees with long arms.','Extend the hips and let the weight hang quietly below the hands.','Keep the weight between the legs','Require direct supervision and a steady wide stance first and stop if the load swings','Shorten the range','Pause briefly at the bottom'),
  ('lunge','de','Ausfallschritte vorwärts mit zwei Kurzhanteln','Beim Abbremsen die Beinachse halten','Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und den Weg nach vorne frei halten.','Einen Fuß nach vorne setzen und beide Knie kontrolliert beugen. Die Hanteln bleiben seitlich.','Über den ganzen vorderen Fuß zurückdrücken und die Seite wechseln.','Das vordere Knie folgt der Fußspitze','Nur unter direkter Aufsicht nach sicheren Ausfallschritten ohne Last üben und bei Gleichgewichtsverlust stoppen','Im kurzen Schrittstand bleiben','Langsamer in den Schritt absenken'),
  ('lunge','en','Alternating forward dumbbell lunges','Control knee alignment while slowing down','Stand tall with a light dumbbell in each hand and clear space ahead.','Step forward and bend both knees with control. Keep the weights at the sides.','Push back through the whole front foot and switch sides.','Track the front knee over the toes','Require direct supervision and steady unloaded lunges and stop if balance is lost','Stay in a short split stance','Lower into the lunge more slowly'),
  ('farmer','de','Gehen mit zwei Kurzhanteln','Griff und Rumpf beim Tragen stabil halten','Am Beginn einer freien geraden Bahn mit je einer leichten Kurzhantel neben den Oberschenkeln stehen.','Mit kleinen gleichmäßigen Schritten geradeaus gehen und beide Hanteln ruhig tragen.','Vor dem Bahnende anhalten und beide Hanteln mit gebeugten Knien und Hüften kontrolliert abstellen.','Beide Schultern auf gleicher Höhe halten','Unter direkter Aufsicht erst nach sicherer Aufnahme üben und vor nachlassendem Griff absetzen','Eine kürzere Strecke gehen','Die Schritte noch gleichmäßiger setzen'),
  ('farmer','en','Farmer walk with two dumbbells','Maintain grip and trunk stability while carrying','Stand at the start of a clear straight lane with one light dumbbell beside each thigh.','Walk straight ahead in short even steps and keep both weights steady.','Stop before the end of the lane and bend hips and knees to set down both weights with control.','Keep the shoulders level','Require direct supervision and a secure pickup first and set down before grip fades','Walk a shorter distance','Make the steps more even'),
  ('raise','de','Wadenheben im Stand mit zwei Kurzhanteln','Beide Fersen unter gleichmäßiger Last anheben','Hüftbreit auf festem Boden stehen und je eine leichte Kurzhantel neben dem Körper halten.','Beide Fersen langsam heben und den Druck gleichmäßig über die Fußballen verteilen.','Beide Fersen gleichzeitig und leise wieder absetzen.','Die Knöchel bleiben aufrecht','Nur unter direkter Aufsicht nach stabilem Wadenheben ohne Last üben und bei Schwanken aufhören','Ohne Hanteln üben','Oben kurz ruhig bleiben'),
  ('raise','en','Standing calf raise with two dumbbells','Lift both heels under an even load','Stand with feet hip width apart on firm ground holding a light dumbbell at each side.','Raise both heels slowly with even pressure through the balls of the feet.','Lower both heels together and touch down quietly.','Keep ankles upright','Require direct supervision and a steady unloaded calf raise first and stop if swaying','Practise without weights','Pause briefly at the top'),
  ('sitboth','de','Wadenheben im Sitzen mit einer Kurzhantel','Beide Waden bei gebeugten Knien kräftigen','Auf einer standsicheren Box sitzen, beide Füße flach unter den Knien. Eine leichte Kurzhantel quer auf beiden Oberschenkeln mit beiden Händen sichern.','Beide Fersen heben und die Fußballen am Boden lassen.','Beide Fersen langsam zurück auf den Boden führen.','Die Hantel bleibt deutlich hinter den Kniescheiben','Unter direkter Aufsicht die Box prüfen und bei Druck oder Verrutschen die Hantel abnehmen','Ohne Zusatzlast beginnen','Oben kurz halten'),
  ('sitboth','en','Seated two-leg calf raise with one dumbbell','Strengthen both calves with knees bent','Sit on a stable box with both feet flat under the knees. Secure one light dumbbell across both thighs with both hands.','Lift both heels while keeping the balls of the feet down.','Lower both heels slowly back to the ground.','Keep the dumbbell well back from the kneecaps','Check the box under direct supervision and remove the load if it slips or presses uncomfortably','Start without added load','Hold briefly at the top'),
  ('sitsingle','de','Einseitiges Wadenheben im Sitzen am Boden','Eine Wade bei gebeugtem Knie gezielt einsetzen','Auf einer festen Box sitzen und beide Füße aufstellen. Eine leichte Kurzhantel mit beiden Händen auf dem rechten Oberschenkel sichern.','Nur die rechte Ferse anheben und den linken Fuß flach stehen lassen.','Die rechte Ferse senken und die Hantel vor dem Seitenwechsel abnehmen.','Das Gewicht liegt auf dem Oberschenkel mit Abstand zum Knie','Nur unter direkter Aufsicht nach sicherem beidbeinigem Wadenheben üben und bei Druck die Last entfernen','Ohne Hantel arbeiten','Langsam bis zum Boden zurückkehren'),
  ('sitsingle','en','Seated single-leg calf raise from floor level','Isolate one calf with a bent knee','Sit on a firm box with both feet down. Secure one light dumbbell on the right thigh with both hands.','Raise only the right heel and keep the left foot flat.','Lower the right heel and remove the weight before changing sides.','Rest the weight on the thigh away from the knee','Require direct supervision and a steady two-leg calf raise first and remove the weight if pressure is uncomfortable','Work without the weight','Return to the floor slowly'),
  ('sitstep','de','Einseitiges Wadenheben im Sitzen auf einer Stufe','Die Ferse über eine kleine Stufenkante führen','Auf einer festen Box sitzen und den rechten Vorfuß auf eine zweite flache rutschfeste Box setzen. Eine leichte Kurzhantel auf dem rechten Oberschenkel mit beiden Händen sichern.','Die freie rechte Ferse heben und den linken Fuß flach auf dem Boden lassen.','Die Ferse langsam bis auf Höhe der Kante senken und vor dem Wechsel die Last abnehmen.','Die Hantel liegt deutlich hinter dem Knie','Beide Boxen und den Halt des Vorfußes unter direkter Aufsicht prüfen und bei Rutschen abbrechen','Auf ebenem Boden beginnen','Oben kurz halten'),
  ('sitstep','en','Seated single-leg calf raise on a low step','Control heel travel over a low edge','Sit on a firm box and place the right forefoot on a second low non-slip box. Secure a light dumbbell on the right thigh with both hands.','Lift the free right heel and keep the left foot flat on the ground.','Lower the heel slowly to edge height and remove the weight before switching.','Keep the dumbbell well back from the knee','Check both boxes and forefoot contact under direct supervision and stop if slipping','Start at ground level','Pause briefly at the top'),
  ('stepheel','de','Einbeiniges Wadenheben mit Kurzhantel an einer Stufe','Die Ferse mit einer Hand an der Wand stabil führen','Die linke Hand an eine feste Wand legen und rechts eine leichte Kurzhantel halten. Den rechten Vorfuß sicher auf eine niedrige Box setzen und den linken Fuß leicht anheben.','Die rechte Ferse langsam heben und die Wand zur Balance nutzen.','Die Ferse bis zur Oberkante der Box senken und beide Füße vor dem Wechsel sicher aufstellen.','Die Stützhand bleibt an der Wand','Nur nach sicherem Wadenheben am Boden unter direkter Aufsicht üben und bei rutschender Box sofort stoppen','Mit beiden Füßen am Boden üben','Die Endposition kurz halten'),
  ('stepheel','en','Wall-supported single-leg dumbbell calf raise on a step','Steady a heel lift with one hand against a wall','Place the left hand on a solid wall and hold a light dumbbell in the right hand. Plant the right forefoot securely on a low box and lift the left foot slightly.','Raise the right heel slowly with wall support.','Lower the heel to the top edge of the box and secure both feet before switching.','Keep the support hand on the wall','Require direct supervision and steady calf raises at floor level first and stop immediately if the box moves','Use both feet at floor level','Pause briefly at the top'),
  ('floorheel','de','Einbeiniges Wadenheben mit Kurzhantel am Boden','Das Sprunggelenk beim einseitigen Abdrücken stabilisieren','Auf ebenem Boden mit links an der Wand abstützen, rechts eine leichte Kurzhantel halten und den linken Fuß knapp anheben.','Den rechten Fußballen belasten und die Ferse ruhig heben.','Die rechte Ferse vollständig absetzen und vor dem Wechsel beide Füße aufstellen.','Der Standfuß bleibt direkt auf festem Boden','Unter direkter Aufsicht erst nach stabiler einbeiniger Ausführung ohne Gewicht üben und bei Wackeln stoppen','Beide Füße belasten','Langsamer absenken'),
  ('floorheel','en','Wall-supported single-leg dumbbell calf raise on flat ground','Steady the ankle during a single-leg push','Stand on level ground with the left hand on a wall, a light dumbbell in the right hand and the left foot just clear of the ground.','Press through the ball of the right foot and lift the heel steadily.','Lower the right heel fully and put both feet down before switching.','Keep the supporting foot directly on firm ground','Require a steady unloaded single-leg raise and direct supervision and stop if unsteady','Use both feet','Lower more slowly'),
  ('wallroll','de','Wadenheben mit Rücken am Gymnastikball','Beide Fersen mit leichtem Ballkontakt gleichmäßig heben','Einen Gymnastikball zwischen Rücken und fester Wand halten und beide Füße etwas nach vorne setzen.','Beide Fersen langsam heben und den Ball am Rücken leicht mitrollen lassen.','Die Fersen wieder vollständig absenken und den Ball sichern.','Die Füße bleiben parallel','Unter direkter Aufsicht erst nach stabilem Wadenheben üben und bei wegrutschendem Ball anhalten','Fersen nur wenig heben','Oben kurz ruhig bleiben'),
  ('wallroll','en','Calf raise with a stability ball against a wall','Raise both heels evenly with light ball contact','Hold a stability ball between the back and a solid wall and step both feet slightly forward.','Lift both heels slowly and let the ball roll slightly with the back.','Lower the heels fully and secure the ball.','Keep both feet parallel','Require direct supervision and a steady calf raise first and stop if the ball slips','Lift the heels just a little','Pause briefly at the top'),
  ('wallhold','de','Wadenheben an der Wand mit zwei Bällen','Die Knie beim Abdrücken parallel führen','Einen Gymnastikball zwischen Rücken und Wand halten. Einen kleinen Schaumstoffball locker zwischen die Knie nehmen und beide Füße etwas nach vorne setzen.','Beide Fersen langsam anheben und den kleinen Ball ohne kräftigen Druck halten.','Beide Fersen senken und zuerst den kleinen Ball herausnehmen.','Die Knie zeigen über die Fußspitzen','Nur nach sicherer Ausführung mit einem Ball unter direkter Aufsicht üben und beim Verrutschen eines Balls stoppen','Nur den großen Ball verwenden','Die Fersen langsamer senken'),
  ('wallhold','en','Wall calf raise with a stability ball and a foam ball','Keep the knees aligned during the heel lift','Place a stability ball between back and wall. Hold a small foam ball gently between the knees and step both feet slightly forward.','Raise both heels slowly and keep the small ball in place with gentle contact.','Lower both heels and remove the small ball first.','Track knees over toes','Require direct supervision and a steady one-ball version first and stop if either ball shifts out of place','Use just the large ball','Lower the heels more slowly'),
  ('hingebox','de','Hüftbeuge mit hinterem Fuß auf niedriger Box','Das vordere Bein bei der Hüftstreckung belasten','Rechts vor einer niedrigen Box stehen, die linken Zehen hinten auf der Box abstützen und rechts eine leichte Kurzhantel halten.','Die Hüfte zurückführen und die Hantel eng am rechten Bein bis zum Knie absenken. Der hintere Fuß behält Kontakt.','Über den rechten Fuß aufrichten und vor dem Seitenwechsel die Last absetzen.','Beide Beckenseiten bleiben auf gleicher Höhe','Nur unter direkter Aufsicht mit fester Box und sicherer Hüftbeugung üben und bei Wackeln stoppen','Hintere Zehen am Boden aufsetzen','Den Rückweg verlangsamen'),
  ('hingebox','en','Dumbbell hinge with rear foot on a low box','Load the front leg during hip extension','Stand on the right foot in front of a low box, rest the left toes behind on the box and hold a light dumbbell in the right hand.','Send the hips back and lower the weight close to the right leg to knee height. Maintain rear foot contact.','Stand through the right foot and set down the weight before switching.','Keep both sides of the pelvis level','Require direct supervision, a stable box and a steady hinge and stop if unsteady','Rest the rear toes on the ground','Slow the return'),
  ('onesquat','de','Flache einbeinige Kniebeuge mit zwei Kurzhanteln','Einbeiniges Abbremsen unter kleiner Last kontrollieren','Je eine sehr leichte Kurzhantel seitlich halten und einen Fuß knapp vor dem Körper anheben.','Das Standbein leicht beugen und die Hüfte nur wenig zurücksetzen. Der freie Fuß bleibt tief.','Über den ganzen Standfuß aufrichten und beide Füße sicher aufstellen.','Das Standknie folgt dem Fuß','Nur nach stabiler einbeiniger Kniebeuge ohne Last unter direkter Aufsicht üben und bei seitlichem Kippen stoppen','Die freie Ferse leicht aufsetzen','Den kleinen Bewegungsweg langsamer ausführen'),
  ('onesquat','en','Shallow single-leg squat with two dumbbells','Control single-leg braking with a small load','Hold a very light dumbbell at each side and lift one foot just off the ground in front.','Bend the standing knee slightly and sit back a little. Keep the free foot low.','Rise through the entire standing foot and plant both feet securely.','Keep the standing knee over the foot','Require a steady unloaded single-leg squat and direct supervision and stop if tilting sideways','Rest the free heel lightly','Slow the short movement'),
  ('stepknee','de','Aufstieg mit zwei Kurzhanteln und Kniehub','Das freie Knie nach dem Aufstieg stabil anheben','Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen und je eine leichte Kurzhantel seitlich halten.','Über den rechten Fuß aufsteigen und das linke Knie leicht anheben.','Den linken Fuß kontrolliert zum Boden führen und dann die Seite wechseln.','Den Blick nach vorne richten','Die Box prüfen und erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht beginnen','Den freien Fuß neben dem Standfuß aufsetzen','Den Kniehub kurz halten'),
  ('stepknee','en','Two-dumbbell step-up with knee lift','Steady the free knee after stepping up','Plant the whole right foot on a low non-slip box with one light dumbbell at each side.','Step up through the right foot and raise the left knee slightly.','Return the left foot to the ground with control and then change sides.','Look straight ahead','Check the box and require a steady unloaded step-up and direct supervision','Set the free foot beside the standing foot','Pause briefly with the knee up'),
  ('stepcurl','de','Aufstieg mit Kniehub und Kurzhantelcurl','Stand und Armbeugung auf der Box koordinieren','Den ganzen rechten Fuß auf eine niedrige feste Box stellen und zwei sehr leichte Kurzhanteln seitlich halten.','Aufsteigen und das linke Knie leicht heben. Erst im sicheren Stand beide Hanteln zu den Schultern führen.','Die Arme strecken, den linken Fuß kontrolliert zum Boden senken und danach wechseln.','Die Oberarme bleiben am Rumpf','Nur unter direkter Aufsicht nach stabilem Aufstieg mit Kniehub üben und bei Wackeln den Curl weglassen','Beide Füße vor dem Curl auf die Box stellen','Die Hanteln langsamer absenken'),
  ('stepcurl','en','Step-up with knee lift and dumbbell curl','Coordinate balance and elbow flexion on the box','Place the whole right foot on a low stable box with two very light dumbbells at the sides.','Step up and lift the left knee slightly. Once steady, curl both weights towards the shoulders.','Straighten the arms, lower the left foot to the ground with control and switch sides.','Keep upper arms close to the trunk','Require direct supervision and a stable step-up with knee lift first and skip the curl if unsteady','Plant both feet on the box before curling','Lower the weights more slowly'),
  ('curl','de','Ausfallschritte mit beidarmigem Kurzhantelcurl','Beinschritt und Armbeugung verbinden','Mit je einer leichten Kurzhantel und den Handflächen nach vorne aufrecht stehen.','Einen kontrollierten Ausfallschritt vorwärts machen und beide Hanteln ohne Schwung zu den Schultern führen.','Die Hanteln beim Zurückdrücken senken und den vorderen Fuß wechseln.','Den Brustkorb nach vorne ausrichten','Unter direkter Aufsicht nach sicheren Einzelschritten und Curls üben und bei Schwanken abbrechen','Den Curl erst nach der Rückkehr ausführen','Die Arme langsamer strecken'),
  ('curl','en','Forward lunges with a two-arm dumbbell curl','Combine a stepping lunge with elbow flexion','Stand tall with a light dumbbell in each hand and palms facing forward.','Step into a controlled forward lunge and curl both weights towards the shoulders without swinging.','Lower the weights as you push back and switch the lead foot.','Keep the chest facing forward','Practise under direct supervision after steady lunges and curls separately and stop if swaying','Curl after returning to standing','Straighten the arms more slowly'),
  ('bowling','de','Ausfallschritt mit Curl und kleiner Brustkorbdrehung','Eine kleine Drehung im stabilen Ausfallschritt kontrollieren','Je eine sehr leichte Kurzhantel seitlich halten und einen kurzen Ausfallschritt mit rechts nach vorne machen.','Beide Hanteln zu den Schultern führen und erst im stabilen Schritt den Brustkorb wenig zum rechten Bein drehen.','Zur Mitte zurückdrehen, die Arme senken und vor dem Wechsel zurücktreten.','Becken und vorderes Knie bleiben nach vorne ausgerichtet','Nur bei sicherem Ausfallschritt mit Curl unter direkter Aufsicht üben und bei Zug im Knie sofort stoppen','Die Drehung weglassen','Vor der Drehung kurz innehalten'),
  ('bowling','en','Lunge and curl with a small chest turn','Control a small turn in a steady lunge','Hold a very light dumbbell at each side and take a short forward lunge with the right foot leading.','Curl both weights towards the shoulders and once steady turn the chest slightly towards the right leg.','Turn back to centre, lower the arms and step back before changing sides.','Keep the pelvis and front knee facing forward','Require direct supervision and a steady lunge and curl and stop immediately for knee discomfort','Omit the turn','Pause before turning'),
  ('extend','de','Trizepsstrecken im flachen Ausfallschritt','Die Arme über Kopf im stabilen Schritt strecken','Im kurzen flachen Ausfallschritt eine sehr leichte Kurzhantel mit beiden Händen sicher über dem Kopf halten.','Die Ellenbogen langsam beugen und die Hantel ein kleines Stück hinter den Kopf senken.','Die Arme ruhig strecken und das Gewicht vor dem Fußwechsel zur Brust zurückführen.','Die Rippen über dem Becken halten','Nur unter direkter Aufsicht nach sicherem Überkopfhalten und stabilem Schritt üben und bei Hohlkreuz stoppen','Ohne Gewicht im Parallelstand üben','Die Beugung verlangsamen'),
  ('extend','en','Overhead triceps extension in a shallow lunge','Extend the elbows overhead in a steady split stance','Hold one very light dumbbell securely in both hands overhead in a short shallow lunge.','Slowly bend the elbows to lower the weight a short way behind the head.','Straighten the arms smoothly and bring the weight to the chest before changing feet.','Keep the ribs over the pelvis','Require direct supervision, a steady overhead hold and a stable lunge and stop if the back arches','Practise without weight in parallel stance','Slow the elbow bend'),
  ('cross','de','Diagonale Hüftbeuge mit einer Kurzhantel','Eine kleine Rumpfdrehung beim Vorbeugen steuern','Schulterbreit mit weichen Knien stehen und rechts eine leichte Kurzhantel halten.','Die Hüfte zurückführen und die Hantel mit einer kleinen Brustkorbdrehung zum linken Knie führen.','Zur Mitte zurückkehren, aufrichten und erst im sicheren Stand die Hand wechseln.','Das Becken bleibt nach vorne ausgerichtet','Nur unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei rundem Rücken stoppen','Ohne Hantel zum anderen Oberschenkel greifen','Am Umkehrpunkt kurz halten'),
  ('cross','en','Diagonal hip hinge with one dumbbell','Control a small trunk turn during a hinge','Stand with feet shoulder width apart and knees soft holding a light dumbbell in the right hand.','Send hips back and turn the chest slightly to guide the weight towards the left knee.','Return to centre, stand upright and switch hands only once stable.','Keep the pelvis facing forward','Require direct supervision and a steady hinge first and stop if the back rounds','Reach towards the other thigh without the weight','Pause at the turning point'),
  ('burpee','de','Burpee-Vorübung mit getrenntem Kurzhantelheben','Bodenwechsel und Anheben sicher trennen','Zwei leichte sechseckige Kurzhanteln auf festem Boden außerhalb der Füße abstellen und die Hände dazwischen flach aufsetzen.','Die Füße einzeln zurück in den hohen Stütz und wieder nach vorne zwischen die Hanteln setzen.','Erst im sicheren Hockstand beide Hanteln greifen, aufstehen und die Gewichte kontrolliert wieder abstellen.','Im Stütz liegen beide Hände flach auf dem Boden','Nur unter direkter Aufsicht nach stabilem Stütz und sicherem Heben üben und bei rollenden Gewichten sofort stoppen','Ohne Last einzeln zurücksteigen','Im Stütz kurz ruhig bleiben'),
  ('burpee','en','Burpee preparation with a separate dumbbell lift','Separate floor transitions from lifting','Place two light flat-sided hex dumbbells on firm ground outside the feet and plant both palms flat between them.','Step the feet back one at a time into a high plank and then forward between the weights.','Only from a stable squat grasp both weights, stand up and lower the weights back with control.','Keep both palms flat on the ground in the plank','Require direct supervision, a steady plank and secure lifting and stop immediately if weights roll','Step back without weights','Pause in the plank'),
  ('clean','de','Umsetzen mit zwei Kurzhanteln aus dem Hang','Beide Hanteln körpernah an den Schultern aufnehmen','Zwei leichte Kurzhanteln seitlich an den Oberschenkeln halten und Hüften und Knie leicht beugen.','Die Beine und die Hüfte zügig strecken und beide Hanteln dicht am Körper nach oben führen. Die Füße bleiben am Boden.','Die Hanteln mit weichen Knien an den Schultern aufnehmen und nach sicherem Stand absenken.','Beide Handgelenke bleiben gerade','Nur nach sicherem Heben und kontrollierter Schulterablage unter direkter Aufsicht üben und bei hartem Kontakt stoppen','Die Aufnahme ohne Gewicht üben','Die Schulterposition kurz halten'),
  ('clean','en','Double dumbbell hang clean','Receive both weights close to the shoulders','Hold two light dumbbells by the thighs and bend hips and knees slightly.','Extend the hips and knees briskly and guide both weights up close to the body. Keep both feet planted.','Receive the weights at the shoulders with soft knees and lower them after finding a secure stance.','Keep both wrists straight','Require direct supervision, a secure lift and a controlled shoulder rack and stop on hard contact','Practise the catch without loads','Pause briefly at shoulder height'),
  ('drive','de','Schwungdrücken mit zwei Kurzhanteln','Den Beinschub zum Drücken nutzen','Aufrecht mit einer leichten Kurzhantel an jeder Schulter stehen und die Fläche über dem Kopf prüfen.','Beide Knie kurz beugen, die Beine strecken und beide Hanteln mit dem Beinschub gerade nach oben drücken.','Im sicheren Stand beide Hanteln kontrolliert zu den Schultern zurückführen.','Die Rippen bleiben über dem Becken','Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Ausweichen im Rücken stoppen','Den Ablauf ohne Hanteln üben','Die Rückkehr verlangsamen'),
  ('drive','en','Double dumbbell push press','Use leg drive to assist the press','Stand tall with a light dumbbell at each shoulder and check overhead clearance.','Dip both knees briefly, straighten the legs and use the drive to press both weights straight overhead.','Stand securely and guide the weights back down to the shoulders.','Keep ribs over the pelvis','Require direct supervision and a steady shoulder press first and stop if the back arches','Rehearse without weights','Slow the return')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk<>'low','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=p.code<>'farmer',supports_seconds=p.risk<>'high',supports_minutes=p.risk<>'high',supports_rounds=p.risk<>'high',
  supports_metres=p.code='farmer',default_duration_seconds=60,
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
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('sidehold','lift','pause','lunge','farmer','raise','onesquat','stepknee','stepcurl','curl','bowling','burpee','clean','drive') THEN 2
    WHEN q.seed_key='box' AND p.code='sitstep' THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('sidehold','lift','pause','lunge','farmer','raise','onesquat','stepknee','stepcurl','curl','bowling','burpee','clean','drive') THEN 2
    WHEN q.seed_key='box' AND p.code='sitstep' THEN 2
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
  ('named/elm/heels-v1.png','5c8e86988157640b085456c072b86837d8eed43ced37819cd36590ce85b9e5bf',2172,724,'dumbbell lying femoral','0339','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: af7a6fb6-0b5d-42da-91e8-8a434ab21587

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Fersen im Liegen einzeln heranziehen
Summary: Die Beinrückseite im Wechsel aktivieren
Purpose: Die Beinrückseite im Wechsel aktivieren
Setup: Auf dem Rücken auf einer Matte liegen, beide Beine lang und die Arme neben dem Körper.
Starting position: Auf dem Rücken auf einer Matte liegen, beide Beine lang und die Arme neben dem Körper.
Ordered execution: 1. Auf dem Rücken auf einer Matte liegen, beide Beine lang und die Arme neben dem Körper.
2. Eine Ferse langsam zum Gesäß ziehen und dabei das Knie zur Decke führen. Die Ferse bleibt auf der Matte.
3. Den Fuß wieder vorschieben und das andere Bein bewegen.
Finish and reset: Den Fuß wieder vorschieben und das andere Bein bewegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt liegen; Ohne Zusatzlast arbeiten und bei stockender Bewegung den Weg verkürzen
Quality criteria: Das Becken bleibt liegen. Ohne Zusatzlast arbeiten und bei stockender Bewegung den Weg verkürzen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt liegen. Die Ferse nur eine Handbreit bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Zusatzlast arbeiten und bei stockender Bewegung den Weg verkürzen.
Prerequisites: Stoppsignal verstehen. Ohne Zusatzlast arbeiten und bei stockender Bewegung den Weg verkürzen.
Fallback: Die Ferse nur eine Handbreit bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating supine heel slides
Summary: Activate the backs of the legs in turn
Purpose: Activate the backs of the legs in turn
Setup: Lie on the back on a mat with both legs long and arms by the sides.
Starting position: Lie on the back on a mat with both legs long and arms by the sides.
Ordered execution: 1. Lie on the back on a mat with both legs long and arms by the sides.
2. Slowly slide one heel towards the hips with the knee pointing up. Keep the heel on the mat.
3. Slide the foot back out and change legs.
Finish and reset: Slide the foot back out and change legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis down; Use no added weight and shorten the slide if it catches
Quality criteria: Keep the pelvis down. Use no added weight and shorten the slide if it catches.
Common mistakes and corrections: Control is lost. → Keep the pelvis down. Move the heel just a hand span.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use no added weight and shorten the slide if it catches.
Prerequisites: Understand the stop signal. Use no added weight and shorten the slide if it catches.
Fallback: Move the heel just a hand span
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view lying on back on mat throughout, legs long then one knee bent and its heel still on mat then long legs. No load or bridge.'),
  ('named/elm/switch-v1.png','6ee2b0914fee6b31f855711b0a5aa6a9a62dc0626a0c79a1b4daa1c10c629b91',2172,724,'dumbbell plyo squat','0371','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 36d343ae-7c71-4a8e-8353-0f21bb182e3c

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: medium; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Springen / Jump, Landen / Land

German exercise reference
Name: Kleiner Wechselsprung in den Schrittstand
Summary: Nach einem Fußwechsel leise und stabil landen
Purpose: Nach einem Fußwechsel leise und stabil landen
Setup: Auf griffigem ebenem Boden ohne Gewicht einen kurzen Schrittstand einnehmen und beide Knie leicht beugen.
Starting position: Auf griffigem ebenem Boden ohne Gewicht einen kurzen Schrittstand einnehmen und beide Knie leicht beugen.
Ordered execution: 1. Auf griffigem ebenem Boden ohne Gewicht einen kurzen Schrittstand einnehmen und beide Knie leicht beugen.
2. Niedrig abspringen und in der Luft den vorderen Fuß wechseln.
3. Mit weichen Knien im neuen Schrittstand landen und vor dem nächsten Versuch stehen bleiben.
Finish and reset: Mit weichen Knien im neuen Schrittstand landen und vor dem nächsten Versuch stehen bleiben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße halten seitlichen Abstand; Nur unter direkter Aufsicht nach sicherer beidbeiniger Landung üben und bei Wackeln zum Schritt wechseln
Quality criteria: Die Füße halten seitlichen Abstand. Nur unter direkter Aufsicht nach sicherer beidbeiniger Landung üben und bei Wackeln zum Schritt wechseln.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße halten seitlichen Abstand. Die Füße nacheinander umsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer beidbeiniger Landung üben und bei Wackeln zum Schritt wechseln.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer beidbeiniger Landung üben und bei Wackeln zum Schritt wechseln.
Fallback: Die Füße nacheinander umsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low split-stance switch jump
Summary: Land softly and steadily after changing the lead foot
Purpose: Land softly and steadily after changing the lead foot
Setup: Take a short split stance on level grippy ground without weights and soften both knees.
Starting position: Take a short split stance on level grippy ground without weights and soften both knees.
Ordered execution: 1. Take a short split stance on level grippy ground without weights and soften both knees.
2. Make a small jump and switch the lead foot in the air.
3. Land with soft knees in the new split stance and settle before the next attempt.
Finish and reset: Land with soft knees in the new split stance and settle before the next attempt.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep space between the feet sideways; Require direct supervision and a steady two-foot landing first and switch to stepping if unsteady
Quality criteria: Keep space between the feet sideways. Require direct supervision and a steady two-foot landing first and switch to stepping if unsteady.
Common mistakes and corrections: Control is lost. → Keep space between the feet sideways. Move one foot at a time.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady two-foot landing first and switch to stepping if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and a steady two-foot landing first and switch to stepping if unsteady.
Fallback: Move one foot at a time
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, empty hands, a very low jump between two short staggered stances with the opposite shoe leading at the end.'),
  ('named/elm/goblet-v1.png','9b5d58e19f43499c0d5968d7d6f061e43c658a01f8048d4987865c4ec894cffb',2172,724,'dumbbell goblet squat','0413','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 96c576f1-0ca8-437b-93cf-ef44781029b8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit einer Kurzhantel vor der Brust
Summary: Die Kniebeuge mit körpernaher Last stabilisieren
Purpose: Die Kniebeuge mit körpernaher Last stabilisieren
Setup: Eine leichte Kurzhantel mit beiden Händen senkrecht vor der Brust sichern und die Füße schulterbreit aufstellen.
Starting position: Eine leichte Kurzhantel mit beiden Händen senkrecht vor der Brust sichern und die Füße schulterbreit aufstellen.
Ordered execution: 1. Eine leichte Kurzhantel mit beiden Händen senkrecht vor der Brust sichern und die Füße schulterbreit aufstellen.
2. Knie und Hüften beugen und das Becken nur so weit absenken, wie beide Füße flach stehen.
3. Den Boden gleichmäßig wegdrücken und wieder aufrichten.
Finish and reset: Den Boden gleichmäßig wegdrücken und wieder aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen den Fußspitzen; Nur nach stabiler freier Kniebeuge und mit sicherem Griff unter direkter Aufsicht üben
Quality criteria: Die Knie folgen den Fußspitzen. Nur nach stabiler freier Kniebeuge und mit sicherem Griff unter direkter Aufsicht üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen den Fußspitzen. Die Arme ohne Gewicht vor der Brust halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabiler freier Kniebeuge und mit sicherem Griff unter direkter Aufsicht üben.
Prerequisites: Stoppsignal verstehen. Nur nach stabiler freier Kniebeuge und mit sicherem Griff unter direkter Aufsicht üben.
Fallback: Die Arme ohne Gewicht vor der Brust halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Dumbbell goblet squat
Summary: Keep a squat stable with a load close to the body
Purpose: Keep a squat stable with a load close to the body
Setup: Secure one light dumbbell vertically at the chest in both hands and stand with feet shoulder width apart.
Starting position: Secure one light dumbbell vertically at the chest in both hands and stand with feet shoulder width apart.
Ordered execution: 1. Secure one light dumbbell vertically at the chest in both hands and stand with feet shoulder width apart.
2. Bend knees and hips and lower only as far as both feet stay flat.
3. Press evenly into the ground and stand tall again.
Finish and reset: Press evenly into the ground and stand tall again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over toes; Require a steady unloaded squat, a secure grip and direct supervision
Quality criteria: Track knees over toes. Require a steady unloaded squat, a secure grip and direct supervision.
Common mistakes and corrections: Control is lost. → Track knees over toes. Hold the arms at chest height without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded squat, a secure grip and direct supervision.
Prerequisites: Understand the stop signal. Require a steady unloaded squat, a secure grip and direct supervision.
Fallback: Hold the arms at chest height without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One dumbbell held upright in both hands at sternum, full stand then shallow squat then stand.'),
  ('named/elm/sidehold-v1.png','bf8ee95f3ad86be3f450fb0ea6c14bb4bb2523cb4da661b36cb7c51e159f7f78',2172,724,'dumbbell supported squat','2803','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 32225662-5237-4987-abb1-2ccbb5fc1d6a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit zwei Kurzhanteln an den Seiten
Summary: Die Beine bei gleichmäßiger Last kräftigen
Purpose: Die Beine bei gleichmäßiger Last kräftigen
Setup: Aufrecht stehen und in jeder Hand eine leichte Kurzhantel außen neben dem Oberschenkel halten.
Starting position: Aufrecht stehen und in jeder Hand eine leichte Kurzhantel außen neben dem Oberschenkel halten.
Ordered execution: 1. Aufrecht stehen und in jeder Hand eine leichte Kurzhantel außen neben dem Oberschenkel halten.
2. Beide Knie beugen und das Becken kontrolliert senken, während die Hanteln neben den Beinen bleiben.
3. Beide Füße gleich belasten und aufstehen.
Finish and reset: Beide Füße gleich belasten und aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme lang lassen; Erst nach sicherer Kniebeuge ohne Last unter direkter Aufsicht beginnen und bei Kontakt mit den Knien stoppen
Quality criteria: Die Arme lang lassen. Erst nach sicherer Kniebeuge ohne Last unter direkter Aufsicht beginnen und bei Kontakt mit den Knien stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme lang lassen. Nur wenig in die Knie gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Kniebeuge ohne Last unter direkter Aufsicht beginnen und bei Kontakt mit den Knien stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Kniebeuge ohne Last unter direkter Aufsicht beginnen und bei Kontakt mit den Knien stoppen.
Fallback: Nur wenig in die Knie gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Squat with two dumbbells at the sides
Summary: Strengthen the legs under an even load
Purpose: Strengthen the legs under an even load
Setup: Stand tall holding one light dumbbell in each hand outside the thighs.
Starting position: Stand tall holding one light dumbbell in each hand outside the thighs.
Ordered execution: 1. Stand tall holding one light dumbbell in each hand outside the thighs.
2. Bend both knees and lower the hips smoothly with the weights beside the legs.
3. Keep pressure even through both feet and stand up.
Finish and reset: Keep pressure even through both feet and stand up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the arms long; Require a steady unloaded squat and direct supervision and stop if the weights contact the knees
Quality criteria: Keep the arms long. Require a steady unloaded squat and direct supervision and stop if the weights contact the knees.
Common mistakes and corrections: Control is lost. → Keep the arms long. Use a shallow bend.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded squat and direct supervision and stop if the weights contact the knees.
Prerequisites: Understand the stop signal. Require a steady unloaded squat and direct supervision and stop if the weights contact the knees.
Fallback: Use a shallow bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells hang at the outer thighs throughout. Stand then squat with upright torso then stand.'),
  ('named/elm/lift-v1.png','96dab0fc4e2f997df8edda8f458260a33369779c11ad8d01f145bcc464fa7cf8',2172,724,'dumbbell deadlift','0300','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 16b00037-6b61-49b2-a59c-1a95c5662cc8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kreuzheben mit zwei Kurzhanteln und Kniebeugung
Summary: Knie und Hüften beim Heben gemeinsam strecken
Purpose: Knie und Hüften beim Heben gemeinsam strecken
Setup: Hüftbreit stehen und zwei leichte Kurzhanteln seitlich neben den Oberschenkeln halten.
Starting position: Hüftbreit stehen und zwei leichte Kurzhanteln seitlich neben den Oberschenkeln halten.
Ordered execution: 1. Hüftbreit stehen und zwei leichte Kurzhanteln seitlich neben den Oberschenkeln halten.
2. Die Hüfte zurückführen und beide Knie beugen, bis die Hanteln neben den Knien hängen.
3. Beine und Hüften gemeinsam strecken und aufrecht enden.
Finish and reset: Beine und Hüften gemeinsam strecken und aufrecht enden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken ruhig und lang halten; Nur unter direkter Aufsicht nach sicherer Hüftbeugung ohne Last trainieren und bei rundem Rücken abbrechen
Quality criteria: Den Rücken ruhig und lang halten. Nur unter direkter Aufsicht nach sicherer Hüftbeugung ohne Last trainieren und bei rundem Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken ruhig und lang halten. Nur bis zur Mitte der Oberschenkel absenken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer Hüftbeugung ohne Last trainieren und bei rundem Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer Hüftbeugung ohne Last trainieren und bei rundem Rücken abbrechen.
Fallback: Nur bis zur Mitte der Oberschenkel absenken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell deadlift with knee bend
Summary: Extend knees and hips together while lifting
Purpose: Extend knees and hips together while lifting
Setup: Stand with feet hip width apart holding two light dumbbells at the sides of the thighs.
Starting position: Stand with feet hip width apart holding two light dumbbells at the sides of the thighs.
Ordered execution: 1. Stand with feet hip width apart holding two light dumbbells at the sides of the thighs.
2. Send hips back and bend both knees until the weights hang beside the knees.
3. Extend knees and hips together to finish upright.
Finish and reset: Extend knees and hips together to finish upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long and steady; Require direct supervision and a steady unloaded hinge and stop if the back rounds
Quality criteria: Keep the back long and steady. Require direct supervision and a steady unloaded hinge and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the back long and steady. Lower only to mid-thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded hinge and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded hinge and stop if the back rounds.
Fallback: Lower only to mid-thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells, one at each side. Stand then hip hinge with bent knees and weights beside knees then stand.'),
  ('named/elm/pause-v1.png','509c91deee00985b05f05687432e868ede122d95d7063d4adbbfcaaf60788287',2172,724,'dumbbell straight leg deadlift','0434','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 03b57b89-0530-4b35-b842-c0765c9888ac

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit Kurzhanteln und Haltepunkt
Summary: Die Beinrückseite bei gleichbleibendem Kniewinkel belasten
Purpose: Die Beinrückseite bei gleichbleibendem Kniewinkel belasten
Setup: Zwei leichte Kurzhanteln vor den Oberschenkeln halten und die Knie leicht beugen.
Starting position: Zwei leichte Kurzhanteln vor den Oberschenkeln halten und die Knie leicht beugen.
Ordered execution: 1. Zwei leichte Kurzhanteln vor den Oberschenkeln halten und die Knie leicht beugen.
2. Die Hüfte nach hinten führen, die Hanteln eng an den Beinen bis knapp über die Knie senken und kurz anhalten.
3. Aus der Hüfte in den Stand zurückkehren.
Finish and reset: Aus der Hüfte in den Stand zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben weich und ändern ihren Winkel kaum; Unter direkter Aufsicht erst nach sicherer Hüftbeugung üben und vor starkem Zug umkehren
Quality criteria: Die Knie bleiben weich und ändern ihren Winkel kaum. Unter direkter Aufsicht erst nach sicherer Hüftbeugung üben und vor starkem Zug umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben weich und ändern ihren Winkel kaum. Den Haltepunkt höher setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Hüftbeugung üben und vor starkem Zug umkehren.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Hüftbeugung üben und vor starkem Zug umkehren.
Fallback: Den Haltepunkt höher setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Paused dumbbell hip hinge
Summary: Load the hamstrings with a nearly constant knee angle
Purpose: Load the hamstrings with a nearly constant knee angle
Setup: Hold two light dumbbells in front of the thighs and soften the knees.
Starting position: Hold two light dumbbells in front of the thighs and soften the knees.
Ordered execution: 1. Hold two light dumbbells in front of the thighs and soften the knees.
2. Send the hips back, slide the weights close to the legs to just above knee level and pause briefly.
3. Extend the hips to return to standing.
Finish and reset: Extend the hips to return to standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees soft with very little change in angle; Require direct supervision and a steady hinge first and reverse before a strong stretch
Quality criteria: Keep the knees soft with very little change in angle. Require direct supervision and a steady hinge first and reverse before a strong stretch.
Common mistakes and corrections: Control is lost. → Keep the knees soft with very little change in angle. Pause higher up.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady hinge first and reverse before a strong stretch.
Prerequisites: Understand the stop signal. Require direct supervision and a steady hinge first and reverse before a strong stretch.
Fallback: Pause higher up
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side angle. Two dumbbells close to thighs. Stand then pause in hip hinge above knees, almost straight legs, then stand.'),
  ('named/elm/sumo-v1.png','5db3162ecd3adf1f7b300a7564e1d5d662fc1ec6403689ae1e7b384a1640dbf7',2172,724,'dumbbell sumo pull through','2808','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fe12385c-ba92-4716-bf2e-7eca26399ccc

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Hüftbeuge / Hinge, Kniebeuge / Squat

German exercise reference
Name: Breites Kreuzheben mit einer Kurzhantel
Summary: Die Hüfte aus dem breiten Stand strecken
Purpose: Die Hüfte aus dem breiten Stand strecken
Setup: Mit leicht ausgedrehten Füßen breit stehen und eine leichte Kurzhantel mit beiden Händen mittig vor dem Körper halten.
Starting position: Mit leicht ausgedrehten Füßen breit stehen und eine leichte Kurzhantel mit beiden Händen mittig vor dem Körper halten.
Ordered execution: 1. Mit leicht ausgedrehten Füßen breit stehen und eine leichte Kurzhantel mit beiden Händen mittig vor dem Körper halten.
2. Knie in Fußrichtung beugen, die Hüfte zurückführen und die Hantel mit langen Armen zwischen die Knie senken.
3. Die Hüfte strecken und die Hantel ruhig unter den Händen hängen lassen.
Finish and reset: Die Hüfte strecken und die Hantel ruhig unter den Händen hängen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hantel bleibt zwischen den Beinen; Unter direkter Aufsicht erst nach sicherem breitem Stand üben und bei Pendeln anhalten
Quality criteria: Die Hantel bleibt zwischen den Beinen. Unter direkter Aufsicht erst nach sicherem breitem Stand üben und bei Pendeln anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hantel bleibt zwischen den Beinen. Den Weg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem breitem Stand üben und bei Pendeln anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem breitem Stand üben und bei Pendeln anhalten.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-stance single-dumbbell deadlift
Summary: Extend the hips from a wide stance
Purpose: Extend the hips from a wide stance
Setup: Stand wide with toes slightly turned out and hold one light dumbbell centrally in both hands.
Starting position: Stand wide with toes slightly turned out and hold one light dumbbell centrally in both hands.
Ordered execution: 1. Stand wide with toes slightly turned out and hold one light dumbbell centrally in both hands.
2. Bend knees in line with toes, send hips back and lower the weight between the knees with long arms.
3. Extend the hips and let the weight hang quietly below the hands.
Finish and reset: Extend the hips and let the weight hang quietly below the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weight between the legs; Require direct supervision and a steady wide stance first and stop if the load swings
Quality criteria: Keep the weight between the legs. Require direct supervision and a steady wide stance first and stop if the load swings.
Common mistakes and corrections: Control is lost. → Keep the weight between the legs. Shorten the range.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady wide stance first and stop if the load swings.
Prerequisites: Understand the stop signal. Require direct supervision and a steady wide stance first and stop if the load swings.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Wide stance with ONE vertical dumbbell hanging in both hands between knees. Stand then bend hips and knees then stand.'),
  ('named/elm/lunge-v1.png','6694f1266ca951345a751e8f4f0a01a1d036a47698237147a579f3699b610c70',2172,724,'dumbbell lunge','0336','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 356f873e-d15b-443c-bd40-dca3bd5a7827

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Ausfallschritte vorwärts mit zwei Kurzhanteln
Summary: Beim Abbremsen die Beinachse halten
Purpose: Beim Abbremsen die Beinachse halten
Setup: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und den Weg nach vorne frei halten.
Starting position: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und den Weg nach vorne frei halten.
Ordered execution: 1. Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und den Weg nach vorne frei halten.
2. Einen Fuß nach vorne setzen und beide Knie kontrolliert beugen. Die Hanteln bleiben seitlich.
3. Über den ganzen vorderen Fuß zurückdrücken und die Seite wechseln.
Finish and reset: Über den ganzen vorderen Fuß zurückdrücken und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie folgt der Fußspitze; Nur unter direkter Aufsicht nach sicheren Ausfallschritten ohne Last üben und bei Gleichgewichtsverlust stoppen
Quality criteria: Das vordere Knie folgt der Fußspitze. Nur unter direkter Aufsicht nach sicheren Ausfallschritten ohne Last üben und bei Gleichgewichtsverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie folgt der Fußspitze. Im kurzen Schrittstand bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicheren Ausfallschritten ohne Last üben und bei Gleichgewichtsverlust stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicheren Ausfallschritten ohne Last üben und bei Gleichgewichtsverlust stoppen.
Fallback: Im kurzen Schrittstand bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating forward dumbbell lunges
Summary: Control knee alignment while slowing down
Purpose: Control knee alignment while slowing down
Setup: Stand tall with a light dumbbell in each hand and clear space ahead.
Starting position: Stand tall with a light dumbbell in each hand and clear space ahead.
Ordered execution: 1. Stand tall with a light dumbbell in each hand and clear space ahead.
2. Step forward and bend both knees with control. Keep the weights at the sides.
3. Push back through the whole front foot and switch sides.
Finish and reset: Push back through the whole front foot and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the front knee over the toes; Require direct supervision and steady unloaded lunges and stop if balance is lost
Quality criteria: Track the front knee over the toes. Require direct supervision and steady unloaded lunges and stop if balance is lost.
Common mistakes and corrections: Control is lost. → Track the front knee over the toes. Stay in a short split stance.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady unloaded lunges and stop if balance is lost.
Prerequisites: Understand the stop signal. Require direct supervision and steady unloaded lunges and stop if balance is lost.
Fallback: Stay in a short split stance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One dumbbell hanging from EACH hand, standing tall then forward lunge then feet together standing.'),
  ('named/elm/farmer-v1.png','c994e064c68ac98dcb24670978b834dd5fe03263fd77705bbe1e1e72e978d25b',2172,724,'farmers walk','2133','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 733c4806-dc40-494d-91cb-b0c6abd4c3ca

Category and type: carry-lift; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Tragen / Carry, Gehen / Walk

German exercise reference
Name: Gehen mit zwei Kurzhanteln
Summary: Griff und Rumpf beim Tragen stabil halten
Purpose: Griff und Rumpf beim Tragen stabil halten
Setup: Am Beginn einer freien geraden Bahn mit je einer leichten Kurzhantel neben den Oberschenkeln stehen.
Starting position: Am Beginn einer freien geraden Bahn mit je einer leichten Kurzhantel neben den Oberschenkeln stehen.
Ordered execution: 1. Am Beginn einer freien geraden Bahn mit je einer leichten Kurzhantel neben den Oberschenkeln stehen.
2. Mit kleinen gleichmäßigen Schritten geradeaus gehen und beide Hanteln ruhig tragen.
3. Vor dem Bahnende anhalten und beide Hanteln mit gebeugten Knien und Hüften kontrolliert abstellen.
Finish and reset: Vor dem Bahnende anhalten und beide Hanteln mit gebeugten Knien und Hüften kontrolliert abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern auf gleicher Höhe halten; Unter direkter Aufsicht erst nach sicherer Aufnahme üben und vor nachlassendem Griff absetzen
Quality criteria: Beide Schultern auf gleicher Höhe halten. Unter direkter Aufsicht erst nach sicherer Aufnahme üben und vor nachlassendem Griff absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern auf gleicher Höhe halten. Eine kürzere Strecke gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Aufnahme üben und vor nachlassendem Griff absetzen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Aufnahme üben und vor nachlassendem Griff absetzen.
Fallback: Eine kürzere Strecke gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Farmer walk with two dumbbells
Summary: Maintain grip and trunk stability while carrying
Purpose: Maintain grip and trunk stability while carrying
Setup: Stand at the start of a clear straight lane with one light dumbbell beside each thigh.
Starting position: Stand at the start of a clear straight lane with one light dumbbell beside each thigh.
Ordered execution: 1. Stand at the start of a clear straight lane with one light dumbbell beside each thigh.
2. Walk straight ahead in short even steps and keep both weights steady.
3. Stop before the end of the lane and bend hips and knees to set down both weights with control.
Finish and reset: Stop before the end of the lane and bend hips and knees to set down both weights with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders level; Require direct supervision and a secure pickup first and set down before grip fades
Quality criteria: Keep the shoulders level. Require direct supervision and a secure pickup first and set down before grip fades.
Common mistakes and corrections: Control is lost. → Keep the shoulders level. Walk a shorter distance.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure pickup first and set down before grip fades.
Prerequisites: Understand the stop signal. Require direct supervision and a secure pickup first and set down before grip fades.
Fallback: Walk a shorter distance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. TWO dumbbells, stand then walk then bend both hips and knees to put down a dumbbell each side.'),
  ('named/elm/raise-v1.png','57139c079ed875a633bb5d5258d1cb32595d4a80c72646dd1a8c307d7ce87951',2172,724,'dumbbell standing calf raise','0417','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d3feca1d-740b-4465-94cc-762ba6d618a1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Wadenheben im Stand mit zwei Kurzhanteln
Summary: Beide Fersen unter gleichmäßiger Last anheben
Purpose: Beide Fersen unter gleichmäßiger Last anheben
Setup: Hüftbreit auf festem Boden stehen und je eine leichte Kurzhantel neben dem Körper halten.
Starting position: Hüftbreit auf festem Boden stehen und je eine leichte Kurzhantel neben dem Körper halten.
Ordered execution: 1. Hüftbreit auf festem Boden stehen und je eine leichte Kurzhantel neben dem Körper halten.
2. Beide Fersen langsam heben und den Druck gleichmäßig über die Fußballen verteilen.
3. Beide Fersen gleichzeitig und leise wieder absetzen.
Finish and reset: Beide Fersen gleichzeitig und leise wieder absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knöchel bleiben aufrecht; Nur unter direkter Aufsicht nach stabilem Wadenheben ohne Last üben und bei Schwanken aufhören
Quality criteria: Die Knöchel bleiben aufrecht. Nur unter direkter Aufsicht nach stabilem Wadenheben ohne Last üben und bei Schwanken aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knöchel bleiben aufrecht. Ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Wadenheben ohne Last üben und bei Schwanken aufhören.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Wadenheben ohne Last üben und bei Schwanken aufhören.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing calf raise with two dumbbells
Summary: Lift both heels under an even load
Purpose: Lift both heels under an even load
Setup: Stand with feet hip width apart on firm ground holding a light dumbbell at each side.
Starting position: Stand with feet hip width apart on firm ground holding a light dumbbell at each side.
Ordered execution: 1. Stand with feet hip width apart on firm ground holding a light dumbbell at each side.
2. Raise both heels slowly with even pressure through the balls of the feet.
3. Lower both heels together and touch down quietly.
Finish and reset: Lower both heels together and touch down quietly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ankles upright; Require direct supervision and a steady unloaded calf raise first and stop if swaying
Quality criteria: Keep ankles upright. Require direct supervision and a steady unloaded calf raise first and stop if swaying.
Common mistakes and corrections: Control is lost. → Keep ankles upright. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded calf raise first and stop if swaying.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded calf raise first and stop if swaying.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Each hand holds a dumbbell down at the side. Flat ground, both heels flat then heels lifted with toes firmly down then flat again.'),
  ('named/elm/sitboth-v1.png','65196a22dde42686bbee0a0c4bce16faf610b4d07bfa73c60300f39b1ecaec3c',2172,724,'dumbbell seated calf raise','1379','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4493b2ef-e044-44b7-b0d3-359533b21a1a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Wadenheben im Sitzen mit einer Kurzhantel
Summary: Beide Waden bei gebeugten Knien kräftigen
Purpose: Beide Waden bei gebeugten Knien kräftigen
Setup: Auf einer standsicheren Box sitzen, beide Füße flach unter den Knien. Eine leichte Kurzhantel quer auf beiden Oberschenkeln mit beiden Händen sichern.
Starting position: Auf einer standsicheren Box sitzen, beide Füße flach unter den Knien. Eine leichte Kurzhantel quer auf beiden Oberschenkeln mit beiden Händen sichern.
Ordered execution: 1. Auf einer standsicheren Box sitzen, beide Füße flach unter den Knien. Eine leichte Kurzhantel quer auf beiden Oberschenkeln mit beiden Händen sichern.
2. Beide Fersen heben und die Fußballen am Boden lassen.
3. Beide Fersen langsam zurück auf den Boden führen.
Finish and reset: Beide Fersen langsam zurück auf den Boden führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hantel bleibt deutlich hinter den Kniescheiben; Unter direkter Aufsicht die Box prüfen und bei Druck oder Verrutschen die Hantel abnehmen
Quality criteria: Die Hantel bleibt deutlich hinter den Kniescheiben. Unter direkter Aufsicht die Box prüfen und bei Druck oder Verrutschen die Hantel abnehmen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hantel bleibt deutlich hinter den Kniescheiben. Ohne Zusatzlast beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht die Box prüfen und bei Druck oder Verrutschen die Hantel abnehmen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht die Box prüfen und bei Druck oder Verrutschen die Hantel abnehmen.
Fallback: Ohne Zusatzlast beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-leg calf raise with one dumbbell
Summary: Strengthen both calves with knees bent
Purpose: Strengthen both calves with knees bent
Setup: Sit on a stable box with both feet flat under the knees. Secure one light dumbbell across both thighs with both hands.
Starting position: Sit on a stable box with both feet flat under the knees. Secure one light dumbbell across both thighs with both hands.
Ordered execution: 1. Sit on a stable box with both feet flat under the knees. Secure one light dumbbell across both thighs with both hands.
2. Lift both heels while keeping the balls of the feet down.
3. Lower both heels slowly back to the ground.
Finish and reset: Lower both heels slowly back to the ground.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the dumbbell well back from the kneecaps; Check the box under direct supervision and remove the load if it slips or presses uncomfortably
Quality criteria: Keep the dumbbell well back from the kneecaps. Check the box under direct supervision and remove the load if it slips or presses uncomfortably.
Common mistakes and corrections: Control is lost. → Keep the dumbbell well back from the kneecaps. Start without added load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the box under direct supervision and remove the load if it slips or presses uncomfortably.
Prerequisites: Understand the stop signal. Check the box under direct supervision and remove the load if it slips or presses uncomfortably.
Fallback: Start without added load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on box, one horizontal dumbbell secured on both thighs. Feet flat on ground, raise both heels, lower both heels.'),
  ('named/elm/sitsingle-v1.png','38c3786e516acbac094f4a737837de7e6de751876fb32cf9eab4acd983ba61ce',2172,724,'dumbbell seated one leg calf raise - palm up','0400','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 00ad0232-ded6-49e6-a116-6a92b7c6be36

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Einseitiges Wadenheben im Sitzen am Boden
Summary: Eine Wade bei gebeugtem Knie gezielt einsetzen
Purpose: Eine Wade bei gebeugtem Knie gezielt einsetzen
Setup: Auf einer festen Box sitzen und beide Füße aufstellen. Eine leichte Kurzhantel mit beiden Händen auf dem rechten Oberschenkel sichern.
Starting position: Auf einer festen Box sitzen und beide Füße aufstellen. Eine leichte Kurzhantel mit beiden Händen auf dem rechten Oberschenkel sichern.
Ordered execution: 1. Auf einer festen Box sitzen und beide Füße aufstellen. Eine leichte Kurzhantel mit beiden Händen auf dem rechten Oberschenkel sichern.
2. Nur die rechte Ferse anheben und den linken Fuß flach stehen lassen.
3. Die rechte Ferse senken und die Hantel vor dem Seitenwechsel abnehmen.
Finish and reset: Die rechte Ferse senken und die Hantel vor dem Seitenwechsel abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gewicht liegt auf dem Oberschenkel mit Abstand zum Knie; Nur unter direkter Aufsicht nach sicherem beidbeinigem Wadenheben üben und bei Druck die Last entfernen
Quality criteria: Das Gewicht liegt auf dem Oberschenkel mit Abstand zum Knie. Nur unter direkter Aufsicht nach sicherem beidbeinigem Wadenheben üben und bei Druck die Last entfernen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gewicht liegt auf dem Oberschenkel mit Abstand zum Knie. Ohne Hantel arbeiten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem beidbeinigem Wadenheben üben und bei Druck die Last entfernen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem beidbeinigem Wadenheben üben und bei Druck die Last entfernen.
Fallback: Ohne Hantel arbeiten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-leg calf raise from floor level
Summary: Isolate one calf with a bent knee
Purpose: Isolate one calf with a bent knee
Setup: Sit on a firm box with both feet down. Secure one light dumbbell on the right thigh with both hands.
Starting position: Sit on a firm box with both feet down. Secure one light dumbbell on the right thigh with both hands.
Ordered execution: 1. Sit on a firm box with both feet down. Secure one light dumbbell on the right thigh with both hands.
2. Raise only the right heel and keep the left foot flat.
3. Lower the right heel and remove the weight before changing sides.
Finish and reset: Lower the right heel and remove the weight before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the weight on the thigh away from the knee; Require direct supervision and a steady two-leg calf raise first and remove the weight if pressure is uncomfortable
Quality criteria: Rest the weight on the thigh away from the knee. Require direct supervision and a steady two-leg calf raise first and remove the weight if pressure is uncomfortable.
Common mistakes and corrections: Control is lost. → Rest the weight on the thigh away from the knee. Work without the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady two-leg calf raise first and remove the weight if pressure is uncomfortable.
Prerequisites: Understand the stop signal. Require direct supervision and a steady two-leg calf raise first and remove the weight if pressure is uncomfortable.
Fallback: Work without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, ONE dumbbell on right thigh only, both feet on ground, right heel up with toes planted, lower heel.'),
  ('named/elm/sitstep-v1.png','d495355cb9489deebc51b827d7715a85ddb7412d8e4075d33cfe4d5ec4ddb7d8',2172,724,'dumbbell seated one leg calf raise - hammer grip deep','UoX77uR','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 31786363-1bc7-4f3e-bc78-19b163f73505

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 2), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Einseitiges Wadenheben im Sitzen auf einer Stufe
Summary: Die Ferse über eine kleine Stufenkante führen
Purpose: Die Ferse über eine kleine Stufenkante führen
Setup: Auf einer festen Box sitzen und den rechten Vorfuß auf eine zweite flache rutschfeste Box setzen. Eine leichte Kurzhantel auf dem rechten Oberschenkel mit beiden Händen sichern.
Starting position: Auf einer festen Box sitzen und den rechten Vorfuß auf eine zweite flache rutschfeste Box setzen. Eine leichte Kurzhantel auf dem rechten Oberschenkel mit beiden Händen sichern.
Ordered execution: 1. Auf einer festen Box sitzen und den rechten Vorfuß auf eine zweite flache rutschfeste Box setzen. Eine leichte Kurzhantel auf dem rechten Oberschenkel mit beiden Händen sichern.
2. Die freie rechte Ferse heben und den linken Fuß flach auf dem Boden lassen.
3. Die Ferse langsam bis auf Höhe der Kante senken und vor dem Wechsel die Last abnehmen.
Finish and reset: Die Ferse langsam bis auf Höhe der Kante senken und vor dem Wechsel die Last abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hantel liegt deutlich hinter dem Knie; Beide Boxen und den Halt des Vorfußes unter direkter Aufsicht prüfen und bei Rutschen abbrechen
Quality criteria: Die Hantel liegt deutlich hinter dem Knie. Beide Boxen und den Halt des Vorfußes unter direkter Aufsicht prüfen und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hantel liegt deutlich hinter dem Knie. Auf ebenem Boden beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Boxen und den Halt des Vorfußes unter direkter Aufsicht prüfen und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Beide Boxen und den Halt des Vorfußes unter direkter Aufsicht prüfen und bei Rutschen abbrechen.
Fallback: Auf ebenem Boden beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-leg calf raise on a low step
Summary: Control heel travel over a low edge
Purpose: Control heel travel over a low edge
Setup: Sit on a firm box and place the right forefoot on a second low non-slip box. Secure a light dumbbell on the right thigh with both hands.
Starting position: Sit on a firm box and place the right forefoot on a second low non-slip box. Secure a light dumbbell on the right thigh with both hands.
Ordered execution: 1. Sit on a firm box and place the right forefoot on a second low non-slip box. Secure a light dumbbell on the right thigh with both hands.
2. Lift the free right heel and keep the left foot flat on the ground.
3. Lower the heel slowly to edge height and remove the weight before switching.
Finish and reset: Lower the heel slowly to edge height and remove the weight before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the dumbbell well back from the knee; Check both boxes and forefoot contact under direct supervision and stop if slipping
Quality criteria: Keep the dumbbell well back from the knee. Check both boxes and forefoot contact under direct supervision and stop if slipping.
Common mistakes and corrections: Control is lost. → Keep the dumbbell well back from the knee. Start at ground level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check both boxes and forefoot contact under direct supervision and stop if slipping.
Prerequisites: Understand the stop signal. Check both boxes and forefoot contact under direct supervision and stop if slipping.
Fallback: Start at ground level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view seated on a box, near toes on a second very low step. Other foot flat on ground. One dumbbell secured on near thigh. Show near heel level then lifted then level.'),
  ('named/elm/stepheel-v1.png','31c05ad3fb04a5d6cf2adb26b890c4834f24daeea36ce2eefd2d490e95373014',2172,724,'dumbbell single leg calf raise','0409','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 16024170-e46d-47e9-bf50-235f723506ef

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Einbeiniges Wadenheben mit Kurzhantel an einer Stufe
Summary: Die Ferse mit einer Hand an der Wand stabil führen
Purpose: Die Ferse mit einer Hand an der Wand stabil führen
Setup: Die linke Hand an eine feste Wand legen und rechts eine leichte Kurzhantel halten. Den rechten Vorfuß sicher auf eine niedrige Box setzen und den linken Fuß leicht anheben.
Starting position: Die linke Hand an eine feste Wand legen und rechts eine leichte Kurzhantel halten. Den rechten Vorfuß sicher auf eine niedrige Box setzen und den linken Fuß leicht anheben.
Ordered execution: 1. Die linke Hand an eine feste Wand legen und rechts eine leichte Kurzhantel halten. Den rechten Vorfuß sicher auf eine niedrige Box setzen und den linken Fuß leicht anheben.
2. Die rechte Ferse langsam heben und die Wand zur Balance nutzen.
3. Die Ferse bis zur Oberkante der Box senken und beide Füße vor dem Wechsel sicher aufstellen.
Finish and reset: Die Ferse bis zur Oberkante der Box senken und beide Füße vor dem Wechsel sicher aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stützhand bleibt an der Wand; Nur nach sicherem Wadenheben am Boden unter direkter Aufsicht üben und bei rutschender Box sofort stoppen
Quality criteria: Die Stützhand bleibt an der Wand. Nur nach sicherem Wadenheben am Boden unter direkter Aufsicht üben und bei rutschender Box sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stützhand bleibt an der Wand. Mit beiden Füßen am Boden üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Wadenheben am Boden unter direkter Aufsicht üben und bei rutschender Box sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Wadenheben am Boden unter direkter Aufsicht üben und bei rutschender Box sofort stoppen.
Fallback: Mit beiden Füßen am Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported single-leg dumbbell calf raise on a step
Summary: Steady a heel lift with one hand against a wall
Purpose: Steady a heel lift with one hand against a wall
Setup: Place the left hand on a solid wall and hold a light dumbbell in the right hand. Plant the right forefoot securely on a low box and lift the left foot slightly.
Starting position: Place the left hand on a solid wall and hold a light dumbbell in the right hand. Plant the right forefoot securely on a low box and lift the left foot slightly.
Ordered execution: 1. Place the left hand on a solid wall and hold a light dumbbell in the right hand. Plant the right forefoot securely on a low box and lift the left foot slightly.
2. Raise the right heel slowly with wall support.
3. Lower the heel to the top edge of the box and secure both feet before switching.
Finish and reset: Lower the heel to the top edge of the box and secure both feet before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the support hand on the wall; Require direct supervision and steady calf raises at floor level first and stop immediately if the box moves
Quality criteria: Keep the support hand on the wall. Require direct supervision and steady calf raises at floor level first and stop immediately if the box moves.
Common mistakes and corrections: Control is lost. → Keep the support hand on the wall. Use both feet at floor level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady calf raises at floor level first and stop immediately if the box moves.
Prerequisites: Understand the stop signal. Require direct supervision and steady calf raises at floor level first and stop immediately if the box moves.
Fallback: Use both feet at floor level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. One hand touches wall and other holds dumbbell beside hip. One forefoot planted at edge of low step, heel lifts then returns.'),
  ('named/elm/floorheel-v1.png','ae8d12ed7a852b76f63fc3cf0a3ab48307a363b24f89a8e3a89f94f92f737758',2172,724,'targeted style single leg calf raise (on a dumbbell)','DICPHtq','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6ee91da4-119d-4298-b30d-9e7f8d0c6bd3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Einbeiniges Wadenheben mit Kurzhantel am Boden
Summary: Das Sprunggelenk beim einseitigen Abdrücken stabilisieren
Purpose: Das Sprunggelenk beim einseitigen Abdrücken stabilisieren
Setup: Auf ebenem Boden mit links an der Wand abstützen, rechts eine leichte Kurzhantel halten und den linken Fuß knapp anheben.
Starting position: Auf ebenem Boden mit links an der Wand abstützen, rechts eine leichte Kurzhantel halten und den linken Fuß knapp anheben.
Ordered execution: 1. Auf ebenem Boden mit links an der Wand abstützen, rechts eine leichte Kurzhantel halten und den linken Fuß knapp anheben.
2. Den rechten Fußballen belasten und die Ferse ruhig heben.
3. Die rechte Ferse vollständig absetzen und vor dem Wechsel beide Füße aufstellen.
Finish and reset: Die rechte Ferse vollständig absetzen und vor dem Wechsel beide Füße aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Standfuß bleibt direkt auf festem Boden; Unter direkter Aufsicht erst nach stabiler einbeiniger Ausführung ohne Gewicht üben und bei Wackeln stoppen
Quality criteria: Der Standfuß bleibt direkt auf festem Boden. Unter direkter Aufsicht erst nach stabiler einbeiniger Ausführung ohne Gewicht üben und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Standfuß bleibt direkt auf festem Boden. Beide Füße belasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler einbeiniger Ausführung ohne Gewicht üben und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler einbeiniger Ausführung ohne Gewicht üben und bei Wackeln stoppen.
Fallback: Beide Füße belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported single-leg dumbbell calf raise on flat ground
Summary: Steady the ankle during a single-leg push
Purpose: Steady the ankle during a single-leg push
Setup: Stand on level ground with the left hand on a wall, a light dumbbell in the right hand and the left foot just clear of the ground.
Starting position: Stand on level ground with the left hand on a wall, a light dumbbell in the right hand and the left foot just clear of the ground.
Ordered execution: 1. Stand on level ground with the left hand on a wall, a light dumbbell in the right hand and the left foot just clear of the ground.
2. Press through the ball of the right foot and lift the heel steadily.
3. Lower the right heel fully and put both feet down before switching.
Finish and reset: Lower the right heel fully and put both feet down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the supporting foot directly on firm ground; Require a steady unloaded single-leg raise and direct supervision and stop if unsteady
Quality criteria: Keep the supporting foot directly on firm ground. Require a steady unloaded single-leg raise and direct supervision and stop if unsteady.
Common mistakes and corrections: Control is lost. → Keep the supporting foot directly on firm ground. Use both feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded single-leg raise and direct supervision and stop if unsteady.
Prerequisites: Understand the stop signal. Require a steady unloaded single-leg raise and direct supervision and stop if unsteady.
Fallback: Use both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One hand touching a wall throughout. Other hand holds dumbbell by thigh. One foot planted directly on ground, other foot lifted. No step or box. Heel lifts then returns.'),
  ('named/elm/wallroll-v1.png','441091aef27bbf69f98209d134f223096af31327aa4759df68a791ebef016d27',2172,724,'exercise ball on the wall calf raise','1382','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5a99890f-0a51-46e1-99bb-6ed74de5228d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Wadenheben mit Rücken am Gymnastikball
Summary: Beide Fersen mit leichtem Ballkontakt gleichmäßig heben
Purpose: Beide Fersen mit leichtem Ballkontakt gleichmäßig heben
Setup: Einen Gymnastikball zwischen Rücken und fester Wand halten und beide Füße etwas nach vorne setzen.
Starting position: Einen Gymnastikball zwischen Rücken und fester Wand halten und beide Füße etwas nach vorne setzen.
Ordered execution: 1. Einen Gymnastikball zwischen Rücken und fester Wand halten und beide Füße etwas nach vorne setzen.
2. Beide Fersen langsam heben und den Ball am Rücken leicht mitrollen lassen.
3. Die Fersen wieder vollständig absenken und den Ball sichern.
Finish and reset: Die Fersen wieder vollständig absenken und den Ball sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben parallel; Unter direkter Aufsicht erst nach stabilem Wadenheben üben und bei wegrutschendem Ball anhalten
Quality criteria: Die Füße bleiben parallel. Unter direkter Aufsicht erst nach stabilem Wadenheben üben und bei wegrutschendem Ball anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben parallel. Fersen nur wenig heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Wadenheben üben und bei wegrutschendem Ball anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Wadenheben üben und bei wegrutschendem Ball anhalten.
Fallback: Fersen nur wenig heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf raise with a stability ball against a wall
Summary: Raise both heels evenly with light ball contact
Purpose: Raise both heels evenly with light ball contact
Setup: Hold a stability ball between the back and a solid wall and step both feet slightly forward.
Starting position: Hold a stability ball between the back and a solid wall and step both feet slightly forward.
Ordered execution: 1. Hold a stability ball between the back and a solid wall and step both feet slightly forward.
2. Lift both heels slowly and let the ball roll slightly with the back.
3. Lower the heels fully and secure the ball.
Finish and reset: Lower the heels fully and secure the ball.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet parallel; Require direct supervision and a steady calf raise first and stop if the ball slips
Quality criteria: Keep both feet parallel. Require direct supervision and a steady calf raise first and stop if the ball slips.
Common mistakes and corrections: Control is lost. → Keep both feet parallel. Lift the heels just a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady calf raise first and stop if the ball slips.
Prerequisites: Understand the stop signal. Require direct supervision and a steady calf raise first and stop if the ball slips.
Fallback: Lift the heels just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side angle. Large exercise ball trapped between back and wall. Flat feet then heels up then flat. Empty hands.'),
  ('named/elm/wallhold-v1.png','4b3afdfc33f86eca30af0d1788acd795f6804c9fa238433f6061ac706b74ebaf',2172,724,'exercise ball on the wall calf raise (tennis ball between knees)','3240','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7860d806-54f4-477b-a4a9-313f9d4da7de

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Adduktoren / Adductors, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Wadenheben an der Wand mit zwei Bällen
Summary: Die Knie beim Abdrücken parallel führen
Purpose: Die Knie beim Abdrücken parallel führen
Setup: Einen Gymnastikball zwischen Rücken und Wand halten. Einen kleinen Schaumstoffball locker zwischen die Knie nehmen und beide Füße etwas nach vorne setzen.
Starting position: Einen Gymnastikball zwischen Rücken und Wand halten. Einen kleinen Schaumstoffball locker zwischen die Knie nehmen und beide Füße etwas nach vorne setzen.
Ordered execution: 1. Einen Gymnastikball zwischen Rücken und Wand halten. Einen kleinen Schaumstoffball locker zwischen die Knie nehmen und beide Füße etwas nach vorne setzen.
2. Beide Fersen langsam anheben und den kleinen Ball ohne kräftigen Druck halten.
3. Beide Fersen senken und zuerst den kleinen Ball herausnehmen.
Finish and reset: Beide Fersen senken und zuerst den kleinen Ball herausnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen über die Fußspitzen; Nur nach sicherer Ausführung mit einem Ball unter direkter Aufsicht üben und beim Verrutschen eines Balls stoppen
Quality criteria: Die Knie zeigen über die Fußspitzen. Nur nach sicherer Ausführung mit einem Ball unter direkter Aufsicht üben und beim Verrutschen eines Balls stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen über die Fußspitzen. Nur den großen Ball verwenden.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Ausführung mit einem Ball unter direkter Aufsicht üben und beim Verrutschen eines Balls stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Ausführung mit einem Ball unter direkter Aufsicht üben und beim Verrutschen eines Balls stoppen.
Fallback: Nur den großen Ball verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall calf raise with a stability ball and a foam ball
Summary: Keep the knees aligned during the heel lift
Purpose: Keep the knees aligned during the heel lift
Setup: Place a stability ball between back and wall. Hold a small foam ball gently between the knees and step both feet slightly forward.
Starting position: Place a stability ball between back and wall. Hold a small foam ball gently between the knees and step both feet slightly forward.
Ordered execution: 1. Place a stability ball between back and wall. Hold a small foam ball gently between the knees and step both feet slightly forward.
2. Raise both heels slowly and keep the small ball in place with gentle contact.
3. Lower both heels and remove the small ball first.
Finish and reset: Lower both heels and remove the small ball first.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over toes; Require direct supervision and a steady one-ball version first and stop if either ball shifts out of place
Quality criteria: Track knees over toes. Require direct supervision and a steady one-ball version first and stop if either ball shifts out of place.
Common mistakes and corrections: Control is lost. → Track knees over toes. Use just the large ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady one-ball version first and stop if either ball shifts out of place.
Prerequisites: Understand the stop signal. Require direct supervision and a steady one-ball version first and stop if either ball shifts out of place.
Fallback: Use just the large ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter front view: large ball pinned behind back against wall AND small bright ball between knees. Flat feet then lift both heels then lower them again. Empty hands.'),
  ('named/elm/hingebox-v1.png','c6f4774313134d0b66a507356dc3204e69d3f64faa706de8cc1da16736625977',2148,732,'dumbbell single leg deadlift with stepbox support','2805','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bd05ddc-3c7f-4228-963b-0e3fb0f482d5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit hinterem Fuß auf niedriger Box
Summary: Das vordere Bein bei der Hüftstreckung belasten
Purpose: Das vordere Bein bei der Hüftstreckung belasten
Setup: Rechts vor einer niedrigen Box stehen, die linken Zehen hinten auf der Box abstützen und rechts eine leichte Kurzhantel halten.
Starting position: Rechts vor einer niedrigen Box stehen, die linken Zehen hinten auf der Box abstützen und rechts eine leichte Kurzhantel halten.
Ordered execution: 1. Rechts vor einer niedrigen Box stehen, die linken Zehen hinten auf der Box abstützen und rechts eine leichte Kurzhantel halten.
2. Die Hüfte zurückführen und die Hantel eng am rechten Bein bis zum Knie absenken. Der hintere Fuß behält Kontakt.
3. Über den rechten Fuß aufrichten und vor dem Seitenwechsel die Last absetzen.
Finish and reset: Über den rechten Fuß aufrichten und vor dem Seitenwechsel die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten bleiben auf gleicher Höhe; Nur unter direkter Aufsicht mit fester Box und sicherer Hüftbeugung üben und bei Wackeln stoppen
Quality criteria: Beide Beckenseiten bleiben auf gleicher Höhe. Nur unter direkter Aufsicht mit fester Box und sicherer Hüftbeugung üben und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten bleiben auf gleicher Höhe. Hintere Zehen am Boden aufsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit fester Box und sicherer Hüftbeugung üben und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit fester Box und sicherer Hüftbeugung üben und bei Wackeln stoppen.
Fallback: Hintere Zehen am Boden aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Dumbbell hinge with rear foot on a low box
Summary: Load the front leg during hip extension
Purpose: Load the front leg during hip extension
Setup: Stand on the right foot in front of a low box, rest the left toes behind on the box and hold a light dumbbell in the right hand.
Starting position: Stand on the right foot in front of a low box, rest the left toes behind on the box and hold a light dumbbell in the right hand.
Ordered execution: 1. Stand on the right foot in front of a low box, rest the left toes behind on the box and hold a light dumbbell in the right hand.
2. Send the hips back and lower the weight close to the right leg to knee height. Maintain rear foot contact.
3. Stand through the right foot and set down the weight before switching.
Finish and reset: Stand through the right foot and set down the weight before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both sides of the pelvis level; Require direct supervision, a stable box and a steady hinge and stop if unsteady
Quality criteria: Keep both sides of the pelvis level. Require direct supervision, a stable box and a steady hinge and stop if unsteady.
Common mistakes and corrections: Control is lost. → Keep both sides of the pelvis level. Rest the rear toes on the ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a stable box and a steady hinge and stop if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision, a stable box and a steady hinge and stop if unsteady.
Fallback: Rest the rear toes on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low box behind. Rear toes resting on box throughout. Front foot planted. One dumbbell, stand then hinge towards front knee then stand.'),
  ('named/elm/onesquat-v1.png','938c69c08cb0477ccdf7a58d0e06dcc191cc8feafa30e610a2229cd775726e15',2172,724,'dumbbell single leg squat','0410','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4586fdf5-ec4b-45b3-9b6c-6816d772d795

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Flache einbeinige Kniebeuge mit zwei Kurzhanteln
Summary: Einbeiniges Abbremsen unter kleiner Last kontrollieren
Purpose: Einbeiniges Abbremsen unter kleiner Last kontrollieren
Setup: Je eine sehr leichte Kurzhantel seitlich halten und einen Fuß knapp vor dem Körper anheben.
Starting position: Je eine sehr leichte Kurzhantel seitlich halten und einen Fuß knapp vor dem Körper anheben.
Ordered execution: 1. Je eine sehr leichte Kurzhantel seitlich halten und einen Fuß knapp vor dem Körper anheben.
2. Das Standbein leicht beugen und die Hüfte nur wenig zurücksetzen. Der freie Fuß bleibt tief.
3. Über den ganzen Standfuß aufrichten und beide Füße sicher aufstellen.
Finish and reset: Über den ganzen Standfuß aufrichten und beide Füße sicher aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Standknie folgt dem Fuß; Nur nach stabiler einbeiniger Kniebeuge ohne Last unter direkter Aufsicht üben und bei seitlichem Kippen stoppen
Quality criteria: Das Standknie folgt dem Fuß. Nur nach stabiler einbeiniger Kniebeuge ohne Last unter direkter Aufsicht üben und bei seitlichem Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Standknie folgt dem Fuß. Die freie Ferse leicht aufsetzen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabiler einbeiniger Kniebeuge ohne Last unter direkter Aufsicht üben und bei seitlichem Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach stabiler einbeiniger Kniebeuge ohne Last unter direkter Aufsicht üben und bei seitlichem Kippen stoppen.
Fallback: Die freie Ferse leicht aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow single-leg squat with two dumbbells
Summary: Control single-leg braking with a small load
Purpose: Control single-leg braking with a small load
Setup: Hold a very light dumbbell at each side and lift one foot just off the ground in front.
Starting position: Hold a very light dumbbell at each side and lift one foot just off the ground in front.
Ordered execution: 1. Hold a very light dumbbell at each side and lift one foot just off the ground in front.
2. Bend the standing knee slightly and sit back a little. Keep the free foot low.
3. Rise through the entire standing foot and plant both feet securely.
Finish and reset: Rise through the entire standing foot and plant both feet securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the standing knee over the foot; Require a steady unloaded single-leg squat and direct supervision and stop if tilting sideways
Quality criteria: Keep the standing knee over the foot. Require a steady unloaded single-leg squat and direct supervision and stop if tilting sideways.
Common mistakes and corrections: Control is lost. → Keep the standing knee over the foot. Rest the free heel lightly.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded single-leg squat and direct supervision and stop if tilting sideways.
Prerequisites: Understand the stop signal. Require a steady unloaded single-leg squat and direct supervision and stop if tilting sideways.
Fallback: Rest the free heel lightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. A dumbbell in each hand. Free foot only a few cm above ground, shallow single-leg squat, return to standing.'),
  ('named/elm/stepknee-v1.png','8f8de08192ac48e1ef53ff7ec93306a119f78be57fc124c0483a18d694787bc8',2172,724,'dumbbell step-up split squat','2812','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: df6b7bf9-e638-4c15-a78c-c905cead724d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Klettern / Climb

German exercise reference
Name: Aufstieg mit zwei Kurzhanteln und Kniehub
Summary: Das freie Knie nach dem Aufstieg stabil anheben
Purpose: Das freie Knie nach dem Aufstieg stabil anheben
Setup: Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen und je eine leichte Kurzhantel seitlich halten.
Starting position: Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen und je eine leichte Kurzhantel seitlich halten.
Ordered execution: 1. Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen und je eine leichte Kurzhantel seitlich halten.
2. Über den rechten Fuß aufsteigen und das linke Knie leicht anheben.
3. Den linken Fuß kontrolliert zum Boden führen und dann die Seite wechseln.
Finish and reset: Den linken Fuß kontrolliert zum Boden führen und dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick nach vorne richten; Die Box prüfen und erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht beginnen
Quality criteria: Den Blick nach vorne richten. Die Box prüfen und erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick nach vorne richten. Den freien Fuß neben dem Standfuß aufsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Box prüfen und erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht beginnen.
Prerequisites: Stoppsignal verstehen. Die Box prüfen und erst nach sicherem Aufstieg ohne Last unter direkter Aufsicht beginnen.
Fallback: Den freien Fuß neben dem Standfuß aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell step-up with knee lift
Summary: Steady the free knee after stepping up
Purpose: Steady the free knee after stepping up
Setup: Plant the whole right foot on a low non-slip box with one light dumbbell at each side.
Starting position: Plant the whole right foot on a low non-slip box with one light dumbbell at each side.
Ordered execution: 1. Plant the whole right foot on a low non-slip box with one light dumbbell at each side.
2. Step up through the right foot and raise the left knee slightly.
3. Return the left foot to the ground with control and then change sides.
Finish and reset: Return the left foot to the ground with control and then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look straight ahead; Check the box and require a steady unloaded step-up and direct supervision
Quality criteria: Look straight ahead. Check the box and require a steady unloaded step-up and direct supervision.
Common mistakes and corrections: Control is lost. → Look straight ahead. Set the free foot beside the standing foot.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the box and require a steady unloaded step-up and direct supervision.
Prerequisites: Understand the stop signal. Check the box and require a steady unloaded step-up and direct supervision.
Fallback: Set the free foot beside the standing foot
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low step. A dumbbell hanging at each side. Right foot on box, step up and raise other knee, step back down.'),
  ('named/elm/stepcurl-v1.png','dcb5f9cc6bf23e022833ef05becebaf9776d16d8727adc327be6d3c1503f535e',2172,724,'dumbbell step up single leg balance with bicep curl - chair variation','1684','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4787c4e3-9405-4749-b6b2-6d2dfadc7422

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Klettern / Climb, Ziehen / Pull

German exercise reference
Name: Aufstieg mit Kniehub und Kurzhantelcurl
Summary: Stand und Armbeugung auf der Box koordinieren
Purpose: Stand und Armbeugung auf der Box koordinieren
Setup: Den ganzen rechten Fuß auf eine niedrige feste Box stellen und zwei sehr leichte Kurzhanteln seitlich halten.
Starting position: Den ganzen rechten Fuß auf eine niedrige feste Box stellen und zwei sehr leichte Kurzhanteln seitlich halten.
Ordered execution: 1. Den ganzen rechten Fuß auf eine niedrige feste Box stellen und zwei sehr leichte Kurzhanteln seitlich halten.
2. Aufsteigen und das linke Knie leicht heben. Erst im sicheren Stand beide Hanteln zu den Schultern führen.
3. Die Arme strecken, den linken Fuß kontrolliert zum Boden senken und danach wechseln.
Finish and reset: Die Arme strecken, den linken Fuß kontrolliert zum Boden senken und danach wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben am Rumpf; Nur unter direkter Aufsicht nach stabilem Aufstieg mit Kniehub üben und bei Wackeln den Curl weglassen
Quality criteria: Die Oberarme bleiben am Rumpf. Nur unter direkter Aufsicht nach stabilem Aufstieg mit Kniehub üben und bei Wackeln den Curl weglassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben am Rumpf. Beide Füße vor dem Curl auf die Box stellen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Aufstieg mit Kniehub üben und bei Wackeln den Curl weglassen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Aufstieg mit Kniehub üben und bei Wackeln den Curl weglassen.
Fallback: Beide Füße vor dem Curl auf die Box stellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Step-up with knee lift and dumbbell curl
Summary: Coordinate balance and elbow flexion on the box
Purpose: Coordinate balance and elbow flexion on the box
Setup: Place the whole right foot on a low stable box with two very light dumbbells at the sides.
Starting position: Place the whole right foot on a low stable box with two very light dumbbells at the sides.
Ordered execution: 1. Place the whole right foot on a low stable box with two very light dumbbells at the sides.
2. Step up and lift the left knee slightly. Once steady, curl both weights towards the shoulders.
3. Straighten the arms, lower the left foot to the ground with control and switch sides.
Finish and reset: Straighten the arms, lower the left foot to the ground with control and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms close to the trunk; Require direct supervision and a stable step-up with knee lift first and skip the curl if unsteady
Quality criteria: Keep upper arms close to the trunk. Require direct supervision and a stable step-up with knee lift first and skip the curl if unsteady.
Common mistakes and corrections: Control is lost. → Keep upper arms close to the trunk. Plant both feet on the box before curling.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable step-up with knee lift first and skip the curl if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and a stable step-up with knee lift first and skip the curl if unsteady.
Fallback: Plant both feet on the box before curling
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells. Right foot planted on low step, stand on step on right foot with left knee up and curl both weights, return to start.'),
  ('named/elm/curl-v1.png','a64555b7e9bca5692412ebd502d38bd5ac15b11c917b7c0b5ac975d5f2683366',2172,724,'dumbbell lunge with bicep curl','1658','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9beae05f-5dd7-4d6e-94a5-9f32a0b87eec

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Ausfallschritt / Lunge, Ziehen / Pull

German exercise reference
Name: Ausfallschritte mit beidarmigem Kurzhantelcurl
Summary: Beinschritt und Armbeugung verbinden
Purpose: Beinschritt und Armbeugung verbinden
Setup: Mit je einer leichten Kurzhantel und den Handflächen nach vorne aufrecht stehen.
Starting position: Mit je einer leichten Kurzhantel und den Handflächen nach vorne aufrecht stehen.
Ordered execution: 1. Mit je einer leichten Kurzhantel und den Handflächen nach vorne aufrecht stehen.
2. Einen kontrollierten Ausfallschritt vorwärts machen und beide Hanteln ohne Schwung zu den Schultern führen.
3. Die Hanteln beim Zurückdrücken senken und den vorderen Fuß wechseln.
Finish and reset: Die Hanteln beim Zurückdrücken senken und den vorderen Fuß wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb nach vorne ausrichten; Unter direkter Aufsicht nach sicheren Einzelschritten und Curls üben und bei Schwanken abbrechen
Quality criteria: Den Brustkorb nach vorne ausrichten. Unter direkter Aufsicht nach sicheren Einzelschritten und Curls üben und bei Schwanken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb nach vorne ausrichten. Den Curl erst nach der Rückkehr ausführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach sicheren Einzelschritten und Curls üben und bei Schwanken abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach sicheren Einzelschritten und Curls üben und bei Schwanken abbrechen.
Fallback: Den Curl erst nach der Rückkehr ausführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward lunges with a two-arm dumbbell curl
Summary: Combine a stepping lunge with elbow flexion
Purpose: Combine a stepping lunge with elbow flexion
Setup: Stand tall with a light dumbbell in each hand and palms facing forward.
Starting position: Stand tall with a light dumbbell in each hand and palms facing forward.
Ordered execution: 1. Stand tall with a light dumbbell in each hand and palms facing forward.
2. Step into a controlled forward lunge and curl both weights towards the shoulders without swinging.
3. Lower the weights as you push back and switch the lead foot.
Finish and reset: Lower the weights as you push back and switch the lead foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest facing forward; Practise under direct supervision after steady lunges and curls separately and stop if swaying
Quality criteria: Keep the chest facing forward. Practise under direct supervision after steady lunges and curls separately and stop if swaying.
Common mistakes and corrections: Control is lost. → Keep the chest facing forward. Curl after returning to standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under direct supervision after steady lunges and curls separately and stop if swaying.
Prerequisites: Understand the stop signal. Practise under direct supervision after steady lunges and curls separately and stop if swaying.
Fallback: Curl after returning to standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand, lunge with a curl towards both shoulders, stand. One dumbbell each hand.'),
  ('named/elm/bowling-v1.png','19860d23785dab286c1336557404830aac9d2392663c0343b72eec772f741aa2',2172,724,'dumbbell bicep curl lunge with bowling motion','1651','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0d8305fc-0c1d-402b-9216-1cf46a1f5dd7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Ausfallschritt / Lunge, Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Ausfallschritt mit Curl und kleiner Brustkorbdrehung
Summary: Eine kleine Drehung im stabilen Ausfallschritt kontrollieren
Purpose: Eine kleine Drehung im stabilen Ausfallschritt kontrollieren
Setup: Je eine sehr leichte Kurzhantel seitlich halten und einen kurzen Ausfallschritt mit rechts nach vorne machen.
Starting position: Je eine sehr leichte Kurzhantel seitlich halten und einen kurzen Ausfallschritt mit rechts nach vorne machen.
Ordered execution: 1. Je eine sehr leichte Kurzhantel seitlich halten und einen kurzen Ausfallschritt mit rechts nach vorne machen.
2. Beide Hanteln zu den Schultern führen und erst im stabilen Schritt den Brustkorb wenig zum rechten Bein drehen.
3. Zur Mitte zurückdrehen, die Arme senken und vor dem Wechsel zurücktreten.
Finish and reset: Zur Mitte zurückdrehen, die Arme senken und vor dem Wechsel zurücktreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken und vorderes Knie bleiben nach vorne ausgerichtet; Nur bei sicherem Ausfallschritt mit Curl unter direkter Aufsicht üben und bei Zug im Knie sofort stoppen
Quality criteria: Becken und vorderes Knie bleiben nach vorne ausgerichtet. Nur bei sicherem Ausfallschritt mit Curl unter direkter Aufsicht üben und bei Zug im Knie sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken und vorderes Knie bleiben nach vorne ausgerichtet. Die Drehung weglassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Ausfallschritt mit Curl unter direkter Aufsicht üben und bei Zug im Knie sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Ausfallschritt mit Curl unter direkter Aufsicht üben und bei Zug im Knie sofort stoppen.
Fallback: Die Drehung weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lunge and curl with a small chest turn
Summary: Control a small turn in a steady lunge
Purpose: Control a small turn in a steady lunge
Setup: Hold a very light dumbbell at each side and take a short forward lunge with the right foot leading.
Starting position: Hold a very light dumbbell at each side and take a short forward lunge with the right foot leading.
Ordered execution: 1. Hold a very light dumbbell at each side and take a short forward lunge with the right foot leading.
2. Curl both weights towards the shoulders and once steady turn the chest slightly towards the right leg.
3. Turn back to centre, lower the arms and step back before changing sides.
Finish and reset: Turn back to centre, lower the arms and step back before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis and front knee facing forward; Require direct supervision and a steady lunge and curl and stop immediately for knee discomfort
Quality criteria: Keep the pelvis and front knee facing forward. Require direct supervision and a steady lunge and curl and stop immediately for knee discomfort.
Common mistakes and corrections: Control is lost. → Keep the pelvis and front knee facing forward. Omit the turn.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady lunge and curl and stop immediately for knee discomfort.
Prerequisites: Understand the stop signal. Require direct supervision and a steady lunge and curl and stop immediately for knee discomfort.
Fallback: Omit the turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Short lunge holding two dumbbells down. Then both weights at shoulders, chest slightly turned towards leading leg. Stand up with weights down.'),
  ('named/elm/extend-v1.png','aa6f9e88f3347e59bc3a5bb9406cd81bb6180611fe1157362c593aee49c4c4b2',2172,724,'dumbbell forward lunge triceps extension','1732','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 655121e9-09e5-4300-a093-157265e0a436

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Ausfallschritt / Lunge, Drücken / Push

German exercise reference
Name: Trizepsstrecken im flachen Ausfallschritt
Summary: Die Arme über Kopf im stabilen Schritt strecken
Purpose: Die Arme über Kopf im stabilen Schritt strecken
Setup: Im kurzen flachen Ausfallschritt eine sehr leichte Kurzhantel mit beiden Händen sicher über dem Kopf halten.
Starting position: Im kurzen flachen Ausfallschritt eine sehr leichte Kurzhantel mit beiden Händen sicher über dem Kopf halten.
Ordered execution: 1. Im kurzen flachen Ausfallschritt eine sehr leichte Kurzhantel mit beiden Händen sicher über dem Kopf halten.
2. Die Ellenbogen langsam beugen und die Hantel ein kleines Stück hinter den Kopf senken.
3. Die Arme ruhig strecken und das Gewicht vor dem Fußwechsel zur Brust zurückführen.
Finish and reset: Die Arme ruhig strecken und das Gewicht vor dem Fußwechsel zur Brust zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über dem Becken halten; Nur unter direkter Aufsicht nach sicherem Überkopfhalten und stabilem Schritt üben und bei Hohlkreuz stoppen
Quality criteria: Die Rippen über dem Becken halten. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und stabilem Schritt üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über dem Becken halten. Ohne Gewicht im Parallelstand üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und stabilem Schritt üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und stabilem Schritt üben und bei Hohlkreuz stoppen.
Fallback: Ohne Gewicht im Parallelstand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhead triceps extension in a shallow lunge
Summary: Extend the elbows overhead in a steady split stance
Purpose: Extend the elbows overhead in a steady split stance
Setup: Hold one very light dumbbell securely in both hands overhead in a short shallow lunge.
Starting position: Hold one very light dumbbell securely in both hands overhead in a short shallow lunge.
Ordered execution: 1. Hold one very light dumbbell securely in both hands overhead in a short shallow lunge.
2. Slowly bend the elbows to lower the weight a short way behind the head.
3. Straighten the arms smoothly and bring the weight to the chest before changing feet.
Finish and reset: Straighten the arms smoothly and bring the weight to the chest before changing feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Require direct supervision, a steady overhead hold and a stable lunge and stop if the back arches
Quality criteria: Keep the ribs over the pelvis. Require direct supervision, a steady overhead hold and a stable lunge and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Practise without weight in parallel stance.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady overhead hold and a stable lunge and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision, a steady overhead hold and a stable lunge and stop if the back arches.
Fallback: Practise without weight in parallel stance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Same shallow lunge, ONE dumbbell in both hands overhead, bend elbows slightly behind head, straighten overhead.'),
  ('named/elm/cross-v1.png','c4e96de3a588589163dcd06d6aad872c4d72d2c5acfd3fb94648582c60c9a147',2172,724,'spell caster','0777','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e85f6f68-9f4a-4c59-a1f3-51e88c8faee0

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Diagonale Hüftbeuge mit einer Kurzhantel
Summary: Eine kleine Rumpfdrehung beim Vorbeugen steuern
Purpose: Eine kleine Rumpfdrehung beim Vorbeugen steuern
Setup: Schulterbreit mit weichen Knien stehen und rechts eine leichte Kurzhantel halten.
Starting position: Schulterbreit mit weichen Knien stehen und rechts eine leichte Kurzhantel halten.
Ordered execution: 1. Schulterbreit mit weichen Knien stehen und rechts eine leichte Kurzhantel halten.
2. Die Hüfte zurückführen und die Hantel mit einer kleinen Brustkorbdrehung zum linken Knie führen.
3. Zur Mitte zurückkehren, aufrichten und erst im sicheren Stand die Hand wechseln.
Finish and reset: Zur Mitte zurückkehren, aufrichten und erst im sicheren Stand die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt nach vorne ausgerichtet; Nur unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei rundem Rücken stoppen
Quality criteria: Das Becken bleibt nach vorne ausgerichtet. Nur unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei rundem Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt nach vorne ausgerichtet. Ohne Hantel zum anderen Oberschenkel greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei rundem Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei rundem Rücken stoppen.
Fallback: Ohne Hantel zum anderen Oberschenkel greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal hip hinge with one dumbbell
Summary: Control a small trunk turn during a hinge
Purpose: Control a small trunk turn during a hinge
Setup: Stand with feet shoulder width apart and knees soft holding a light dumbbell in the right hand.
Starting position: Stand with feet shoulder width apart and knees soft holding a light dumbbell in the right hand.
Ordered execution: 1. Stand with feet shoulder width apart and knees soft holding a light dumbbell in the right hand.
2. Send hips back and turn the chest slightly to guide the weight towards the left knee.
3. Return to centre, stand upright and switch hands only once stable.
Finish and reset: Return to centre, stand upright and switch hands only once stable.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis facing forward; Require direct supervision and a steady hinge first and stop if the back rounds
Quality criteria: Keep the pelvis facing forward. Require direct supervision and a steady hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the pelvis facing forward. Reach towards the other thigh without the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady hinge first and stop if the back rounds.
Fallback: Reach towards the other thigh without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One dumbbell right hand, stand then hinge towards opposite knee, return upright.'),
  ('named/elm/burpee-v1.png','2284f75b2c9d54a7f0524ba80a36b380bf2cfa0a1a3e6f1ee8da1396bafc6be5',2172,724,'dumbbell burpee','0JtKWum','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d3ae2c98-8573-429a-8929-4c4c856c493f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Kniebeuge / Squat

German exercise reference
Name: Burpee-Vorübung mit getrenntem Kurzhantelheben
Summary: Bodenwechsel und Anheben sicher trennen
Purpose: Bodenwechsel und Anheben sicher trennen
Setup: Zwei leichte sechseckige Kurzhanteln auf festem Boden außerhalb der Füße abstellen und die Hände dazwischen flach aufsetzen.
Starting position: Zwei leichte sechseckige Kurzhanteln auf festem Boden außerhalb der Füße abstellen und die Hände dazwischen flach aufsetzen.
Ordered execution: 1. Zwei leichte sechseckige Kurzhanteln auf festem Boden außerhalb der Füße abstellen und die Hände dazwischen flach aufsetzen.
2. Die Füße einzeln zurück in den hohen Stütz und wieder nach vorne zwischen die Hanteln setzen.
3. Erst im sicheren Hockstand beide Hanteln greifen, aufstehen und die Gewichte kontrolliert wieder abstellen.
Finish and reset: Erst im sicheren Hockstand beide Hanteln greifen, aufstehen und die Gewichte kontrolliert wieder abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Im Stütz liegen beide Hände flach auf dem Boden; Nur unter direkter Aufsicht nach stabilem Stütz und sicherem Heben üben und bei rollenden Gewichten sofort stoppen
Quality criteria: Im Stütz liegen beide Hände flach auf dem Boden. Nur unter direkter Aufsicht nach stabilem Stütz und sicherem Heben üben und bei rollenden Gewichten sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Im Stütz liegen beide Hände flach auf dem Boden. Ohne Last einzeln zurücksteigen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Stütz und sicherem Heben üben und bei rollenden Gewichten sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Stütz und sicherem Heben üben und bei rollenden Gewichten sofort stoppen.
Fallback: Ohne Last einzeln zurücksteigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Burpee preparation with a separate dumbbell lift
Summary: Separate floor transitions from lifting
Purpose: Separate floor transitions from lifting
Setup: Place two light flat-sided hex dumbbells on firm ground outside the feet and plant both palms flat between them.
Starting position: Place two light flat-sided hex dumbbells on firm ground outside the feet and plant both palms flat between them.
Ordered execution: 1. Place two light flat-sided hex dumbbells on firm ground outside the feet and plant both palms flat between them.
2. Step the feet back one at a time into a high plank and then forward between the weights.
3. Only from a stable squat grasp both weights, stand up and lower the weights back with control.
Finish and reset: Only from a stable squat grasp both weights, stand up and lower the weights back with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both palms flat on the ground in the plank; Require direct supervision, a steady plank and secure lifting and stop immediately if weights roll
Quality criteria: Keep both palms flat on the ground in the plank. Require direct supervision, a steady plank and secure lifting and stop immediately if weights roll.
Common mistakes and corrections: Control is lost. → Keep both palms flat on the ground in the plank. Step back without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady plank and secure lifting and stop immediately if weights roll.
Prerequisites: Understand the stop signal. Require direct supervision, a steady plank and secure lifting and stop immediately if weights roll.
Fallback: Step back without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Crouch hands between two dumbbells on floor, high plank on flat palms between them, stand holding both weights by sides. Do not grip weights while in plank.'),
  ('named/elm/clean-v1.png','66976614d6d8cc89c4fc70b1a9c9fa4f22173170dd1dc6e0da98900ae86a3b84',2172,724,'dumbbell clean','0295','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 12ecc1cb-d938-4338-968c-47dad45af2a2

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Umsetzen mit zwei Kurzhanteln aus dem Hang
Summary: Beide Hanteln körpernah an den Schultern aufnehmen
Purpose: Beide Hanteln körpernah an den Schultern aufnehmen
Setup: Zwei leichte Kurzhanteln seitlich an den Oberschenkeln halten und Hüften und Knie leicht beugen.
Starting position: Zwei leichte Kurzhanteln seitlich an den Oberschenkeln halten und Hüften und Knie leicht beugen.
Ordered execution: 1. Zwei leichte Kurzhanteln seitlich an den Oberschenkeln halten und Hüften und Knie leicht beugen.
2. Die Beine und die Hüfte zügig strecken und beide Hanteln dicht am Körper nach oben führen. Die Füße bleiben am Boden.
3. Die Hanteln mit weichen Knien an den Schultern aufnehmen und nach sicherem Stand absenken.
Finish and reset: Die Hanteln mit weichen Knien an den Schultern aufnehmen und nach sicherem Stand absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Handgelenke bleiben gerade; Nur nach sicherem Heben und kontrollierter Schulterablage unter direkter Aufsicht üben und bei hartem Kontakt stoppen
Quality criteria: Beide Handgelenke bleiben gerade. Nur nach sicherem Heben und kontrollierter Schulterablage unter direkter Aufsicht üben und bei hartem Kontakt stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Handgelenke bleiben gerade. Die Aufnahme ohne Gewicht üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Heben und kontrollierter Schulterablage unter direkter Aufsicht üben und bei hartem Kontakt stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Heben und kontrollierter Schulterablage unter direkter Aufsicht üben und bei hartem Kontakt stoppen.
Fallback: Die Aufnahme ohne Gewicht üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double dumbbell hang clean
Summary: Receive both weights close to the shoulders
Purpose: Receive both weights close to the shoulders
Setup: Hold two light dumbbells by the thighs and bend hips and knees slightly.
Starting position: Hold two light dumbbells by the thighs and bend hips and knees slightly.
Ordered execution: 1. Hold two light dumbbells by the thighs and bend hips and knees slightly.
2. Extend the hips and knees briskly and guide both weights up close to the body. Keep both feet planted.
3. Receive the weights at the shoulders with soft knees and lower them after finding a secure stance.
Finish and reset: Receive the weights at the shoulders with soft knees and lower them after finding a secure stance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both wrists straight; Require direct supervision, a secure lift and a controlled shoulder rack and stop on hard contact
Quality criteria: Keep both wrists straight. Require direct supervision, a secure lift and a controlled shoulder rack and stop on hard contact.
Common mistakes and corrections: Control is lost. → Keep both wrists straight. Practise the catch without loads.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a secure lift and a controlled shoulder rack and stop on hard contact.
Prerequisites: Understand the stop signal. Require direct supervision, a secure lift and a controlled shoulder rack and stop on hard contact.
Fallback: Practise the catch without loads
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells. Bent knees hang then extend legs and pull close, catch with both weights at shoulder height, never overhead.'),
  ('named/elm/drive-v1.png','dd73b21dc3b8dd98ebdc380decf29997e762d16e74e0f11ef3628ac852eff682',2172,724,'dumbbell push press','1700','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3caa09bd-3672-44ba-b0d3-8d0d68c1f1fc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Schwungdrücken mit zwei Kurzhanteln
Summary: Den Beinschub zum Drücken nutzen
Purpose: Den Beinschub zum Drücken nutzen
Setup: Aufrecht mit einer leichten Kurzhantel an jeder Schulter stehen und die Fläche über dem Kopf prüfen.
Starting position: Aufrecht mit einer leichten Kurzhantel an jeder Schulter stehen und die Fläche über dem Kopf prüfen.
Ordered execution: 1. Aufrecht mit einer leichten Kurzhantel an jeder Schulter stehen und die Fläche über dem Kopf prüfen.
2. Beide Knie kurz beugen, die Beine strecken und beide Hanteln mit dem Beinschub gerade nach oben drücken.
3. Im sicheren Stand beide Hanteln kontrolliert zu den Schultern zurückführen.
Finish and reset: Im sicheren Stand beide Hanteln kontrolliert zu den Schultern zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Ausweichen im Rücken stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Ausweichen im Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den Ablauf ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Ausweichen im Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Ausweichen im Rücken stoppen.
Fallback: Den Ablauf ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double dumbbell push press
Summary: Use leg drive to assist the press
Purpose: Use leg drive to assist the press
Setup: Stand tall with a light dumbbell at each shoulder and check overhead clearance.
Starting position: Stand tall with a light dumbbell at each shoulder and check overhead clearance.
Ordered execution: 1. Stand tall with a light dumbbell at each shoulder and check overhead clearance.
2. Dip both knees briefly, straighten the legs and use the drive to press both weights straight overhead.
3. Stand securely and guide the weights back down to the shoulders.
Finish and reset: Stand securely and guide the weights back down to the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require direct supervision and a steady shoulder press first and stop if the back arches
Quality criteria: Keep ribs over the pelvis. Require direct supervision and a steady shoulder press first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Rehearse without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady shoulder press first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a steady shoulder press first and stop if the back arches.
Fallback: Rehearse without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells held at shoulder level. Press both overhead with legs straight then lower both to shoulders.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
COMMIT;
-- DuckDB requires the data changes to be committed before recreating indexes.
CREATE INDEX IF NOT EXISTS exercises_category_idx ON exercises(category);
CREATE INDEX IF NOT EXISTS exercises_default_phase_idx ON exercises(default_phase);
INSERT INTO schema_migrations(version,name) VALUES (122,'dumbbell_lower_body');
