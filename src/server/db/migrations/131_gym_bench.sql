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
  ('barbell decline bench press','4870f4a922a54bf5d63b398976e1adb62be9083965c0206bc6d3ef5d2fcca16b','0033','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell decline bent arm pullover','ac8d021f09ccc43b2f30ed69c915182acc8adac40bf4e1c29e249bb3ef17afcb','0034','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell decline close grip to skull press','730ae2455a93d16ec5902878fcab033fef9aeefaa53cbd11c81fd0fb4b90506d','0035','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell decline pullover','1da229b6a9ebbc6329ba51a514ec7cd958128f30dc6f7dce0cf4fefc885c1bb3','1255','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell decline wide-grip pullover','fce0afd094dfd8c05f5e1f2abc5007f031c6b149b6811471a2851d55e826a5c9','0037','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell incline bench press seated','c23c343d20c5439ac25a8d5b67505b011702e2dc55ea77964c43cc334680e131','9Z23cLE','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell incline close grip bench press','d3b71f894da5b77dea3542701dff21dbcd78ca498515453c56065011f1558bb1','0030','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell incline reverse-grip press','763c7f37c9cafc8e57626da0a56cb87df714b523e2f28b6653019f5e430dffe8','0048','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell incline row','22681bcc2d419d664a7874b522b48912bea86fb43077c17c26e7ecc8d9670455','0049','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell incline shoulder raise','c9b1a29c8d81470a63da55f2dd882c0000c721d54048f62085125f04b067b3e3','0050','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell prone incline curl','52e4a9deb388c1f4baf186eb370a102dcf00ec09b4cf96c3766b757bfc0480e3','0072','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell prone incline curl with intensive','5e03bf57d1b4794874d2857327c4f990684fade370901e583b7ed6d3942d7620','Um8xUAc','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell reverse grip decline bench press','171911016d3d200829dd91b35acbc1418cd7fe5b2f6c5d62a2a0d04653aa61fc','1256','external-barbell,external-decline-bench',NULL,'approved','sandbag','low'),
  ('barbell reverse grip incline bench press','1a39ee51b92b0fbf7c2a341e4976ddd48007c8a373140e8df3b0009b901180d9','1257','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell reverse grip incline bench row','7fe9100d59eafd174b205a2d0b9eefe67f8502768a4773381d2f27cfde4104b6','1317','external-barbell,external-incline-bench',NULL,'approved','sandbag','low'),
  ('barbell reverse preacher curl inclined','c2a6a3d3e0d0e9f092b968e15a9a49ae870cd6ce85283b1949346e3bdc93b1bb','0081','external-barbell,external-preacher-bench',NULL,'approved','sandbag','low'),
  ('decline crunch','428e38bc69499246a78f855dd056880f7398af1af8fd837d6e547a6f4274e151','0277','external-decline-bench',NULL,'catalog','external-body-weight','low'),
  ('decline sit-up','d2bf486f913dd1cbcdc1481123fc87577d4806b6d8cb33e824e20347343b085a','0282','external-decline-bench',NULL,'catalog','external-body-weight','low'),
  ('dumbbell alternate hammer preacher curl','a615c30277327d3564de752a16bef10ac5a295b8581d03e50b11b0424d5ebc8f','1646','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell decline fly','ed30374d648b348a234d7442a3ced4f330f4e36095029257210543f82e694b5f','0302','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline hammer press','2bc089f6d2c12c755355fb90ee2af0fb0be5eec09359e3b0eb3e236712080444','0303','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline one arm fly','c323a38fe799c733b0c73be37408e24e6f9726814af1eb881684963e92d08582','1276','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline one arm hammer press','3f77b2b5ad84ad0e1b40360bc04ef3d11dfd7acce1d93543c9241bfea925e420','1617','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline shrug','dd5d05a4a7dc29c27e409ba8986b5f08b948c081048923a1e2697af2cc410d5d','0305','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline shrug - rigid variation','35ce3fd09a3098aa07da746fa959c8b7da40864c48d98115105deeb7b4324cca','IH2kr7n','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline triceps extension','491e4bb8f35c94802ac97244cbc0b5ca1dbdc3494f7bfd88fd3c970ba4fa54e5','0306','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell decline twist fly','9f11cec02eb18f75c0c9e871ca3fd8644c191db03de8da8c59b89232ed516b8d','0307','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm decline chest press','e423f40c308de73213860746a999b88e520e201a9272f2a58fbea65989c79d2b','1287','external-decline-bench,external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm hammer preacher curl','4a6b2ca4cdc5530ae1346f64fe0baf7f8f3d8012c82deeb8f359a43ffbaf3f2d','1663','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm reverse preacher curl','cafb12f52aa36560d1354a1eb942009f2a38218c8f8807a1efb78707057b8a8c','1414','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm zottman preacher curl','2b3e368fd00d1ef20f1d1ccbb41588be3814eaef083b82cd8d9c41945ddd7b24','1672','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse preacher curl','a63190e12d405bb70e997253a15b53b12fd41d52c86998b348b1a36a226da3fb','0372','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell seated preacher curl','137e5737e12b9383aa0d96ce4c8b4795b2f32975e9c61fc0e599cb40e1233a3e','0402','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell standing one arm curl (over incline bench)','10959ec044ddd618ebb1d7da77648441d6716ab31d376751195d141a05efa548','0422','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell standing zottman preacher curl','2e8dd3387e03bc1a514cf923ee4ba640e1322852097cd508783bfddbd431ecc0','0428','external-dumbbell,external-preacher-bench',NULL,'approved','kettlebell','low'),
  ('ez barbell close grip preacher curl','da6717c1a7fc1306cd2eac05c4ecaa34947c0b691260e9b1ff9492c0814a85b3','0446','external-ez-barbell,external-preacher-bench',NULL,'approved','resistance-band','low'),
  ('ez barbell decline close grip face press','63b256305d594a9c45e5a927ae4d5881b2a86fb4c75fbce7aa40c659212dd338','0448','external-decline-bench,external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell decline triceps extension','dcb9f5ee329eacfe3bc72758ca8732cade5f27e37c598522d836fd7ac99310d8','2186','external-decline-bench,external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell incline triceps extension','63e7969e9c22abcacf7f95bdbdb68e2654ccc8869c3e146b0e56baf6a47113dc','0449','external-ez-barbell,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('incline leg hip raise (leg straight)','b290e7199b32cff0db080efa7cce5f52f1bebdd5806df02be1b1fc19d827b172','0491','external-incline-bench',NULL,'catalog','external-body-weight','low'),
  ('incline twisting sit-up','277d727d92705b9c36cff57e97ed7c4ec821e11c5ab10328df3f7c46282eb63f','0495','external-incline-bench',NULL,'catalog','external-body-weight','low'),
  ('weighted decline sit-up','de6b7424a6d9f4d8f56935bb6ef9a994486094cb8c2ff3df1b60d22b6fd96e97','3670','external-decline-bench,external-weighted',NULL,'approved','sandbag','low')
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
  ('barbell decline pullover','barbell decline bent arm pullover','Beide Überzüge nutzen dieselbe Negativbank, einen Obergriff und leicht gebeugte Arme. Der ausdrücklich breite Griff bleibt separat.'),
  ('barbell incline reverse-grip press','barbell reverse grip incline bench press','Beide Ausführungen drücken auf der 45-Grad-Schrägbank im gleichen Untergriff mit körpernahen Ellenbogen.'),
  ('barbell prone incline curl','barbell prone incline curl with intensive','Der Zusatz zur Intensität ändert weder Griff noch Haltung, Bewegung oder Pause beim Curl in Bauchlage.'),
  ('dumbbell decline shrug','dumbbell decline shrug - rigid variation','Beide Varianten heben in Bauchlage die Schultern mit zwei Kurzhanteln und langen Armen. Der Zusatz zur Steifigkeit benennt keine weitere Technik.'),
  ('dumbbell seated preacher curl','dumbbell one arm reverse preacher curl','Trotz des Titels beschreiben beide Sprachfassungen am Curlpult jeweils einen Arm im Untergriff ohne Drehung.')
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
  ('hammer','1663','dumbbell one arm hammer preacher curl','4a6b2ca4cdc5530ae1346f64fe0baf7f8f3d8012c82deeb8f359a43ffbaf3f2d',16,'main','strength','strength','strength','pull','biceps,forearms-grip','unilateral','sagittal',1,'external-dumbbell,external-preacher-bench','low','medium','low'),
  ('single','0402','dumbbell seated preacher curl','137e5737e12b9383aa0d96ce4c8b4795b2f32975e9c61fc0e599cb40e1233a3e',16,'main','strength','strength','strength','pull','biceps,forearms-grip','unilateral','sagittal',1,'external-dumbbell,external-preacher-bench','low','medium','low'),
  ('alternate','1646','dumbbell alternate hammer preacher curl','a615c30277327d3564de752a16bef10ac5a295b8581d03e50b11b0424d5ebc8f',16,'main','strength','strength','strength','pull','biceps,forearms-grip','alternating','sagittal',1,'external-dumbbell,external-preacher-bench','low','medium','low'),
  ('pair','0372','dumbbell reverse preacher curl','a63190e12d405bb70e997253a15b53b12fd41d52c86998b348b1a36a226da3fb',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-dumbbell,external-preacher-bench','low','medium','low'),
  ('support','0422','dumbbell standing one arm curl (over incline bench)','10959ec044ddd618ebb1d7da77648441d6716ab31d376751195d141a05efa548',16,'main','strength','strength','strength','pull,brace','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','medium','low'),
  ('reverse','0081','barbell reverse preacher curl inclined','c2a6a3d3e0d0e9f092b968e15a9a49ae870cd6ce85283b1949346e3bdc93b1bb',18,'main','strength','strength','strength','pull','forearms-grip,biceps','bilateral','sagittal',1,'external-barbell,external-preacher-bench','low','high','low'),
  ('ezcurl','0446','ez barbell close grip preacher curl','da6717c1a7fc1306cd2eac05c4ecaa34947c0b691260e9b1ff9492c0814a85b3',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-ez-barbell,external-preacher-bench','low','high','low'),
  ('turn','1672','dumbbell one arm zottman preacher curl','2b3e368fd00d1ef20f1d1ccbb41588be3814eaef083b82cd8d9c41945ddd7b24',18,'main','strength','strength','strength','pull,rotate','biceps,forearms-grip','unilateral','multiplanar',1,'external-dumbbell,external-preacher-bench','low','high','low'),
  ('turnpair','0428','dumbbell standing zottman preacher curl','2e8dd3387e03bc1a514cf923ee4ba640e1322852097cd508783bfddbd431ecc0',18,'main','strength','strength','strength','pull,rotate','biceps,forearms-grip','bilateral','multiplanar',1,'external-dumbbell,external-preacher-bench','low','high','low'),
  ('prone','0072','barbell prone incline curl','52e4a9deb388c1f4baf186eb370a102dcf00ec09b4cf96c3766b757bfc0480e3',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('row','0049','barbell incline row','22681bcc2d419d664a7874b522b48912bea86fb43077c17c26e7ecc8d9670455',18,'main','strength','strength','strength','pull','upper-back,lats,biceps,rear-delts','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('lowrow','1317','barbell reverse grip incline bench row','7fe9100d59eafd174b205a2d0b9eefe67f8502768a4773381d2f27cfde4104b6',18,'main','strength','strength','strength','pull','lats,upper-back,biceps','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('incline','9Z23cLE','barbell incline bench press seated','c23c343d20c5439ac25a8d5b67505b011702e2dc55ea77964c43cc334680e131',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('close','0030','barbell incline close grip bench press','d3b71f894da5b77dea3542701dff21dbcd78ca498515453c56065011f1558bb1',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('under','0048','barbell incline reverse-grip press','763c7f37c9cafc8e57626da0a56cb87df714b523e2f28b6653019f5e430dffe8',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('high','0050','barbell incline shoulder raise','c9b1a29c8d81470a63da55f2dd882c0000c721d54048f62085125f04b067b3e3',18,'main','strength','strength','strength','push','shoulders,triceps,upper-back','bilateral','sagittal',1,'external-barbell,external-incline-bench','low','high','low'),
  ('ezhigh','0449','ez barbell incline triceps extension','63e7969e9c22abcacf7f95bdbdb68e2654ccc8869c3e146b0e56baf6a47113dc',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-ez-barbell,external-incline-bench','low','high','low'),
  ('leg','0491','incline leg hip raise (leg straight)','b290e7199b32cff0db080efa7cce5f52f1bebdd5806df02be1b1fc19d827b172',18,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,core,quadriceps','bilateral','sagittal',1,'external-incline-bench','low','high','low'),
  ('twist','0495','incline twisting sit-up','277d727d92705b9c36cff57e97ed7c4ec821e11c5ab10328df3f7c46282eb63f',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,hip-flexors','alternating','multiplanar',1,'external-incline-bench','low','high','low'),
  ('crunch','0277','decline crunch','428e38bc69499246a78f855dd056880f7398af1af8fd837d6e547a6f4274e151',18,'main','strength','core','strength_endurance,strength','brace','abs,core','bilateral','sagittal',1,'external-decline-bench','low','high','low'),
  ('sit','0282','decline sit-up','d2bf486f913dd1cbcdc1481123fc87577d4806b6d8cb33e824e20347343b085a',18,'main','strength','core','strength_endurance,strength','brace','abs,hip-flexors,core','bilateral','sagittal',1,'external-decline-bench','low','high','low'),
  ('load','3670','weighted decline sit-up','de6b7424a6d9f4d8f56935bb6ef9a994486094cb8c2ff3df1b60d22b6fd96e97',18,'main','strength','core','strength_endurance,strength','brace','abs,hip-flexors,core','bilateral','sagittal',1,'external-decline-bench,external-weighted','low','high','low'),
  ('decline','0033','barbell decline bench press','4870f4a922a54bf5d63b398976e1adb62be9083965c0206bc6d3ef5d2fcca16b',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-barbell,external-decline-bench','low','high','low'),
  ('supine','1256','barbell reverse grip decline bench press','171911016d3d200829dd91b35acbc1418cd7fe5b2f6c5d62a2a0d04653aa61fc',18,'main','strength','strength','strength','push','chest,shoulders,triceps','bilateral','sagittal',1,'external-barbell,external-decline-bench','low','high','low'),
  ('arc','1255','barbell decline pullover','1da229b6a9ebbc6329ba51a514ec7cd958128f30dc6f7dce0cf4fefc885c1bb3',18,'main','strength','strength','strength','pull','lats,chest,triceps','bilateral','sagittal',1,'external-barbell,external-decline-bench','low','high','low'),
  ('wide','0037','barbell decline wide-grip pullover','fce0afd094dfd8c05f5e1f2abc5007f031c6b149b6811471a2851d55e826a5c9',18,'main','strength','strength','strength','pull','lats,chest,shoulders','bilateral','sagittal',1,'external-barbell,external-decline-bench','low','high','low'),
  ('triceps','0035','barbell decline close grip to skull press','730ae2455a93d16ec5902878fcab033fef9aeefaa53cbd11c81fd0fb4b90506d',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-barbell,external-decline-bench','low','high','low'),
  ('ezclose','0448','ez barbell decline close grip face press','63b256305d594a9c45e5a927ae4d5881b2a86fb4c75fbce7aa40c659212dd338',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-decline-bench,external-ez-barbell','low','high','low'),
  ('ez','2186','ez barbell decline triceps extension','dcb9f5ee329eacfe3bc72758ca8732cade5f27e37c598522d836fd7ac99310d8',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-decline-bench,external-ez-barbell','low','high','low'),
  ('fly','0302','dumbbell decline fly','ed30374d648b348a234d7442a3ced4f330f4e36095029257210543f82e694b5f',18,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('flyone','1276','dumbbell decline one arm fly','c323a38fe799c733b0c73be37408e24e6f9726814af1eb881684963e92d08582',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','unilateral','transverse',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('flyturn','0307','dumbbell decline twist fly','9f11cec02eb18f75c0c9e871ca3fd8644c191db03de8da8c59b89232ed516b8d',18,'main','strength','strength','strength','push,rotate','chest,shoulders,forearms-grip','bilateral','multiplanar',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('press','0303','dumbbell decline hammer press','2bc089f6d2c12c755355fb90ee2af0fb0be5eec09359e3b0eb3e236712080444',18,'main','strength','strength','strength','push','chest,shoulders,triceps','bilateral','sagittal',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('pressone','1617','dumbbell decline one arm hammer press','3f77b2b5ad84ad0e1b40360bc04ef3d11dfd7acce1d93543c9241bfea925e420',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('one','1287','dumbbell one arm decline chest press','e423f40c308de73213860746a999b88e520e201a9272f2a58fbea65989c79d2b',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('shrug','0305','dumbbell decline shrug','dd5d05a4a7dc29c27e409ba8986b5f08b948c081048923a1e2697af2cc410d5d',18,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','sagittal',1,'external-decline-bench,external-dumbbell','low','high','low'),
  ('extend','0306','dumbbell decline triceps extension','491e4bb8f35c94802ac97244cbc0b5ca1dbdc3494f7bfd88fd3c970ba4fa54e5',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-decline-bench,external-dumbbell','low','high','low')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN selected_imports e ON p.original=e.original AND p.digest=e.digest AND p.source_id=e.source_id
WHERE NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(age>=18,IF(locale='de','Nur für Erwachsene. ','Adults only. '),'')||
  IF(locale='de','Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(risk='high',IF(locale='de','Nur Einzelversuche mit voller Erholung und direkter Aufsicht.','Single attempts with full recovery and direct supervision only.'),
    IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.')) AS rest
FROM import_proposals p JOIN (VALUES
  ('hammer','de','Einarmiger Hammercurl am Curlpult','Mit neutralem Griff den Ellenbogen beugen','Am eingestellten Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit dem Daumen nach oben halten.','Bei aufliegendem Oberarm den Unterarm zur Schulter führen.','Langsam bis kurz vor die volle Streckung senken und nach sicherer Ablage wechseln.','Die Hand bleibt in Verlängerung des Unterarms','Unter direkter Aufsicht erst nach stabiler Auflage üben und bei Ellenbogendruck stoppen','Den Weg ohne Hantel proben','Das Senken verlangsamen'),
  ('hammer','en','Single-arm preacher hammer curl','Flex the elbow with a neutral grip','Sit at an adjusted preacher bench with one upper arm on the pad and a light dumbbell held thumb up.','Keep the upper arm supported and bring the forearm toward the shoulder.','Lower slowly to just short of full extension and switch sides after setting down securely.','Keep the hand aligned with the forearm','Require direct supervision and stable support first and stop for elbow pressure','Rehearse without the dumbbell','Slow the lowering phase'),
  ('single','de','Einarmiger Untergriffcurl im Sitzen am Curlpult','Den Bizeps mit aufliegendem Oberarm kräftigen','Am Curlpult mit festen Füßen sitzen und einen Oberarm auf das Polster legen und eine leichte Kurzhantel mit der Handfläche nach oben übernehmen.','Die Hantel ohne Abheben des Oberarms zur Schulter beugen.','Den Unterarm kontrolliert senken und mit leicht gebeugtem Ellenbogen übergeben und wechseln.','Die Brust bleibt am Polster','Nur nach schmerzfreier Unterarmdrehung unter direkter Aufsicht üben und bei Abheben des Oberarms stoppen','Den Weg verkürzen','Oben kurz halten'),
  ('single','en','Seated single-arm underhand preacher curl','Strengthen the biceps with the upper arm supported','Sit at the preacher bench with feet planted and one upper arm on the pad and accept a light dumbbell palm up.','Curl toward the shoulder without lifting the upper arm.','Lower the forearm with control and hand off with the elbow slightly bent before switching sides.','Keep the chest against the pad','Require direct supervision and comfortable forearm rotation first and stop if the upper arm lifts','Shorten the range','Pause briefly at the top'),
  ('alternate','de','Wechselnde Hammercurls am Curlpult','Im Neutralgriff die Beugung beider Arme abwechseln','Am eingestellten Curlpult sitzen und beide Oberarme auflegen und je eine leichte Kurzhantel mit Daumen oben halten.','Eine Hantel zur Schulter führen und den anderen Ellenbogen leicht gebeugt ruhig halten.','Die Hantel langsam zurückführen und erst dann den zweiten Unterarm heben.','Die Schultern bleiben tief','Nur nach sicherem Einzelcurl unter direkter Aufsicht üben und bei unruhigem Griff abbrechen','Nur einen Arm ohne zweite Hantel üben','Zwischen den Seiten kurz halten'),
  ('alternate','en','Alternating preacher hammer curls','Alternate elbow flexion with a neutral grip','Sit at the adjusted preacher bench with both upper arms supported and one light dumbbell in each hand with thumbs up.','Curl one weight toward the shoulder and hold the other elbow still and slightly bent.','Lower the weight slowly before raising the other forearm.','Keep the shoulders down','Require direct supervision and a stable single curl first and stop if grip becomes unsteady','Work one arm without a second weight','Pause between sides'),
  ('pair','de','Beidarmiger Kurzhantelcurl im Untergriff am Curlpult','Beide Ellenbogen gleichzeitig und gleichmäßig beugen','Im Sitz am Curlpult beide Oberarme auflegen und je eine leichte Kurzhantel mit den Handflächen nach oben übernehmen.','Beide Hanteln gleichzeitig in Richtung der Schultern führen.','Die Unterarme gleichmäßig bis kurz vor die volle Streckung zurückführen.','Die Ellenbogen behalten ihren Abstand','Unter direkter Aufsicht nach sicherem einarmigem Curl üben und bei seitlichem Ausweichen stoppen','Die Bewegung ohne Hanteln üben','Den Rückweg verlangsamen'),
  ('pair','en','Two-dumbbell underhand preacher curl','Flex both elbows evenly at the same time','Sit at a preacher bench with both upper arms on the pad and accept one light dumbbell in each hand with palms up.','Curl both weights toward the shoulders together.','Lower the forearms evenly to just short of full extension.','Maintain elbow spacing','Require direct supervision and a secure single-arm curl first and stop for sideways lean','Rehearse without weights','Slow the return'),
  ('support','de','Stehender Untergriffcurl mit einer Hand an der Schrägbank','Den arbeitenden Arm mit ruhigem Stand beugen','Neben einer verriegelten Schrägbank stehen und eine Hand auflegen und in der anderen eine leichte Kurzhantel mit Handfläche nach vorn halten.','Den freien Ellenbogen am Körper lassen und die Hantel zur Schulter führen.','Ohne Schwung absenken und nach sicherer Ablage die Seite wechseln.','Nur die freie Hand stützt auf der Bank','Unter direkter Aufsicht nach Prüfung des sicheren Stands üben und bei Kippen der Bank sofort stoppen','Ohne Hantel beugen','Auf halbem Rückweg innehalten'),
  ('support','en','Standing curl with one hand braced on an incline bench','Curl the working arm from a steady stance','Stand next to a locked incline bench with one hand braced on it and a light dumbbell in the other hand facing palm forward.','Keep the working elbow by the side and curl the dumbbell toward the shoulder.','Lower without swinging and switch sides after setting the weight down securely.','Only the empty hand rests on the bench','Require direct supervision and stable footing first and stop immediately if the bench tilts','Curl without the dumbbell','Pause halfway down'),
  ('reverse','de','Langhantelcurl im Obergriff am Curlpult','Die Unterarme beim Beugen im Obergriff stabilisieren','Am eingestellten Curlpult beide Oberarme auflegen und eine leichte gerade Übungsstange ohne Scheiben schulterbreit von oben übernehmen.','Die Ellenbogen beugen und die Stange gleichmäßig in Richtung Brust führen.','Mit geraden Handgelenken langsam zurückführen und vor der vollen Streckung übergeben.','Die Handrücken zeigen nach oben','Nur einzeln mit direkter Übergabe nach sicherem Obergriff üben und bei Handgelenkdruck abbrechen','Ohne Stange beugen','Die Stange auf halber Höhe kurz halten'),
  ('reverse','en','Overhand straight-bar preacher curl','Stabilize the forearms during overhand curls','Rest both upper arms on the adjusted preacher pad and accept a light unplated straight practice bar in a shoulder-width overhand grip.','Bend the elbows and bring the bar evenly toward the chest.','Lower slowly with straight wrists and hand off before full extension.','Keep the backs of the hands up','Practice individually with a directly supervised handoff after a secure overhand grip and stop for wrist pressure','Curl without a bar','Pause at midrange'),
  ('ezcurl','de','Enger Untergriffcurl am Curlpult mit SZ-Stange','Die Ellenbogen mit engem Schräggriff kontrolliert beugen','Im Sitz am Curlpult die Oberarme auflegen und eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen von unten übernehmen.','Die Stange mit ruhigen Oberarmen gleichmäßig zur Brust beugen.','Bis kurz vor die volle Streckung senken und gesichert übergeben.','Die Hände greifen spiegelgleich','Nur einzeln mit direkter Übergabe nach Prüfung des Griffwinkels üben und bei Zug im Ellenbogen stoppen','Ohne Stange den Weg proben','Die Rückkehr verlangsamen'),
  ('ezcurl','en','Close underhand EZ bar preacher curl','Control elbow flexion with a narrow angled grip','Sit at a preacher bench with upper arms supported and accept a light unplated EZ bar from below on the inner angles.','Curl the bar evenly toward the chest with still upper arms.','Lower to just short of full extension and hand back securely.','Use matching angles for both hands','Practice individually with a directly supervised handoff after checking grip angle and stop for elbow strain','Rehearse without a bar','Slow the return'),
  ('turn','de','Einarmiger Zottman-Curl im Sitz am Curlpult','Beugen und Absenken mit Griffwechsel verbinden','Am Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit der Handfläche nach oben halten.','Zur Schulter beugen und oben den Unterarm langsam bis zur Handfläche nach unten drehen.','Mit Handrücken oben absenken und vor der Streckung zurückdrehen und nach Ablage wechseln.','Die Drehung kommt aus dem Unterarm','Nur einzeln unter direkter Aufsicht nach sicherem Curl in beiden Griffen üben und bei Widerstand gegen die Drehung stoppen','Ohne Hantel drehen','Vor dem Absenken kurz halten'),
  ('turn','en','Seated single-arm Zottman preacher curl','Link curling and lowering through a grip change','Sit at a preacher bench with one upper arm on the pad and hold a light dumbbell palm up.','Curl toward the shoulder and slowly turn the forearm at the top until the palm faces down.','Lower knuckles up and turn back before full extension then set down and switch sides.','Rotate from the forearm','Practice individually under direct supervision after stable curls in both grips and stop for resistance to rotation','Turn without a weight','Pause before lowering'),
  ('turnpair','de','Stehender Zottman-Curl mit zwei Kurzhanteln am Curlpult','Die Griffdrehung beider Unterarme gemeinsam steuern','Am höhenverstellbaren Curlpult stehen und mit beiden Oberarmen auf dem Polster je eine leichte Kurzhantel im Untergriff halten.','Beide Hanteln zur Schulter führen und oben die Unterarme gleichzeitig in den Obergriff drehen.','Mit Handrücken oben senken und vor der Streckung zum Untergriff zurückkehren.','Die Brust bleibt nahe am Polster','Nur einzeln unter direkter Aufsicht nach sicherer einarmiger Drehung üben und bei ungleichem Griff stoppen','Den Griffwechsel ohne Hanteln proben','Oben vor der Drehung kurz halten'),
  ('turnpair','en','Standing two-dumbbell Zottman preacher curl','Coordinate both forearms through the grip change','Stand at a height-adjusted preacher bench with both upper arms supported and a light dumbbell in each hand in an underhand grip.','Curl both weights toward the shoulders and rotate the forearms together into an overhand grip at the top.','Lower knuckles up and return to an underhand grip before full extension.','Keep the chest close to the pad','Practice individually under direct supervision after secure single-arm rotation and stop for uneven grip','Practice the grip change without weights','Pause before turning at the top'),
  ('prone','de','Langhantelcurl in Bauchlage mit Schrägbankstütz','Die Arme bei gestützter Brust ohne Schwung beugen','Brust und Bauch auf die verriegelte Schrägbank legen und bei festen Füßen eine leichte gerade Stange ohne Scheiben schulterbreit von unten übernehmen.','Die Oberarme senkrecht hängen lassen und die Stange in Richtung der Schultern beugen.','Langsam bis zur leichten Ellenbogenbeugung senken und gesichert übergeben.','Die Brust bleibt auf der Bank','Nur einzeln mit direkter Übergabe nach Prüfung der Bodenfreiheit üben und bei Schwingen abbrechen','Ohne Stange beugen','Kurz in der Beugung halten'),
  ('prone','en','Chest-supported incline barbell curl','Curl without swinging with the chest supported','Rest chest and abdomen on a locked incline bench and plant both feet before accepting a light unplated straight bar from below at shoulder width.','Keep upper arms hanging vertically and curl the bar toward the shoulders.','Lower slowly to a slight elbow bend and hand back securely.','Keep the chest on the bench','Practice individually with a directly supervised handoff after checking floor clearance and stop for swinging','Curl without the bar','Pause briefly in flexion'),
  ('row','de','Brusthohes Langhantelrudern an der Schrägbank','Den oberen Rücken bei gestütztem Oberkörper kräftigen','Die Brust auf der verriegelten Schrägbank ablegen und mit festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff übernehmen.','Die Ellenbogen schräg nach hinten führen und die Stange in Richtung untere Brust ziehen.','Vor dem Polster stoppen und gleichmäßig absenken und die Stange übergeben.','Die Brust bleibt gestützt','Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Kontakt mit dem Gestell abbrechen','Ohne Stange ziehen','Den Zug oben kurz halten'),
  ('row','en','Chest-height incline bench barbell row','Strengthen the upper back with the torso supported','Rest the chest on a locked incline bench with feet planted and accept a light unplated practice bar in an overhand grip just outside shoulder width.','Draw elbows diagonally back to pull the bar toward the lower chest.','Stop before the pad and lower evenly before handing back the bar.','Keep the chest supported','Practice individually with a directly supervised handoff after checking bar clearance and stop for frame contact','Row without a bar','Pause briefly in the pull'),
  ('lowrow','de','Tiefer Stangenzug zur Schrägbank im Sitz','Die Ellenbogen dicht am Körper nach hinten ziehen','Zur Lehne der verriegelten Schrägbank gewandt sitzen und mit gestützter Brust eine leichte Stange ohne Scheiben im Obergriff übernehmen.','Die Ellenbogen eng nach hinten ziehen und die Stange in Richtung Oberbauch führen.','Rechtzeitig vor dem Polster umkehren und kontrolliert senken und übergeben.','Der Nacken bleibt lang','Nur einzeln mit direkter Übergabe nach Prüfung der Bewegungsfreiheit üben und bei Abheben der Brust stoppen','Nur die Schulterblätter bewegen','Die Rückkehr verlangsamen'),
  ('lowrow','en','Low seated incline bench bar row','Pull the elbows back close to the sides','Sit facing the backrest of a locked incline bench and support the chest before accepting a light unplated bar in an overhand grip.','Pull the elbows close to the ribs and guide the bar toward the upper abdomen.','Reverse well before the pad and lower under control before handing off.','Keep the neck long','Practice individually with a directly supervised handoff after checking clearance and stop if the chest lifts','Move only the shoulder blades','Slow the return'),
  ('incline','de','Schrägbankdrücken mit gerader Übungsstange','Die Brust beim schrägen Drücken kräftigen','An der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schulterbreite über der oberen Brust übernehmen.','Die Stange langsam zur oberen Brust führen und die Ellenbogen schräg nach unten öffnen.','Über der Brust anhalten und gleichmäßig hochdrücken und gesichert übergeben.','Kopf und Rücken bleiben gestützt','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Kippen abbrechen','Den Weg ohne Stange proben','Das Senken verlangsamen'),
  ('incline','en','Straight practice bar incline chest press','Strengthen the chest during an inclined press','Recline on a locked incline bench with feet planted and accept a light unplated practice bar over the upper chest with an overhand grip just outside shoulder width.','Lower slowly toward the upper chest with elbows opening diagonally downward.','Stop above the chest and press up evenly before a secure handoff.','Keep the head and back supported','Practice individually with direct spotting and handoff after a secure flat press and stop for bar tilt','Rehearse without a bar','Slow the descent'),
  ('close','de','Enges Drücken auf der Schrägbank mit gerader Stange','Die Armstreckung mit nahen Ellenbogen kräftigen','Auf der verriegelten Schrägbank zurücklehnen und bei festen Füßen eine leichte Stange ohne Scheiben etwas enger als schulterbreit von oben über der Brust übernehmen.','Mit nahen Ellenbogen kurz über die Brust senken und die Handgelenke gerade halten.','Die Stange ruhig hochdrücken und der Sicherung übergeben.','Die Unterarme bleiben unten annähernd senkrecht','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen','Den Griff schulterbreit öffnen','Die Umkehr kurz verzögern'),
  ('close','en','Close-grip straight-bar incline press','Strengthen elbow extension with elbows tucked','Recline on a locked incline bench with feet planted and accept a light unplated bar above the chest with an overhand grip just inside shoulder width.','Lower to just above the chest with elbows close and wrists straight.','Press the bar smoothly up and hand it back to the spotter.','Keep forearms nearly vertical at the bottom','Practice individually with direct spotting and handoff after a secure standard grip and stop for wrist pressure','Open to shoulder width','Pause briefly before reversing'),
  ('under','de','Schrägbankdrücken mit Stange im Untergriff','Die Stange im Untergriff gleichmäßig drücken','Auf der verriegelten Schrägbank anlehnen und bei festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust übernehmen.','Die Stange mit körpernahen Ellenbogen kontrolliert in Richtung der Brust senken.','Mit geschlossenem Griff ruhig nach oben drücken und gesichert übergeben.','Die Daumen umschließen die Stange','Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Untergriffprobe üben und bei nachlassendem Griff abbrechen','Den Weg ohne Stange proben','Die Stange oben kurz stabilisieren'),
  ('under','en','Underhand incline practice bar press','Press the bar evenly with a reverse grip','Recline on a locked incline bench with feet planted and accept a light unplated practice bar above the chest with palms toward the face just outside shoulder width.','Lower toward the chest with control and elbows close to the body.','Press up smoothly with a closed grip and hand back securely.','Wrap thumbs around the bar','Practice individually with direct spotting and handoff after a stable underhand rehearsal and stop if grip weakens','Rehearse without a bar','Steady the bar briefly at the top'),
  ('high','de','Schulterdrücken mit Stange an der steilen Schrägbank','Die Arme mit gestütztem Rücken nach oben strecken','An die steil eingestellte und verriegelte Schrägbank lehnen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern übernehmen.','Mit festen Füßen die Stange am Gesicht vorbei über die Schultern drücken.','Gleichmäßig nach vorn zur Schulterlinie senken und gesichert übergeben.','Die unteren Rippen bleiben ruhig','Nur einzeln mit direkter Sicherung und Übergabe nach freier Armhebung üben und bei Hohlkreuz abbrechen','Die Arme ohne Stange heben','Am oberen Punkt kurz halten'),
  ('high','en','High incline supported bar shoulder press','Extend the arms overhead with back support','Recline against a steep locked incline bench and accept a light unplated practice bar at the front of the shoulders with an overhand grip just outside shoulder width.','Keep feet planted and press past the face to above the shoulders.','Lower evenly in front to shoulder level and hand off securely.','Keep lower ribs steady','Practice individually with direct spotting and handoff after free arm elevation and stop if the back arches','Lift the arms without a bar','Hold briefly at the top'),
  ('ezhigh','de','Überkopfstrecken mit SZ-Stange an der Schrägbank','Die Ellenbogen bei unterstütztem Rücken strecken','Mit festen Füßen an der steilen verriegelten Schrägbank anlehnen und eine leichte SZ-Stange ohne Scheiben im symmetrischen Obergriff über Kopf übernehmen.','Bei stillen Oberarmen die Ellenbogen leicht beugen und die Stange in einem kurzen Bogen mit Abstand hinter den Kopf führen.','Die Ellenbogen wieder strecken und die Stange oben gesichert übergeben.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfprobe üben und bei geringem Kopfabstand sofort stoppen','Die Bewegung ohne Stange proben','Den Rückweg verlangsamen'),
  ('ezhigh','en','Incline bench overhead EZ bar extension','Extend the elbows with the back supported','Recline against a steep locked incline bench with feet planted and accept a light unplated EZ bar overhead with a symmetric overhand grip.','Keep upper arms still and bend the elbows slightly to guide the bar through a short arc well clear behind the head.','Straighten the elbows again and hand off securely at the top.','Keep the wrists straight','Practice individually with direct spotting and handoff after a free overhead rehearsal and stop immediately for reduced head clearance','Rehearse without a bar','Slow the return'),
  ('leg','de','Beinheben mit langen Beinen an der Schrägbank','Die Beine bei stabilem Becken anheben','In Rückenlage mit erhöhtem Kopf auf einer flach geneigten verriegelten Schrägbank die Seitengriffe fassen und die Beine lang auflegen.','Mit weichen Knien beide Beine gemeinsam ein kurzes Stück anheben und den Rücken gestützt lassen.','Langsam absenken und die Beine ruhig auflegen.','Das Becken bleibt auf der Bank','Nur einzeln unter direkter Aufsicht nach stabilem Beinheben mit gebeugten Knien üben und bei Hohlkreuz stoppen','Die Knie stärker beugen','Die Beine kurz über der Auflage halten'),
  ('leg','en','Long-leg raise on an incline bench','Raise both legs with a stable pelvis','Lie face up with head elevated on a shallow locked incline bench and grasp the side handles with legs resting long.','Lift both legs a short distance together with soft knees and the back supported.','Lower slowly and rest both legs quietly on the pad.','Keep the pelvis on the bench','Practice individually under direct supervision after stable bent-knee raises and stop if the back arches','Bend the knees further','Pause just above the pad'),
  ('twist','de','Aufrichten mit kleiner Drehung an der Schrägbank','Den Rumpf beim Aufrichten kontrolliert drehen','An einer flach ansteigenden verriegelten Schrägbank zurücklehnen und die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.','Die Schultern anheben und den Brustkorb leicht in Richtung des gegenüberliegenden Knies drehen.','Zur Mitte zurückdrehen und kontrolliert ablegen und beim nächsten Versuch die Seite wechseln.','Das Becken bleibt gleichmäßig belastet','Nur einzeln unter direkter Aufsicht nach sicherem geradem Aufrichten üben und bei Zug im Rücken abbrechen','Ohne Drehung aufrichten','Den Rückweg verlangsamen'),
  ('twist','en','Incline bench curl-up with a small turn','Control trunk rotation while curling up','Recline on a shallow locked incline bench with feet secured under pads and arms crossed over the chest.','Raise the shoulders and gently turn the chest toward the opposite knee.','Return to centre before lowering with control and alternate sides on the next attempt.','Keep weight even across the pelvis','Practice individually under direct supervision after a secure straight curl-up and stop for back strain','Curl up without turning','Slow the return'),
  ('crunch','de','Kurzer Crunch auf der Negativbank','Die Schultern durch Anspannen der Bauchmuskeln abheben','Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.','Die Schulterblätter leicht abheben und die unteren Rippen zum Becken führen.','Den oberen Rücken langsam wieder auflegen.','Der untere Rücken bleibt auf dem Polster','Nur einzeln unter direkter Aufsicht nach sicherem Crunch in flacher Lage üben und bei Schwindel stoppen','Die Neigung verringern','Die Schultern kurz oben halten'),
  ('crunch','en','Short decline bench crunch','Lift the shoulders by engaging the abdominals','Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed at the chest.','Lift the shoulder blades slightly and draw the lower ribs toward the pelvis.','Slowly rest the upper back on the bench again.','Keep the lower back on the pad','Practice individually under direct supervision after a stable flat crunch and stop for dizziness','Reduce the decline','Hold the shoulders up briefly'),
  ('sit','de','Kontrollierter Sit-up auf der Negativbank','Das Aufrichten ohne Schwung steuern','Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme auf der Brust kreuzen.','Den Rumpf über die Schulterhebung hinaus in Richtung Sitz aufrichten und ausatmen.','Das Becken stabil halten und gleichmäßig zurücklehnen bis der Rücken aufliegt.','Der Kopf folgt dem Rumpf','Nur einzeln unter direkter Aufsicht nach sicherem kurzem Crunch üben und bei Schwindel abbrechen','Nur die Schultern anheben','Die Rückkehr verlangsamen'),
  ('sit','en','Controlled decline bench sit-up','Control the rise without momentum','Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed on the chest.','Lift the trunk beyond a shoulder curl toward sitting and exhale.','Keep the pelvis steady and recline evenly until the back is supported.','Let the head follow the trunk','Practice individually under direct supervision after a stable short crunch and stop for dizziness','Lift only the shoulders','Slow the descent'),
  ('load','de','Sit-up mit leichter Zusatzlast auf der Negativbank','Die Rumpfbewegung mit körpernaher Last stabilisieren','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine kleine leichte Gewichtsscheibe mit beiden Händen an der Brust halten.','Ohne Schwung in Richtung Sitz aufrichten und die Scheibe an der Brust lassen.','Kontrolliert zurücklehnen und die Last im Liegen gesichert übergeben.','Beide Hände halten die Scheibe fest','Nur einzeln mit direkter Übergabe nach stabilem Sit-up ohne Last üben und bei Schwindel oder Griffverlust sofort abbrechen','Ohne Zusatzlast üben','Die Rückkehr leicht verlangsamen'),
  ('load','en','Light weighted decline bench sit-up','Stabilize the trunk with a load close to the body','Lie face up on a locked shallow decline bench with feet secured and hold one small light weight plate against the chest with both hands.','Rise toward sitting without swinging and keep the plate against the chest.','Recline under control and hand off the load securely while lying back.','Keep both hands secured on the plate','Practice individually with a directly supervised handoff after a stable unloaded sit-up and stop immediately for dizziness or grip loss','Practice without extra weight','Slow the return slightly'),
  ('decline','de','Negativbankdrücken mit gerader Übungsstange','Die Brust bei leichter Negativneigung kräftigen','Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte gerade Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit über der Brust übernehmen.','Mit nahen Ellenbogen die Stange kontrolliert bis knapp über die untere Brust senken.','Die Stange ruhig hochdrücken und gesichert übergeben bevor die Füße gelöst werden.','Die Unterarme bleiben unten senkrecht','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Schwindel stoppen','Den Weg ohne Stange proben','Das Absenken verlangsamen'),
  ('decline','en','Straight practice bar decline press','Strengthen the chest at a mild decline','Secure the feet on a locked shallow decline bench and accept a light unplated straight bar over the chest with an overhand grip just outside shoulder width.','Keep elbows close and lower under control to just above the lower chest.','Press smoothly up and hand back securely before releasing the feet.','Keep forearms vertical at the bottom','Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness','Rehearse without a bar','Slow the descent'),
  ('supine','de','Negativbankdrücken mit Stange im Untergriff','Die Stange bei leichter Negativneigung im Untergriff stabilisieren','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben mit Handflächen zum Gesicht über der Brust übernehmen.','Die Stange bei leicht über schulterbreitem Griff und körpernahen Ellenbogen in Richtung untere Brust senken.','Mit geschlossenen Händen wieder hochdrücken und gesichert übergeben.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Untergriffdrücken üben und bei nachlassendem Griff oder Schwindel abbrechen','Den Griff ohne Stange proben','Oben kurz stabilisieren'),
  ('supine','en','Underhand decline bench press','Balance the bar in an underhand grip at a slight decline','Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with palms toward the face.','Hold just outside shoulder width and lower toward the lower chest with elbows tucked.','Press back up with a closed grip and hand off securely.','Keep wrists straight','Practice individually with direct spotting and handoff after a secure flat underhand press and stop for grip loss or dizziness','Rehearse the grip without the bar','Stabilize briefly at the top'),
  ('arc','de','Überzug mit leicht gebeugten Armen auf der Negativbank','Die Stange im Schulterbogen zurück über die Brust führen','Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Stange ohne Scheiben knapp außerhalb der Schulterbreite von oben über der Brust übernehmen.','Die Arme leicht gebeugt lassen und die Stange in einem kurzen Bogen kopfwärts führen und deutlich über dem Kopf stoppen.','Die Stange über die Brust zurückführen und gesichert übergeben.','Der Ellenbogenwinkel bleibt gleich','Nur einzeln mit direkter Sicherung und Übergabe nach freier Schulterprobe üben und bei Schwindel oder geringem Kopfabstand abbrechen','Den Bogen ohne Stange proben','Den Rückweg verlangsamen'),
  ('arc','en','Soft-elbow decline bar pullover','Return the bar above the chest through a shoulder arc','Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar over the chest in an overhand grip just outside shoulder width.','Keep elbows slightly bent and guide the bar in a short arc toward the head stopping well above it.','Bring the bar back over the chest and hand off securely.','Maintain the same elbow angle','Practice individually with direct spotting and handoff after a free shoulder rehearsal and stop for dizziness or reduced head clearance','Rehearse the arc without the bar','Slow the return'),
  ('wide','de','Breiter Überzug auf der Negativbank mit langen Armen','Den weiten Griff mit langem Hebel kontrollieren','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben im weiten Obergriff über der Brust übernehmen.','Mit langen Armen einen kleinen Bogen zum Kopf hin beschreiben und weit über der Stirn anhalten.','Die Stange ohne Schwung zur Brustlinie zurückführen und gesichert übergeben.','Die unteren Rippen bleiben ruhig','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem kurzem Überzug üben und bei Schwindel oder Schulterdruck stoppen','Die Arme stärker beugen','Die Umkehr langsam ausführen'),
  ('wide','en','Wide-grip long-arm decline pullover','Control a long lever with a wide grip','Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with a wide overhand grip.','Keep arms long and trace a small arc toward the head stopping high above the forehead.','Return to the chest line without swinging and hand off securely.','Keep lower ribs steady','Practice individually with direct spotting and handoff after a secure short pullover and stop for dizziness or shoulder pressure','Bend the elbows more','Reverse slowly'),
  ('triceps','de','Enges Trizepsstrecken auf der Negativbank mit gerader Stange','Die Ellenbogen bei ruhigen Oberarmen strecken','Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte gerade Stange ohne Scheiben im engen Obergriff über der Brust übernehmen.','Bei festen Oberarmen nur die Ellenbogen etwas beugen und die Stange mit großem Abstand über dem Gesicht halten.','Ruhig zum langen Arm zurückkehren und gesichert übergeben.','Die Ellenbogen bleiben parallel','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen','Ohne Stange strecken','Die Rückkehr verlangsamen'),
  ('triceps','en','Close-grip decline straight-bar triceps extension','Straighten the elbows with still upper arms','Lie face up on a locked shallow decline bench with feet secured and accept a light unplated straight bar in a narrow overhand grip above the chest.','Keep upper arms steady and bend only the elbows a little keeping the bar well clear above the face.','Return smoothly to long arms and hand off securely.','Keep elbows parallel','Practice individually with direct spotting and handoff after a stable flat extension and stop for dizziness or reduced head clearance','Extend without a bar','Slow the return'),
  ('ezclose','de','Enges Trizepsstrecken an der Negativbank mit SZ-Stange','Die Ellenbogen mit engem Schräggriff strecken','Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen über der Brust übernehmen.','Mit leicht zueinander zeigenden Handflächen beide Ellenbogen wenig beugen und die Stange weit über der Stirn halten.','Ohne Ausweichen der Oberarme strecken und gesichert übergeben.','Die Hände greifen spiegelgleich','Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Griffprobe üben und bei Schwindel oder geringem Kopfabstand stoppen','Den Weg ohne Stange üben','Die Beugung verlangsamen'),
  ('ezclose','en','Close-grip decline EZ bar extension','Extend the elbows with a narrow angled grip','Lie face up with feet secured on a locked shallow decline bench and accept a light unplated EZ bar above the chest on its inner angles.','Turn palms slightly toward each other and bend both elbows a little keeping the bar high above the forehead.','Extend without moving the upper arms and hand off securely.','Match the grip on both sides','Practice individually with direct spotting and handoff after a secure grip rehearsal and stop for dizziness or reduced head clearance','Trace the path without a bar','Slow the bend'),
  ('ez','de','Schulterbreites SZ-Trizepsstrecken auf der Negativbank','Die Armstreckung im schulterbreiten Obergriff kräftigen','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte SZ-Stange ohne Scheiben schulterbreit im Obergriff über der Brust übernehmen.','Beide Ellenbogen ein kleines Stück beugen und mit deutlichem Abstand über dem Gesicht umkehren.','Die Unterarme nach oben führen und die Stange gesichert übergeben.','Die Oberarme bleiben ruhig','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken auf flacher Bank üben und bei Schwindel oder Kippen stoppen','Ohne Stange beugen und strecken','Den Rückweg verlangsamen'),
  ('ez','en','Shoulder-width decline EZ bar triceps extension','Strengthen elbow extension with a shoulder-width overhand grip','Lie face up on a locked shallow decline bench with feet secured and accept a light unplated EZ bar over the chest in a shoulder-width overhand grip.','Bend both elbows a short distance and reverse well above the face.','Bring forearms up and hand off the bar securely.','Keep upper arms still','Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or tilting','Bend and straighten without a bar','Slow the return'),
  ('fly','de','Kurzhantelfliegende auf der Negativbank','Die Arme über der Brust im Bogen schließen','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.','Beide Arme leicht gebeugt seitlich öffnen und vor der Schulterebene stoppen.','Im gleichen Bogen über die Brust zurückführen und gesichert übergeben.','Die Ellenbogen behalten ihren Winkel','Nur einzeln mit direkter Sicherung und Übergabe nach sicherer flacher Variante üben und bei Schwindel oder Zug in der Schulter stoppen','Den Bogen verkürzen','Die Öffnung verlangsamen'),
  ('fly','en','Decline bench dumbbell fly','Close the arms in an arc over the chest','Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells over the chest with palms facing each other.','Open both slightly bent arms sideways stopping before shoulder level.','Reverse the same arc over the chest and hand off securely.','Keep the elbow angle steady','Practice individually with direct spotting and handoff after a secure flat fly and stop for dizziness or shoulder strain','Shorten the arc','Slow the opening'),
  ('flyone','de','Einarmige Fliegende auf der Negativbank','Den Rumpf beim einseitigen Öffnen stabilisieren','In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.','Den leicht gebeugten Arm seitlich ein kurzes Stück öffnen und beide Schultern aufliegen lassen.','Über der Brust schließen und gesichert übergeben bevor die Seite wechselt.','Das Becken bleibt mittig','Nur einzeln mit direkter Sicherung und Übergabe nach stabiler beidarmiger Variante üben und bei Drehung oder Schwindel stoppen','Ohne Hantel öffnen','Das Schließen verlangsamen'),
  ('flyone','en','Single-arm decline bench fly','Keep the trunk steady while opening one arm','Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell over one side of the chest with the empty hand on the pad.','Open the slightly bent arm a short way sideways keeping both shoulders supported.','Close above the chest and hand off securely before switching sides.','Keep the pelvis centred','Practice individually with direct spotting and handoff after a stable two-arm fly and stop for rotation or dizziness','Open without a weight','Slow the closing arc'),
  ('flyturn','de','Fliegende mit Unterarmdrehung auf der Negativbank','Den Schulterbogen mit kleiner Griffdrehung verbinden','Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.','Die leicht gebeugten Arme seitlich ein wenig öffnen und die Handflächen etwas in Richtung Füße drehen.','Beim Schließen die Drehung zurücknehmen und beide Hanteln gesichert übergeben.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schwindel oder Schulterdruck abbrechen','Die Drehung weglassen','Die Rückdrehung verlangsamen'),
  ('flyturn','en','Decline fly with forearm rotation','Coordinate a shoulder arc and a small grip turn','Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with palms facing each other.','Open the softly bent arms a little sideways and turn palms slightly toward the feet.','Undo the turn as the arms close and hand off both weights securely.','Keep wrists straight','Practice individually with direct spotting and handoff after a secure fly without rotation and stop for dizziness or shoulder pressure','Omit the turn','Slow the return rotation'),
  ('press','de','Kurzhanteldrücken im Parallelgriff auf der Negativbank','Die Brust mit parallelen Hanteln kräftigen','Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.','Die Ellenbogen dicht am Körper beugen und die Hanteln bis knapp über die Brustseiten führen.','Beide Hanteln gleichzeitig hochdrücken und gesichert übergeben.','Die Griffe bleiben parallel','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Drücken üben und bei Schwindel oder Kippen stoppen','Die Tiefe verringern','Den Rückweg verlangsamen'),
  ('press','en','Neutral-grip decline dumbbell press','Strengthen the chest with parallel weights','Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells above the chest with palms facing each other.','Bend elbows close to the sides and lower the weights just above either side of the chest.','Press both weights up together and hand off securely.','Keep handles parallel','Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness or tipping','Reduce the depth','Slow the return'),
  ('pressone','de','Einarmiges Drücken im Neutralgriff auf der Negativbank','Die einseitige Druckbewegung im Parallelgriff kontrollieren','Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Kurzhantel seitlich an der Brust mit Handfläche nach innen übernehmen.','Die Hantel mit körpernahem Ellenbogen nach oben drücken und die andere Schulter gestützt lassen.','Langsam zur Brustseite senken und gesichert übergeben und wechseln.','Die Handfläche zeigt zur Körpermitte','Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Drücken üben und bei Schwindel oder Drehung stoppen','Ohne Hantel drücken','Oben kurz halten'),
  ('pressone','en','Single-arm neutral-grip decline press','Control a one-sided press with a neutral grip','Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell beside the chest with palm facing inward.','Press up with elbow near the side and keep the other shoulder supported.','Lower slowly to the side of the chest and hand off securely before switching.','Keep the palm facing the midline','Practice individually with direct spotting and handoff after a stable two-arm press and stop for dizziness or rotation','Press without a weight','Pause at the top'),
  ('one','de','Einarmiges Negativbankdrücken im Obergriff','Den Rumpf unter einseitiger Drucklast stabilisieren','Auf der leicht abfallenden verriegelten Negativbank mit gesicherten Füßen in Rückenlage eine leichte Kurzhantel seitlich an der Brust mit Handfläche zu den Füßen übernehmen.','Die Hantel bei leicht geöffnetem Ellenbogen gerade über die Brust drücken und die freie Hand am Polster lassen.','Zur Brustseite zurückführen und gesichert übergeben und wechseln.','Beide Schultern bleiben gestützt','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Parallelgriff üben und bei Schwindel oder seitlichem Kippen stoppen','Den Weg ohne Hantel proben','Die Abwärtsbewegung verlangsamen'),
  ('one','en','Single-arm overhand decline chest press','Resist trunk movement under a one-sided pressing load','Lie face up on a locked shallow decline bench with feet secured and accept a light dumbbell beside the chest with palm facing the feet.','Press straight above the chest with elbow slightly open and keep the free hand on the pad.','Return beside the chest and hand off securely before switching sides.','Keep both shoulders supported','Practice individually with direct spotting and handoff after a secure neutral grip and stop for dizziness or sideways tilt','Rehearse without a weight','Slow the descent'),
  ('shrug','de','Schulterheben in Bauchlage auf der Negativbank','Die Schultern bei gestützter Brust anheben','Auf einer für Bauchlage geeigneten leicht abfallenden Negativbank die Beine sichern und mit gestützter Brust zwei leichte Kurzhanteln frei unter den Schultern halten.','Mit langen Armen die Schultern ein kleines Stück zu den Ohren ziehen.','Ruhig senken und die Hanteln gesichert übergeben bevor die Beinsicherung gelöst wird.','Der Nacken bleibt lang','Nur einzeln mit direkter Übergabe nach Prüfung von Halt und Bodenfreiheit üben und bei Schwindel oder Rutschen sofort stoppen','Ohne Hanteln üben','Die Schultern oben kurz halten'),
  ('shrug','en','Prone decline bench dumbbell shrug','Elevate the shoulders with the chest supported','Secure the legs on a shallow decline bench designed for prone use and hold two light dumbbells clear below the shoulders with the chest supported.','Keep arms long and raise the shoulders slightly toward the ears.','Lower smoothly and hand off the weights securely before releasing the leg support.','Keep the neck long','Practice individually with a directly supervised handoff after checking support and floor clearance and stop immediately for dizziness or slipping','Practice without weights','Pause with shoulders elevated'),
  ('extend','de','Trizepsstrecken mit zwei Kurzhanteln auf der Negativbank','Beide Unterarme bei ruhigen Oberarmen strecken','Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln im Parallelgriff über der Brust übernehmen.','Die Ellenbogen leicht beugen und die Hanteln weit oberhalb und seitlich des Kopfes halten.','Beide Arme gleichmäßig strecken und gesichert übergeben.','Die Oberarme behalten ihre Position','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen','Ohne Hanteln strecken','Die Beugung verlangsamen'),
  ('extend','en','Two-dumbbell decline triceps extension','Straighten both forearms while keeping upper arms still','Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with a neutral grip.','Bend elbows slightly keeping the weights high above and to either side of the head.','Straighten both arms evenly and hand off securely.','Maintain upper arm position','Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or reduced head clearance','Extend without weights','Slow the bend')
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
  CASE WHEN category='balance-agility' THEN 'balance-precision' WHEN category='throw' THEN 'balance-precision' WHEN kind='mobility' THEN 'mobility-coordination'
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
  ('named/teak/hammer-v1.png','ca591ecbc02aa45b7d6acbd9767d15374bc92187857337814b1bb0a65082961e',2172,724,'dumbbell one arm hammer preacher curl','1663','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d98c87b-e0d3-480c-a624-c7cd68485bdc

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Hammercurl am Curlpult
Summary: Mit neutralem Griff den Ellenbogen beugen
Purpose: Mit neutralem Griff den Ellenbogen beugen
Setup: Am eingestellten Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit dem Daumen nach oben halten.
Starting position: Am eingestellten Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit dem Daumen nach oben halten.
Ordered execution: 1. Am eingestellten Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit dem Daumen nach oben halten.
2. Bei aufliegendem Oberarm den Unterarm zur Schulter führen.
3. Langsam bis kurz vor die volle Streckung senken und nach sicherer Ablage wechseln.
Finish and reset: Langsam bis kurz vor die volle Streckung senken und nach sicherer Ablage wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hand bleibt in Verlängerung des Unterarms; Unter direkter Aufsicht erst nach stabiler Auflage üben und bei Ellenbogendruck stoppen
Quality criteria: Die Hand bleibt in Verlängerung des Unterarms. Unter direkter Aufsicht erst nach stabiler Auflage üben und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hand bleibt in Verlängerung des Unterarms. Den Weg ohne Hantel proben.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Auflage üben und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Auflage üben und bei Ellenbogendruck stoppen.
Fallback: Den Weg ohne Hantel proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm preacher hammer curl
Summary: Flex the elbow with a neutral grip
Purpose: Flex the elbow with a neutral grip
Setup: Sit at an adjusted preacher bench with one upper arm on the pad and a light dumbbell held thumb up.
Starting position: Sit at an adjusted preacher bench with one upper arm on the pad and a light dumbbell held thumb up.
Ordered execution: 1. Sit at an adjusted preacher bench with one upper arm on the pad and a light dumbbell held thumb up.
2. Keep the upper arm supported and bring the forearm toward the shoulder.
3. Lower slowly to just short of full extension and switch sides after setting down securely.
Finish and reset: Lower slowly to just short of full extension and switch sides after setting down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hand aligned with the forearm; Require direct supervision and stable support first and stop for elbow pressure
Quality criteria: Keep the hand aligned with the forearm. Require direct supervision and stable support first and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Keep the hand aligned with the forearm. Rehearse without the dumbbell.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and stable support first and stop for elbow pressure.
Prerequisites: Understand the stop signal. Require direct supervision and stable support first and stop for elbow pressure.
Fallback: Rehearse without the dumbbell
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench, right upper arm rests on sloping pad throughout. Single small dumbbell vertical thumb up, curl toward shoulder, lower.'),
  ('named/teak/single-v1.png','dc1c7c2c7369a1d39b174878bb59db0bd31e86b6cb7c39be74d739c3c327e104',2172,724,'dumbbell seated preacher curl','0402','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3026ee60-5b06-4a85-af4b-43410fed2f94

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Untergriffcurl im Sitzen am Curlpult
Summary: Den Bizeps mit aufliegendem Oberarm kräftigen
Purpose: Den Bizeps mit aufliegendem Oberarm kräftigen
Setup: Am Curlpult mit festen Füßen sitzen und einen Oberarm auf das Polster legen und eine leichte Kurzhantel mit der Handfläche nach oben übernehmen.
Starting position: Am Curlpult mit festen Füßen sitzen und einen Oberarm auf das Polster legen und eine leichte Kurzhantel mit der Handfläche nach oben übernehmen.
Ordered execution: 1. Am Curlpult mit festen Füßen sitzen und einen Oberarm auf das Polster legen und eine leichte Kurzhantel mit der Handfläche nach oben übernehmen.
2. Die Hantel ohne Abheben des Oberarms zur Schulter beugen.
3. Den Unterarm kontrolliert senken und mit leicht gebeugtem Ellenbogen übergeben und wechseln.
Finish and reset: Den Unterarm kontrolliert senken und mit leicht gebeugtem Ellenbogen übergeben und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt am Polster; Nur nach schmerzfreier Unterarmdrehung unter direkter Aufsicht üben und bei Abheben des Oberarms stoppen
Quality criteria: Die Brust bleibt am Polster. Nur nach schmerzfreier Unterarmdrehung unter direkter Aufsicht üben und bei Abheben des Oberarms stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt am Polster. Den Weg verkürzen.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach schmerzfreier Unterarmdrehung unter direkter Aufsicht üben und bei Abheben des Oberarms stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach schmerzfreier Unterarmdrehung unter direkter Aufsicht üben und bei Abheben des Oberarms stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-arm underhand preacher curl
Summary: Strengthen the biceps with the upper arm supported
Purpose: Strengthen the biceps with the upper arm supported
Setup: Sit at the preacher bench with feet planted and one upper arm on the pad and accept a light dumbbell palm up.
Starting position: Sit at the preacher bench with feet planted and one upper arm on the pad and accept a light dumbbell palm up.
Ordered execution: 1. Sit at the preacher bench with feet planted and one upper arm on the pad and accept a light dumbbell palm up.
2. Curl toward the shoulder without lifting the upper arm.
3. Lower the forearm with control and hand off with the elbow slightly bent before switching sides.
Finish and reset: Lower the forearm with control and hand off with the elbow slightly bent before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest against the pad; Require direct supervision and comfortable forearm rotation first and stop if the upper arm lifts
Quality criteria: Keep the chest against the pad. Require direct supervision and comfortable forearm rotation first and stop if the upper arm lifts.
Common mistakes and corrections: Control is lost. → Keep the chest against the pad. Shorten the range.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and comfortable forearm rotation first and stop if the upper arm lifts.
Prerequisites: Understand the stop signal. Require direct supervision and comfortable forearm rotation first and stop if the upper arm lifts.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench, one upper arm rests on angled pad. One dumbbell palm up below, curl to shoulder then lower.'),
  ('named/teak/alternate-v1.png','e8225d770e46f909de20c42722872f94f09889faeef3bbaeae739d1fc5796eb0',2172,724,'dumbbell alternate hammer preacher curl','1646','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2fc9abef-9aa7-4348-bd76-c5a02b66b9cb

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Wechselnde Hammercurls am Curlpult
Summary: Im Neutralgriff die Beugung beider Arme abwechseln
Purpose: Im Neutralgriff die Beugung beider Arme abwechseln
Setup: Am eingestellten Curlpult sitzen und beide Oberarme auflegen und je eine leichte Kurzhantel mit Daumen oben halten.
Starting position: Am eingestellten Curlpult sitzen und beide Oberarme auflegen und je eine leichte Kurzhantel mit Daumen oben halten.
Ordered execution: 1. Am eingestellten Curlpult sitzen und beide Oberarme auflegen und je eine leichte Kurzhantel mit Daumen oben halten.
2. Eine Hantel zur Schulter führen und den anderen Ellenbogen leicht gebeugt ruhig halten.
3. Die Hantel langsam zurückführen und erst dann den zweiten Unterarm heben.
Finish and reset: Die Hantel langsam zurückführen und erst dann den zweiten Unterarm heben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Nur nach sicherem Einzelcurl unter direkter Aufsicht üben und bei unruhigem Griff abbrechen
Quality criteria: Die Schultern bleiben tief. Nur nach sicherem Einzelcurl unter direkter Aufsicht üben und bei unruhigem Griff abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Nur einen Arm ohne zweite Hantel üben.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Einzelcurl unter direkter Aufsicht üben und bei unruhigem Griff abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Einzelcurl unter direkter Aufsicht üben und bei unruhigem Griff abbrechen.
Fallback: Nur einen Arm ohne zweite Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating preacher hammer curls
Summary: Alternate elbow flexion with a neutral grip
Purpose: Alternate elbow flexion with a neutral grip
Setup: Sit at the adjusted preacher bench with both upper arms supported and one light dumbbell in each hand with thumbs up.
Starting position: Sit at the adjusted preacher bench with both upper arms supported and one light dumbbell in each hand with thumbs up.
Ordered execution: 1. Sit at the adjusted preacher bench with both upper arms supported and one light dumbbell in each hand with thumbs up.
2. Curl one weight toward the shoulder and hold the other elbow still and slightly bent.
3. Lower the weight slowly before raising the other forearm.
Finish and reset: Lower the weight slowly before raising the other forearm.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders down; Require direct supervision and a stable single curl first and stop if grip becomes unsteady
Quality criteria: Keep the shoulders down. Require direct supervision and a stable single curl first and stop if grip becomes unsteady.
Common mistakes and corrections: Control is lost. → Keep the shoulders down. Work one arm without a second weight.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable single curl first and stop if grip becomes unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and a stable single curl first and stop if grip becomes unsteady.
Fallback: Work one arm without a second weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting at preacher bench both upper arms supported on sloping pad. One vertical dumbbell per hand thumbs up. Both low, curl left only, curl right only.'),
  ('named/teak/pair-v1.png','1da8dbc2bd64c11267994b3388ea137f6c51c2564b5f5cffe36297f435927012',2172,724,'dumbbell reverse preacher curl','0372','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 203f0c85-f1b6-44ae-a36a-7c2e492376f7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Kurzhantelcurl im Untergriff am Curlpult
Summary: Beide Ellenbogen gleichzeitig und gleichmäßig beugen
Purpose: Beide Ellenbogen gleichzeitig und gleichmäßig beugen
Setup: Im Sitz am Curlpult beide Oberarme auflegen und je eine leichte Kurzhantel mit den Handflächen nach oben übernehmen.
Starting position: Im Sitz am Curlpult beide Oberarme auflegen und je eine leichte Kurzhantel mit den Handflächen nach oben übernehmen.
Ordered execution: 1. Im Sitz am Curlpult beide Oberarme auflegen und je eine leichte Kurzhantel mit den Handflächen nach oben übernehmen.
2. Beide Hanteln gleichzeitig in Richtung der Schultern führen.
3. Die Unterarme gleichmäßig bis kurz vor die volle Streckung zurückführen.
Finish and reset: Die Unterarme gleichmäßig bis kurz vor die volle Streckung zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen behalten ihren Abstand; Unter direkter Aufsicht nach sicherem einarmigem Curl üben und bei seitlichem Ausweichen stoppen
Quality criteria: Die Ellenbogen behalten ihren Abstand. Unter direkter Aufsicht nach sicherem einarmigem Curl üben und bei seitlichem Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen behalten ihren Abstand. Die Bewegung ohne Hanteln üben.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach sicherem einarmigem Curl üben und bei seitlichem Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach sicherem einarmigem Curl üben und bei seitlichem Ausweichen stoppen.
Fallback: Die Bewegung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell underhand preacher curl
Summary: Flex both elbows evenly at the same time
Purpose: Flex both elbows evenly at the same time
Setup: Sit at a preacher bench with both upper arms on the pad and accept one light dumbbell in each hand with palms up.
Starting position: Sit at a preacher bench with both upper arms on the pad and accept one light dumbbell in each hand with palms up.
Ordered execution: 1. Sit at a preacher bench with both upper arms on the pad and accept one light dumbbell in each hand with palms up.
2. Curl both weights toward the shoulders together.
3. Lower the forearms evenly to just short of full extension.
Finish and reset: Lower the forearms evenly to just short of full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain elbow spacing; Require direct supervision and a secure single-arm curl first and stop for sideways lean
Quality criteria: Maintain elbow spacing. Require direct supervision and a secure single-arm curl first and stop for sideways lean.
Common mistakes and corrections: Control is lost. → Maintain elbow spacing. Rehearse without weights.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure single-arm curl first and stop for sideways lean.
Prerequisites: Understand the stop signal. Require direct supervision and a secure single-arm curl first and stop for sideways lean.
Fallback: Rehearse without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench upper arms on inclined pad. Two dumbbells palms up, curl both together then lower.'),
  ('named/teak/support-v1.png','9423d66676095501f09e56997679fcb0ded800a0050b72a9d167c905b1d5037b',2149,732,'dumbbell standing one arm curl (over incline bench)','0422','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2f466a81-a0a8-4a3e-85e4-5fe58413ee8d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Stehender Untergriffcurl mit einer Hand an der Schrägbank
Summary: Den arbeitenden Arm mit ruhigem Stand beugen
Purpose: Den arbeitenden Arm mit ruhigem Stand beugen
Setup: Neben einer verriegelten Schrägbank stehen und eine Hand auflegen und in der anderen eine leichte Kurzhantel mit Handfläche nach vorn halten.
Starting position: Neben einer verriegelten Schrägbank stehen und eine Hand auflegen und in der anderen eine leichte Kurzhantel mit Handfläche nach vorn halten.
Ordered execution: 1. Neben einer verriegelten Schrägbank stehen und eine Hand auflegen und in der anderen eine leichte Kurzhantel mit Handfläche nach vorn halten.
2. Den freien Ellenbogen am Körper lassen und die Hantel zur Schulter führen.
3. Ohne Schwung absenken und nach sicherer Ablage die Seite wechseln.
Finish and reset: Ohne Schwung absenken und nach sicherer Ablage die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nur die freie Hand stützt auf der Bank; Unter direkter Aufsicht nach Prüfung des sicheren Stands üben und bei Kippen der Bank sofort stoppen
Quality criteria: Nur die freie Hand stützt auf der Bank. Unter direkter Aufsicht nach Prüfung des sicheren Stands üben und bei Kippen der Bank sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Nur die freie Hand stützt auf der Bank. Ohne Hantel beugen.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach Prüfung des sicheren Stands üben und bei Kippen der Bank sofort stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach Prüfung des sicheren Stands üben und bei Kippen der Bank sofort stoppen.
Fallback: Ohne Hantel beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing curl with one hand braced on an incline bench
Summary: Curl the working arm from a steady stance
Purpose: Curl the working arm from a steady stance
Setup: Stand next to a locked incline bench with one hand braced on it and a light dumbbell in the other hand facing palm forward.
Starting position: Stand next to a locked incline bench with one hand braced on it and a light dumbbell in the other hand facing palm forward.
Ordered execution: 1. Stand next to a locked incline bench with one hand braced on it and a light dumbbell in the other hand facing palm forward.
2. Keep the working elbow by the side and curl the dumbbell toward the shoulder.
3. Lower without swinging and switch sides after setting the weight down securely.
Finish and reset: Lower without swinging and switch sides after setting the weight down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Only the empty hand rests on the bench; Require direct supervision and stable footing first and stop immediately if the bench tilts
Quality criteria: Only the empty hand rests on the bench. Require direct supervision and stable footing first and stop immediately if the bench tilts.
Common mistakes and corrections: Control is lost. → Only the empty hand rests on the bench. Curl without the dumbbell.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and stable footing first and stop immediately if the bench tilts.
Prerequisites: Understand the stop signal. Require direct supervision and stable footing first and stop immediately if the bench tilts.
Fallback: Curl without the dumbbell
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing beside incline bench left hand on backrest, right hand holding one dumbbell beside hip, curl to shoulder then lower.'),
  ('named/teak/reverse-v1.png','685fe5b0edb941b90ff1fff253a05f3f8e2723d42dd3443ddabce64be22c8fa3',2149,732,'barbell reverse preacher curl inclined','0081','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 02740473-2b63-4c8a-8efd-79cbe0ffdcc5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl im Obergriff am Curlpult
Summary: Die Unterarme beim Beugen im Obergriff stabilisieren
Purpose: Die Unterarme beim Beugen im Obergriff stabilisieren
Setup: Am eingestellten Curlpult beide Oberarme auflegen und eine leichte gerade Übungsstange ohne Scheiben schulterbreit von oben übernehmen.
Starting position: Am eingestellten Curlpult beide Oberarme auflegen und eine leichte gerade Übungsstange ohne Scheiben schulterbreit von oben übernehmen.
Ordered execution: 1. Am eingestellten Curlpult beide Oberarme auflegen und eine leichte gerade Übungsstange ohne Scheiben schulterbreit von oben übernehmen.
2. Die Ellenbogen beugen und die Stange gleichmäßig in Richtung Brust führen.
3. Mit geraden Handgelenken langsam zurückführen und vor der vollen Streckung übergeben.
Finish and reset: Mit geraden Handgelenken langsam zurückführen und vor der vollen Streckung übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handrücken zeigen nach oben; Nur einzeln mit direkter Übergabe nach sicherem Obergriff üben und bei Handgelenkdruck abbrechen
Quality criteria: Die Handrücken zeigen nach oben. Nur einzeln mit direkter Übergabe nach sicherem Obergriff üben und bei Handgelenkdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handrücken zeigen nach oben. Ohne Stange beugen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach sicherem Obergriff üben und bei Handgelenkdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach sicherem Obergriff üben und bei Handgelenkdruck abbrechen.
Fallback: Ohne Stange beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand straight-bar preacher curl
Summary: Stabilize the forearms during overhand curls
Purpose: Stabilize the forearms during overhand curls
Setup: Rest both upper arms on the adjusted preacher pad and accept a light unplated straight practice bar in a shoulder-width overhand grip.
Starting position: Rest both upper arms on the adjusted preacher pad and accept a light unplated straight practice bar in a shoulder-width overhand grip.
Ordered execution: 1. Rest both upper arms on the adjusted preacher pad and accept a light unplated straight practice bar in a shoulder-width overhand grip.
2. Bend the elbows and bring the bar evenly toward the chest.
3. Lower slowly with straight wrists and hand off before full extension.
Finish and reset: Lower slowly with straight wrists and hand off before full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the backs of the hands up; Practice individually with a directly supervised handoff after a secure overhand grip and stop for wrist pressure
Quality criteria: Keep the backs of the hands up. Practice individually with a directly supervised handoff after a secure overhand grip and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep the backs of the hands up. Curl without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after a secure overhand grip and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after a secure overhand grip and stop for wrist pressure.
Fallback: Curl without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench arms supported. Single straight bare bar palms down in both hands low, curl up then lower.'),
  ('named/teak/ezcurl-v1.png','54c27172a007730b3d75d7d73a020aa91b5d21659b515e6616ae453171296a3a',2172,724,'ez barbell close grip preacher curl','0446','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1a1ea836-2747-4575-90eb-ac069634fd22

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: SZ-Stange / EZ bar (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Enger Untergriffcurl am Curlpult mit SZ-Stange
Summary: Die Ellenbogen mit engem Schräggriff kontrolliert beugen
Purpose: Die Ellenbogen mit engem Schräggriff kontrolliert beugen
Setup: Im Sitz am Curlpult die Oberarme auflegen und eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen von unten übernehmen.
Starting position: Im Sitz am Curlpult die Oberarme auflegen und eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen von unten übernehmen.
Ordered execution: 1. Im Sitz am Curlpult die Oberarme auflegen und eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen von unten übernehmen.
2. Die Stange mit ruhigen Oberarmen gleichmäßig zur Brust beugen.
3. Bis kurz vor die volle Streckung senken und gesichert übergeben.
Finish and reset: Bis kurz vor die volle Streckung senken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände greifen spiegelgleich; Nur einzeln mit direkter Übergabe nach Prüfung des Griffwinkels üben und bei Zug im Ellenbogen stoppen
Quality criteria: Die Hände greifen spiegelgleich. Nur einzeln mit direkter Übergabe nach Prüfung des Griffwinkels üben und bei Zug im Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände greifen spiegelgleich. Ohne Stange den Weg proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung des Griffwinkels üben und bei Zug im Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung des Griffwinkels üben und bei Zug im Ellenbogen stoppen.
Fallback: Ohne Stange den Weg proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close underhand EZ bar preacher curl
Summary: Control elbow flexion with a narrow angled grip
Purpose: Control elbow flexion with a narrow angled grip
Setup: Sit at a preacher bench with upper arms supported and accept a light unplated EZ bar from below on the inner angles.
Starting position: Sit at a preacher bench with upper arms supported and accept a light unplated EZ bar from below on the inner angles.
Ordered execution: 1. Sit at a preacher bench with upper arms supported and accept a light unplated EZ bar from below on the inner angles.
2. Curl the bar evenly toward the chest with still upper arms.
3. Lower to just short of full extension and hand back securely.
Finish and reset: Lower to just short of full extension and hand back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use matching angles for both hands; Practice individually with a directly supervised handoff after checking grip angle and stop for elbow strain
Quality criteria: Use matching angles for both hands. Practice individually with a directly supervised handoff after checking grip angle and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Use matching angles for both hands. Rehearse without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking grip angle and stop for elbow strain.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking grip angle and stop for elbow strain.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench upper arms on slanted pad. Close underhand grip on single zigzag EZ curl bar, curl upward, lower.'),
  ('named/teak/turn-v1.png','1b34cde3051eaf5ad86dae5fdcc4ecab52a16d744241175d97aa766989ac417d',2172,724,'dumbbell one arm zottman preacher curl','1672','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1a37c204-e316-46ea-9991-8f1fd1830e2f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Einarmiger Zottman-Curl im Sitz am Curlpult
Summary: Beugen und Absenken mit Griffwechsel verbinden
Purpose: Beugen und Absenken mit Griffwechsel verbinden
Setup: Am Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit der Handfläche nach oben halten.
Starting position: Am Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit der Handfläche nach oben halten.
Ordered execution: 1. Am Curlpult sitzen und einen Oberarm auflegen und eine leichte Kurzhantel mit der Handfläche nach oben halten.
2. Zur Schulter beugen und oben den Unterarm langsam bis zur Handfläche nach unten drehen.
3. Mit Handrücken oben absenken und vor der Streckung zurückdrehen und nach Ablage wechseln.
Finish and reset: Mit Handrücken oben absenken und vor der Streckung zurückdrehen und nach Ablage wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Drehung kommt aus dem Unterarm; Nur einzeln unter direkter Aufsicht nach sicherem Curl in beiden Griffen üben und bei Widerstand gegen die Drehung stoppen
Quality criteria: Die Drehung kommt aus dem Unterarm. Nur einzeln unter direkter Aufsicht nach sicherem Curl in beiden Griffen üben und bei Widerstand gegen die Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Drehung kommt aus dem Unterarm. Ohne Hantel drehen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem Curl in beiden Griffen üben und bei Widerstand gegen die Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem Curl in beiden Griffen üben und bei Widerstand gegen die Drehung stoppen.
Fallback: Ohne Hantel drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-arm Zottman preacher curl
Summary: Link curling and lowering through a grip change
Purpose: Link curling and lowering through a grip change
Setup: Sit at a preacher bench with one upper arm on the pad and hold a light dumbbell palm up.
Starting position: Sit at a preacher bench with one upper arm on the pad and hold a light dumbbell palm up.
Ordered execution: 1. Sit at a preacher bench with one upper arm on the pad and hold a light dumbbell palm up.
2. Curl toward the shoulder and slowly turn the forearm at the top until the palm faces down.
3. Lower knuckles up and turn back before full extension then set down and switch sides.
Finish and reset: Lower knuckles up and turn back before full extension then set down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rotate from the forearm; Practice individually under direct supervision after stable curls in both grips and stop for resistance to rotation
Quality criteria: Rotate from the forearm. Practice individually under direct supervision after stable curls in both grips and stop for resistance to rotation.
Common mistakes and corrections: Control is lost. → Rotate from the forearm. Turn without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after stable curls in both grips and stop for resistance to rotation.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after stable curls in both grips and stop for resistance to rotation.
Fallback: Turn without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated at preacher bench, one upper arm rests on inclined pad. Hold one dumbbell palm up, curl to shoulder and rotate, lower palm down.'),
  ('named/teak/turnpair-v1.png','d66706af7731967eea3784910bfb1a10f02df76395cff933c896cfda7ff2380f',2172,724,'dumbbell standing zottman preacher curl','0428','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5e451bb7-3ab6-47d1-b0bb-bfd26d4dfa91

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Stehender Zottman-Curl mit zwei Kurzhanteln am Curlpult
Summary: Die Griffdrehung beider Unterarme gemeinsam steuern
Purpose: Die Griffdrehung beider Unterarme gemeinsam steuern
Setup: Am höhenverstellbaren Curlpult stehen und mit beiden Oberarmen auf dem Polster je eine leichte Kurzhantel im Untergriff halten.
Starting position: Am höhenverstellbaren Curlpult stehen und mit beiden Oberarmen auf dem Polster je eine leichte Kurzhantel im Untergriff halten.
Ordered execution: 1. Am höhenverstellbaren Curlpult stehen und mit beiden Oberarmen auf dem Polster je eine leichte Kurzhantel im Untergriff halten.
2. Beide Hanteln zur Schulter führen und oben die Unterarme gleichzeitig in den Obergriff drehen.
3. Mit Handrücken oben senken und vor der Streckung zum Untergriff zurückkehren.
Finish and reset: Mit Handrücken oben senken und vor der Streckung zum Untergriff zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt nahe am Polster; Nur einzeln unter direkter Aufsicht nach sicherer einarmiger Drehung üben und bei ungleichem Griff stoppen
Quality criteria: Die Brust bleibt nahe am Polster. Nur einzeln unter direkter Aufsicht nach sicherer einarmiger Drehung üben und bei ungleichem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt nahe am Polster. Den Griffwechsel ohne Hanteln proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherer einarmiger Drehung üben und bei ungleichem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherer einarmiger Drehung üben und bei ungleichem Griff stoppen.
Fallback: Den Griffwechsel ohne Hanteln proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-dumbbell Zottman preacher curl
Summary: Coordinate both forearms through the grip change
Purpose: Coordinate both forearms through the grip change
Setup: Stand at a height-adjusted preacher bench with both upper arms supported and a light dumbbell in each hand in an underhand grip.
Starting position: Stand at a height-adjusted preacher bench with both upper arms supported and a light dumbbell in each hand in an underhand grip.
Ordered execution: 1. Stand at a height-adjusted preacher bench with both upper arms supported and a light dumbbell in each hand in an underhand grip.
2. Curl both weights toward the shoulders and rotate the forearms together into an overhand grip at the top.
3. Lower knuckles up and return to an underhand grip before full extension.
Finish and reset: Lower knuckles up and return to an underhand grip before full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest close to the pad; Practice individually under direct supervision after secure single-arm rotation and stop for uneven grip
Quality criteria: Keep the chest close to the pad. Practice individually under direct supervision after secure single-arm rotation and stop for uneven grip.
Common mistakes and corrections: Control is lost. → Keep the chest close to the pad. Practice the grip change without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after secure single-arm rotation and stop for uneven grip.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after secure single-arm rotation and stop for uneven grip.
Fallback: Practice the grip change without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing behind preacher curl pad with upper arms supported. Two dumbbells palms up. Curl both and rotate, lower palms down.'),
  ('named/teak/prone-v1.png','1c01b832980619d1404ac0b44fb9af852c099bf2f02cca2c92f41c27af9baa87',2172,724,'barbell prone incline curl','0072','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7497c8b8-ef8e-4f09-b955-1c0263a361c6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl in Bauchlage mit Schrägbankstütz
Summary: Die Arme bei gestützter Brust ohne Schwung beugen
Purpose: Die Arme bei gestützter Brust ohne Schwung beugen
Setup: Brust und Bauch auf die verriegelte Schrägbank legen und bei festen Füßen eine leichte gerade Stange ohne Scheiben schulterbreit von unten übernehmen.
Starting position: Brust und Bauch auf die verriegelte Schrägbank legen und bei festen Füßen eine leichte gerade Stange ohne Scheiben schulterbreit von unten übernehmen.
Ordered execution: 1. Brust und Bauch auf die verriegelte Schrägbank legen und bei festen Füßen eine leichte gerade Stange ohne Scheiben schulterbreit von unten übernehmen.
2. Die Oberarme senkrecht hängen lassen und die Stange in Richtung der Schultern beugen.
3. Langsam bis zur leichten Ellenbogenbeugung senken und gesichert übergeben.
Finish and reset: Langsam bis zur leichten Ellenbogenbeugung senken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt auf der Bank; Nur einzeln mit direkter Übergabe nach Prüfung der Bodenfreiheit üben und bei Schwingen abbrechen
Quality criteria: Die Brust bleibt auf der Bank. Nur einzeln mit direkter Übergabe nach Prüfung der Bodenfreiheit üben und bei Schwingen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt auf der Bank. Ohne Stange beugen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung der Bodenfreiheit üben und bei Schwingen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung der Bodenfreiheit üben und bei Schwingen abbrechen.
Fallback: Ohne Stange beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-supported incline barbell curl
Summary: Curl without swinging with the chest supported
Purpose: Curl without swinging with the chest supported
Setup: Rest chest and abdomen on a locked incline bench and plant both feet before accepting a light unplated straight bar from below at shoulder width.
Starting position: Rest chest and abdomen on a locked incline bench and plant both feet before accepting a light unplated straight bar from below at shoulder width.
Ordered execution: 1. Rest chest and abdomen on a locked incline bench and plant both feet before accepting a light unplated straight bar from below at shoulder width.
2. Keep upper arms hanging vertically and curl the bar toward the shoulders.
3. Lower slowly to a slight elbow bend and hand back securely.
Finish and reset: Lower slowly to a slight elbow bend and hand back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest on the bench; Practice individually with a directly supervised handoff after checking floor clearance and stop for swinging
Quality criteria: Keep the chest on the bench. Practice individually with a directly supervised handoff after checking floor clearance and stop for swinging.
Common mistakes and corrections: Control is lost. → Keep the chest on the bench. Curl without the bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking floor clearance and stop for swinging.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking floor clearance and stop for swinging.
Fallback: Curl without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face down chest supported on high incline bench, feet planted. Straight bare bar hangs in hands palms facing forward, curl to shoulders, lower.'),
  ('named/teak/row-v1.png','cae372ff1d77504e1190e4c0cb50fdb53fca44789ce242240611e2d81791b05b',2172,724,'barbell incline row','0049','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 731d2db2-3184-4635-a741-4c8c4a486785

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Brusthohes Langhantelrudern an der Schrägbank
Summary: Den oberen Rücken bei gestütztem Oberkörper kräftigen
Purpose: Den oberen Rücken bei gestütztem Oberkörper kräftigen
Setup: Die Brust auf der verriegelten Schrägbank ablegen und mit festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff übernehmen.
Starting position: Die Brust auf der verriegelten Schrägbank ablegen und mit festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff übernehmen.
Ordered execution: 1. Die Brust auf der verriegelten Schrägbank ablegen und mit festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff übernehmen.
2. Die Ellenbogen schräg nach hinten führen und die Stange in Richtung untere Brust ziehen.
3. Vor dem Polster stoppen und gleichmäßig absenken und die Stange übergeben.
Finish and reset: Vor dem Polster stoppen und gleichmäßig absenken und die Stange übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt gestützt; Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Kontakt mit dem Gestell abbrechen
Quality criteria: Die Brust bleibt gestützt. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Kontakt mit dem Gestell abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt gestützt. Ohne Stange ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Kontakt mit dem Gestell abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Kontakt mit dem Gestell abbrechen.
Fallback: Ohne Stange ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-height incline bench barbell row
Summary: Strengthen the upper back with the torso supported
Purpose: Strengthen the upper back with the torso supported
Setup: Rest the chest on a locked incline bench with feet planted and accept a light unplated practice bar in an overhand grip just outside shoulder width.
Starting position: Rest the chest on a locked incline bench with feet planted and accept a light unplated practice bar in an overhand grip just outside shoulder width.
Ordered execution: 1. Rest the chest on a locked incline bench with feet planted and accept a light unplated practice bar in an overhand grip just outside shoulder width.
2. Draw elbows diagonally back to pull the bar toward the lower chest.
3. Stop before the pad and lower evenly before handing back the bar.
Finish and reset: Stop before the pad and lower evenly before handing back the bar.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest supported; Practice individually with a directly supervised handoff after checking bar clearance and stop for frame contact
Quality criteria: Keep the chest supported. Practice individually with a directly supervised handoff after checking bar clearance and stop for frame contact.
Common mistakes and corrections: Control is lost. → Keep the chest supported. Row without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking bar clearance and stop for frame contact.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking bar clearance and stop for frame contact.
Fallback: Row without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face down on a high incline bench, feet planted. Straight bar hanging, elbows diagonally out pulling toward lower chest, lower again.'),
  ('named/teak/lowrow-v1.png','d87e207db52cf7ef1ffa659e6bc8af8f214173f1d2e9c0bb2768ac9bc20d79fc',2172,724,'barbell reverse grip incline bench row','1317','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7e3cde6e-c7eb-4e61-a18c-26439a9dc085

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Tiefer Stangenzug zur Schrägbank im Sitz
Summary: Die Ellenbogen dicht am Körper nach hinten ziehen
Purpose: Die Ellenbogen dicht am Körper nach hinten ziehen
Setup: Zur Lehne der verriegelten Schrägbank gewandt sitzen und mit gestützter Brust eine leichte Stange ohne Scheiben im Obergriff übernehmen.
Starting position: Zur Lehne der verriegelten Schrägbank gewandt sitzen und mit gestützter Brust eine leichte Stange ohne Scheiben im Obergriff übernehmen.
Ordered execution: 1. Zur Lehne der verriegelten Schrägbank gewandt sitzen und mit gestützter Brust eine leichte Stange ohne Scheiben im Obergriff übernehmen.
2. Die Ellenbogen eng nach hinten ziehen und die Stange in Richtung Oberbauch führen.
3. Rechtzeitig vor dem Polster umkehren und kontrolliert senken und übergeben.
Finish and reset: Rechtzeitig vor dem Polster umkehren und kontrolliert senken und übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang; Nur einzeln mit direkter Übergabe nach Prüfung der Bewegungsfreiheit üben und bei Abheben der Brust stoppen
Quality criteria: Der Nacken bleibt lang. Nur einzeln mit direkter Übergabe nach Prüfung der Bewegungsfreiheit üben und bei Abheben der Brust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang. Nur die Schulterblätter bewegen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung der Bewegungsfreiheit üben und bei Abheben der Brust stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung der Bewegungsfreiheit üben und bei Abheben der Brust stoppen.
Fallback: Nur die Schulterblätter bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low seated incline bench bar row
Summary: Pull the elbows back close to the sides
Purpose: Pull the elbows back close to the sides
Setup: Sit facing the backrest of a locked incline bench and support the chest before accepting a light unplated bar in an overhand grip.
Starting position: Sit facing the backrest of a locked incline bench and support the chest before accepting a light unplated bar in an overhand grip.
Ordered execution: 1. Sit facing the backrest of a locked incline bench and support the chest before accepting a light unplated bar in an overhand grip.
2. Pull the elbows close to the ribs and guide the bar toward the upper abdomen.
3. Reverse well before the pad and lower under control before handing off.
Finish and reset: Reverse well before the pad and lower under control before handing off.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Practice individually with a directly supervised handoff after checking clearance and stop if the chest lifts
Quality criteria: Keep the neck long. Practice individually with a directly supervised handoff after checking clearance and stop if the chest lifts.
Common mistakes and corrections: Control is lost. → Keep the neck long. Move only the shoulder blades.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking clearance and stop if the chest lifts.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking clearance and stop if the chest lifts.
Fallback: Move only the shoulder blades
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit facing angled backrest chest against pad, straight bar hangs then pulls towards abdomen with elbows tucked, lower.'),
  ('named/teak/incline-v2.png','5a5e5786e43545f6f78e29af1ec4362b43924368d6561baf4dba613e3e743ee3',2123,741,'barbell incline bench press seated','9Z23cLE','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 74a7d08a-17ce-4da1-8a41-c3d4dcf2a86a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schrägbankdrücken mit gerader Übungsstange
Summary: Die Brust beim schrägen Drücken kräftigen
Purpose: Die Brust beim schrägen Drücken kräftigen
Setup: An der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schulterbreite über der oberen Brust übernehmen.
Starting position: An der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schulterbreite über der oberen Brust übernehmen.
Ordered execution: 1. An der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schulterbreite über der oberen Brust übernehmen.
2. Die Stange langsam zur oberen Brust führen und die Ellenbogen schräg nach unten öffnen.
3. Über der Brust anhalten und gleichmäßig hochdrücken und gesichert übergeben.
Finish and reset: Über der Brust anhalten und gleichmäßig hochdrücken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Rücken bleiben gestützt; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Kippen abbrechen
Quality criteria: Kopf und Rücken bleiben gestützt. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Kippen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Rücken bleiben gestützt. Den Weg ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Kippen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Kippen abbrechen.
Fallback: Den Weg ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight practice bar incline chest press
Summary: Strengthen the chest during an inclined press
Purpose: Strengthen the chest during an inclined press
Setup: Recline on a locked incline bench with feet planted and accept a light unplated practice bar over the upper chest with an overhand grip just outside shoulder width.
Starting position: Recline on a locked incline bench with feet planted and accept a light unplated practice bar over the upper chest with an overhand grip just outside shoulder width.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept a light unplated practice bar over the upper chest with an overhand grip just outside shoulder width.
2. Lower slowly toward the upper chest with elbows opening diagonally downward.
3. Stop above the chest and press up evenly before a secure handoff.
Finish and reset: Stop above the chest and press up evenly before a secure handoff.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head and back supported; Practice individually with direct spotting and handoff after a secure flat press and stop for bar tilt
Quality criteria: Keep the head and back supported. Practice individually with direct spotting and handoff after a secure flat press and stop for bar tilt.
Common mistakes and corrections: Control is lost. → Keep the head and back supported. Rehearse without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat press and stop for bar tilt.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat press and stop for bar tilt.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined at 45 degrees head high on incline bench. Straight bar over upper chest, lower near chest, push up. Correct poses in order. Start with arms straight fully extended holding bar high over chest. Lower bar over chest. Press up to arms straight again. Incline bench with head higher than hips. Bare straight bar, no rack.'),
  ('named/teak/close-v1.png','b3a50c04c610485314097c49214a1cb14b12e9bfae4e083a8978423ce7671f4a',2172,724,'barbell incline close grip bench press','0030','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 33dfa2c8-e26a-4054-81ae-a525c99f2884

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Drücken auf der Schrägbank mit gerader Stange
Summary: Die Armstreckung mit nahen Ellenbogen kräftigen
Purpose: Die Armstreckung mit nahen Ellenbogen kräftigen
Setup: Auf der verriegelten Schrägbank zurücklehnen und bei festen Füßen eine leichte Stange ohne Scheiben etwas enger als schulterbreit von oben über der Brust übernehmen.
Starting position: Auf der verriegelten Schrägbank zurücklehnen und bei festen Füßen eine leichte Stange ohne Scheiben etwas enger als schulterbreit von oben über der Brust übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank zurücklehnen und bei festen Füßen eine leichte Stange ohne Scheiben etwas enger als schulterbreit von oben über der Brust übernehmen.
2. Mit nahen Ellenbogen kurz über die Brust senken und die Handgelenke gerade halten.
3. Die Stange ruhig hochdrücken und der Sicherung übergeben.
Finish and reset: Die Stange ruhig hochdrücken und der Sicherung übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten annähernd senkrecht; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen
Quality criteria: Die Unterarme bleiben unten annähernd senkrecht. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten annähernd senkrecht. Den Griff schulterbreit öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Fallback: Den Griff schulterbreit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip straight-bar incline press
Summary: Strengthen elbow extension with elbows tucked
Purpose: Strengthen elbow extension with elbows tucked
Setup: Recline on a locked incline bench with feet planted and accept a light unplated bar above the chest with an overhand grip just inside shoulder width.
Starting position: Recline on a locked incline bench with feet planted and accept a light unplated bar above the chest with an overhand grip just inside shoulder width.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept a light unplated bar above the chest with an overhand grip just inside shoulder width.
2. Lower to just above the chest with elbows close and wrists straight.
3. Press the bar smoothly up and hand it back to the spotter.
Finish and reset: Press the bar smoothly up and hand it back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms nearly vertical at the bottom; Practice individually with direct spotting and handoff after a secure standard grip and stop for wrist pressure
Quality criteria: Keep forearms nearly vertical at the bottom. Practice individually with direct spotting and handoff after a secure standard grip and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep forearms nearly vertical at the bottom. Open to shoulder width.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure standard grip and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure standard grip and stop for wrist pressure.
Fallback: Open to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Head high on incline bench, narrow overhand grip, straight bar over chest. Bend both elbows close to sides, press up.'),
  ('named/teak/under-v1.png','4a9b08dc7664703ab94a51583869b6ab667de468e29f3252de833f929a287ae8',2172,724,'barbell incline reverse-grip press','0048','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 09c7ff60-1f5a-453e-8b28-8d7dfe9042cc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schrägbankdrücken mit Stange im Untergriff
Summary: Die Stange im Untergriff gleichmäßig drücken
Purpose: Die Stange im Untergriff gleichmäßig drücken
Setup: Auf der verriegelten Schrägbank anlehnen und bei festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust übernehmen.
Starting position: Auf der verriegelten Schrägbank anlehnen und bei festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank anlehnen und bei festen Füßen eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust übernehmen.
2. Die Stange mit körpernahen Ellenbogen kontrolliert in Richtung der Brust senken.
3. Mit geschlossenem Griff ruhig nach oben drücken und gesichert übergeben.
Finish and reset: Mit geschlossenem Griff ruhig nach oben drücken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Daumen umschließen die Stange; Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Untergriffprobe üben und bei nachlassendem Griff abbrechen
Quality criteria: Die Daumen umschließen die Stange. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Untergriffprobe üben und bei nachlassendem Griff abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Daumen umschließen die Stange. Den Weg ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Untergriffprobe üben und bei nachlassendem Griff abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Untergriffprobe üben und bei nachlassendem Griff abbrechen.
Fallback: Den Weg ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand incline practice bar press
Summary: Press the bar evenly with a reverse grip
Purpose: Press the bar evenly with a reverse grip
Setup: Recline on a locked incline bench with feet planted and accept a light unplated practice bar above the chest with palms toward the face just outside shoulder width.
Starting position: Recline on a locked incline bench with feet planted and accept a light unplated practice bar above the chest with palms toward the face just outside shoulder width.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept a light unplated practice bar above the chest with palms toward the face just outside shoulder width.
2. Lower toward the chest with control and elbows close to the body.
3. Press up smoothly with a closed grip and hand back securely.
Finish and reset: Press up smoothly with a closed grip and hand back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Wrap thumbs around the bar; Practice individually with direct spotting and handoff after a stable underhand rehearsal and stop if grip weakens
Quality criteria: Wrap thumbs around the bar. Practice individually with direct spotting and handoff after a stable underhand rehearsal and stop if grip weakens.
Common mistakes and corrections: Control is lost. → Wrap thumbs around the bar. Rehearse without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable underhand rehearsal and stop if grip weakens.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable underhand rehearsal and stop if grip weakens.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined head high on incline bench, palms toward face, straight bare bar above chest, elbows tucked lower the bar, press up.'),
  ('named/teak/high-v1.png','f2af97ce985ed1c882965428de33942f353df27877ed4275e881b8e08b0abc7a',2172,724,'barbell incline shoulder raise','0050','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b9f3153-e77b-4436-a129-2f6b60eb31be

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterdrücken mit Stange an der steilen Schrägbank
Summary: Die Arme mit gestütztem Rücken nach oben strecken
Purpose: Die Arme mit gestütztem Rücken nach oben strecken
Setup: An die steil eingestellte und verriegelte Schrägbank lehnen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern übernehmen.
Starting position: An die steil eingestellte und verriegelte Schrägbank lehnen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern übernehmen.
Ordered execution: 1. An die steil eingestellte und verriegelte Schrägbank lehnen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben vor den Schultern übernehmen.
2. Mit festen Füßen die Stange am Gesicht vorbei über die Schultern drücken.
3. Gleichmäßig nach vorn zur Schulterlinie senken und gesichert übergeben.
Finish and reset: Gleichmäßig nach vorn zur Schulterlinie senken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die unteren Rippen bleiben ruhig; Nur einzeln mit direkter Sicherung und Übergabe nach freier Armhebung üben und bei Hohlkreuz abbrechen
Quality criteria: Die unteren Rippen bleiben ruhig. Nur einzeln mit direkter Sicherung und Übergabe nach freier Armhebung üben und bei Hohlkreuz abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die unteren Rippen bleiben ruhig. Die Arme ohne Stange heben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Armhebung üben und bei Hohlkreuz abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Armhebung üben und bei Hohlkreuz abbrechen.
Fallback: Die Arme ohne Stange heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High incline supported bar shoulder press
Summary: Extend the arms overhead with back support
Purpose: Extend the arms overhead with back support
Setup: Recline against a steep locked incline bench and accept a light unplated practice bar at the front of the shoulders with an overhand grip just outside shoulder width.
Starting position: Recline against a steep locked incline bench and accept a light unplated practice bar at the front of the shoulders with an overhand grip just outside shoulder width.
Ordered execution: 1. Recline against a steep locked incline bench and accept a light unplated practice bar at the front of the shoulders with an overhand grip just outside shoulder width.
2. Keep feet planted and press past the face to above the shoulders.
3. Lower evenly in front to shoulder level and hand off securely.
Finish and reset: Lower evenly in front to shoulder level and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep lower ribs steady; Practice individually with direct spotting and handoff after free arm elevation and stop if the back arches
Quality criteria: Keep lower ribs steady. Practice individually with direct spotting and handoff after free arm elevation and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep lower ribs steady. Lift the arms without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after free arm elevation and stop if the back arches.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after free arm elevation and stop if the back arches.
Fallback: Lift the arms without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Almost upright reclined on steep bench. Straight bare bar at front shoulders, press overhead then back to shoulders.'),
  ('named/teak/ezhigh-v2.png','0cb091f888e50781fc0eac9acd4dfdefc6a0a2f356390ad46b65567a40e4ba5c',2172,724,'ez barbell incline triceps extension','0449','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e91aa757-e57e-4564-8bff-891a27580b6a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: SZ-Stange / EZ bar (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Überkopfstrecken mit SZ-Stange an der Schrägbank
Summary: Die Ellenbogen bei unterstütztem Rücken strecken
Purpose: Die Ellenbogen bei unterstütztem Rücken strecken
Setup: Mit festen Füßen an der steilen verriegelten Schrägbank anlehnen und eine leichte SZ-Stange ohne Scheiben im symmetrischen Obergriff über Kopf übernehmen.
Starting position: Mit festen Füßen an der steilen verriegelten Schrägbank anlehnen und eine leichte SZ-Stange ohne Scheiben im symmetrischen Obergriff über Kopf übernehmen.
Ordered execution: 1. Mit festen Füßen an der steilen verriegelten Schrägbank anlehnen und eine leichte SZ-Stange ohne Scheiben im symmetrischen Obergriff über Kopf übernehmen.
2. Bei stillen Oberarmen die Ellenbogen leicht beugen und die Stange in einem kurzen Bogen mit Abstand hinter den Kopf führen.
3. Die Ellenbogen wieder strecken und die Stange oben gesichert übergeben.
Finish and reset: Die Ellenbogen wieder strecken und die Stange oben gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfprobe üben und bei geringem Kopfabstand sofort stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfprobe üben und bei geringem Kopfabstand sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Bewegung ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfprobe üben und bei geringem Kopfabstand sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfprobe üben und bei geringem Kopfabstand sofort stoppen.
Fallback: Die Bewegung ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline bench overhead EZ bar extension
Summary: Extend the elbows with the back supported
Purpose: Extend the elbows with the back supported
Setup: Recline against a steep locked incline bench with feet planted and accept a light unplated EZ bar overhead with a symmetric overhand grip.
Starting position: Recline against a steep locked incline bench with feet planted and accept a light unplated EZ bar overhead with a symmetric overhand grip.
Ordered execution: 1. Recline against a steep locked incline bench with feet planted and accept a light unplated EZ bar overhead with a symmetric overhand grip.
2. Keep upper arms still and bend the elbows slightly to guide the bar through a short arc well clear behind the head.
3. Straighten the elbows again and hand off securely at the top.
Finish and reset: Straighten the elbows again and hand off securely at the top.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Practice individually with direct spotting and handoff after a free overhead rehearsal and stop immediately for reduced head clearance
Quality criteria: Keep the wrists straight. Practice individually with direct spotting and handoff after a free overhead rehearsal and stop immediately for reduced head clearance.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Rehearse without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a free overhead rehearsal and stop immediately for reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a free overhead rehearsal and stop immediately for reduced head clearance.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined on steep incline bench. Unplated zigzag EZ bar overhead, elbows bend a little taking bar slightly behind and WELL ABOVE head, elbows straighten. Side view. Bar stays WELL ABOVE THE HEAD at all times. In panel two bend elbows just 20 degrees with wrists still higher than top of head and bar clearly separated from head by visible daylight.'),
  ('named/teak/leg-v1.png','1e39941d9f20f789cc093d0875ee3d53967fe7a53eb7666353b29438688cfa8c',2172,724,'incline leg hip raise (leg straight)','0491','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 267b68e0-f1ad-4ea4-b1c0-00114c1453a8

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beinheben mit langen Beinen an der Schrägbank
Summary: Die Beine bei stabilem Becken anheben
Purpose: Die Beine bei stabilem Becken anheben
Setup: In Rückenlage mit erhöhtem Kopf auf einer flach geneigten verriegelten Schrägbank die Seitengriffe fassen und die Beine lang auflegen.
Starting position: In Rückenlage mit erhöhtem Kopf auf einer flach geneigten verriegelten Schrägbank die Seitengriffe fassen und die Beine lang auflegen.
Ordered execution: 1. In Rückenlage mit erhöhtem Kopf auf einer flach geneigten verriegelten Schrägbank die Seitengriffe fassen und die Beine lang auflegen.
2. Mit weichen Knien beide Beine gemeinsam ein kurzes Stück anheben und den Rücken gestützt lassen.
3. Langsam absenken und die Beine ruhig auflegen.
Finish and reset: Langsam absenken und die Beine ruhig auflegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt auf der Bank; Nur einzeln unter direkter Aufsicht nach stabilem Beinheben mit gebeugten Knien üben und bei Hohlkreuz stoppen
Quality criteria: Das Becken bleibt auf der Bank. Nur einzeln unter direkter Aufsicht nach stabilem Beinheben mit gebeugten Knien üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt auf der Bank. Die Knie stärker beugen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Beinheben mit gebeugten Knien üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Beinheben mit gebeugten Knien üben und bei Hohlkreuz stoppen.
Fallback: Die Knie stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-leg raise on an incline bench
Summary: Raise both legs with a stable pelvis
Purpose: Raise both legs with a stable pelvis
Setup: Lie face up with head elevated on a shallow locked incline bench and grasp the side handles with legs resting long.
Starting position: Lie face up with head elevated on a shallow locked incline bench and grasp the side handles with legs resting long.
Ordered execution: 1. Lie face up with head elevated on a shallow locked incline bench and grasp the side handles with legs resting long.
2. Lift both legs a short distance together with soft knees and the back supported.
3. Lower slowly and rest both legs quietly on the pad.
Finish and reset: Lower slowly and rest both legs quietly on the pad.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis on the bench; Practice individually under direct supervision after stable bent-knee raises and stop if the back arches
Quality criteria: Keep the pelvis on the bench. Practice individually under direct supervision after stable bent-knee raises and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the pelvis on the bench. Bend the knees further.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after stable bent-knee raises and stop if the back arches.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after stable bent-knee raises and stop if the back arches.
Fallback: Bend the knees further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face up on shallow incline bench with head higher than feet. Hands grip bench. Both long legs rise a little from bench then lower.'),
  ('named/teak/twist-v1.png','d21f2506bc76b8fb564716c6fda0165cc1c6bd3a06d19e94e6e0fcee1e2430fa',2149,732,'incline twisting sit-up','0495','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 94b2c700-4a2f-4ff7-81d9-c89c54eb7e4c

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Aufrichten mit kleiner Drehung an der Schrägbank
Summary: Den Rumpf beim Aufrichten kontrolliert drehen
Purpose: Den Rumpf beim Aufrichten kontrolliert drehen
Setup: An einer flach ansteigenden verriegelten Schrägbank zurücklehnen und die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
Starting position: An einer flach ansteigenden verriegelten Schrägbank zurücklehnen und die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
Ordered execution: 1. An einer flach ansteigenden verriegelten Schrägbank zurücklehnen und die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
2. Die Schultern anheben und den Brustkorb leicht in Richtung des gegenüberliegenden Knies drehen.
3. Zur Mitte zurückdrehen und kontrolliert ablegen und beim nächsten Versuch die Seite wechseln.
Finish and reset: Zur Mitte zurückdrehen und kontrolliert ablegen und beim nächsten Versuch die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt gleichmäßig belastet; Nur einzeln unter direkter Aufsicht nach sicherem geradem Aufrichten üben und bei Zug im Rücken abbrechen
Quality criteria: Das Becken bleibt gleichmäßig belastet. Nur einzeln unter direkter Aufsicht nach sicherem geradem Aufrichten üben und bei Zug im Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt gleichmäßig belastet. Ohne Drehung aufrichten.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem geradem Aufrichten üben und bei Zug im Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem geradem Aufrichten üben und bei Zug im Rücken abbrechen.
Fallback: Ohne Drehung aufrichten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline bench curl-up with a small turn
Summary: Control trunk rotation while curling up
Purpose: Control trunk rotation while curling up
Setup: Recline on a shallow locked incline bench with feet secured under pads and arms crossed over the chest.
Starting position: Recline on a shallow locked incline bench with feet secured under pads and arms crossed over the chest.
Ordered execution: 1. Recline on a shallow locked incline bench with feet secured under pads and arms crossed over the chest.
2. Raise the shoulders and gently turn the chest toward the opposite knee.
3. Return to centre before lowering with control and alternate sides on the next attempt.
Finish and reset: Return to centre before lowering with control and alternate sides on the next attempt.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weight even across the pelvis; Practice individually under direct supervision after a secure straight curl-up and stop for back strain
Quality criteria: Keep weight even across the pelvis. Practice individually under direct supervision after a secure straight curl-up and stop for back strain.
Common mistakes and corrections: Control is lost. → Keep weight even across the pelvis. Curl up without turning.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure straight curl-up and stop for back strain.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure straight curl-up and stop for back strain.
Fallback: Curl up without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On incline bench head higher than hips. Feet under pads, arms crossed over chest. Lift and twist torso a little, lower.'),
  ('named/teak/crunch-v1.png','3063976e0d1a117b62c446c74586fe6197095ba56baa274709b5ab477427d61f',2172,724,'decline crunch','0277','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cde66a42-cd47-45ff-8d2f-cbff5d323518

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzer Crunch auf der Negativbank
Summary: Die Schultern durch Anspannen der Bauchmuskeln abheben
Purpose: Die Schultern durch Anspannen der Bauchmuskeln abheben
Setup: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme vor der Brust kreuzen.
2. Die Schulterblätter leicht abheben und die unteren Rippen zum Becken führen.
3. Den oberen Rücken langsam wieder auflegen.
Finish and reset: Den oberen Rücken langsam wieder auflegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der untere Rücken bleibt auf dem Polster; Nur einzeln unter direkter Aufsicht nach sicherem Crunch in flacher Lage üben und bei Schwindel stoppen
Quality criteria: Der untere Rücken bleibt auf dem Polster. Nur einzeln unter direkter Aufsicht nach sicherem Crunch in flacher Lage üben und bei Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der untere Rücken bleibt auf dem Polster. Die Neigung verringern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem Crunch in flacher Lage üben und bei Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem Crunch in flacher Lage üben und bei Schwindel stoppen.
Fallback: Die Neigung verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short decline bench crunch
Summary: Lift the shoulders by engaging the abdominals
Purpose: Lift the shoulders by engaging the abdominals
Setup: Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed at the chest.
Starting position: Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed at the chest.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed at the chest.
2. Lift the shoulder blades slightly and draw the lower ribs toward the pelvis.
3. Slowly rest the upper back on the bench again.
Finish and reset: Slowly rest the upper back on the bench again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the lower back on the pad; Practice individually under direct supervision after a stable flat crunch and stop for dizziness
Quality criteria: Keep the lower back on the pad. Practice individually under direct supervision after a stable flat crunch and stop for dizziness.
Common mistakes and corrections: Control is lost. → Keep the lower back on the pad. Reduce the decline.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable flat crunch and stop for dizziness.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable flat crunch and stop for dizziness.
Fallback: Reduce the decline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Shallow decline bench at all times. Feet fixed under roller pads, hips higher than head, arms crossed. Raise only shoulders a little, lower.'),
  ('named/teak/sit-v3.png','538c56d1b225a18b286f50ae582466304b5e87a14b29944ff0bf9ebfb3fc5163',2172,724,'decline sit-up','0282','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ed0f3bc6-e033-4790-ad86-67ba3d35f03a

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kontrollierter Sit-up auf der Negativbank
Summary: Das Aufrichten ohne Schwung steuern
Purpose: Das Aufrichten ohne Schwung steuern
Setup: Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme auf der Brust kreuzen.
Starting position: Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme auf der Brust kreuzen.
Ordered execution: 1. Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße unter den Polstern sichern und die Arme auf der Brust kreuzen.
2. Den Rumpf über die Schulterhebung hinaus in Richtung Sitz aufrichten und ausatmen.
3. Das Becken stabil halten und gleichmäßig zurücklehnen bis der Rücken aufliegt.
Finish and reset: Das Becken stabil halten und gleichmäßig zurücklehnen bis der Rücken aufliegt.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf folgt dem Rumpf; Nur einzeln unter direkter Aufsicht nach sicherem kurzem Crunch üben und bei Schwindel abbrechen
Quality criteria: Der Kopf folgt dem Rumpf. Nur einzeln unter direkter Aufsicht nach sicherem kurzem Crunch üben und bei Schwindel abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf folgt dem Rumpf. Nur die Schultern anheben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem kurzem Crunch üben und bei Schwindel abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem kurzem Crunch üben und bei Schwindel abbrechen.
Fallback: Nur die Schultern anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Controlled decline bench sit-up
Summary: Control the rise without momentum
Purpose: Control the rise without momentum
Setup: Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed on the chest.
Starting position: Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed on the chest.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured under pads and arms crossed on the chest.
2. Lift the trunk beyond a shoulder curl toward sitting and exhale.
3. Keep the pelvis steady and recline evenly until the back is supported.
Finish and reset: Keep the pelvis steady and recline evenly until the back is supported.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let the head follow the trunk; Practice individually under direct supervision after a stable short crunch and stop for dizziness
Quality criteria: Let the head follow the trunk. Practice individually under direct supervision after a stable short crunch and stop for dizziness.
Common mistakes and corrections: Control is lost. → Let the head follow the trunk. Lift only the shoulders.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable short crunch and stop for dizziness.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable short crunch and stop for dizziness.
Fallback: Lift only the shoulders
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Decline bench, bent knees and feet secured under roller pads, head lower than hips. Arms crossed, sit up then lie back. Correction: in each frame the bench slopes UP from LOWER LEFT to HIGHER RIGHT, low short post beneath head, taller post under knees. Rollers above hips. Lying head distinctly LOWER than hips and legs, feet under rollers. Sit upright, return to lying head down. Correction: in each frame the bench slopes UP from LOWER LEFT to HIGHER RIGHT, low short post beneath head, taller post under knees. Rollers above hips. Lying head distinctly LOWER than hips and legs, feet under rollers. Sit upright, return to lying head down.'),
  ('named/teak/load-v2.png','c0e45a2925f427fdf4885f50ff81fad1fae0f60c4fecade401167880890ff9ac',2172,724,'weighted decline sit-up','3670','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c4286ca5-e6a5-4841-a4b4-f3bf4f15c597

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Zusatzlast / Additional load (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Sit-up mit leichter Zusatzlast auf der Negativbank
Summary: Die Rumpfbewegung mit körpernaher Last stabilisieren
Purpose: Die Rumpfbewegung mit körpernaher Last stabilisieren
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine kleine leichte Gewichtsscheibe mit beiden Händen an der Brust halten.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine kleine leichte Gewichtsscheibe mit beiden Händen an der Brust halten.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine kleine leichte Gewichtsscheibe mit beiden Händen an der Brust halten.
2. Ohne Schwung in Richtung Sitz aufrichten und die Scheibe an der Brust lassen.
3. Kontrolliert zurücklehnen und die Last im Liegen gesichert übergeben.
Finish and reset: Kontrolliert zurücklehnen und die Last im Liegen gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hände halten die Scheibe fest; Nur einzeln mit direkter Übergabe nach stabilem Sit-up ohne Last üben und bei Schwindel oder Griffverlust sofort abbrechen
Quality criteria: Beide Hände halten die Scheibe fest. Nur einzeln mit direkter Übergabe nach stabilem Sit-up ohne Last üben und bei Schwindel oder Griffverlust sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hände halten die Scheibe fest. Ohne Zusatzlast üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach stabilem Sit-up ohne Last üben und bei Schwindel oder Griffverlust sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach stabilem Sit-up ohne Last üben und bei Schwindel oder Griffverlust sofort abbrechen.
Fallback: Ohne Zusatzlast üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light weighted decline bench sit-up
Summary: Stabilize the trunk with a load close to the body
Purpose: Stabilize the trunk with a load close to the body
Setup: Lie face up on a locked shallow decline bench with feet secured and hold one small light weight plate against the chest with both hands.
Starting position: Lie face up on a locked shallow decline bench with feet secured and hold one small light weight plate against the chest with both hands.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and hold one small light weight plate against the chest with both hands.
2. Rise toward sitting without swinging and keep the plate against the chest.
3. Recline under control and hand off the load securely while lying back.
Finish and reset: Recline under control and hand off the load securely while lying back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hands secured on the plate; Practice individually with a directly supervised handoff after a stable unloaded sit-up and stop immediately for dizziness or grip loss
Quality criteria: Keep both hands secured on the plate. Practice individually with a directly supervised handoff after a stable unloaded sit-up and stop immediately for dizziness or grip loss.
Common mistakes and corrections: Control is lost. → Keep both hands secured on the plate. Practice without extra weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after a stable unloaded sit-up and stop immediately for dizziness or grip loss.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after a stable unloaded sit-up and stop immediately for dizziness or grip loss.
Fallback: Practice without extra weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Always one small round weight plate held against chest in both hands. Decline bench feet secured under pads, head low. Sit up and recline again. Bench angle is critical. Rigid straight board inclined up towards the RIGHT with elevated foot rollers, short left support under head, tall right support under knees. Head LOWER than pelvis while reclined, small plate at chest. Do not change bench angle.'),
  ('named/teak/decline-v1.png','febf944e812c57cca02499a68cbb58f73a0900eff7f61befb8c128d21bfe44cc',2172,724,'barbell decline bench press','0033','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 45b6a117-e5b3-4f25-9584-137f496f2bf4

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Negativbankdrücken mit gerader Übungsstange
Summary: Die Brust bei leichter Negativneigung kräftigen
Purpose: Die Brust bei leichter Negativneigung kräftigen
Setup: Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte gerade Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit über der Brust übernehmen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte gerade Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit über der Brust übernehmen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte gerade Stange ohne Scheiben im Obergriff etwas weiter als schulterbreit über der Brust übernehmen.
2. Mit nahen Ellenbogen die Stange kontrolliert bis knapp über die untere Brust senken.
3. Die Stange ruhig hochdrücken und gesichert übergeben bevor die Füße gelöst werden.
Finish and reset: Die Stange ruhig hochdrücken und gesichert übergeben bevor die Füße gelöst werden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten senkrecht; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Schwindel stoppen
Quality criteria: Die Unterarme bleiben unten senkrecht. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten senkrecht. Den Weg ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Flachbankdrücken üben und bei Schwindel stoppen.
Fallback: Den Weg ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight practice bar decline press
Summary: Strengthen the chest at a mild decline
Purpose: Strengthen the chest at a mild decline
Setup: Secure the feet on a locked shallow decline bench and accept a light unplated straight bar over the chest with an overhand grip just outside shoulder width.
Starting position: Secure the feet on a locked shallow decline bench and accept a light unplated straight bar over the chest with an overhand grip just outside shoulder width.
Ordered execution: 1. Secure the feet on a locked shallow decline bench and accept a light unplated straight bar over the chest with an overhand grip just outside shoulder width.
2. Keep elbows close and lower under control to just above the lower chest.
3. Press smoothly up and hand back securely before releasing the feet.
Finish and reset: Press smoothly up and hand back securely before releasing the feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical at the bottom; Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness
Quality criteria: Keep forearms vertical at the bottom. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness.
Common mistakes and corrections: Control is lost. → Keep forearms vertical at the bottom. Rehearse without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Bare straight bar over chest palms toward feet, lower to lower chest then press up.'),
  ('named/teak/supine-v1.png','aebeb82e74f522fbd436d36272a3eca68bdb03023d8da1bc8659380148dbbf51',2149,732,'barbell reverse grip decline bench press','1256','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cf18d21a-e13d-4a02-ab73-4cdf9dd3f403

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Negativbankdrücken mit Stange im Untergriff
Summary: Die Stange bei leichter Negativneigung im Untergriff stabilisieren
Purpose: Die Stange bei leichter Negativneigung im Untergriff stabilisieren
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben mit Handflächen zum Gesicht über der Brust übernehmen.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben mit Handflächen zum Gesicht über der Brust übernehmen.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben mit Handflächen zum Gesicht über der Brust übernehmen.
2. Die Stange bei leicht über schulterbreitem Griff und körpernahen Ellenbogen in Richtung untere Brust senken.
3. Mit geschlossenen Händen wieder hochdrücken und gesichert übergeben.
Finish and reset: Mit geschlossenen Händen wieder hochdrücken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Untergriffdrücken üben und bei nachlassendem Griff oder Schwindel abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Untergriffdrücken üben und bei nachlassendem Griff oder Schwindel abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Griff ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Untergriffdrücken üben und bei nachlassendem Griff oder Schwindel abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Untergriffdrücken üben und bei nachlassendem Griff oder Schwindel abbrechen.
Fallback: Den Griff ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand decline bench press
Summary: Balance the bar in an underhand grip at a slight decline
Purpose: Balance the bar in an underhand grip at a slight decline
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with palms toward the face.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with palms toward the face.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with palms toward the face.
2. Hold just outside shoulder width and lower toward the lower chest with elbows tucked.
3. Press back up with a closed grip and hand off securely.
Finish and reset: Press back up with a closed grip and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct spotting and handoff after a secure flat underhand press and stop for grip loss or dizziness
Quality criteria: Keep wrists straight. Practice individually with direct spotting and handoff after a secure flat underhand press and stop for grip loss or dizziness.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Rehearse the grip without the bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat underhand press and stop for grip loss or dizziness.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat underhand press and stop for grip loss or dizziness.
Fallback: Rehearse the grip without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Straight bar palms facing face above chest, elbows tucked lower to lower chest then press up.'),
  ('named/teak/arc-v1.png','f92233ab2adcda1ba3aee662228b3cb82dace4023a82933b7204184d739d1c00',2172,724,'barbell decline pullover','1255','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 35b69311-2a79-412b-b381-208618da9129

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Überzug mit leicht gebeugten Armen auf der Negativbank
Summary: Die Stange im Schulterbogen zurück über die Brust führen
Purpose: Die Stange im Schulterbogen zurück über die Brust führen
Setup: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Stange ohne Scheiben knapp außerhalb der Schulterbreite von oben über der Brust übernehmen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Stange ohne Scheiben knapp außerhalb der Schulterbreite von oben über der Brust übernehmen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Stange ohne Scheiben knapp außerhalb der Schulterbreite von oben über der Brust übernehmen.
2. Die Arme leicht gebeugt lassen und die Stange in einem kurzen Bogen kopfwärts führen und deutlich über dem Kopf stoppen.
3. Die Stange über die Brust zurückführen und gesichert übergeben.
Finish and reset: Die Stange über die Brust zurückführen und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt gleich; Nur einzeln mit direkter Sicherung und Übergabe nach freier Schulterprobe üben und bei Schwindel oder geringem Kopfabstand abbrechen
Quality criteria: Der Ellenbogenwinkel bleibt gleich. Nur einzeln mit direkter Sicherung und Übergabe nach freier Schulterprobe üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt gleich. Den Bogen ohne Stange proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Schulterprobe üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Schulterprobe üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Fallback: Den Bogen ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft-elbow decline bar pullover
Summary: Return the bar above the chest through a shoulder arc
Purpose: Return the bar above the chest through a shoulder arc
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar over the chest in an overhand grip just outside shoulder width.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar over the chest in an overhand grip just outside shoulder width.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar over the chest in an overhand grip just outside shoulder width.
2. Keep elbows slightly bent and guide the bar in a short arc toward the head stopping well above it.
3. Bring the bar back over the chest and hand off securely.
Finish and reset: Bring the bar back over the chest and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain the same elbow angle; Practice individually with direct spotting and handoff after a free shoulder rehearsal and stop for dizziness or reduced head clearance
Quality criteria: Maintain the same elbow angle. Practice individually with direct spotting and handoff after a free shoulder rehearsal and stop for dizziness or reduced head clearance.
Common mistakes and corrections: Control is lost. → Maintain the same elbow angle. Rehearse the arc without the bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a free shoulder rehearsal and stop for dizziness or reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a free shoulder rehearsal and stop for dizziness or reduced head clearance.
Fallback: Rehearse the arc without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Straight bare bar above chest arms a little bent, tilt arms slightly towards head keeping bar high, return above chest.'),
  ('named/teak/wide-v1.png','d7276af7767ec236a3cb4923498c53b71174dfff91cc2f544be89424ffe39ec8',2172,724,'barbell decline wide-grip pullover','0037','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 205348bd-a9bc-4a01-b190-a13ca747f799

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Ziehen / Pull

German exercise reference
Name: Breiter Überzug auf der Negativbank mit langen Armen
Summary: Den weiten Griff mit langem Hebel kontrollieren
Purpose: Den weiten Griff mit langem Hebel kontrollieren
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben im weiten Obergriff über der Brust übernehmen.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben im weiten Obergriff über der Brust übernehmen.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Stange ohne Scheiben im weiten Obergriff über der Brust übernehmen.
2. Mit langen Armen einen kleinen Bogen zum Kopf hin beschreiben und weit über der Stirn anhalten.
3. Die Stange ohne Schwung zur Brustlinie zurückführen und gesichert übergeben.
Finish and reset: Die Stange ohne Schwung zur Brustlinie zurückführen und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die unteren Rippen bleiben ruhig; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem kurzem Überzug üben und bei Schwindel oder Schulterdruck stoppen
Quality criteria: Die unteren Rippen bleiben ruhig. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem kurzem Überzug üben und bei Schwindel oder Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die unteren Rippen bleiben ruhig. Die Arme stärker beugen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem kurzem Überzug üben und bei Schwindel oder Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem kurzem Überzug üben und bei Schwindel oder Schulterdruck stoppen.
Fallback: Die Arme stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-grip long-arm decline pullover
Summary: Control a long lever with a wide grip
Purpose: Control a long lever with a wide grip
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with a wide overhand grip.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with a wide overhand grip.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light unplated bar above the chest with a wide overhand grip.
2. Keep arms long and trace a small arc toward the head stopping high above the forehead.
3. Return to the chest line without swinging and hand off securely.
Finish and reset: Return to the chest line without swinging and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep lower ribs steady; Practice individually with direct spotting and handoff after a secure short pullover and stop for dizziness or shoulder pressure
Quality criteria: Keep lower ribs steady. Practice individually with direct spotting and handoff after a secure short pullover and stop for dizziness or shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep lower ribs steady. Bend the elbows more.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure short pullover and stop for dizziness or shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure short pullover and stop for dizziness or shoulder pressure.
Fallback: Bend the elbows more
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Very wide grip, straight bar above chest with long arms, tilt both arms toward head keeping bar high, return.'),
  ('named/teak/triceps-v1.png','8e6303a0593fea05881beb15e894379d092196797eebb6771876fb04e2ae2d60',2149,732,'barbell decline close grip to skull press','0035','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 14bff1b0-d058-4b17-bc01-52464a9dddad

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Langhantel / Barbell (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Trizepsstrecken auf der Negativbank mit gerader Stange
Summary: Die Ellenbogen bei ruhigen Oberarmen strecken
Purpose: Die Ellenbogen bei ruhigen Oberarmen strecken
Setup: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte gerade Stange ohne Scheiben im engen Obergriff über der Brust übernehmen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte gerade Stange ohne Scheiben im engen Obergriff über der Brust übernehmen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte gerade Stange ohne Scheiben im engen Obergriff über der Brust übernehmen.
2. Bei festen Oberarmen nur die Ellenbogen etwas beugen und die Stange mit großem Abstand über dem Gesicht halten.
3. Ruhig zum langen Arm zurückkehren und gesichert übergeben.
Finish and reset: Ruhig zum langen Arm zurückkehren und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben parallel; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen
Quality criteria: Die Ellenbogen bleiben parallel. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben parallel. Ohne Stange strecken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Fallback: Ohne Stange strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip decline straight-bar triceps extension
Summary: Straighten the elbows with still upper arms
Purpose: Straighten the elbows with still upper arms
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated straight bar in a narrow overhand grip above the chest.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated straight bar in a narrow overhand grip above the chest.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light unplated straight bar in a narrow overhand grip above the chest.
2. Keep upper arms steady and bend only the elbows a little keeping the bar well clear above the face.
3. Return smoothly to long arms and hand off securely.
Finish and reset: Return smoothly to long arms and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows parallel; Practice individually with direct spotting and handoff after a stable flat extension and stop for dizziness or reduced head clearance
Quality criteria: Keep elbows parallel. Practice individually with direct spotting and handoff after a stable flat extension and stop for dizziness or reduced head clearance.
Common mistakes and corrections: Control is lost. → Keep elbows parallel. Extend without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable flat extension and stop for dizziness or reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable flat extension and stop for dizziness or reduced head clearance.
Fallback: Extend without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Straight bare bar in narrow grip above chest, elbows bend a little, bar stays very high above face. Straighten elbows.'),
  ('named/teak/ezclose-v1.png','435a06915c78a5df7a8947005965ce1bcf0649376a8531bcc9c020f3d2b7c136',2149,732,'ez barbell decline close grip face press','0448','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1db44e40-cbe8-4017-abdc-a5ad87b64839

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Trizepsstrecken an der Negativbank mit SZ-Stange
Summary: Die Ellenbogen mit engem Schräggriff strecken
Purpose: Die Ellenbogen mit engem Schräggriff strecken
Setup: Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen über der Brust übernehmen.
Starting position: Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen über der Brust übernehmen.
Ordered execution: 1. Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage eine leichte SZ-Stange ohne Scheiben an den inneren Schrägen über der Brust übernehmen.
2. Mit leicht zueinander zeigenden Handflächen beide Ellenbogen wenig beugen und die Stange weit über der Stirn halten.
3. Ohne Ausweichen der Oberarme strecken und gesichert übergeben.
Finish and reset: Ohne Ausweichen der Oberarme strecken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände greifen spiegelgleich; Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Griffprobe üben und bei Schwindel oder geringem Kopfabstand stoppen
Quality criteria: Die Hände greifen spiegelgleich. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Griffprobe üben und bei Schwindel oder geringem Kopfabstand stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände greifen spiegelgleich. Den Weg ohne Stange üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Griffprobe üben und bei Schwindel oder geringem Kopfabstand stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Griffprobe üben und bei Schwindel oder geringem Kopfabstand stoppen.
Fallback: Den Weg ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip decline EZ bar extension
Summary: Extend the elbows with a narrow angled grip
Purpose: Extend the elbows with a narrow angled grip
Setup: Lie face up with feet secured on a locked shallow decline bench and accept a light unplated EZ bar above the chest on its inner angles.
Starting position: Lie face up with feet secured on a locked shallow decline bench and accept a light unplated EZ bar above the chest on its inner angles.
Ordered execution: 1. Lie face up with feet secured on a locked shallow decline bench and accept a light unplated EZ bar above the chest on its inner angles.
2. Turn palms slightly toward each other and bend both elbows a little keeping the bar high above the forehead.
3. Extend without moving the upper arms and hand off securely.
Finish and reset: Extend without moving the upper arms and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Match the grip on both sides; Practice individually with direct spotting and handoff after a secure grip rehearsal and stop for dizziness or reduced head clearance
Quality criteria: Match the grip on both sides. Practice individually with direct spotting and handoff after a secure grip rehearsal and stop for dizziness or reduced head clearance.
Common mistakes and corrections: Control is lost. → Match the grip on both sides. Trace the path without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure grip rehearsal and stop for dizziness or reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure grip rehearsal and stop for dizziness or reduced head clearance.
Fallback: Trace the path without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Zigzag EZ bar with narrow inner grip high above chest, elbows bend very slightly keeping bar high over forehead, extend.'),
  ('named/teak/ez-v1.png','6179784e14726d9b7d02acea1d9404aa80ebe558b3d8487bca8fdb0717a37ddf',2172,724,'ez barbell decline triceps extension','2186','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d2c0f6ca-c6cb-4e24-8708-27ba11f94bca

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterbreites SZ-Trizepsstrecken auf der Negativbank
Summary: Die Armstreckung im schulterbreiten Obergriff kräftigen
Purpose: Die Armstreckung im schulterbreiten Obergriff kräftigen
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte SZ-Stange ohne Scheiben schulterbreit im Obergriff über der Brust übernehmen.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte SZ-Stange ohne Scheiben schulterbreit im Obergriff über der Brust übernehmen.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte SZ-Stange ohne Scheiben schulterbreit im Obergriff über der Brust übernehmen.
2. Beide Ellenbogen ein kleines Stück beugen und mit deutlichem Abstand über dem Gesicht umkehren.
3. Die Unterarme nach oben führen und die Stange gesichert übergeben.
Finish and reset: Die Unterarme nach oben führen und die Stange gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben ruhig; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken auf flacher Bank üben und bei Schwindel oder Kippen stoppen
Quality criteria: Die Oberarme bleiben ruhig. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken auf flacher Bank üben und bei Schwindel oder Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben ruhig. Ohne Stange beugen und strecken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken auf flacher Bank üben und bei Schwindel oder Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken auf flacher Bank üben und bei Schwindel oder Kippen stoppen.
Fallback: Ohne Stange beugen und strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width decline EZ bar triceps extension
Summary: Strengthen elbow extension with a shoulder-width overhand grip
Purpose: Strengthen elbow extension with a shoulder-width overhand grip
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated EZ bar over the chest in a shoulder-width overhand grip.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light unplated EZ bar over the chest in a shoulder-width overhand grip.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light unplated EZ bar over the chest in a shoulder-width overhand grip.
2. Bend both elbows a short distance and reverse well above the face.
3. Bring forearms up and hand off the bar securely.
Finish and reset: Bring forearms up and hand off the bar securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms still; Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or tilting
Quality criteria: Keep upper arms still. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or tilting.
Common mistakes and corrections: Control is lost. → Keep upper arms still. Bend and straighten without a bar.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or tilting.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or tilting.
Fallback: Bend and straighten without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Zigzag EZ bar held shoulder width above chest, bend elbows a little keeping bar high above face then extend.'),
  ('named/teak/fly-v2.png','d2a68971790f11bdb8555284b9105d4fa5fadb1188850eac58354b5fdf3dca35',2172,724,'dumbbell decline fly','0302','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9145947d-faf3-4a5c-b2a6-f0f913f060a8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kurzhantelfliegende auf der Negativbank
Summary: Die Arme über der Brust im Bogen schließen
Purpose: Die Arme über der Brust im Bogen schließen
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
2. Beide Arme leicht gebeugt seitlich öffnen und vor der Schulterebene stoppen.
3. Im gleichen Bogen über die Brust zurückführen und gesichert übergeben.
Finish and reset: Im gleichen Bogen über die Brust zurückführen und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen behalten ihren Winkel; Nur einzeln mit direkter Sicherung und Übergabe nach sicherer flacher Variante üben und bei Schwindel oder Zug in der Schulter stoppen
Quality criteria: Die Ellenbogen behalten ihren Winkel. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer flacher Variante üben und bei Schwindel oder Zug in der Schulter stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen behalten ihren Winkel. Den Bogen verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer flacher Variante üben und bei Schwindel oder Zug in der Schulter stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer flacher Variante üben und bei Schwindel oder Zug in der Schulter stoppen.
Fallback: Den Bogen verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Decline bench dumbbell fly
Summary: Close the arms in an arc over the chest
Purpose: Close the arms in an arc over the chest
Setup: Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells over the chest with palms facing each other.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells over the chest with palms facing each other.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells over the chest with palms facing each other.
2. Open both slightly bent arms sideways stopping before shoulder level.
3. Reverse the same arc over the chest and hand off securely.
Finish and reset: Reverse the same arc over the chest and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle steady; Practice individually with direct spotting and handoff after a secure flat fly and stop for dizziness or shoulder strain
Quality criteria: Keep the elbow angle steady. Practice individually with direct spotting and handoff after a secure flat fly and stop for dizziness or shoulder strain.
Common mistakes and corrections: Control is lost. → Keep the elbow angle steady. Shorten the arc.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat fly and stop for dizziness or shoulder strain.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat fly and stop for dizziness or shoulder strain.
Fallback: Shorten the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell in each hand over chest, both nearly straight arms open to sides to a V, close. Use elevated three-quarter view from head to show both arms and both weights clearly. In middle frame open the almost straight arms halfway into a high V with both weights staying well ABOVE shoulder height, never down by the bench or near face.'),
  ('named/teak/flyone-v2.png','43e2ba1e66337738d0884e11f6466ddcec5f3d9178ca6149020e99b2497eac4f',2172,724,'dumbbell decline one arm fly','1276','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a4ea5eca-dc41-46de-8c48-ba2da2e9e9da

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmige Fliegende auf der Negativbank
Summary: Den Rumpf beim einseitigen Öffnen stabilisieren
Purpose: Den Rumpf beim einseitigen Öffnen stabilisieren
Setup: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
Starting position: In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
Ordered execution: 1. In Rückenlage auf der leicht abfallenden verriegelten Negativbank die Füße sichern und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
2. Den leicht gebeugten Arm seitlich ein kurzes Stück öffnen und beide Schultern aufliegen lassen.
3. Über der Brust schließen und gesichert übergeben bevor die Seite wechselt.
Finish and reset: Über der Brust schließen und gesichert übergeben bevor die Seite wechselt.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt mittig; Nur einzeln mit direkter Sicherung und Übergabe nach stabiler beidarmiger Variante üben und bei Drehung oder Schwindel stoppen
Quality criteria: Das Becken bleibt mittig. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler beidarmiger Variante üben und bei Drehung oder Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt mittig. Ohne Hantel öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler beidarmiger Variante üben und bei Drehung oder Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler beidarmiger Variante üben und bei Drehung oder Schwindel stoppen.
Fallback: Ohne Hantel öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm decline bench fly
Summary: Keep the trunk steady while opening one arm
Purpose: Keep the trunk steady while opening one arm
Setup: Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell over one side of the chest with the empty hand on the pad.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell over one side of the chest with the empty hand on the pad.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell over one side of the chest with the empty hand on the pad.
2. Open the slightly bent arm a short way sideways keeping both shoulders supported.
3. Close above the chest and hand off securely before switching sides.
Finish and reset: Close above the chest and hand off securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis centred; Practice individually with direct spotting and handoff after a stable two-arm fly and stop for rotation or dizziness
Quality criteria: Keep the pelvis centred. Practice individually with direct spotting and handoff after a stable two-arm fly and stop for rotation or dizziness.
Common mistakes and corrections: Control is lost. → Keep the pelvis centred. Open without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable two-arm fly and stop for rotation or dizziness.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable two-arm fly and stop for rotation or dizziness.
Fallback: Open without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Single dumbbell in one hand above chest, other hand always empty at side. Loaded arm opens slightly sideways with nearly straight elbow then closes. View from foot end at an oblique angle showing both shoulders. Right arm holds one dumbbell clearly high above right chest, opens only 30 degrees away from vertical and stays HIGH, returns to vertical. The right hand keeps the weight all three steps. Left hand always empty on bench.'),
  ('named/teak/flyturn-v2.png','462ed98ece82483689d0f92b6997d315bd45a86ac456fefaa38e3f1aebc26272',2172,724,'dumbbell decline twist fly','0307','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e3364350-16ea-4fd2-9410-4164533976c7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Brust / Chest, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Fliegende mit Unterarmdrehung auf der Negativbank
Summary: Den Schulterbogen mit kleiner Griffdrehung verbinden
Purpose: Den Schulterbogen mit kleiner Griffdrehung verbinden
Setup: Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
Starting position: Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
Ordered execution: 1. Auf der leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
2. Die leicht gebeugten Arme seitlich ein wenig öffnen und die Handflächen etwas in Richtung Füße drehen.
3. Beim Schließen die Drehung zurücknehmen und beide Hanteln gesichert übergeben.
Finish and reset: Beim Schließen die Drehung zurücknehmen und beide Hanteln gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schwindel oder Schulterdruck abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schwindel oder Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Drehung weglassen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schwindel oder Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schwindel oder Schulterdruck abbrechen.
Fallback: Die Drehung weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Decline fly with forearm rotation
Summary: Coordinate a shoulder arc and a small grip turn
Purpose: Coordinate a shoulder arc and a small grip turn
Setup: Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with palms facing each other.
Starting position: Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with palms facing each other.
Ordered execution: 1. Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with palms facing each other.
2. Open the softly bent arms a little sideways and turn palms slightly toward the feet.
3. Undo the turn as the arms close and hand off both weights securely.
Finish and reset: Undo the turn as the arms close and hand off both weights securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct spotting and handoff after a secure fly without rotation and stop for dizziness or shoulder pressure
Quality criteria: Keep wrists straight. Practice individually with direct spotting and handoff after a secure fly without rotation and stop for dizziness or shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Omit the turn.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure fly without rotation and stop for dizziness or shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure fly without rotation and stop for dizziness or shoulder pressure.
Fallback: Omit the turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell per hand above chest, open both nearly straight arms into V while turning palms to feet, close. Use three-quarter view from above the head. Panel two both arms form high V midway between vertical and horizontal, weights stay HIGH above shoulders, small curved arrows around forearms to show turning. Both dumbbells in every panel.'),
  ('named/teak/press-v1.png','f788899b75c31487d75be7575b0aa516400d27aef0e774b40e58535b2e48414f',2172,724,'dumbbell decline hammer press','0303','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: db01fe23-a8b6-44de-9e95-b9793733f6f7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Kurzhanteldrücken im Parallelgriff auf der Negativbank
Summary: Die Brust mit parallelen Hanteln kräftigen
Purpose: Die Brust mit parallelen Hanteln kräftigen
Setup: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
2. Die Ellenbogen dicht am Körper beugen und die Hanteln bis knapp über die Brustseiten führen.
3. Beide Hanteln gleichzeitig hochdrücken und gesichert übergeben.
Finish and reset: Beide Hanteln gleichzeitig hochdrücken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Griffe bleiben parallel; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Drücken üben und bei Schwindel oder Kippen stoppen
Quality criteria: Die Griffe bleiben parallel. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Drücken üben und bei Schwindel oder Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Griffe bleiben parallel. Die Tiefe verringern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Drücken üben und bei Schwindel oder Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem flachem Drücken üben und bei Schwindel oder Kippen stoppen.
Fallback: Die Tiefe verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Neutral-grip decline dumbbell press
Summary: Strengthen the chest with parallel weights
Purpose: Strengthen the chest with parallel weights
Setup: Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells above the chest with palms facing each other.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells above the chest with palms facing each other.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept two light dumbbells above the chest with palms facing each other.
2. Bend elbows close to the sides and lower the weights just above either side of the chest.
3. Press both weights up together and hand off securely.
Finish and reset: Press both weights up together and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep handles parallel; Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness or tipping
Quality criteria: Keep handles parallel. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness or tipping.
Common mistakes and corrections: Control is lost. → Keep handles parallel. Reduce the depth.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness or tipping.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat press and stop for dizziness or tipping.
Fallback: Reduce the depth
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. Two dumbbells palms facing each other arms extended over chest. Elbows bend to lower bells either side of chest then press up.'),
  ('named/teak/pressone-v1.png','18541c55b8e3668d85bbbf3426e00c1eac27f5ce160cb9342e15c7b1341f48d1',2172,724,'dumbbell decline one arm hammer press','1617','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89a9a6c3-5827-42c9-ac54-d15a7b883c6e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Drücken im Neutralgriff auf der Negativbank
Summary: Die einseitige Druckbewegung im Parallelgriff kontrollieren
Purpose: Die einseitige Druckbewegung im Parallelgriff kontrollieren
Setup: Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Kurzhantel seitlich an der Brust mit Handfläche nach innen übernehmen.
Starting position: Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Kurzhantel seitlich an der Brust mit Handfläche nach innen übernehmen.
Ordered execution: 1. Auf der leicht abfallenden verriegelten Negativbank in Rückenlage die Füße sichern und eine leichte Kurzhantel seitlich an der Brust mit Handfläche nach innen übernehmen.
2. Die Hantel mit körpernahem Ellenbogen nach oben drücken und die andere Schulter gestützt lassen.
3. Langsam zur Brustseite senken und gesichert übergeben und wechseln.
Finish and reset: Langsam zur Brustseite senken und gesichert übergeben und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handfläche zeigt zur Körpermitte; Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Drücken üben und bei Schwindel oder Drehung stoppen
Quality criteria: Die Handfläche zeigt zur Körpermitte. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Drücken üben und bei Schwindel oder Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handfläche zeigt zur Körpermitte. Ohne Hantel drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Drücken üben und bei Schwindel oder Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Drücken üben und bei Schwindel oder Drehung stoppen.
Fallback: Ohne Hantel drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm neutral-grip decline press
Summary: Control a one-sided press with a neutral grip
Purpose: Control a one-sided press with a neutral grip
Setup: Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell beside the chest with palm facing inward.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell beside the chest with palm facing inward.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept one light dumbbell beside the chest with palm facing inward.
2. Press up with elbow near the side and keep the other shoulder supported.
3. Lower slowly to the side of the chest and hand off securely before switching.
Finish and reset: Lower slowly to the side of the chest and hand off securely before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the palm facing the midline; Practice individually with direct spotting and handoff after a stable two-arm press and stop for dizziness or rotation
Quality criteria: Keep the palm facing the midline. Practice individually with direct spotting and handoff after a stable two-arm press and stop for dizziness or rotation.
Common mistakes and corrections: Control is lost. → Keep the palm facing the midline. Press without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable two-arm press and stop for dizziness or rotation.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable two-arm press and stop for dizziness or rotation.
Fallback: Press without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell with palm inward by chest. Empty hand by side. Press up keeping same neutral grip then lower.'),
  ('named/teak/one-v2.png','870c12ad3a2b4514721112bbcff96538eb4429cde59bad99669b2284266cb194',2172,724,'dumbbell one arm decline chest press','1287','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c6c6d24d-08e1-41fd-bdde-5978c8a1b0f9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Negativbankdrücken im Obergriff
Summary: Den Rumpf unter einseitiger Drucklast stabilisieren
Purpose: Den Rumpf unter einseitiger Drucklast stabilisieren
Setup: Auf der leicht abfallenden verriegelten Negativbank mit gesicherten Füßen in Rückenlage eine leichte Kurzhantel seitlich an der Brust mit Handfläche zu den Füßen übernehmen.
Starting position: Auf der leicht abfallenden verriegelten Negativbank mit gesicherten Füßen in Rückenlage eine leichte Kurzhantel seitlich an der Brust mit Handfläche zu den Füßen übernehmen.
Ordered execution: 1. Auf der leicht abfallenden verriegelten Negativbank mit gesicherten Füßen in Rückenlage eine leichte Kurzhantel seitlich an der Brust mit Handfläche zu den Füßen übernehmen.
2. Die Hantel bei leicht geöffnetem Ellenbogen gerade über die Brust drücken und die freie Hand am Polster lassen.
3. Zur Brustseite zurückführen und gesichert übergeben und wechseln.
Finish and reset: Zur Brustseite zurückführen und gesichert übergeben und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern bleiben gestützt; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Parallelgriff üben und bei Schwindel oder seitlichem Kippen stoppen
Quality criteria: Beide Schultern bleiben gestützt. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Parallelgriff üben und bei Schwindel oder seitlichem Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern bleiben gestützt. Den Weg ohne Hantel proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Parallelgriff üben und bei Schwindel oder seitlichem Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Parallelgriff üben und bei Schwindel oder seitlichem Kippen stoppen.
Fallback: Den Weg ohne Hantel proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm overhand decline chest press
Summary: Resist trunk movement under a one-sided pressing load
Purpose: Resist trunk movement under a one-sided pressing load
Setup: Lie face up on a locked shallow decline bench with feet secured and accept a light dumbbell beside the chest with palm facing the feet.
Starting position: Lie face up on a locked shallow decline bench with feet secured and accept a light dumbbell beside the chest with palm facing the feet.
Ordered execution: 1. Lie face up on a locked shallow decline bench with feet secured and accept a light dumbbell beside the chest with palm facing the feet.
2. Press straight above the chest with elbow slightly open and keep the free hand on the pad.
3. Return beside the chest and hand off securely before switching sides.
Finish and reset: Return beside the chest and hand off securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders supported; Practice individually with direct spotting and handoff after a secure neutral grip and stop for dizziness or sideways tilt
Quality criteria: Keep both shoulders supported. Practice individually with direct spotting and handoff after a secure neutral grip and stop for dizziness or sideways tilt.
Common mistakes and corrections: Control is lost. → Keep both shoulders supported. Rehearse without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure neutral grip and stop for dizziness or sideways tilt.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure neutral grip and stop for dizziness or sideways tilt.
Fallback: Rehearse without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell with palm toward feet beside chest. Empty hand braced on pad, press up then lower. Make the empty hand grip the side edge of the bench beside the hip throughout the three poses. One small dumbbell in other hand. Keep palm facing feet.'),
  ('named/teak/shrug-v1.png','336a657677ee2f55640c4af106c15757d6340f117d4ccb0b68c74e5f9e40d765',2172,724,'dumbbell decline shrug','0305','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4dcb6a9e-293b-4b52-ab42-946616e371a6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben in Bauchlage auf der Negativbank
Summary: Die Schultern bei gestützter Brust anheben
Purpose: Die Schultern bei gestützter Brust anheben
Setup: Auf einer für Bauchlage geeigneten leicht abfallenden Negativbank die Beine sichern und mit gestützter Brust zwei leichte Kurzhanteln frei unter den Schultern halten.
Starting position: Auf einer für Bauchlage geeigneten leicht abfallenden Negativbank die Beine sichern und mit gestützter Brust zwei leichte Kurzhanteln frei unter den Schultern halten.
Ordered execution: 1. Auf einer für Bauchlage geeigneten leicht abfallenden Negativbank die Beine sichern und mit gestützter Brust zwei leichte Kurzhanteln frei unter den Schultern halten.
2. Mit langen Armen die Schultern ein kleines Stück zu den Ohren ziehen.
3. Ruhig senken und die Hanteln gesichert übergeben bevor die Beinsicherung gelöst wird.
Finish and reset: Ruhig senken und die Hanteln gesichert übergeben bevor die Beinsicherung gelöst wird.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang; Nur einzeln mit direkter Übergabe nach Prüfung von Halt und Bodenfreiheit üben und bei Schwindel oder Rutschen sofort stoppen
Quality criteria: Der Nacken bleibt lang. Nur einzeln mit direkter Übergabe nach Prüfung von Halt und Bodenfreiheit üben und bei Schwindel oder Rutschen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang. Ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung von Halt und Bodenfreiheit üben und bei Schwindel oder Rutschen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung von Halt und Bodenfreiheit üben und bei Schwindel oder Rutschen sofort stoppen.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone decline bench dumbbell shrug
Summary: Elevate the shoulders with the chest supported
Purpose: Elevate the shoulders with the chest supported
Setup: Secure the legs on a shallow decline bench designed for prone use and hold two light dumbbells clear below the shoulders with the chest supported.
Starting position: Secure the legs on a shallow decline bench designed for prone use and hold two light dumbbells clear below the shoulders with the chest supported.
Ordered execution: 1. Secure the legs on a shallow decline bench designed for prone use and hold two light dumbbells clear below the shoulders with the chest supported.
2. Keep arms long and raise the shoulders slightly toward the ears.
3. Lower smoothly and hand off the weights securely before releasing the leg support.
Finish and reset: Lower smoothly and hand off the weights securely before releasing the leg support.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Practice individually with a directly supervised handoff after checking support and floor clearance and stop immediately for dizziness or slipping
Quality criteria: Keep the neck long. Practice individually with a directly supervised handoff after checking support and floor clearance and stop immediately for dizziness or slipping.
Common mistakes and corrections: Control is lost. → Keep the neck long. Practice without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking support and floor clearance and stop immediately for dizziness or slipping.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking support and floor clearance and stop immediately for dizziness or slipping.
Fallback: Practice without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face DOWN on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell each hand hanging clear of floor, keep arms straight and shrug shoulders up then lower.'),
  ('named/teak/extend-v1.png','f7a06565bfcd8063ddf91d02b72ced50c955517833db3549f0767de060f2a4d4',2172,724,'dumbbell decline triceps extension','0306','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 218163a1-45f9-4093-94fb-ce2140d37245

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Negativbank / Decline bench (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken mit zwei Kurzhanteln auf der Negativbank
Summary: Beide Unterarme bei ruhigen Oberarmen strecken
Purpose: Beide Unterarme bei ruhigen Oberarmen strecken
Setup: Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln im Parallelgriff über der Brust übernehmen.
Starting position: Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln im Parallelgriff über der Brust übernehmen.
Ordered execution: 1. Auf einer leicht abfallenden verriegelten Negativbank die Füße sichern und in Rückenlage zwei leichte Kurzhanteln im Parallelgriff über der Brust übernehmen.
2. Die Ellenbogen leicht beugen und die Hanteln weit oberhalb und seitlich des Kopfes halten.
3. Beide Arme gleichmäßig strecken und gesichert übergeben.
Finish and reset: Beide Arme gleichmäßig strecken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme behalten ihre Position; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen
Quality criteria: Die Oberarme behalten ihre Position. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme behalten ihre Position. Ohne Hanteln strecken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Strecken in flacher Lage üben und bei Schwindel oder geringem Kopfabstand abbrechen.
Fallback: Ohne Hanteln strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell decline triceps extension
Summary: Straighten both forearms while keeping upper arms still
Purpose: Straighten both forearms while keeping upper arms still
Setup: Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with a neutral grip.
Starting position: Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with a neutral grip.
Ordered execution: 1. Lie face up with feet secured on a locked shallow decline bench and accept two light dumbbells above the chest with a neutral grip.
2. Bend elbows slightly keeping the weights high above and to either side of the head.
3. Straighten both arms evenly and hand off securely.
Finish and reset: Straighten both arms evenly and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain upper arm position; Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or reduced head clearance
Quality criteria: Maintain upper arm position. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or reduced head clearance.
Common mistakes and corrections: Control is lost. → Maintain upper arm position. Extend without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure flat extension and stop for dizziness or reduced head clearance.
Fallback: Extend without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Lying face up on decline bench in all panels, head at LOW end on left lower than hips, feet secured under rollers at HIGH end right. One dumbbell each hand above chest. Elbows bend a little taking weights toward sides of head well above, straighten.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (131,'gym_bench');

COMMIT;
