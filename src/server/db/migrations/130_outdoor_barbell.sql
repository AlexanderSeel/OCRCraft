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
  ('barbell clean and press','19af019aeb225d704be9fadaf951041653cf3715eddf9ccc8fe11615a2b61ab9','0028','external-barbell',NULL,'approved','sandbag','high'),
  ('barbell front raise','b58e7cd8dd344fb662e7e1c0b1b448196574f3e936c9ab91b96c665ebdf0c550','0041','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell front raise and pullover','b1a3f6f7f3e4880907bd4f70942f0792fc608f8bdb67de0d74b4e70dfa688ac6','0040','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell one arm bent over row','4136c1779415d526b5f3063b59df94bf0ba84383608d3f17c0b0a804a8d1e973','0064','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell one arm floor press','e43d1eef38ce7d00ae9f73c7c682751d5e05b11c578546e08c2fd4d08f481771','0065','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell one arm snatch','05d39d4b228860de9733529684da5086851420c3abcef19eb8daf89dfc5d37a9','0067','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell pendlay row','8eeab3e35696a16c1de0a71cbfac692fe8695e0e2f5a5f7b47e08a109830e71c','3017','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell pin presses','3ddb770ff81d8c5aecacce6fdcb7ca10e72bc8ea1b1b88325858f8ddf0649ee8','1751','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell press sit-up','847929bc39fe341eb5513a61c450adc541b66e69e478e87813472bfeabfa2f72','0071','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell pullover to press','c021b777e6900efd3fbdfb7bb165366d9af3ab7c837c4be9787236d805967150','0022','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rack pull','4ce201b201925a27731019c262830b126767a5bbbffa75ddcbe6d1d3f3560d42','0074','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rear delt raise','73dfb8abfde9a5b27a5454c1bb8adf4c6356518abf157321bd10dce11eb20c3d','0075','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rear delt row','04bdc5f7e971c56689b688937ddeb94cef460fba8946f624431951efe8cb8745','0076','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rollerout','fb249393bfaf097a555e73f40091ffbe262d12c818abb881428ac11c56550289','0084','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell rollerout from bench','50c80ebe549e140b27a029b8e5784a87529d4b544368febee3ee91d6ee03c382','0083','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated behind head military press','6898d4bc87d7718642a0017f9f007e3fc51180b0d741d2b7edc6e9692b8c727b','0086','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated bradford rocky press','8f0845b8b6ab8b1eacf3ca10e5293a038e9b4cf12fc8845bf8f5f2961cfaabd9','0087','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated overhead press','df0247349b676308510881a4c46cf89bf9c03eed55b6ecf013a89b239155ee1a','0091','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated twist','892ee4d2727ea60d9058f868e21587b453a30979abcec184583e28e51ec585b7','0094','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell shrug','7c7a767cf3cccc75a6c0520a46ba8267ab614f77dfc947a5e6cec83b99d47907','0095','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell side bent v. 2','490daf7eec769b421bd3c30f30bb9198f6216365cc290ca2308132a81d264603','0096','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell sitted alternate leg raise','139de6377cce077935d81ee0f112f62770e99c7e61f96a7b029f6e432a285e6e','2799','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell sitted alternate leg raise (female) with intermediate','8924a6da2f198e41729933923fbe1a89afbd2357ea7ec9b74dfff6afdc60e744','ntjtCfu','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell skier','89faa21dd9e4daf4ff2ee7d6a578d829f196483311ba9482815ecb0a96b264ec','0100','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing ab rollerout','0bd89b6b157a807134a685c24f412b236d35e6e347a7400eb1d15460b5fef82e','0103','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing bradford press','4ab21ce7da0cbf1246d6938ec58f653d84423e9f0c8a14a188d51bae46a1abb4','0105','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing close grip military press','a7ebe32c96dc6f47a6432b1b0938ba68bc7dd065e7356500968ac10db67d19e6','1456','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing front raise over head','004f7ad65117af949296230f1ae2c791fd22ca8796a624df16814935d38fca43','0107','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing twist','84ed2bbb2bb37c2dbc85b30a399e07bc3a733ff3de089cf97b399bc67e0f1bbc','0112','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing wide military press','e8f609d566b7932d76c42e5a252a696f6a44d16f3c8dd01925286c15a4fc7ec2','1457','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell thruster','d565975df81f1156e3415aa2d9477d784867c95adb4f3de3fe542a55b4ea3a0c','3305','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell upright row v. 3','621b7e4f18d65456f6e8066ec82a670e9b5eca7bb2201a0427ad73b0125bdc0b','0121','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell wide bench press','31cc390a0fd2564bc2829ed72946d50771bd5d9b7dfa30e2bf88c2db44a685b1','0025','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell wide reverse grip bench press horizontal','d6f80c041d102eda8a5bff6d9bcb786c5b25192f5253925930b8423f35d094e8','3QgteDK','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell wide-grip upright row','e93622b9f908467bd1cc173df2dad90715ddf0d79a6117c219069b47072766a1','0123','external-barbell',NULL,'approved','sandbag','low'),
  ('cambered bar lying row','293ec3f0aea8573ddd99af3db9026375fddd713787ac9a6620b9aefaa43a5547','0248','external-barbell',NULL,'approved','sandbag','low'),
  ('ez bar reverse grip bent over row','14cc5fd1dc1789e55f803f10755936595cc1236e1ac3af101835bfd5ecd63f49','1344','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell anti gravity press','ad325e284325d6f9f86b3357ca48f03e2168c60ee8f035821dad3347fa9fb555','0445','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('floor fly (with barbell)','fb4907846d5d0416134c828aa227d7d839be4ab8dd81c04266fff801308cf424','0458','external-barbell',NULL,'approved','sandbag','low'),
  ('landmine 180','1883254393a51d015ef3dedaa4edec4af0950682f64af994f5785a794d558410','0562','external-barbell',NULL,'approved','sandbag','low'),
  ('landmine lateral raise','dda8f259dd7f2486043eee72f3cead039190997cc92c2cb967c3bc0cc0429063','3237','external-barbell',NULL,'approved','sandbag','low'),
  ('lever bent over row','d11efc43af53a3d6c9dfc25c7d3b19cee133d0d4f063f7d9ced56c12a740680f','0574','external-barbell',NULL,'approved','sandbag','low'),
  ('lever one arm bent over row','7569ea192032080ae3dd94e68d9e432b87f181e9a33fa412ee70e95aefb66af1','0589','external-barbell',NULL,'approved','sandbag','low'),
  ('power clean','3164a7f0cd388de5537e229062de803aaa5084532e0908435868f878ca15b8bf','0648','external-barbell',NULL,'approved','sandbag','high'),
  ('snatch pull','72bfc7568ea54ed325816580dfb60fd3dd25b97d70294690905bc9cc10079a70','0776','external-barbell',NULL,'approved','sandbag','high'),
  ('squat jerk','b38c68635d16d1a782d65883078549f8c90959e8e07b417b7aba787dd9442f10','0786','external-barbell',NULL,'approved','sandbag','low'),
  ('standing behind neck press','e0e8f3f70c20b3f4f46a11f10e700d046aef3be65cd8de96cfcf8130a528666e','0788','external-barbell',NULL,'approved','sandbag','high')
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
  ('barbell pullover','925dc64cbb753726b7c7c4e2a7c1af0e0d9c74c117a412637f8a8848244efe02',NULL,16,'flat-bench,hand-towel')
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
  ('barbell seated overhead press','barbell seated bradford rocky press','Beide Varianten drücken im Sitzen etwas weiter als schulterbreit von den Schultern über Kopf. Ein Wechsel hinter den Kopf fehlt in der als Bradford bezeichneten Fassung.'),
  ('barbell wide-grip upright row','barbell upright row v. 3','Beide Anleitungen beschreiben den aufrechten Zug im schulterbreit überschreitenden Obergriff ohne weitere Variation.'),
  ('barbell pullover','barbell pullover to press','Die Ausführung zeigt den langarmigen Überzug von der Flachbank zurück über die Brust. Eine selbständige Druckphase fehlt.')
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
  ('twistseat','0094','barbell seated twist','892ee4d2727ea60d9058f868e21587b453a30979abcec184583e28e51ec585b7',6,'warmup','mobility','mobility','mobility,coordination','rotate','obliques,core,upper-back','alternating','transverse',1,'box,soft-play-ball','low','low','low'),
  ('bend','0096','barbell side bent v. 2','490daf7eec769b421bd3c30f30bb9198f6216365cc290ca2308132a81d264603',6,'warmup','mobility','mobility','mobility,coordination','mobility,brace','obliques,core','alternating','frontal',1,'hand-towel','low','low','low'),
  ('leg','2799','barbell sitted alternate leg raise','139de6377cce077935d81ee0f112f62770e99c7e61f96a7b029f6e432a285e6e',6,'warmup','skill','balance-agility','coordination,strength_endurance','brace','hip-flexors,quadriceps,core','alternating','sagittal',1,'box,hand-towel','low','low','low'),
  ('legbrace','ntjtCfu','barbell sitted alternate leg raise (female) with intermediate','8924a6da2f198e41729933923fbe1a89afbd2357ea7ec9b74dfff6afdc60e744',9,'warmup','skill','balance-agility','coordination,strength_endurance','brace','hip-flexors,quadriceps,core','alternating','sagittal',1,'box','low','low','low'),
  ('turn','0112','barbell standing twist','84ed2bbb2bb37c2dbc85b30a399e07bc3a733ff3de089cf97b399bc67e0f1bbc',9,'warmup','mobility','mobility','mobility,coordination','rotate,balance','obliques,hips,core','alternating','transverse',1,'hand-towel','low','low','low'),
  ('raise','0041','barbell front raise','b58e7cd8dd344fb662e7e1c0b1b448196574f3e936c9ab91b96c665ebdf0c550',9,'warmup','skill','balance-agility','coordination,strength_endurance','pull,brace','shoulders,upper-back,core','bilateral','sagittal',1,'soft-play-ball','low','low','low'),
  ('arc','0040','barbell front raise and pullover','b1a3f6f7f3e4880907bd4f70942f0792fc608f8bdb67de0d74b4e70dfa688ac6',12,'main','skill','balance-agility','balance,coordination','mobility,brace','shoulders,lats,upper-back,core','bilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('tall','0107','barbell standing front raise over head','004f7ad65117af949296230f1ae2c791fd22ca8796a624df16814935d38fca43',12,'main','skill','balance-agility','balance,coordination','mobility,brace','shoulders,upper-back,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('swing','0562','landmine 180','1883254393a51d015ef3dedaa4edec4af0950682f64af994f5785a794d558410',12,'main','skill','balance-agility','balance,coordination','rotate,brace','obliques,core,hips,shoulders','alternating','multiplanar',1,'soft-play-ball','low','medium','low'),
  ('diagonal','3237','landmine lateral raise','dda8f259dd7f2486043eee72f3cead039190997cc92c2cb967c3bc0cc0429063',12,'main','skill','balance-agility','balance,coordination','pull,brace','shoulders,upper-back,core','unilateral','multiplanar',1,'soft-play-ball','low','medium','low'),
  ('curl','0071','barbell press sit-up','847929bc39fe341eb5513a61c450adc541b66e69e478e87813472bfeabfa2f72',12,'main','strength','core','strength_endurance,strength','brace','abs,core,hip-flexors','bilateral','sagittal',1,'mat,soft-play-ball','low','medium','low'),
  ('open','0075','barbell rear delt raise','73dfb8abfde9a5b27a5454c1bb8adf4c6356518abf157321bd10dce11eb20c3d',14,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,core','bilateral','transverse',1,'hand-towel','low','medium','low'),
  ('fly','0458','floor fly (with barbell)','fb4907846d5d0416134c828aa227d7d839be4ab8dd81c04266fff801308cf424',14,'main','strength','strength','strength','push,brace','chest,shoulders,core','bilateral','transverse',1,'mat','low','medium','low'),
  ('backseat','0086','barbell seated behind head military press','6898d4bc87d7718642a0017f9f007e3fc51180b0d741d2b7edc6e9692b8c727b',14,'main','skill','balance-agility','balance,coordination','push,brace','shoulders,triceps,upper-back','bilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('ski','0100','barbell skier','89faa21dd9e4daf4ff2ee7d6a578d829f196483311ba9482815ecb0a96b264ec',14,'main','skill','balance-agility','balance,coordination','hinge,jump,land','glutes,quadriceps,calves,shoulders','bilateral','sagittal',1,'soft-play-ball','moderate','medium','low'),
  ('thruster','3305','barbell thruster','d565975df81f1156e3415aa2d9477d784867c95adb4f3de3fe542a55b4ea3a0c',14,'main','strength','strength','strength','squat,push','quadriceps,glutes,shoulders,triceps,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('one','0064','barbell one arm bent over row','4136c1779415d526b5f3063b59df94bf0ba84383608d3f17c0b0a804a8d1e973',16,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('palm','0065','barbell one arm floor press','e43d1eef38ce7d00ae9f73c7c682751d5e05b11c578546e08c2fd4d08f481771',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'mat,soft-play-ball','low','medium','low'),
  ('row','0574','lever bent over row','d11efc43af53a3d6c9dfc25c7d3b19cee133d0d4f063f7d9ced56c12a740680f',16,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('tight','0589','lever one arm bent over row','7569ea192032080ae3dd94e68d9e432b87f181e9a33fa412ee70e95aefb66af1',16,'main','strength','strength','strength','pull,hinge','lats,upper-back,biceps,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('rear','0076','barbell rear delt row','04bdc5f7e971c56689b688937ddeb94cef460fba8946f624431951efe8cb8745',16,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,biceps,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('shrug','0095','barbell shrug','7c7a767cf3cccc75a6c0520a46ba8267ab614f77dfc947a5e6cec83b99d47907',16,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('upright','0123','barbell wide-grip upright row','e93622b9f908467bd1cc173df2dad90715ddf0d79a6117c219069b47072766a1',16,'main','strength','strength','strength','pull','shoulders,traps,upper-back,biceps','bilateral','frontal',1,'external-barbell','low','medium','low'),
  ('ezrow','1344','ez bar reverse grip bent over row','14cc5fd1dc1789e55f803f10755936595cc1236e1ac3af101835bfd5ecd63f49',16,'main','strength','strength','strength','pull,hinge','lats,biceps,upper-back,core','bilateral','sagittal',1,'external-ez-barbell','low','medium','low'),
  ('seat','0091','barbell seated overhead press','df0247349b676308510881a4c46cf89bf9c03eed55b6ecf013a89b239155ee1a',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'box,external-barbell','low','medium','low'),
  ('press','0105','barbell standing bradford press','4ab21ce7da0cbf1246d6938ec58f653d84423e9f0c8a14a188d51bae46a1abb4',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('close','1456','barbell standing close grip military press','a7ebe32c96dc6f47a6432b1b0938ba68bc7dd065e7356500968ac10db67d19e6',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('wide','1457','barbell standing wide military press','e8f609d566b7932d76c42e5a252a696f6a44d16f3c8dd01925286c15a4fc7ec2',16,'main','strength','strength','strength','push,brace','shoulders,triceps,upper-back,core','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('ezpress','0445','ez barbell anti gravity press','ad325e284325d6f9f86b3357ca48f03e2168c60ee8f035821dad3347fa9fb555',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-ez-barbell','low','medium','low'),
  ('roll','0084','barbell rollerout','fb249393bfaf097a555e73f40091ffbe262d12c818abb881428ac11c56550289',16,'main','strength','core','strength_endurance,strength','brace,pull','abs,core,shoulders,lats','bilateral','sagittal',1,'mat,external-stability-ball,wall','low','medium','low'),
  ('highroll','0083','barbell rollerout from bench','50c80ebe549e140b27a029b8e5784a87529d4b544368febee3ee91d6ee03c382',16,'main','strength','core','strength_endurance,strength','brace,pull','abs,core,shoulders,lats','bilateral','sagittal',1,'mat,flat-bench,hand-towel','low','medium','low'),
  ('standroll','0103','barbell standing ab rollerout','0bd89b6b157a807134a685c24f412b236d35e6e347a7400eb1d15460b5fef82e',18,'main','strength','core','strength_endurance,strength','brace,pull','abs,core,shoulders,lats','bilateral','sagittal',1,'external-stability-ball,wall','low','high','low'),
  ('pendlay','3017','barbell pendlay row','8eeab3e35696a16c1de0a71cbfac692fe8695e0e2f5a5f7b47e08a109830e71c',18,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core','bilateral','sagittal',1,'external-barbell','low','high','low'),
  ('pin','1751','barbell pin presses','3ddb770ff81d8c5aecacce6fdcb7ca10e72bc8ea1b1b88325858f8ddf0649ee8',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'mat,external-barbell','low','high','low'),
  ('rack','0074','barbell rack pull','4ce201b201925a27731019c262830b126767a5bbbffa75ddcbe6d1d3f3560d42',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core,upper-back,forearms-grip','bilateral','sagittal',1,'sandbag,box','low','high','low'),
  ('bench','0025','barbell wide bench press','31cc390a0fd2564bc2829ed72946d50771bd5d9b7dfa30e2bf88c2db44a685b1',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'flat-bench,external-barbell','low','high','low'),
  ('reverse','3QgteDK','barbell wide reverse grip bench press horizontal','d6f80c041d102eda8a5bff6d9bcb786c5b25192f5253925930b8423f35d094e8',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'flat-bench,hand-towel','low','high','low'),
  ('prone','0248','cambered bar lying row','293ec3f0aea8573ddd99af3db9026375fddd713787ac9a6620b9aefaa43a5547',18,'main','strength','strength','strength','pull','upper-back,lats,biceps,rear-delts','bilateral','sagittal',1,'flat-bench,external-barbell','low','high','low'),
  ('back','0788','standing behind neck press','e0e8f3f70c20b3f4f46a11f10e700d046aef3be65cd8de96cfcf8130a528666e',18,'main','skill','balance-agility','balance,coordination','push,brace','shoulders,triceps,upper-back,core','bilateral','sagittal',1,'hand-towel','low','high','high'),
  ('cleanpress','0028','barbell clean and press','19af019aeb225d704be9fadaf951041653cf3715eddf9ccc8fe11615a2b61ab9',18,'main','strength','strength','strength','hinge,catch,push','glutes,quadriceps,hamstrings,shoulders,triceps,core','bilateral','sagittal',1,'external-barbell','moderate','high','high'),
  ('snatchone','0067','barbell one arm snatch','05d39d4b228860de9733529684da5086851420c3abcef19eb8daf89dfc5d37a9',18,'main','skill','balance-agility','balance,coordination','hinge,pull,catch','glutes,quadriceps,shoulders,core','unilateral','sagittal',1,'soft-play-ball','moderate','high','low'),
  ('clean','0648','power clean','3164a7f0cd388de5537e229062de803aaa5084532e0908435868f878ca15b8bf',18,'main','strength','strength','strength','hinge,pull,catch','glutes,hamstrings,quadriceps,traps,core','bilateral','sagittal',1,'external-barbell','moderate','high','high'),
  ('snatch','0776','snatch pull','72bfc7568ea54ed325816580dfb60fd3dd25b97d70294690905bc9cc10079a70',18,'main','strength','strength','strength','hinge,pull,catch,squat','quadriceps,glutes,hamstrings,shoulders,core','bilateral','sagittal',1,'external-barbell','moderate','high','high'),
  ('jerk','0786','squat jerk','b38c68635d16d1a782d65883078549f8c90959e8e07b417b7aba787dd9442f10',18,'main','strength','strength','strength','squat,push,catch','quadriceps,glutes,shoulders,triceps,core','unilateral','sagittal',1,'hand-towel','moderate','high','low')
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
  ('twistseat','de','Softball im Sitz zur Seite führen','Den Brustkorb im stabilen Sitz drehen','Auf einem festen niedrigen Kasten sitzen, beide Füße aufstellen und einen Softball vor der Brust halten.','Mit dem Brustkorb und dem Ball ein kleines Stück zur Seite drehen. Die Knie bleiben vorn.','Zur Mitte zurückkommen und die andere Seite ausprobieren.','Beide Sitzbeinhöcker bleiben auf dem Kasten','Unter Aufsicht klein drehen und bei Ziehen im Rücken aufhören','Den Ball am Bauch halten','Die Rückkehr verlangsamen'),
  ('twistseat','en','Seated soft ball turn','Rotate the chest from a stable seat','Sit on a solid low box with both feet planted and hold a soft ball at the chest.','Turn the chest and ball a little to one side. Keep the knees facing forward.','Return to the middle and try the other side.','Keep both sitting bones on the box','Use small turns under supervision and stop for back discomfort','Hold the ball at the belly','Slow the return'),
  ('bend','de','Handtuch im Stand seitlich zum Knie führen','Den Rumpf im Stand sanft seitwärts neigen','Mit den Füßen hüftbreit stehen und ein Handtuch mit beiden Händen vor den Oberschenkeln halten.','Den Oberkörper ein wenig zur Seite neigen, sodass ein Tuchende Richtung Knie sinkt.','Aufrichten und mit der anderen Seite wiederholen.','Die Brust zeigt nach vorn','Unter Aufsicht im kleinen Bereich bleiben und bei Wackeln stoppen','Das Tuch nur leicht kippen','Langsamer zur Mitte zurückkommen'),
  ('bend','en','Standing towel side bend','Gently bend the trunk sideways while standing','Stand hip-width apart holding a towel in both hands in front of the thighs.','Lean the upper body a little sideways so one end of the towel moves towards the knee.','Stand tall again and repeat to the other side.','Face the chest forward','Use a small range under supervision and stop if unsteady','Tip the towel only slightly','Return to the centre more slowly'),
  ('leg','de','Knie im Sitz zum Handtuch heben','Die Beine im Wechsel heben und aufrecht sitzen bleiben','Auf einem niedrigen festen Kasten sitzen und beide Füße aufstellen. Mit beiden Händen ein Handtuch locker knapp über den Oberschenkeln halten.','Ein Knie leicht zum Tuch heben. Der andere Fuß bleibt am Boden.','Den Fuß leise absetzen und das andere Knie anheben.','Den Rücken lang lassen','Unter Aufsicht mit sicherem Fußkontakt üben und bei Rücklage stoppen','Nur die Ferse anheben','Den Fuß langsamer absetzen'),
  ('leg','en','Seated alternating knee lift to a towel','Lift the legs in turn while sitting tall','Sit on a low solid box and plant both feet. Hold a towel loosely just above the thighs with both hands.','Lift one knee gently towards the towel. Keep the other foot down.','Set the foot down quietly and raise the other knee.','Keep the back long','Practise under supervision with secure foot contact and stop if leaning back','Lift just the heel','Lower the foot more slowly'),
  ('legbrace','de','Beine im abgestützten Sitz einzeln strecken','Ein Bein nach vorn führen und die Sitzposition halten','Auf einem festen Kasten aufrecht sitzen, mit beiden Händen neben den Hüften abstützen und die Füße aufstellen.','Ein Knie langsam strecken und das Bein ein kleines Stück nach vorn oben führen.','Den Fuß wieder abstellen und danach das andere Bein strecken.','Die Hände drücken leicht in den Sitz','Unter Aufsicht mit stabilem Kasten üben und bei Rundrücken stoppen','Das Knie nur wenig strecken','Das Bein kurz in der Luft halten'),
  ('legbrace','en','Supported alternating seated leg extension','Reach one leg forward while maintaining the seated position','Sit tall on a solid box with hands supporting beside the hips and feet planted.','Straighten one knee slowly and lift that leg a small way forward.','Plant the foot again before extending the other leg.','Press the hands lightly into the seat','Use a stable box under supervision and stop if the back rounds','Straighten the knee only a little','Pause briefly with the leg raised'),
  ('turn','de','Drehung mit Handtuch und Fußwechsel','Füße und Becken bei der Drehung mitnehmen','Hüftbreit stehen und ein Handtuch mit beiden Händen waagerecht vor der Brust halten.','Den Körper zur Seite drehen und die gegenüberliegende Ferse anheben. Auf dem Ballen mitdrehen, damit das Knie der Fußrichtung folgt.','Zur Mitte zurückkehren, beide Fersen absetzen und die Seite wechseln.','Schultern und Becken drehen gemeinsam','Auf ebener Fläche unter Aufsicht üben und bei feststehendem Fuß die Drehung stoppen','Die Drehung verkleinern','In der Mitte kurz ausbalancieren'),
  ('turn','en','Standing towel turn with a foot pivot','Turn the feet and hips with the trunk','Stand hip-width apart with a towel held horizontally in both hands at chest level.','Turn to one side and lift the opposite heel. Pivot on the ball of the foot so the knee follows the foot.','Return to centre, lower both heels and change sides.','Turn the shoulders and pelvis together','Use level ground under supervision and stop the turn if the foot sticks','Make the turn smaller','Balance briefly in the centre'),
  ('raise','de','Softball vor dem Körper bis Schulterhöhe heben','Die Arme zusammen bis zur Waagerechten führen','Aufrecht stehen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.','Den Ball mit langen Armen nach vorn bis höchstens auf Schulterhöhe heben.','Den Ball gleichmäßig zurück vor die Beine senken.','Die Ellenbogen bleiben weich','Unter Aufsicht ohne Schwung üben und bei Schulterdruck stoppen','Nur bis zum Bauch anheben','Den Ball oben kurz ruhig halten'),
  ('raise','en','Soft ball front raise to shoulder level','Guide both arms forwards to horizontal','Stand tall holding a small soft ball in both hands in front of the thighs.','Raise the ball forward on long arms to no higher than shoulder level.','Lower evenly to the front of the legs.','Keep the elbows soft','Practise under supervision without swinging and stop for shoulder pressure','Lift only to the belly','Steady the ball briefly at the top'),
  ('arc','de','Frontheben und Überzug im Stand mit Handtuch','Den vorderen und oberen Bewegungsbogen kontrolliert verbinden','Im aufrechten Stand ein Handtuch vor den Oberschenkeln mit beiden Händen schulterbreit halten.','Das Tuch bis auf Schulterhöhe heben und dort kurz anhalten.','Das Tuch in einem zweiten Bogen bequem über den Kopf führen und auf gleichem Weg nach vorn absenken.','Die Rippen bleiben über dem Becken','Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren','Den zweiten Bogen weglassen','Beim Zurückführen auf Schulterhöhe pausieren'),
  ('arc','en','Standing two-stage towel front raise and pullover','Link the front and upper arc under control','Stand tall and hold a towel shoulder-width apart in both hands in front of the thighs.','Lift to shoulder height and pause there briefly.','Sweep the towel comfortably overhead in a second arc and return along the same path in front.','Keep the ribs over the pelvis','Require direct supervision and free arm elevation first and turn back before the back arches','Omit the upper arc','Pause at shoulder height on the return'),
  ('tall','de','Frontheben mit Softball bis über Schulterhöhe','Den Armweg knapp oberhalb der Waagerechten kontrollieren','Aufrecht stehen und einen Softball mit beiden Händen vor den Oberschenkeln halten.','Den Ball ohne Schwung nach vorn und ein kleines Stück über die Schulterhöhe führen.','Mit weichen Ellenbogen langsam zurück vor die Beine senken.','Die Schultern bleiben tief','Erst nach sicherem Heben bis zur Waagerechten unter direkter Aufsicht üben und bei Rücklage stoppen','Auf Schulterhöhe umkehren','Den Abstieg verlangsamen'),
  ('tall','en','Soft ball front raise just above shoulder level','Control the reach just past horizontal','Stand tall and hold a soft ball with both hands in front of the thighs.','Lift the ball forward without swinging to a little above shoulder level.','Lower slowly to the thighs with soft elbows.','Keep the shoulders low','Require direct supervision and a steady horizontal reach first and stop if leaning back','Turn back at shoulder height','Slow the descent'),
  ('swing','de','Softball im Bogen von Hüfte zu Hüfte führen','Bei einem tiefen Seitenwechsel die Füße mitdrehen','Etwas breiter als hüftbreit stehen und einen Softball an der Brust halten.','Die Knie leicht beugen und den Ball zur rechten Hüfte führen. Den linken Fuß auf dem Ballen mitdrehen.','Über die Brust zur linken Hüfte wechseln und dabei den rechten Fuß mitdrehen. In der Mitte anhalten.','Den Ball körpernah halten','Erst nach sicherer Drehung unter direkter Aufsicht üben und bei festem Fuß stoppen','Nur bis zur Körpermitte zurückkehren','An jeder Hüfte kurz bremsen'),
  ('swing','en','Hip-to-hip soft ball arc','Pivot the feet during a low change of direction','Stand slightly wider than hip width and hold a soft ball at the chest.','Soften the knees and guide the ball towards the right hip. Pivot on the ball of the left foot.','Move via the chest to the left hip while pivoting the right foot. Stop in the centre.','Keep the ball close','Require direct supervision and a steady turn first and stop if the foot sticks','Return to the centre only','Briefly brake the movement at each hip'),
  ('diagonal','de','Softball einarmig schräg nach außen führen','Eine Schulter im diagonalen Bogen führen','Stabil stehen und einen kleinen Softball in einer Hand vor der Brust halten. Der Ellenbogen ist gebeugt.','Den Ball schräg nach vorn außen führen und den Arm bis höchstens auf Schulterhöhe strecken.','Den Ball wieder vor die Brust holen und die Hand wechseln.','Das Becken bleibt nach vorn ausgerichtet','Unter direkter Aufsicht erst nach freier Armbewegung üben und bei Rumpfdrehung stoppen','Den Arm nur etwas öffnen','Den Rückweg verlangsamen'),
  ('diagonal','en','Single-arm diagonal soft ball reach','Guide one shoulder through a diagonal arc','Stand firmly and hold a small soft ball in one hand in front of the chest with the elbow bent.','Guide the ball diagonally forward and out, extending the arm no higher than shoulder level.','Return the ball to the chest and switch hands.','Keep the pelvis facing forward','Require direct supervision and free arm movement first and stop if the trunk turns','Open the arm only a little','Slow the return'),
  ('curl','de','Kleines Aufrollen mit Softball an der Brust','Den oberen Rumpf aus der Rückenlage anheben','In Rückenlage auf der Matte beide Füße aufstellen und einen Softball mit beiden Händen locker an der Brust halten.','Ausatmen und Kopf und Schulterblätter ein kleines Stück von der Matte heben.','Langsam abrollen und den Hinterkopf ablegen.','Den Blick schräg nach oben richten','Erst nach sicherem Aufrollen ohne Ball unter direkter Aufsicht üben und bei Nackenzug stoppen','Nur die Schulterblätter entlasten','Oben kurz ruhig ausatmen'),
  ('curl','en','Small curl-up with a soft ball at the chest','Raise the upper trunk from a supine position','Lie face up on a mat with both feet planted and hold a soft ball lightly to the chest in both hands.','Breathe out and lift the head and shoulder blades a short way off the mat.','Roll back down slowly and rest the head.','Look diagonally upwards','Require direct supervision and a steady unloaded curl-up first and stop for neck strain','Just take weight off the shoulder blades','Pause at the top for a gentle exhale'),
  ('open','de','Vorgebeugtes T-Heben mit Handtuchspannung','Die hinteren Schultern beim Anheben und Auseinanderziehen ansteuern','Mit weichen Knien aus der Hüfte vorbeugen und ein Handtuch mit weitem Griff unter den Schultern halten.','Das Tuch sanft nach außen spannen und beide Arme schräg seitlich nach vorn bis höchstens auf Rumpfhöhe heben.','Die Arme langsam senken und erst dann die Spannung im Tuch lösen.','Der Nacken bleibt in Verlängerung des Rückens','Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen','Die Arme nur wenig anheben','Den Zug nach außen kurz halten'),
  ('open','en','Bent-over wide towel raise','Engage the rear shoulders while lifting and pulling outwards','Soften the knees, hinge forward and hold a towel with a wide grip below the shoulders.','Pull the towel gently apart and raise both arms diagonally out and forward no higher than the torso.','Lower the arms slowly before relaxing the towel tension.','Keep the neck in line with the back','Require direct supervision and a stable hinge first and stop if the back rounds','Raise the arms just a little','Pause briefly with outward tension'),
  ('fly','de','Brustöffnen am Boden ohne Zusatzlast','Die Arme im Liegen gleichmäßig öffnen und schließen','Auf der Matte in Rückenlage beide Füße aufstellen und die leeren Hände über der Brust zusammenführen.','Beide Arme mit leicht gebeugten Ellenbogen seitlich öffnen, bis die Oberarme die Matte sanft berühren.','Die Hände in weitem Bogen wieder über der Brust zusammenführen.','Der Rücken bleibt ruhig auf der Matte','Unter direkter Aufsicht erst nach freier Schulterbewegung üben und bei Schulterdruck umkehren','Die Ellenbogen stärker beugen','Die Arme langsamer öffnen'),
  ('fly','en','Unloaded floor chest fly','Open and close the arms evenly while lying down','Lie face up on a mat with both feet planted and bring empty hands together above the chest.','Open both arms sideways with soft elbows until the upper arms gently touch the mat.','Sweep the hands back together above the chest in a wide arc.','Keep the back still on the mat','Require direct supervision and free shoulder movement first and turn back for shoulder pressure','Bend the elbows further','Open more slowly'),
  ('backseat','de','Breites Handtuchdrücken im Sitz vor dem Kopf','Die Arme im weiten Griff ohne Nackenlast strecken','Auf einem festen Kasten aufrecht sitzen und ein Handtuch mit weitem Griff vor dem Schlüsselbein halten.','Das Tuch leicht spannen und vor dem Gesicht bequem nach oben drücken.','Auf demselben Weg vor dem Gesicht zum Schlüsselbein senken.','Das Tuch bleibt vor dem Kopf','Unter direkter Aufsicht erst nach freier Armhebung üben und bei Hohlkreuz stoppen','Nur bis auf Augenhöhe drücken','Das Tuch beim Senken leicht spannen'),
  ('backseat','en','Wide seated towel press in front of the head','Extend the arms with a wide grip and no neck loading','Sit tall on a solid box and take a wide grip on a towel in front of the collarbones.','Apply light tension and press the towel comfortably upwards in front of the face.','Lower along the same path in front of the face to the collarbones.','Keep the towel in front of the head','Require direct supervision and free arm elevation first and stop if the back arches','Press only to eye level','Maintain light tension while lowering'),
  ('ski','de','Kleiner Strecksprung mit Softballzug','Die Hüftstreckung mit einem kurzen Zug vor dem Körper verbinden','Auf griffiger freier Fläche mit weichen Knien die Hüfte leicht beugen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.','Die Hüfte strecken, den Ball nah zur Brust ziehen und mit beiden Füßen nur wenig abspringen.','Leise beidbeinig landen, anhalten und erst dann den Ball senken.','Die Knie folgen der Fußrichtung','Unter direkter Aufsicht erst nach stabiler Landung üben und bei unsicherem Stand stoppen','Nur auf die Ballen steigen','Nach der Landung länger stabilisieren'),
  ('ski','en','Small extension jump with a soft ball pull','Link hip extension with a short pull in front of the body','On a clear grippy surface soften the knees, hinge a little and hold a small soft ball with both hands in front of the thighs.','Extend the hips, draw the ball close to the chest and jump just clear with both feet.','Land quietly on both feet, steady yourself and only then lower the ball.','Track the knees over the feet','Require direct supervision and stable landing technique first and stop for unsteady footing','Rise onto the balls of the feet','Steady the landing for longer'),
  ('thruster','de','Kniebeuge mit anschließendem Softballdrücken','Das Aufstehen aus der Kniebeuge mit einer Druckbewegung verbinden','Im schulterbreiten Stand einen kleinen Softball mit beiden Händen an der Brust halten.','Die Knie in Fußrichtung beugen und die Hüfte kontrolliert absenken.','Über beide Füße aufrichten und den Ball fließend nach oben drücken. Den Ball erst im stabilen Stand zur Brust zurückholen.','Die Füße bleiben am Boden','Unter direkter Aufsicht erst nach sicherer Kniebeuge und Armhebung üben und bei Rücklage stoppen','Die Hände nur bis auf Augenhöhe führen','Beide Bewegungen ohne Zwischenpause verbinden'),
  ('thruster','en','Soft ball squat to overhead press','Link the rise from a squat to a pressing movement','Stand shoulder-width apart with a small soft ball held in both hands at the chest.','Track the knees over the feet and lower the hips under control.','Rise through both feet and smoothly press the ball overhead. Return the ball to the chest only once steady.','Keep both feet grounded','Require direct supervision and a steady squat and arm raise first and stop if leaning back','Raise only to eye level','Link the two actions without pausing'),
  ('one','de','Einarmiges Rudern im Obergriff ohne Stütze','Den oberen Rücken mit einem einseitigen Zug im Obergriff kräftigen','Mit weichen Knien aus der Hüfte vorbeugen. Eine leichte Kurzhantel mit dem Handrücken nach vorn unter einer Schulter halten und den freien Arm locker lassen.','Den Ellenbogen nach hinten führen und die Hantel im Obergriff an die unteren Rippen ziehen.','Die Hantel kontrolliert absenken und nach dem Aufrichten die Seite wechseln.','Den Obergriff halten und die Schultern waagerecht lassen','Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rumpfdrehung stoppen','Ohne Hantel rudern','Die Hantel an den Rippen kurz halten'),
  ('one','en','Unsupported single-arm overhand row','Strengthen the upper back with a one-sided overhand pull','Hinge forward with knees soft. Hold a light dumbbell below one shoulder with knuckles forward and let the free arm relax.','Draw the elbow back and pull the weight to the lower ribs with the knuckles facing forward.','Lower under control and stand before switching sides.','Maintain an overhand grip and level shoulders','Require direct supervision and a stable hinge first and stop if the trunk turns','Row without a weight','Pause at the ribs'),
  ('palm','de','Einarmiges Bodendrücken mit Softball im Untergriff','Die Hand beim Druck aus der Bodenauflage stabilisieren','In Rückenlage auf der Matte beide Füße aufstellen. Einen kleinen Softball in einer Hand neben der Schulter halten, Handfläche zum Gesicht und Oberarm auf der Matte.','Den Ball mit einer Hand gerade über die Schulter drücken und die Finger sicher um den Ball schließen.','Den Oberarm sanft auf die Matte senken und die Hand wechseln.','Das Handgelenk bleibt über dem Ellenbogen','Unter direkter Aufsicht erst nach sicherem Ballgriff üben und bei Ausweichen im Handgelenk stoppen','Die leere Hand heben','Die Rückkehr verlangsamen'),
  ('palm','en','Single-arm underhand soft ball floor press','Steady the hand during a press from floor support','Lie face up on a mat with feet planted. Hold a small foam ball beside one shoulder with the palm towards the face and upper arm on the mat.','Press the ball straight above the shoulder with one hand and wrap the fingers securely around it.','Lower the upper arm gently to the mat and change hands.','Keep the wrist over the elbow','Require direct supervision and a secure ball grip first and stop if the wrist bends','Raise the empty hand','Slow the return'),
  ('row','de','Vorgebeugtes Rudern mit Übungsstange zur unteren Brust','Die Schulterblätter beim beidarmigen Zug zusammenführen','Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten. Die Knie leicht beugen und den langen Rumpf aus der Hüfte vorbeugen.','Die Ellenbogen schräg nach hinten führen und die Stange bis zur unteren Brust ziehen.','Die Arme kontrolliert unter die Schultern strecken und erst nach dem Satz aufrichten.','Die Hüfte bleibt während des Zugs ruhig','Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rundrücken stoppen','Den Zug ohne Stange üben','An der unteren Brust kurz halten'),
  ('row','en','Bent-over practice bar row to the lower chest','Draw the shoulder blades together during a two-arm pull','Take a slightly wider than shoulder-width overhand grip on a light unplated practice bar. Soften the knees and hinge the long torso forward.','Drive both elbows diagonally back and draw the bar to the lower chest.','Extend the arms under control beneath the shoulders and stand only after the set.','Keep the hips still during the pull','Require direct supervision and a steady hinge first and stop if the back rounds','Rehearse without a bar','Pause at the lower chest'),
  ('tight','de','Enges Rudern mit Übungsstange zu den Rippen','Die Ellenbogen beim Zug am Rumpf vorbeiführen','Eine leichte Übungsstange ohne Scheiben schulterbreit von oben greifen. Aus der Hüfte vorbeugen und die Knie weich lassen.','Beide Ellenbogen dicht an den Seiten nach hinten führen und die Stange zum unteren Rippenbogen ziehen.','Die Stange ruhig unter die Schultern senken und nach dem Durchgang aufrichten.','Die Handgelenke bleiben gerade','Erst nach stabilem Hüftknick unter direkter Aufsicht üben und bei Schwung stoppen','Ohne Stange mit engen Ellenbogen ziehen','Die Abwärtsbewegung verlangsamen'),
  ('tight','en','Tucked-elbow practice bar row to the ribs','Guide the elbows close past the trunk during the pull','Hold a light unplated practice bar in a shoulder-width overhand grip. Hinge forward and soften the knees.','Pull both elbows close past the sides and draw the bar towards the lower ribs.','Lower smoothly beneath the shoulders and stand after the set.','Keep wrists straight','Require direct supervision and a stable hinge first and stop if swinging','Rehearse with empty hands and tucked elbows','Slow the descent'),
  ('rear','de','Breites Rudern zur Brust für die hintere Schulter','Die hinteren Schultern beim breiten Zug belasten','Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien vorbeugen.','Die Ellenbogen beim Zug zur Brust weiter nach außen führen und knapp unter der Schulterlinie halten.','Die Arme gleichmäßig strecken und die Stange wieder unter die Schultern bringen.','Die Schultern bleiben weg von den Ohren','Unter direkter Aufsicht erst nach sicherem Rudern üben und bei Schulterdruck abbrechen','Den Zug ohne Stange üben','Die Endposition kurz halten'),
  ('rear','en','Wide rear shoulder row to the chest','Load the rear shoulders during a wide pull','Hold a light unplated practice bar slightly wider than shoulder width with an overhand grip and hinge forward with soft knees.','Guide the elbows outwards as the bar approaches the chest and keep them just below the shoulder line.','Straighten both arms evenly and return the bar beneath the shoulders.','Keep the shoulders away from the ears','Require direct supervision and a steady row first and stop for shoulder pressure','Rehearse without a bar','Pause briefly at the end of the pull'),
  ('shrug','de','Schulterheben mit gerader Übungsstange','Die Schultern bei langen Armen anheben und senken','Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Obergriff vor den Oberschenkeln halten.','Beide Schultern gerade nach oben ziehen und den Kopf ruhig lassen.','Die Schultern langsam absenken und die Stange vor den Beinen ruhig halten.','Die Ellenbogen bleiben lang','Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackendruck stoppen','Ohne Stange üben','Oben kurz halten'),
  ('shrug','en','Straight practice bar shrug','Elevate and lower the shoulders with long arms','Stand tall holding a light unplated practice bar in front of the thighs with an overhand grip.','Lift both shoulders straight up while keeping the head still.','Lower the shoulders slowly and steady the bar in front of the legs.','Keep the elbows long','Require direct supervision and a secure hold first and stop for neck pressure','Practice without a bar','Pause briefly at the top'),
  ('upright','de','Kurzes aufrechtes Rudern im weiten Stangengriff','Die Schultern bei begrenzter Zughöhe kräftigen','Aufrecht stehen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen.','Die Ellenbogen seitlich nach außen führen und die Stange körpernah höchstens zu den unteren Rippen ziehen.','Die Stange gleichmäßig zurück vor die Beine senken.','Die Ellenbogen bleiben deutlich unter Schulterhöhe','Unter direkter Aufsicht erst nach freiem Zug ohne Last üben und bei Schulterdruck sofort abbrechen','Nur bis zum Bauchnabel ziehen','Die Abwärtsbewegung verlangsamen'),
  ('upright','en','Short upright row with a wide bar grip','Strengthen the shoulders with a limited pull height','Stand tall holding a light unplated practice bar from above just outside shoulder width.','Guide the elbows out sideways and pull the bar close to the body only to the lower ribs.','Return the bar evenly to the front of the legs.','Keep elbows well below shoulder height','Require direct supervision and a comfortable unloaded pull first and stop immediately for shoulder pressure','Pull only to the navel','Slow the descent'),
  ('ezrow','de','Vorgebeugtes Rudern mit SZ-Stange im Untergriff','Rücken und Arme bei festem Rumpf kräftigen','Die leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und mit weichen Knien aus der Hüfte vorbeugen.','Die Ellenbogen dicht am Körper nach hinten führen und die Stange zu den unteren Rippen ziehen.','Ruhig in den langen Arm zurückkehren und erst dann aufrichten.','Beide Hände greifen spiegelgleich','Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Zug im Ellenbogen stoppen','Weniger weit vorbeugen','Den Zug oben kurz halten'),
  ('ezrow','en','Underhand bent-over EZ bar row','Strengthen the back and arms with a steady trunk','Grasp the angled sections of a light unplated EZ practice bar from below and hinge with soft knees.','Draw the elbows back close to the sides and bring the bar to the lower ribs.','Return smoothly to long arms before standing up.','Match the grip on both sides','Require direct supervision and a stable hinge first and stop for elbow strain','Use a shallower hinge','Pause briefly at the top'),
  ('seat','de','Frontdrücken im Sitzen auf der Box','Die Stange aus einem ruhigen Sitz über Kopf führen','Auf einer kippsicheren Box mit festen Füßen sitzen und die leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Schultern übernehmen.','Die Stange am Gesicht vorbeiführen und über den Schultern ausbalancieren.','Vor dem Kopf langsam zurück zu den Schultern führen und der Aufsicht übergeben.','Die Füße drücken in den Boden','Nur mit direkter Übergabe und nach freier Armhebung üben und bei Rücklage abbrechen','Im Sitzen ohne Stange strecken','Oben kurz stabilisieren'),
  ('seat','en','Seated front press on a box','Press overhead from a steady seated position','Sit on a stable box with feet planted and accept a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.','Guide the bar past the face and balance it over the shoulders.','Lower in front of the head to shoulder height and hand it back to the coach.','Press both feet into the ground','Require a directly supervised handoff and free arm elevation first and stop for backward lean','Reach up seated without the bar','Stabilize briefly at the top'),
  ('press','de','Schulterdrücken im Stand mit schulterbreitem Griff','Beide Arme ohne Beinschwung über Kopf strecken','Im schulterbreiten Stand eine leichte Übungsstange ohne Scheiben schulterbreit im Obergriff vor den Schultern halten.','Den Bauch anspannen und die Stange dicht vor dem Gesicht nach oben führen.','Die Stange über der Körpermitte ausrichten und vor dem Gesicht kontrolliert absenken.','Die Knie bleiben ruhig','Erst nach sicherer Armhebung unter direkter Aufsicht üben und bei Ausweichen ins Hohlkreuz stoppen','Ohne Stange strecken','Das Absenken verlangsamen'),
  ('press','en','Standing shoulder-width strict press','Extend both arms overhead without leg drive','Stand with feet shoulder-width apart and hold a light unplated practice bar in a shoulder-width overhand grip in front of the shoulders.','Brace and guide the bar up close in front of the face.','Align the bar over midfoot and lower with control in front of the face.','Keep the knees still','Require direct supervision and a stable overhead reach first and stop if the back arches','Reach without the bar','Slow the descent'),
  ('close','de','Enges Schulterdrücken im Stand','Die Armstreckung mit nahen Ellenbogen kontrollieren','Eine leichte Übungsstange ohne Scheiben knapp innerhalb der Schulterbreite von oben greifen und vor den Schultern halten.','Die Ellenbogen körpernah nach vorne richten und die Stange am Gesicht vorbei nach oben drücken.','Mit ruhigen Beinen wieder vor den Schultern ankommen.','Die Handgelenke bleiben gerade','Nur unter direkter Aufsicht nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen','Den Griff schulterbreit öffnen','Auf halbem Rückweg kurz halten'),
  ('close','en','Close-grip standing shoulder press','Control elbow extension with elbows tucked','Hold a light unplated practice bar in front of the shoulders with an overhand grip just inside shoulder width.','Keep elbows close and pointing forward and press the bar up past the face.','Return to the front of the shoulders with quiet legs.','Keep wrists straight','Require direct supervision and a secure standard grip first and stop for wrist pressure','Widen to shoulder width','Pause halfway down'),
  ('wide','de','Schulterdrücken im Stand mit breitem Griff','Die Stange mit leicht geöffneten Armen ausrichten','Im festen Stand eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen und vor den Schultern halten.','Mit Ellenbogen leicht vor der Stange ohne Beinschwung über Kopf drücken.','Beide Seiten gleichmäßig vor das Gesicht und zurück zur Schulterlinie senken.','Die Unterarme bleiben unten annähernd senkrecht','Unter direkter Aufsicht erst nach freier Überkopfbewegung üben und bei Schulterdruck stoppen','Den Griff auf Schulterbreite verkleinern','Oben einen Atemzug halten'),
  ('wide','en','Wide-grip standing shoulder press','Balance the bar with arms slightly open','Stand steady and hold a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.','Keep elbows slightly ahead of the bar and press overhead without leg drive.','Lower both ends evenly in front of the face to the shoulder line.','Keep forearms nearly vertical at the bottom','Require direct supervision and free overhead motion first and stop for shoulder pressure','Narrow the grip to shoulder width','Hold for one breath at the top'),
  ('ezpress','de','Schulterdrücken mit SZ-Stange im Stand','Die schräge Griffposition beim Drücken halten','Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an zwei symmetrischen Schrägen von oben vor den Schultern fassen.','Die Stange mit festen Handgelenken vor dem Gesicht nach oben führen.','Beide Enden auf gleicher Höhe wieder zur Vorderseite der Schultern senken.','Die Rippen bleiben über dem Becken','Nur nach sicherem geradem Drücken unter direkter Aufsicht üben und bei Kippen der Stange abbrechen','Den Griff ohne Stange nachstellen','Die Rückkehr verlangsamen'),
  ('ezpress','en','Standing EZ bar shoulder press','Maintain the angled grip throughout the press','Stand tall and hold a light unplated EZ practice bar in front of the shoulders with an overhand grip on matching angles.','Guide the bar up in front of the face with steady wrists.','Keep both ends level and lower to the front of the shoulders.','Keep ribs over the pelvis','Require direct supervision and a stable straight-bar press first and stop if the bar tips','Rehearse the grip without the bar','Slow the return'),
  ('roll','de','Kurzes Ausrollen im Kniestand am Gymnastikball','Den Rumpf gegen Überstreckung stabilisieren','Auf einer rutschfesten Matte knien und beide Unterarme auf einen großen Gymnastikball knapp vor einer Wand legen.','Hüfte und Schultern gemeinsam wenige Zentimeter vorverlagern und den Ball sanft bis zur Wand rollen.','Mit Druck der Unterarme den Ball zurückholen und wieder hoch knien.','Die Hüfte bleibt zwischen Knien und Schultern in einer Linie','Nur nach stabilem Kniestütz unter direkter Aufsicht üben und bei Durchhängen abbrechen','Den Wandabstand verkürzen','Vor dem Wandkontakt kurz halten'),
  ('roll','en','Short kneeling stability ball rollout','Resist trunk extension','Kneel on a nonslip mat and rest both forearms on a large stability ball just short of a wall.','Move hips and shoulders forward together a few centimetres and gently roll the ball to the wall.','Press through the forearms to draw the ball back and return to tall kneeling.','Keep hips in line with knees and shoulders','Require direct supervision and a steady kneeling plank first and stop for sagging','Reduce the gap to the wall','Pause just before wall contact'),
  ('highroll','de','Unterarmgleiten auf der Bank im Kniestand','Den Rumpf bei erhöhter Armauflage stabilisieren','Am kurzen Ende einer standsicheren Flachbank auf einer Matte knien und beide Unterarme auf ein gefaltetes Handtuch auf der Bank legen.','Das Tuch längs der Bank ein kleines Stück vorschieben und den Körper ab den Knien mitnehmen.','Weit vor dem Bankende umkehren und das Tuch kontrolliert zurückziehen.','Beide Unterarme bleiben vollständig auf der Bank','Unter direkter Aufsicht zuerst die Gleitfläche testen und bei Rutschen der Bank oder Hohlkreuz stoppen','Weniger weit schieben','Kurz in der Vorlage halten'),
  ('highroll','en','Kneeling forearm slide on a bench','Stabilize the trunk with arms elevated','Kneel on a mat at the short end of a stable flat bench and rest both forearms on a folded towel on top.','Slide the towel a short way along the bench and lean the body forward from the knees.','Reverse well before the far edge and draw the towel back under control.','Keep both forearms fully supported on the bench','Test the sliding surface under direct supervision first and stop if the bench shifts or the back arches','Shorten the slide','Pause briefly in the lean'),
  ('standroll','de','Ballrollen an der Wand im Stand','Die Körperspannung bei steigender Armhöhe halten','Im festen Stand beide Unterarme auf Brusthöhe gegen einen großen Gymnastikball an der Wand legen.','Aus den Sprunggelenken wenig vorlehnen und den Ball mit den Unterarmen eine Handbreit nach oben rollen.','Mit gleichmäßigem Druck zurückrollen und aufrichten.','Die Fersen bleiben am Boden','Nur einzeln unter direkter Aufsicht nach sicherem Wandstütz üben und bei Kontaktverlust sofort aufrichten','Näher an die Wand treten','Den oberen Punkt kurz halten'),
  ('standroll','en','Standing ball rollout against a wall','Maintain body tension as the arms rise','Stand steady with both forearms pressing a large stability ball against a wall at chest height.','Lean slightly from the ankles and roll the ball a hand span up with the forearms.','Roll down with even pressure and return upright.','Keep heels down','Practice individually under direct supervision after a secure wall plank and stand upright immediately if contact is lost','Step closer to the wall','Pause briefly at the top'),
  ('pendlay','de','Vorgebeugtes Rudern mit Zugpause unten','Jeden Zug aus einer stabilen Vorlage neu beginnen','Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien weit aus der Hüfte vorbeugen.','Aus ruhigen langen Armen die Stange ohne Schwung zum Oberbauch ziehen.','Die Arme ganz senken und vor dem nächsten Zug die Spannung neu aufbauen.','Der Rücken bleibt lang und die Stange schwebt unten frei','Nur einzeln unter direkter Aufsicht nach sicherer Vorlage üben und bei Rundrücken stoppen','Den Oberkörper höher halten','Die Pause mit langen Armen verlängern'),
  ('pendlay','en','Bent-over row with a reset at the bottom','Restart each pull from a stable hinge','Hold a light unplated practice bar just outside shoulder width with an overhand grip and hinge deeply with soft knees.','From still long arms pull the bar to the upper abdomen without swinging.','Fully lower the arms and reset the brace before pulling again.','Keep the spine long and the bar clear of the ground','Practice individually under direct supervision after a secure hinge and stop if the back rounds','Use a higher torso position','Extend the pause with arms long'),
  ('pin','de','Bodendrücken mit Pause im breiteren Griff','Die Druckbewegung nach einer ruhigen Pause neu starten','Auf einer Matte in Rückenlage die Füße aufstellen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.','Mit körpernahen Ellenbogen senken und bei sanftem Kontakt der Oberarme mit der Matte kurz halten.','Über die Brust drücken und die Stange oben gesichert übergeben.','Die Unterarme bleiben senkrecht','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Trockenablauf üben und bei Kippen abbrechen','Ohne Stange am Boden üben','Die Pause leicht verlängern'),
  ('pin','en','Wider-grip paused floor press','Restart the press after a quiet pause','Lie face up on a mat with feet planted and accept a light unplated practice bar over the chest with an overhand grip just outside shoulder width.','Lower with elbows near the sides and pause when upper arms gently touch the mat.','Press above the chest and hand the bar back securely at the top.','Keep forearms vertical','Practice individually with direct spotting and handoff after an unloaded rehearsal and stop for any tilt','Rehearse on the floor without a bar','Lengthen the pause slightly'),
  ('rack','de','Erhöhtes Anheben des Sandsacks von der Box','Den Hüftstrecker beim Anheben aus Kniehöhe einsetzen','Einen leichten Sandsack auf einer standsicheren kniehohen Box platzieren und dicht davor aus Hüfte und Knien beugen.','Den Sack beidseitig sicher fassen und durch Strecken von Hüfte und Knien dicht am Körper aufstehen.','Hüfte zurückschieben und den Sack mittig kontrolliert auf die Box setzen.','Die Schultern bleiben über dem Sack bis zum Abheben','Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Griffverlust sofort absetzen','Nur den Griff und die Startposition üben','Kurz aufrecht halten'),
  ('rack','en','Elevated sandbag lift from a box','Use hip extension to lift from knee height','Place a light sandbag on a stable knee-high box and bend the hips and knees close to it.','Secure the bag on both sides and straighten hips and knees to stand with the bag close.','Send the hips back and place the bag gently on the centre of the box.','Keep shoulders over the bag until liftoff','Practice individually under direct supervision after a stable hinge and set down immediately if grip slips','Rehearse just the grip and start position','Hold briefly upright'),
  ('bench','de','Breites Bankdrücken mit Übungsstange','Die Brustmuskulatur beim kontrollierten Drücken kräftigen','Auf einer standsicheren Flachbank mit festen Füßen in Rückenlage eine leichte Übungsstange ohne Scheiben im breiten Obergriff über der Brust übernehmen.','Mit leicht geöffneten Ellenbogen bis knapp über die Brust senken und kurz anhalten.','Gleichmäßig nach oben drücken und die Stange gesichert zurückgeben.','Die Unterarme bleiben unten senkrecht','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Bodendrücken üben und bei Schulterdruck abbrechen','Auf dem Boden ohne Stange üben','Die Abwärtsbewegung verlangsamen'),
  ('bench','en','Wide-grip practice bar bench press','Strengthen the chest through a controlled press','Lie face up on a stable flat bench with feet planted and accept a light unplated practice bar over the chest in a wide overhand grip.','Lower to just above the chest with elbows slightly open and pause briefly.','Press up evenly and hand the bar back securely.','Keep forearms vertical at the bottom','Practice individually with direct spotting and handoff after a stable floor press and stop for shoulder pressure','Rehearse on the floor without a bar','Slow the descent'),
  ('reverse','de','Bankdrücken im breiten Untergriff mit Handtuch','Den Druckweg mit eng geführten Ellenbogen erlernen','Auf einer stabilen Flachbank in Rückenlage die Füße aufstellen und ein Handtuch etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust spannen.','Mit körpernahen Ellenbogen das Tuch langsam zur unteren Brust führen.','Das Tuch gleichmäßig wieder über die Brust schieben und gespannt halten.','Die Handgelenke bleiben gerade','Nur einzeln unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Handgelenkdruck stoppen','Die Bewegung ohne Tuch andeuten','Unten einen Atemzug halten'),
  ('reverse','en','Wide reverse-grip towel bench press','Learn the press path with tucked elbows','Lie face up on a stable flat bench with feet planted and stretch a towel above the chest just outside shoulder width with palms facing the face.','Keep elbows close to the sides and bring the towel slowly toward the lower chest.','Push the towel evenly back above the chest while keeping it taut.','Keep wrists straight','Practice individually under direct supervision after free forearm rotation and stop for wrist pressure','Trace the path without the towel','Pause for one breath at the bottom'),
  ('prone','de','Brustgestütztes Rudern auf der Flachbank','Den oberen Rücken bei aufliegendem Brustkorb kräftigen','Auf einer kippsicheren Flachbank in Bauchlage mit festen Füßen die leichte Übungsstange ohne Scheiben im Obergriff unter der Bank übernehmen.','Mit aufliegendem Brustkorb die Ellenbogen zurückziehen und vor der Bankunterseite stoppen.','Die Arme langsam wieder strecken und die Stange gesichert abgeben.','Der Nacken bleibt lang','Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Berührung von Bank oder Boden stoppen','Ohne Stange rudern','Die Zugposition kurz halten'),
  ('prone','en','Chest-supported flat bench row','Strengthen the upper back with chest support','Lie face down on a stable flat bench with feet braced and accept a light unplated practice bar under the bench in an overhand grip.','Keep the chest supported and draw elbows back stopping short of the underside of the bench.','Slowly extend the arms and hand the bar back securely.','Keep the neck long','Practice individually with a directly supervised handoff after checking bar clearance and stop for bench or floor contact','Row without the bar','Pause briefly in the pull'),
  ('back','de','Stehende Frontführung mit breitem Handtuch','Den Schulterweg vor dem Kopf kontrollieren','Aufrecht stehen und ein Handtuch mit weitem Obergriff vor den Schlüsselbeinen spannen.','Das Tuch in einem kleinen Bogen vor dem Gesicht bis knapp über die Stirn schieben.','Den Weg vor dem Kopf umkehren und das Tuch wieder vor der Brust spannen.','Das Tuch bleibt immer sichtbar','Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen','Auf Augenhöhe umkehren','Oben kurz stabilisieren'),
  ('back','en','Standing wide towel press in front','Control the shoulder path in front of the head','Stand tall and stretch a towel in a wide overhand grip in front of the collarbones.','Push the towel in a shallow arc in front of the face to just above the forehead.','Reverse in front of the head and tension the towel again at chest level.','Keep the towel in view throughout','Practice individually under direct supervision after a free arm raise and stop for neck pressure','Reverse at eye level','Steady briefly at the top'),
  ('cleanpress','de','Umsetzen aus dem Hang mit getrenntem Frontdrücken','Schulteraufnahme und anschließendes Drücken verbinden','Eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schultern am oberen Oberschenkel halten und die Hüfte leicht beugen.','Hüfte und Knie zügig strecken und die Stange körpernah mit vorgeführten Ellenbogen auf den Schultern aufnehmen.','Stabil aufstehen und erst nach einer Pause vor dem Gesicht über Kopf drücken und über die Schultern zurückführen.','Die Füße bleiben bei der Druckphase ruhig','Nur einzeln unter direkter Fachaufsicht nach sicherem Umsetzen und Drücken üben und bei instabiler Aufnahme abbrechen','Beide Bewegungen getrennt ohne Stange üben','Die Pause vor dem Drücken verlängern'),
  ('cleanpress','en','Hang clean with a separate strict press','Link the shoulder catch to a subsequent press','Hold a light unplated practice bar at the upper thighs with an overhand grip just outside the shoulders and hinge slightly.','Extend hips and knees briskly and keep the bar close as the elbows come forward to receive it on the shoulders.','Stand steady and pause before pressing overhead in front of the face and returning via the shoulders.','Keep the feet still during the press','Practice individually under direct specialist supervision after secure cleans and presses and stop for an unstable catch','Rehearse both movements separately without a bar','Extend the pause before pressing'),
  ('snatchone','de','Einarmige Reißbewegung mit Softball','Den einarmigen Weg in die Überkopfposition koordinieren','Im stabilen Stand einen kleinen leichten Softball mit einer Hand am Oberschenkel halten und Knie und Hüfte etwas beugen.','Die Beine strecken und den Ball körpernah hochführen und mit leicht gebeugten Knien am langen Arm über der Schulter stabilisieren.','Aufrichten und den Ball langsam über die Schulter zurückführen und die Seite wechseln.','Den Ball durchgehend festhalten','Nur einzeln unter direkter Fachaufsicht nach stabilem Überkopfhalt üben und bei seitlichem Ausweichen abbrechen','Den Weg ohne Ball nachzeichnen','Die Aufnahme kurz halten'),
  ('snatchone','en','Single-arm soft ball snatch drill','Coordinate a one-arm path into overhead support','Stand steady with a small light soft ball in one hand at the thigh and bend hips and knees slightly.','Straighten the legs and guide the ball close to the body then stabilize it above the shoulder with a long arm and softly bent knees.','Stand upright and lower the ball slowly via the shoulder before switching sides.','Hold the ball throughout','Practice individually under direct specialist supervision after a stable overhead hold and stop for sideways lean','Trace the path without the ball','Pause briefly in the catch'),
  ('clean','de','Umsetzen aus dem Hang in die Frontkniebeuge','Die Schulteraufnahme mit der Kniebeuge abstimmen','Eine leichte Übungsstange ohne Scheiben im Obergriff etwas weiter als schulterbreit am oberen Oberschenkel halten und die Hüfte leicht beugen.','Aus Hüfte und Knien zügig strecken und unter die körpernahe Stange gehen und sie mit hohen Ellenbogen vorn auf den Schultern in der Kniebeuge aufnehmen.','Aus der sicheren Tiefe aufstehen und die Stange kontrolliert zum Oberschenkel zurückbringen.','Die Knie zeigen in Richtung der Fußspitzen','Nur einzeln unter direkter Fachaufsicht nach sicherer Frontkniebeuge und hoher Aufnahme üben und bei sinkenden Ellenbogen abbrechen','Die Aufnahme in kleiner Kniebeuge üben','Die sichere Aufnahme kurz stabilisieren'),
  ('clean','en','Hang squat clean','Coordinate the shoulder catch with the squat','Hold a light unplated practice bar at the upper thighs in an overhand grip just outside shoulder width and hinge slightly.','Extend hips and knees briskly and move under the close bar to receive it on the front shoulders with elbows high in a squat.','Stand from a secure depth and guide the bar back to the thighs.','Track knees toward the toes','Practice individually under direct specialist supervision after a secure front squat and high catch and stop if elbows drop','Practice a shallow catch','Steady the secure catch briefly'),
  ('snatch','de','Reißen aus dem Hang mit Aufnahme in der Kniebeuge','Die Überkopfaufnahme in der Kniebeuge stabilisieren','Eine leichte Übungsstange ohne Scheiben im weiten Obergriff an der Hüftfalte halten und die Hüfte leicht beugen.','Hüfte und Knie zügig strecken und unter die körpernah geführte Stange in eine sichere Kniebeuge gehen und sie mit langen Armen über Kopf stabilisieren.','Mit der Stange über der Fußmitte aufstehen und sie nach Anleitung kontrolliert zurückführen.','Nur so tief gehen wie die Stange ruhig bleibt','Nur einzeln unter direkter Fachaufsicht nach sicherem Reißen und Überkopfkniebeugen üben und bei instabiler Aufnahme abbrechen','Die Aufnahme ohne Stange proben','Die stabile Kniebeuge kurz halten'),
  ('snatch','en','Hang snatch with a squat catch','Stabilize an overhead catch in a squat','Hold a light unplated practice bar in a wide overhand grip at the hip crease and hinge slightly.','Extend hips and knees briskly and move under the close bar into a secure squat with long arms holding the bar steady overhead.','Stand with the bar over midfoot and lower it under coaching guidance.','Descend only as far as the bar stays steady','Practice individually under direct specialist supervision after secure snatches and overhead squats and stop for an unstable catch','Rehearse the catch without a bar','Pause briefly in the stable squat'),
  ('jerk','de','Ausfallschritt beim Ausstoßen mit Handtuch','Die Schrittstellung und Rückkehr beim Ausstoßen koordinieren','Auf einer freien ebenen Fläche ein Handtuch etwas weiter als schulterbreit vor den Schultern spannen und die Knie kurz beugen.','Aus den Beinen strecken und in eine stabile Schrittstellung wechseln und das Tuch über Kopf halten.','Den vorderen Fuß etwas zurücknehmen und mit dem hinteren Fuß aufschließen und erst im Parallelstand das Tuch senken.','Das hintere Knie bleibt deutlich über dem Boden','Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand und Überkopfhalt üben und bei Gleichgewichtsverlust abbrechen','Nur die Schritte langsam üben','Die Schrittstellung kurz halten'),
  ('jerk','en','Towel split jerk footwork','Coordinate the split stance and recovery in a jerk','On clear level ground stretch a towel just outside shoulder width in front of the shoulders and dip the knees briefly.','Drive through the legs and move into a stable split stance holding the towel overhead.','Step the front foot partly back and bring the rear foot in then lower the towel only with feet parallel.','Keep the rear knee well clear of the ground','Practice individually under direct specialist supervision after a steady split stance and overhead hold and stop for loss of balance','Practice the steps slowly on their own','Pause briefly in the split')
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
  ('named/fir/twistseat-v1.png','d420c51a1e838afd305722374c08197ec25ce3429d1695efc5cae5aa06da9a25',2172,724,'barbell seated twist','0094','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c1eea2e0-6291-411b-aec7-f850d1c5afbf

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Softball im Sitz zur Seite führen
Summary: Den Brustkorb im stabilen Sitz drehen
Purpose: Den Brustkorb im stabilen Sitz drehen
Setup: Auf einem festen niedrigen Kasten sitzen, beide Füße aufstellen und einen Softball vor der Brust halten.
Starting position: Auf einem festen niedrigen Kasten sitzen, beide Füße aufstellen und einen Softball vor der Brust halten.
Ordered execution: 1. Auf einem festen niedrigen Kasten sitzen, beide Füße aufstellen und einen Softball vor der Brust halten.
2. Mit dem Brustkorb und dem Ball ein kleines Stück zur Seite drehen. Die Knie bleiben vorn.
3. Zur Mitte zurückkommen und die andere Seite ausprobieren.
Finish and reset: Zur Mitte zurückkommen und die andere Seite ausprobieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeinhöcker bleiben auf dem Kasten; Unter Aufsicht klein drehen und bei Ziehen im Rücken aufhören
Quality criteria: Beide Sitzbeinhöcker bleiben auf dem Kasten. Unter Aufsicht klein drehen und bei Ziehen im Rücken aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeinhöcker bleiben auf dem Kasten. Den Ball am Bauch halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht klein drehen und bei Ziehen im Rücken aufhören.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht klein drehen und bei Ziehen im Rücken aufhören.
Fallback: Den Ball am Bauch halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated soft ball turn
Summary: Rotate the chest from a stable seat
Purpose: Rotate the chest from a stable seat
Setup: Sit on a solid low box with both feet planted and hold a soft ball at the chest.
Starting position: Sit on a solid low box with both feet planted and hold a soft ball at the chest.
Ordered execution: 1. Sit on a solid low box with both feet planted and hold a soft ball at the chest.
2. Turn the chest and ball a little to one side. Keep the knees facing forward.
3. Return to the middle and try the other side.
Finish and reset: Return to the middle and try the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both sitting bones on the box; Use small turns under supervision and stop for back discomfort
Quality criteria: Keep both sitting bones on the box. Use small turns under supervision and stop for back discomfort.
Common mistakes and corrections: Control is lost. → Keep both sitting bones on the box. Hold the ball at the belly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use small turns under supervision and stop for back discomfort.
Prerequisites: Understand the stop signal. Use small turns under supervision and stop for back discomfort.
Fallback: Hold the ball at the belly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit tall on box both feet flat. One soft ball against chest, rotate chest and ball slightly to side with both knees still forward, return.'),
  ('named/fir/bend-v1.png','7018e942ad968e900667b8ac9f6e5daa9c01eb4165c287d14d1a1cbaced6f636',2172,724,'barbell side bent v. 2','0096','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0166089f-5c32-4028-9c6f-f24dc73fe4d9

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Handtuch im Stand seitlich zum Knie führen
Summary: Den Rumpf im Stand sanft seitwärts neigen
Purpose: Den Rumpf im Stand sanft seitwärts neigen
Setup: Mit den Füßen hüftbreit stehen und ein Handtuch mit beiden Händen vor den Oberschenkeln halten.
Starting position: Mit den Füßen hüftbreit stehen und ein Handtuch mit beiden Händen vor den Oberschenkeln halten.
Ordered execution: 1. Mit den Füßen hüftbreit stehen und ein Handtuch mit beiden Händen vor den Oberschenkeln halten.
2. Den Oberkörper ein wenig zur Seite neigen, sodass ein Tuchende Richtung Knie sinkt.
3. Aufrichten und mit der anderen Seite wiederholen.
Finish and reset: Aufrichten und mit der anderen Seite wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust zeigt nach vorn; Unter Aufsicht im kleinen Bereich bleiben und bei Wackeln stoppen
Quality criteria: Die Brust zeigt nach vorn. Unter Aufsicht im kleinen Bereich bleiben und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust zeigt nach vorn. Das Tuch nur leicht kippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht im kleinen Bereich bleiben und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht im kleinen Bereich bleiben und bei Wackeln stoppen.
Fallback: Das Tuch nur leicht kippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing towel side bend
Summary: Gently bend the trunk sideways while standing
Purpose: Gently bend the trunk sideways while standing
Setup: Stand hip-width apart holding a towel in both hands in front of the thighs.
Starting position: Stand hip-width apart holding a towel in both hands in front of the thighs.
Ordered execution: 1. Stand hip-width apart holding a towel in both hands in front of the thighs.
2. Lean the upper body a little sideways so one end of the towel moves towards the knee.
3. Stand tall again and repeat to the other side.
Finish and reset: Stand tall again and repeat to the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face the chest forward; Use a small range under supervision and stop if unsteady
Quality criteria: Face the chest forward. Use a small range under supervision and stop if unsteady.
Common mistakes and corrections: Control is lost. → Face the chest forward. Tip the towel only slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a small range under supervision and stop if unsteady.
Prerequisites: Understand the stop signal. Use a small range under supervision and stop if unsteady.
Fallback: Tip the towel only slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand with one small horizontal towel at thighs. Lean sideways to bring one end closer to knee, upright.'),
  ('named/fir/leg-v1.png','7bbea8c6e9f932843c22d31d99ba84fd7fa0cd390b8a47b0fad6ef1bcea678f2',2172,724,'barbell sitted alternate leg raise','2799','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7fdae022-8e1b-4a22-8fff-7ac1b61bd3c7

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Knie im Sitz zum Handtuch heben
Summary: Die Beine im Wechsel heben und aufrecht sitzen bleiben
Purpose: Die Beine im Wechsel heben und aufrecht sitzen bleiben
Setup: Auf einem niedrigen festen Kasten sitzen und beide Füße aufstellen. Mit beiden Händen ein Handtuch locker knapp über den Oberschenkeln halten.
Starting position: Auf einem niedrigen festen Kasten sitzen und beide Füße aufstellen. Mit beiden Händen ein Handtuch locker knapp über den Oberschenkeln halten.
Ordered execution: 1. Auf einem niedrigen festen Kasten sitzen und beide Füße aufstellen. Mit beiden Händen ein Handtuch locker knapp über den Oberschenkeln halten.
2. Ein Knie leicht zum Tuch heben. Der andere Fuß bleibt am Boden.
3. Den Fuß leise absetzen und das andere Knie anheben.
Finish and reset: Den Fuß leise absetzen und das andere Knie anheben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang lassen; Unter Aufsicht mit sicherem Fußkontakt üben und bei Rücklage stoppen
Quality criteria: Den Rücken lang lassen. Unter Aufsicht mit sicherem Fußkontakt üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang lassen. Nur die Ferse anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht mit sicherem Fußkontakt üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht mit sicherem Fußkontakt üben und bei Rücklage stoppen.
Fallback: Nur die Ferse anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated alternating knee lift to a towel
Summary: Lift the legs in turn while sitting tall
Purpose: Lift the legs in turn while sitting tall
Setup: Sit on a low solid box and plant both feet. Hold a towel loosely just above the thighs with both hands.
Starting position: Sit on a low solid box and plant both feet. Hold a towel loosely just above the thighs with both hands.
Ordered execution: 1. Sit on a low solid box and plant both feet. Hold a towel loosely just above the thighs with both hands.
2. Lift one knee gently towards the towel. Keep the other foot down.
3. Set the foot down quietly and raise the other knee.
Finish and reset: Set the foot down quietly and raise the other knee.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long; Practise under supervision with secure foot contact and stop if leaning back
Quality criteria: Keep the back long. Practise under supervision with secure foot contact and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the back long. Lift just the heel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under supervision with secure foot contact and stop if leaning back.
Prerequisites: Understand the stop signal. Practise under supervision with secure foot contact and stop if leaning back.
Fallback: Lift just the heel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on low box, holding towel just above thighs. Both feet grounded, one knee lifts to towel, then opposite knee lifts.'),
  ('named/fir/legbrace-v2.png','83b04656eb845fb852e221531708cb4dd917105af17cdbadd460628b9f95bdf0',2172,724,'barbell sitted alternate leg raise (female) with intermediate','ntjtCfu','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 65c7368e-74a0-4fa7-bda1-dac15411b3a2

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beine im abgestützten Sitz einzeln strecken
Summary: Ein Bein nach vorn führen und die Sitzposition halten
Purpose: Ein Bein nach vorn führen und die Sitzposition halten
Setup: Auf einem festen Kasten aufrecht sitzen, mit beiden Händen neben den Hüften abstützen und die Füße aufstellen.
Starting position: Auf einem festen Kasten aufrecht sitzen, mit beiden Händen neben den Hüften abstützen und die Füße aufstellen.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, mit beiden Händen neben den Hüften abstützen und die Füße aufstellen.
2. Ein Knie langsam strecken und das Bein ein kleines Stück nach vorn oben führen.
3. Den Fuß wieder abstellen und danach das andere Bein strecken.
Finish and reset: Den Fuß wieder abstellen und danach das andere Bein strecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände drücken leicht in den Sitz; Unter Aufsicht mit stabilem Kasten üben und bei Rundrücken stoppen
Quality criteria: Die Hände drücken leicht in den Sitz. Unter Aufsicht mit stabilem Kasten üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände drücken leicht in den Sitz. Das Knie nur wenig strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht mit stabilem Kasten üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht mit stabilem Kasten üben und bei Rundrücken stoppen.
Fallback: Das Knie nur wenig strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported alternating seated leg extension
Summary: Reach one leg forward while maintaining the seated position
Purpose: Reach one leg forward while maintaining the seated position
Setup: Sit tall on a solid box with hands supporting beside the hips and feet planted.
Starting position: Sit tall on a solid box with hands supporting beside the hips and feet planted.
Ordered execution: 1. Sit tall on a solid box with hands supporting beside the hips and feet planted.
2. Straighten one knee slowly and lift that leg a small way forward.
3. Plant the foot again before extending the other leg.
Finish and reset: Plant the foot again before extending the other leg.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press the hands lightly into the seat; Use a stable box under supervision and stop if the back rounds
Quality criteria: Press the hands lightly into the seat. Use a stable box under supervision and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Press the hands lightly into the seat. Straighten the knee only a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a stable box under supervision and stop if the back rounds.
Prerequisites: Understand the stop signal. Use a stable box under supervision and stop if the back rounds.
Fallback: Straighten the knee only a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box both hands brace beside hips, feet planted. Extend one knee then the other separately. Front view. Show BOTH feet planted in panel 1. In panel 2 extend left leg only, the other foot is grounded. In panel 3 plant both feet on the floor again, arrow down. Never repeat pose 2.'),
  ('named/fir/turn-v1.png','76213ff8cb3e9ae29c944bc62130f7cdab2a91c7e51984adb99d61ad46b50ad6',2148,732,'barbell standing twist','0112','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f9977a63-bddf-452c-978f-802ff9d098e2

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Rotieren / Rotate

German exercise reference
Name: Drehung mit Handtuch und Fußwechsel
Summary: Füße und Becken bei der Drehung mitnehmen
Purpose: Füße und Becken bei der Drehung mitnehmen
Setup: Hüftbreit stehen und ein Handtuch mit beiden Händen waagerecht vor der Brust halten.
Starting position: Hüftbreit stehen und ein Handtuch mit beiden Händen waagerecht vor der Brust halten.
Ordered execution: 1. Hüftbreit stehen und ein Handtuch mit beiden Händen waagerecht vor der Brust halten.
2. Den Körper zur Seite drehen und die gegenüberliegende Ferse anheben. Auf dem Ballen mitdrehen, damit das Knie der Fußrichtung folgt.
3. Zur Mitte zurückkehren, beide Fersen absetzen und die Seite wechseln.
Finish and reset: Zur Mitte zurückkehren, beide Fersen absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern und Becken drehen gemeinsam; Auf ebener Fläche unter Aufsicht üben und bei feststehendem Fuß die Drehung stoppen
Quality criteria: Schultern und Becken drehen gemeinsam. Auf ebener Fläche unter Aufsicht üben und bei feststehendem Fuß die Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern und Becken drehen gemeinsam. Die Drehung verkleinern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Auf ebener Fläche unter Aufsicht üben und bei feststehendem Fuß die Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Auf ebener Fläche unter Aufsicht üben und bei feststehendem Fuß die Drehung stoppen.
Fallback: Die Drehung verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing towel turn with a foot pivot
Summary: Turn the feet and hips with the trunk
Purpose: Turn the feet and hips with the trunk
Setup: Stand hip-width apart with a towel held horizontally in both hands at chest level.
Starting position: Stand hip-width apart with a towel held horizontally in both hands at chest level.
Ordered execution: 1. Stand hip-width apart with a towel held horizontally in both hands at chest level.
2. Turn to one side and lift the opposite heel. Pivot on the ball of the foot so the knee follows the foot.
3. Return to centre, lower both heels and change sides.
Finish and reset: Return to centre, lower both heels and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Turn the shoulders and pelvis together; Use level ground under supervision and stop the turn if the foot sticks
Quality criteria: Turn the shoulders and pelvis together. Use level ground under supervision and stop the turn if the foot sticks.
Common mistakes and corrections: Control is lost. → Turn the shoulders and pelvis together. Make the turn smaller.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use level ground under supervision and stop the turn if the foot sticks.
Prerequisites: Understand the stop signal. Use level ground under supervision and stop the turn if the foot sticks.
Fallback: Make the turn smaller
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with towel at chest. Turn body and hips with one heel raised to pivot, return to centre.'),
  ('named/fir/raise-v1.png','959afe92331c3dd3b2ca8fb0150776a51fd03375abc25ff36f3ad3bc38acc3ea',2172,724,'barbell front raise','0041','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c80a53e4-9f05-4f8f-8592-0744811e7cea

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Softball vor dem Körper bis Schulterhöhe heben
Summary: Die Arme zusammen bis zur Waagerechten führen
Purpose: Die Arme zusammen bis zur Waagerechten führen
Setup: Aufrecht stehen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
2. Den Ball mit langen Armen nach vorn bis höchstens auf Schulterhöhe heben.
3. Den Ball gleichmäßig zurück vor die Beine senken.
Finish and reset: Den Ball gleichmäßig zurück vor die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben weich; Unter Aufsicht ohne Schwung üben und bei Schulterdruck stoppen
Quality criteria: Die Ellenbogen bleiben weich. Unter Aufsicht ohne Schwung üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben weich. Nur bis zum Bauch anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht ohne Schwung üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht ohne Schwung üben und bei Schulterdruck stoppen.
Fallback: Nur bis zum Bauch anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft ball front raise to shoulder level
Summary: Guide both arms forwards to horizontal
Purpose: Guide both arms forwards to horizontal
Setup: Stand tall holding a small soft ball in both hands in front of the thighs.
Starting position: Stand tall holding a small soft ball in both hands in front of the thighs.
Ordered execution: 1. Stand tall holding a small soft ball in both hands in front of the thighs.
2. Raise the ball forward on long arms to no higher than shoulder level.
3. Lower evenly to the front of the legs.
Finish and reset: Lower evenly to the front of the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows soft; Practise under supervision without swinging and stop for shoulder pressure
Quality criteria: Keep the elbows soft. Practise under supervision without swinging and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the elbows soft. Lift only to the belly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under supervision without swinging and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practise under supervision without swinging and stop for shoulder pressure.
Fallback: Lift only to the belly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with small ball in both hands at thighs, lift forward to shoulder height, lower.'),
  ('named/fir/arc-v1.png','7a5ea5717a817c7fd20630db7e5458f957b38789d06f4a392f762290b4e53631',2172,724,'barbell front raise and pullover','0040','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ce9b9e83-2e46-4b14-806c-4105ef8d2016

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Frontheben und Überzug im Stand mit Handtuch
Summary: Den vorderen und oberen Bewegungsbogen kontrolliert verbinden
Purpose: Den vorderen und oberen Bewegungsbogen kontrolliert verbinden
Setup: Im aufrechten Stand ein Handtuch vor den Oberschenkeln mit beiden Händen schulterbreit halten.
Starting position: Im aufrechten Stand ein Handtuch vor den Oberschenkeln mit beiden Händen schulterbreit halten.
Ordered execution: 1. Im aufrechten Stand ein Handtuch vor den Oberschenkeln mit beiden Händen schulterbreit halten.
2. Das Tuch bis auf Schulterhöhe heben und dort kurz anhalten.
3. Das Tuch in einem zweiten Bogen bequem über den Kopf führen und auf gleichem Weg nach vorn absenken.
Finish and reset: Das Tuch in einem zweiten Bogen bequem über den Kopf führen und auf gleichem Weg nach vorn absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren
Quality criteria: Die Rippen bleiben über dem Becken. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den zweiten Bogen weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Prerequisites: Stoppsignal verstehen. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und vor dem Hohlkreuz umkehren.
Fallback: Den zweiten Bogen weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-stage towel front raise and pullover
Summary: Link the front and upper arc under control
Purpose: Link the front and upper arc under control
Setup: Stand tall and hold a towel shoulder-width apart in both hands in front of the thighs.
Starting position: Stand tall and hold a towel shoulder-width apart in both hands in front of the thighs.
Ordered execution: 1. Stand tall and hold a towel shoulder-width apart in both hands in front of the thighs.
2. Lift to shoulder height and pause there briefly.
3. Sweep the towel comfortably overhead in a second arc and return along the same path in front.
Finish and reset: Sweep the towel comfortably overhead in a second arc and return along the same path in front.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Require direct supervision and free arm elevation first and turn back before the back arches
Quality criteria: Keep the ribs over the pelvis. Require direct supervision and free arm elevation first and turn back before the back arches.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Omit the upper arc.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free arm elevation first and turn back before the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and free arm elevation first and turn back before the back arches.
Fallback: Omit the upper arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand with towel held horizontally at thighs. Straight forward to shoulder height, then overhead.'),
  ('named/fir/tall-v1.png','452efa636b4ee97ed9b83ec891cec007495d4e87413d242e32f2acb2668e5340',2172,724,'barbell standing front raise over head','0107','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1c726063-62f1-4bd6-8aaa-ef87a64f26ec

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Frontheben mit Softball bis über Schulterhöhe
Summary: Den Armweg knapp oberhalb der Waagerechten kontrollieren
Purpose: Den Armweg knapp oberhalb der Waagerechten kontrollieren
Setup: Aufrecht stehen und einen Softball mit beiden Händen vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und einen Softball mit beiden Händen vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und einen Softball mit beiden Händen vor den Oberschenkeln halten.
2. Den Ball ohne Schwung nach vorn und ein kleines Stück über die Schulterhöhe führen.
3. Mit weichen Ellenbogen langsam zurück vor die Beine senken.
Finish and reset: Mit weichen Ellenbogen langsam zurück vor die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Erst nach sicherem Heben bis zur Waagerechten unter direkter Aufsicht üben und bei Rücklage stoppen
Quality criteria: Die Schultern bleiben tief. Erst nach sicherem Heben bis zur Waagerechten unter direkter Aufsicht üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Auf Schulterhöhe umkehren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Heben bis zur Waagerechten unter direkter Aufsicht üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Heben bis zur Waagerechten unter direkter Aufsicht üben und bei Rücklage stoppen.
Fallback: Auf Schulterhöhe umkehren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft ball front raise just above shoulder level
Summary: Control the reach just past horizontal
Purpose: Control the reach just past horizontal
Setup: Stand tall and hold a soft ball with both hands in front of the thighs.
Starting position: Stand tall and hold a soft ball with both hands in front of the thighs.
Ordered execution: 1. Stand tall and hold a soft ball with both hands in front of the thighs.
2. Lift the ball forward without swinging to a little above shoulder level.
3. Lower slowly to the thighs with soft elbows.
Finish and reset: Lower slowly to the thighs with soft elbows.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders low; Require direct supervision and a steady horizontal reach first and stop if leaning back
Quality criteria: Keep the shoulders low. Require direct supervision and a steady horizontal reach first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the shoulders low. Turn back at shoulder height.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady horizontal reach first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a steady horizontal reach first and stop if leaning back.
Fallback: Turn back at shoulder height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Two hands hold one ball at thighs, raise slightly above shoulder height, lower.'),
  ('named/fir/swing-v1.png','8fabec4c375e51c229bfe2b85c48765338faa5c9e79fb6e517fd828600835454',2172,724,'landmine 180','0562','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a1554b94-5ce0-4377-baf9-aad6f4c7e728

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Softball im Bogen von Hüfte zu Hüfte führen
Summary: Bei einem tiefen Seitenwechsel die Füße mitdrehen
Purpose: Bei einem tiefen Seitenwechsel die Füße mitdrehen
Setup: Etwas breiter als hüftbreit stehen und einen Softball an der Brust halten.
Starting position: Etwas breiter als hüftbreit stehen und einen Softball an der Brust halten.
Ordered execution: 1. Etwas breiter als hüftbreit stehen und einen Softball an der Brust halten.
2. Die Knie leicht beugen und den Ball zur rechten Hüfte führen. Den linken Fuß auf dem Ballen mitdrehen.
3. Über die Brust zur linken Hüfte wechseln und dabei den rechten Fuß mitdrehen. In der Mitte anhalten.
Finish and reset: Über die Brust zur linken Hüfte wechseln und dabei den rechten Fuß mitdrehen. In der Mitte anhalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Ball körpernah halten; Erst nach sicherer Drehung unter direkter Aufsicht üben und bei festem Fuß stoppen
Quality criteria: Den Ball körpernah halten. Erst nach sicherer Drehung unter direkter Aufsicht üben und bei festem Fuß stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Ball körpernah halten. Nur bis zur Körpermitte zurückkehren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Drehung unter direkter Aufsicht üben und bei festem Fuß stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Drehung unter direkter Aufsicht üben und bei festem Fuß stoppen.
Fallback: Nur bis zur Körpermitte zurückkehren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip-to-hip soft ball arc
Summary: Pivot the feet during a low change of direction
Purpose: Pivot the feet during a low change of direction
Setup: Stand slightly wider than hip width and hold a soft ball at the chest.
Starting position: Stand slightly wider than hip width and hold a soft ball at the chest.
Ordered execution: 1. Stand slightly wider than hip width and hold a soft ball at the chest.
2. Soften the knees and guide the ball towards the right hip. Pivot on the ball of the left foot.
3. Move via the chest to the left hip while pivoting the right foot. Stop in the centre.
Finish and reset: Move via the chest to the left hip while pivoting the right foot. Stop in the centre.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ball close; Require direct supervision and a steady turn first and stop if the foot sticks
Quality criteria: Keep the ball close. Require direct supervision and a steady turn first and stop if the foot sticks.
Common mistakes and corrections: Control is lost. → Keep the ball close. Return to the centre only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady turn first and stop if the foot sticks.
Prerequisites: Understand the stop signal. Require direct supervision and a steady turn first and stop if the foot sticks.
Fallback: Return to the centre only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small ball held with both hands at chest, turn to right hip pivoting left foot, turn to left hip pivoting right foot.'),
  ('named/fir/diagonal-v1.png','add9caca76ae5895cdd423d6756ee1efc686e58597f158890606e0bf0e6a793c',2172,724,'landmine lateral raise','3237','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0b9cb07e-61c1-40da-9aad-f832c77abb6a

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Softball einarmig schräg nach außen führen
Summary: Eine Schulter im diagonalen Bogen führen
Purpose: Eine Schulter im diagonalen Bogen führen
Setup: Stabil stehen und einen kleinen Softball in einer Hand vor der Brust halten. Der Ellenbogen ist gebeugt.
Starting position: Stabil stehen und einen kleinen Softball in einer Hand vor der Brust halten. Der Ellenbogen ist gebeugt.
Ordered execution: 1. Stabil stehen und einen kleinen Softball in einer Hand vor der Brust halten. Der Ellenbogen ist gebeugt.
2. Den Ball schräg nach vorn außen führen und den Arm bis höchstens auf Schulterhöhe strecken.
3. Den Ball wieder vor die Brust holen und die Hand wechseln.
Finish and reset: Den Ball wieder vor die Brust holen und die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt nach vorn ausgerichtet; Unter direkter Aufsicht erst nach freier Armbewegung üben und bei Rumpfdrehung stoppen
Quality criteria: Das Becken bleibt nach vorn ausgerichtet. Unter direkter Aufsicht erst nach freier Armbewegung üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt nach vorn ausgerichtet. Den Arm nur etwas öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Armbewegung üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Armbewegung üben und bei Rumpfdrehung stoppen.
Fallback: Den Arm nur etwas öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm diagonal soft ball reach
Summary: Guide one shoulder through a diagonal arc
Purpose: Guide one shoulder through a diagonal arc
Setup: Stand firmly and hold a small soft ball in one hand in front of the chest with the elbow bent.
Starting position: Stand firmly and hold a small soft ball in one hand in front of the chest with the elbow bent.
Ordered execution: 1. Stand firmly and hold a small soft ball in one hand in front of the chest with the elbow bent.
2. Guide the ball diagonally forward and out, extending the arm no higher than shoulder level.
3. Return the ball to the chest and switch hands.
Finish and reset: Return the ball to the chest and switch hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis facing forward; Require direct supervision and free arm movement first and stop if the trunk turns
Quality criteria: Keep the pelvis facing forward. Require direct supervision and free arm movement first and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the pelvis facing forward. Open the arm only a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free arm movement first and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct supervision and free arm movement first and stop if the trunk turns.
Fallback: Open the arm only a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand holding one ball in right hand at chest, extend diagonally forward and slightly sideways up to shoulder level, return.'),
  ('named/fir/curl-v1.png','bcb0ec1f3133c9638e14315a3b34518223d8d362e2c6b00478417316e450faa0',2172,724,'barbell press sit-up','0071','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c581e198-5aa6-493c-9928-601a9478d2d2

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleines Aufrollen mit Softball an der Brust
Summary: Den oberen Rumpf aus der Rückenlage anheben
Purpose: Den oberen Rumpf aus der Rückenlage anheben
Setup: In Rückenlage auf der Matte beide Füße aufstellen und einen Softball mit beiden Händen locker an der Brust halten.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen und einen Softball mit beiden Händen locker an der Brust halten.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen und einen Softball mit beiden Händen locker an der Brust halten.
2. Ausatmen und Kopf und Schulterblätter ein kleines Stück von der Matte heben.
3. Langsam abrollen und den Hinterkopf ablegen.
Finish and reset: Langsam abrollen und den Hinterkopf ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick schräg nach oben richten; Erst nach sicherem Aufrollen ohne Ball unter direkter Aufsicht üben und bei Nackenzug stoppen
Quality criteria: Den Blick schräg nach oben richten. Erst nach sicherem Aufrollen ohne Ball unter direkter Aufsicht üben und bei Nackenzug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick schräg nach oben richten. Nur die Schulterblätter entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Aufrollen ohne Ball unter direkter Aufsicht üben und bei Nackenzug stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Aufrollen ohne Ball unter direkter Aufsicht üben und bei Nackenzug stoppen.
Fallback: Nur die Schulterblätter entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small curl-up with a soft ball at the chest
Summary: Raise the upper trunk from a supine position
Purpose: Raise the upper trunk from a supine position
Setup: Lie face up on a mat with both feet planted and hold a soft ball lightly to the chest in both hands.
Starting position: Lie face up on a mat with both feet planted and hold a soft ball lightly to the chest in both hands.
Ordered execution: 1. Lie face up on a mat with both feet planted and hold a soft ball lightly to the chest in both hands.
2. Breathe out and lift the head and shoulder blades a short way off the mat.
3. Roll back down slowly and rest the head.
Finish and reset: Roll back down slowly and rest the head.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look diagonally upwards; Require direct supervision and a steady unloaded curl-up first and stop for neck strain
Quality criteria: Look diagonally upwards. Require direct supervision and a steady unloaded curl-up first and stop for neck strain.
Common mistakes and corrections: Control is lost. → Look diagonally upwards. Just take weight off the shoulder blades.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded curl-up first and stop for neck strain.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded curl-up first and stop for neck strain.
Fallback: Just take weight off the shoulder blades
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on mat feet planted knees bent ball hugged against chest. Lift shoulders a little, lower down.'),
  ('named/fir/open-v1.png','1cdca8bb1b23f0bf7155ed1e1e3b7d1a6af4e1914a8c2db845e3ae414286094a',2172,724,'barbell rear delt raise','0075','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 09dfaec3-0763-4ce5-9f09-4bc6b485273b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes T-Heben mit Handtuchspannung
Summary: Die hinteren Schultern beim Anheben und Auseinanderziehen ansteuern
Purpose: Die hinteren Schultern beim Anheben und Auseinanderziehen ansteuern
Setup: Mit weichen Knien aus der Hüfte vorbeugen und ein Handtuch mit weitem Griff unter den Schultern halten.
Starting position: Mit weichen Knien aus der Hüfte vorbeugen und ein Handtuch mit weitem Griff unter den Schultern halten.
Ordered execution: 1. Mit weichen Knien aus der Hüfte vorbeugen und ein Handtuch mit weitem Griff unter den Schultern halten.
2. Das Tuch sanft nach außen spannen und beide Arme schräg seitlich nach vorn bis höchstens auf Rumpfhöhe heben.
3. Die Arme langsam senken und erst dann die Spannung im Tuch lösen.
Finish and reset: Die Arme langsam senken und erst dann die Spannung im Tuch lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt in Verlängerung des Rückens; Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen
Quality criteria: Der Nacken bleibt in Verlängerung des Rückens. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt in Verlängerung des Rückens. Die Arme nur wenig anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Fallback: Die Arme nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over wide towel raise
Summary: Engage the rear shoulders while lifting and pulling outwards
Purpose: Engage the rear shoulders while lifting and pulling outwards
Setup: Soften the knees, hinge forward and hold a towel with a wide grip below the shoulders.
Starting position: Soften the knees, hinge forward and hold a towel with a wide grip below the shoulders.
Ordered execution: 1. Soften the knees, hinge forward and hold a towel with a wide grip below the shoulders.
2. Pull the towel gently apart and raise both arms diagonally out and forward no higher than the torso.
3. Lower the arms slowly before relaxing the towel tension.
Finish and reset: Lower the arms slowly before relaxing the towel tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck in line with the back; Require direct supervision and a stable hinge first and stop if the back rounds
Quality criteria: Keep the neck in line with the back. Require direct supervision and a stable hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the neck in line with the back. Raise the arms just a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if the back rounds.
Fallback: Raise the arms just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing hip hinge throughout. Long white towel with wide grip hangs below shoulders. Raise both arms out and forward maintaining tension, return.'),
  ('named/fir/fly-v1.png','7b954f83de7b49dd6aea00c76519c5243ff9581a1bf4f7780ab3d7a0fc099e1a',2172,724,'floor fly (with barbell)','0458','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c737047d-928e-4b9b-836a-8b8019abffb7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustöffnen am Boden ohne Zusatzlast
Summary: Die Arme im Liegen gleichmäßig öffnen und schließen
Purpose: Die Arme im Liegen gleichmäßig öffnen und schließen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und die leeren Hände über der Brust zusammenführen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und die leeren Hände über der Brust zusammenführen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und die leeren Hände über der Brust zusammenführen.
2. Beide Arme mit leicht gebeugten Ellenbogen seitlich öffnen, bis die Oberarme die Matte sanft berühren.
3. Die Hände in weitem Bogen wieder über der Brust zusammenführen.
Finish and reset: Die Hände in weitem Bogen wieder über der Brust zusammenführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt ruhig auf der Matte; Unter direkter Aufsicht erst nach freier Schulterbewegung üben und bei Schulterdruck umkehren
Quality criteria: Der Rücken bleibt ruhig auf der Matte. Unter direkter Aufsicht erst nach freier Schulterbewegung üben und bei Schulterdruck umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt ruhig auf der Matte. Die Ellenbogen stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Schulterbewegung üben und bei Schulterdruck umkehren.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Schulterbewegung üben und bei Schulterdruck umkehren.
Fallback: Die Ellenbogen stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded floor chest fly
Summary: Open and close the arms evenly while lying down
Purpose: Open and close the arms evenly while lying down
Setup: Lie face up on a mat with both feet planted and bring empty hands together above the chest.
Starting position: Lie face up on a mat with both feet planted and bring empty hands together above the chest.
Ordered execution: 1. Lie face up on a mat with both feet planted and bring empty hands together above the chest.
2. Open both arms sideways with soft elbows until the upper arms gently touch the mat.
3. Sweep the hands back together above the chest in a wide arc.
Finish and reset: Sweep the hands back together above the chest in a wide arc.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back still on the mat; Require direct supervision and free shoulder movement first and turn back for shoulder pressure
Quality criteria: Keep the back still on the mat. Require direct supervision and free shoulder movement first and turn back for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the back still on the mat. Bend the elbows further.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free shoulder movement first and turn back for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and free shoulder movement first and turn back for shoulder pressure.
Fallback: Bend the elbows further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back on mat, empty hands meet above chest, arms open out sideways to touch ground in wide T, close above chest.'),
  ('named/fir/backseat-v1.png','4ee5687a9956c073592ba8cb939cc3b8445d3b808036c60637298403c24dab95',2146,733,'barbell seated behind head military press','0086','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8cbf9c33-a3fe-47c0-ab1f-30b807f2a807

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Breites Handtuchdrücken im Sitz vor dem Kopf
Summary: Die Arme im weiten Griff ohne Nackenlast strecken
Purpose: Die Arme im weiten Griff ohne Nackenlast strecken
Setup: Auf einem festen Kasten aufrecht sitzen und ein Handtuch mit weitem Griff vor dem Schlüsselbein halten.
Starting position: Auf einem festen Kasten aufrecht sitzen und ein Handtuch mit weitem Griff vor dem Schlüsselbein halten.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen und ein Handtuch mit weitem Griff vor dem Schlüsselbein halten.
2. Das Tuch leicht spannen und vor dem Gesicht bequem nach oben drücken.
3. Auf demselben Weg vor dem Gesicht zum Schlüsselbein senken.
Finish and reset: Auf demselben Weg vor dem Gesicht zum Schlüsselbein senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch bleibt vor dem Kopf; Unter direkter Aufsicht erst nach freier Armhebung üben und bei Hohlkreuz stoppen
Quality criteria: Das Tuch bleibt vor dem Kopf. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch bleibt vor dem Kopf. Nur bis auf Augenhöhe drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Hohlkreuz stoppen.
Fallback: Nur bis auf Augenhöhe drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide seated towel press in front of the head
Summary: Extend the arms with a wide grip and no neck loading
Purpose: Extend the arms with a wide grip and no neck loading
Setup: Sit tall on a solid box and take a wide grip on a towel in front of the collarbones.
Starting position: Sit tall on a solid box and take a wide grip on a towel in front of the collarbones.
Ordered execution: 1. Sit tall on a solid box and take a wide grip on a towel in front of the collarbones.
2. Apply light tension and press the towel comfortably upwards in front of the face.
3. Lower along the same path in front of the face to the collarbones.
Finish and reset: Lower along the same path in front of the face to the collarbones.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the towel in front of the head; Require direct supervision and free arm elevation first and stop if the back arches
Quality criteria: Keep the towel in front of the head. Require direct supervision and free arm elevation first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the towel in front of the head. Press only to eye level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free arm elevation first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and free arm elevation first and stop if the back arches.
Fallback: Press only to eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box wide grip on white towel. Front of collarbones, above forehead, return in front. Never behind neck.'),
  ('named/fir/ski-v1.png','60c218b69574cc3a313eba2458367f0157f61e057e9e6d57d4c09c1f0b743fdc',2172,724,'barbell skier','0100','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c5585ee3-22dd-487e-b30c-1130c60147e8

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Waden / Calves, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Springen / Jump, Landen / Land

German exercise reference
Name: Kleiner Strecksprung mit Softballzug
Summary: Die Hüftstreckung mit einem kurzen Zug vor dem Körper verbinden
Purpose: Die Hüftstreckung mit einem kurzen Zug vor dem Körper verbinden
Setup: Auf griffiger freier Fläche mit weichen Knien die Hüfte leicht beugen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
Starting position: Auf griffiger freier Fläche mit weichen Knien die Hüfte leicht beugen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
Ordered execution: 1. Auf griffiger freier Fläche mit weichen Knien die Hüfte leicht beugen und einen kleinen Softball mit beiden Händen vor den Oberschenkeln halten.
2. Die Hüfte strecken, den Ball nah zur Brust ziehen und mit beiden Füßen nur wenig abspringen.
3. Leise beidbeinig landen, anhalten und erst dann den Ball senken.
Finish and reset: Leise beidbeinig landen, anhalten und erst dann den Ball senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen der Fußrichtung; Unter direkter Aufsicht erst nach stabiler Landung üben und bei unsicherem Stand stoppen
Quality criteria: Die Knie folgen der Fußrichtung. Unter direkter Aufsicht erst nach stabiler Landung üben und bei unsicherem Stand stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen der Fußrichtung. Nur auf die Ballen steigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Landung üben und bei unsicherem Stand stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Landung üben und bei unsicherem Stand stoppen.
Fallback: Nur auf die Ballen steigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small extension jump with a soft ball pull
Summary: Link hip extension with a short pull in front of the body
Purpose: Link hip extension with a short pull in front of the body
Setup: On a clear grippy surface soften the knees, hinge a little and hold a small soft ball with both hands in front of the thighs.
Starting position: On a clear grippy surface soften the knees, hinge a little and hold a small soft ball with both hands in front of the thighs.
Ordered execution: 1. On a clear grippy surface soften the knees, hinge a little and hold a small soft ball with both hands in front of the thighs.
2. Extend the hips, draw the ball close to the chest and jump just clear with both feet.
3. Land quietly on both feet, steady yourself and only then lower the ball.
Finish and reset: Land quietly on both feet, steady yourself and only then lower the ball.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the knees over the feet; Require direct supervision and stable landing technique first and stop for unsteady footing
Quality criteria: Track the knees over the feet. Require direct supervision and stable landing technique first and stop for unsteady footing.
Common mistakes and corrections: Control is lost. → Track the knees over the feet. Rise onto the balls of the feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and stable landing technique first and stop for unsteady footing.
Prerequisites: Understand the stop signal. Require direct supervision and stable landing technique first and stop for unsteady footing.
Fallback: Rise onto the balls of the feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One soft ball held in both hands. Hip hinge with ball at thighs, tiny jump pulling ball to chest, stable soft landing.'),
  ('named/fir/thruster-v1.png','816c6bc959260b8a4bc9e8b47c66070b25ed56320be9780b281a1cc88b4fbbe0',2149,732,'barbell thruster','3305','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7de71ae5-5858-46d3-a7ac-f2cf2c99bbca

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit anschließendem Softballdrücken
Summary: Das Aufstehen aus der Kniebeuge mit einer Druckbewegung verbinden
Purpose: Das Aufstehen aus der Kniebeuge mit einer Druckbewegung verbinden
Setup: Im schulterbreiten Stand einen kleinen Softball mit beiden Händen an der Brust halten.
Starting position: Im schulterbreiten Stand einen kleinen Softball mit beiden Händen an der Brust halten.
Ordered execution: 1. Im schulterbreiten Stand einen kleinen Softball mit beiden Händen an der Brust halten.
2. Die Knie in Fußrichtung beugen und die Hüfte kontrolliert absenken.
3. Über beide Füße aufrichten und den Ball fließend nach oben drücken. Den Ball erst im stabilen Stand zur Brust zurückholen.
Finish and reset: Über beide Füße aufrichten und den Ball fließend nach oben drücken. Den Ball erst im stabilen Stand zur Brust zurückholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben am Boden; Unter direkter Aufsicht erst nach sicherer Kniebeuge und Armhebung üben und bei Rücklage stoppen
Quality criteria: Die Füße bleiben am Boden. Unter direkter Aufsicht erst nach sicherer Kniebeuge und Armhebung üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben am Boden. Die Hände nur bis auf Augenhöhe führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Kniebeuge und Armhebung üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Kniebeuge und Armhebung üben und bei Rücklage stoppen.
Fallback: Die Hände nur bis auf Augenhöhe führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft ball squat to overhead press
Summary: Link the rise from a squat to a pressing movement
Purpose: Link the rise from a squat to a pressing movement
Setup: Stand shoulder-width apart with a small soft ball held in both hands at the chest.
Starting position: Stand shoulder-width apart with a small soft ball held in both hands at the chest.
Ordered execution: 1. Stand shoulder-width apart with a small soft ball held in both hands at the chest.
2. Track the knees over the feet and lower the hips under control.
3. Rise through both feet and smoothly press the ball overhead. Return the ball to the chest only once steady.
Finish and reset: Rise through both feet and smoothly press the ball overhead. Return the ball to the chest only once steady.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet grounded; Require direct supervision and a steady squat and arm raise first and stop if leaning back
Quality criteria: Keep both feet grounded. Require direct supervision and a steady squat and arm raise first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep both feet grounded. Raise only to eye level.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady squat and arm raise first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a steady squat and arm raise first and stop if leaning back.
Fallback: Raise only to eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with red foam ball against chest, squat with ball at chest, finish tall with both arms extended holding ball overhead.'),
  ('named/fir/one-v2.png','da3e2de1088811668d0fd81b1b5a7d0285278e641b57554ca2ef646f569f0438',2172,724,'barbell one arm bent over row','0064','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1221c63e-a548-4e8a-930f-33618bbfccbd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern im Obergriff ohne Stütze
Summary: Den oberen Rücken mit einem einseitigen Zug im Obergriff kräftigen
Purpose: Den oberen Rücken mit einem einseitigen Zug im Obergriff kräftigen
Setup: Mit weichen Knien aus der Hüfte vorbeugen. Eine leichte Kurzhantel mit dem Handrücken nach vorn unter einer Schulter halten und den freien Arm locker lassen.
Starting position: Mit weichen Knien aus der Hüfte vorbeugen. Eine leichte Kurzhantel mit dem Handrücken nach vorn unter einer Schulter halten und den freien Arm locker lassen.
Ordered execution: 1. Mit weichen Knien aus der Hüfte vorbeugen. Eine leichte Kurzhantel mit dem Handrücken nach vorn unter einer Schulter halten und den freien Arm locker lassen.
2. Den Ellenbogen nach hinten führen und die Hantel im Obergriff an die unteren Rippen ziehen.
3. Die Hantel kontrolliert absenken und nach dem Aufrichten die Seite wechseln.
Finish and reset: Die Hantel kontrolliert absenken und nach dem Aufrichten die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Obergriff halten und die Schultern waagerecht lassen; Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rumpfdrehung stoppen
Quality criteria: Den Obergriff halten und die Schultern waagerecht lassen. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Obergriff halten und die Schultern waagerecht lassen. Ohne Hantel rudern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rumpfdrehung stoppen.
Fallback: Ohne Hantel rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unsupported single-arm overhand row
Summary: Strengthen the upper back with a one-sided overhand pull
Purpose: Strengthen the upper back with a one-sided overhand pull
Setup: Hinge forward with knees soft. Hold a light dumbbell below one shoulder with knuckles forward and let the free arm relax.
Starting position: Hinge forward with knees soft. Hold a light dumbbell below one shoulder with knuckles forward and let the free arm relax.
Ordered execution: 1. Hinge forward with knees soft. Hold a light dumbbell below one shoulder with knuckles forward and let the free arm relax.
2. Draw the elbow back and pull the weight to the lower ribs with the knuckles facing forward.
3. Lower under control and stand before switching sides.
Finish and reset: Lower under control and stand before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain an overhand grip and level shoulders; Require direct supervision and a stable hinge first and stop if the trunk turns
Quality criteria: Maintain an overhand grip and level shoulders. Require direct supervision and a stable hinge first and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Maintain an overhand grip and level shoulders. Row without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if the trunk turns.
Fallback: Row without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing hip hinge one dumbbell overhand knuckles forward hanging down, elbow pulls back, lower. Other arm empty. Strictly one full adult figure per panel, three figures total. All three bent over with identical torso tilt. In final panel lower the same one dumbbell with one hand while remaining bent over.'),
  ('named/fir/palm-v1.png','784acf7c1db38f929f5ce19b63652abb0838cfad197585265db201c312841242',2172,724,'barbell one arm floor press','0065','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 00dba17f-95c9-4fcf-8fa7-e2b9890a3240

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Bodendrücken mit Softball im Untergriff
Summary: Die Hand beim Druck aus der Bodenauflage stabilisieren
Purpose: Die Hand beim Druck aus der Bodenauflage stabilisieren
Setup: In Rückenlage auf der Matte beide Füße aufstellen. Einen kleinen Softball in einer Hand neben der Schulter halten, Handfläche zum Gesicht und Oberarm auf der Matte.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen. Einen kleinen Softball in einer Hand neben der Schulter halten, Handfläche zum Gesicht und Oberarm auf der Matte.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen. Einen kleinen Softball in einer Hand neben der Schulter halten, Handfläche zum Gesicht und Oberarm auf der Matte.
2. Den Ball mit einer Hand gerade über die Schulter drücken und die Finger sicher um den Ball schließen.
3. Den Oberarm sanft auf die Matte senken und die Hand wechseln.
Finish and reset: Den Oberarm sanft auf die Matte senken und die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt über dem Ellenbogen; Unter direkter Aufsicht erst nach sicherem Ballgriff üben und bei Ausweichen im Handgelenk stoppen
Quality criteria: Das Handgelenk bleibt über dem Ellenbogen. Unter direkter Aufsicht erst nach sicherem Ballgriff üben und bei Ausweichen im Handgelenk stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt über dem Ellenbogen. Die leere Hand heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Ballgriff üben und bei Ausweichen im Handgelenk stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Ballgriff üben und bei Ausweichen im Handgelenk stoppen.
Fallback: Die leere Hand heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm underhand soft ball floor press
Summary: Steady the hand during a press from floor support
Purpose: Steady the hand during a press from floor support
Setup: Lie face up on a mat with feet planted. Hold a small foam ball beside one shoulder with the palm towards the face and upper arm on the mat.
Starting position: Lie face up on a mat with feet planted. Hold a small foam ball beside one shoulder with the palm towards the face and upper arm on the mat.
Ordered execution: 1. Lie face up on a mat with feet planted. Hold a small foam ball beside one shoulder with the palm towards the face and upper arm on the mat.
2. Press the ball straight above the shoulder with one hand and wrap the fingers securely around it.
3. Lower the upper arm gently to the mat and change hands.
Finish and reset: Lower the upper arm gently to the mat and change hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist over the elbow; Require direct supervision and a secure ball grip first and stop if the wrist bends
Quality criteria: Keep the wrist over the elbow. Require direct supervision and a secure ball grip first and stop if the wrist bends.
Common mistakes and corrections: Control is lost. → Keep the wrist over the elbow. Raise the empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure ball grip first and stop if the wrist bends.
Prerequisites: Understand the stop signal. Require direct supervision and a secure ball grip first and stop if the wrist bends.
Fallback: Raise the empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back on mat holding one red foam ball with right hand palm towards face at shoulder, straight over chest, lower. Other hand stays empty.'),
  ('named/fir/row-v1.png','11f56801ed8549ffd09ebfbdeaa68f7498b7a206a8bb9ef2cc471aa32e8200f3',2149,732,'lever bent over row','0574','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 939f8f72-a42b-4c36-bd6f-0e5501e0fb33

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern mit Übungsstange zur unteren Brust
Summary: Die Schulterblätter beim beidarmigen Zug zusammenführen
Purpose: Die Schulterblätter beim beidarmigen Zug zusammenführen
Setup: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten. Die Knie leicht beugen und den langen Rumpf aus der Hüfte vorbeugen.
Starting position: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten. Die Knie leicht beugen und den langen Rumpf aus der Hüfte vorbeugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten. Die Knie leicht beugen und den langen Rumpf aus der Hüfte vorbeugen.
2. Die Ellenbogen schräg nach hinten führen und die Stange bis zur unteren Brust ziehen.
3. Die Arme kontrolliert unter die Schultern strecken und erst nach dem Satz aufrichten.
Finish and reset: Die Arme kontrolliert unter die Schultern strecken und erst nach dem Satz aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt während des Zugs ruhig; Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rundrücken stoppen
Quality criteria: Die Hüfte bleibt während des Zugs ruhig. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt während des Zugs ruhig. Den Zug ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rundrücken stoppen.
Fallback: Den Zug ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over practice bar row to the lower chest
Summary: Draw the shoulder blades together during a two-arm pull
Purpose: Draw the shoulder blades together during a two-arm pull
Setup: Take a slightly wider than shoulder-width overhand grip on a light unplated practice bar. Soften the knees and hinge the long torso forward.
Starting position: Take a slightly wider than shoulder-width overhand grip on a light unplated practice bar. Soften the knees and hinge the long torso forward.
Ordered execution: 1. Take a slightly wider than shoulder-width overhand grip on a light unplated practice bar. Soften the knees and hinge the long torso forward.
2. Drive both elbows diagonally back and draw the bar to the lower chest.
3. Extend the arms under control beneath the shoulders and stand only after the set.
Finish and reset: Extend the arms under control beneath the shoulders and stand only after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips still during the pull; Require direct supervision and a steady hinge first and stop if the back rounds
Quality criteria: Keep the hips still during the pull. Require direct supervision and a steady hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the hips still during the pull. Rehearse without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady hinge first and stop if the back rounds.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent over throughout, unweighted bar hangs under shoulders, pull with both elbows diagonally back to low chest, lower.'),
  ('named/fir/tight-v1.png','509e780f15251375fe2075328ea8b0d3a2015d8d3b92263a67d56f06f9bc2250',2118,742,'lever one arm bent over row','0589','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9781aeff-e217-4996-b027-e64748128b29

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Enges Rudern mit Übungsstange zu den Rippen
Summary: Die Ellenbogen beim Zug am Rumpf vorbeiführen
Purpose: Die Ellenbogen beim Zug am Rumpf vorbeiführen
Setup: Eine leichte Übungsstange ohne Scheiben schulterbreit von oben greifen. Aus der Hüfte vorbeugen und die Knie weich lassen.
Starting position: Eine leichte Übungsstange ohne Scheiben schulterbreit von oben greifen. Aus der Hüfte vorbeugen und die Knie weich lassen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben schulterbreit von oben greifen. Aus der Hüfte vorbeugen und die Knie weich lassen.
2. Beide Ellenbogen dicht an den Seiten nach hinten führen und die Stange zum unteren Rippenbogen ziehen.
3. Die Stange ruhig unter die Schultern senken und nach dem Durchgang aufrichten.
Finish and reset: Die Stange ruhig unter die Schultern senken und nach dem Durchgang aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Erst nach stabilem Hüftknick unter direkter Aufsicht üben und bei Schwung stoppen
Quality criteria: Die Handgelenke bleiben gerade. Erst nach stabilem Hüftknick unter direkter Aufsicht üben und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Ohne Stange mit engen Ellenbogen ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Hüftknick unter direkter Aufsicht üben und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Hüftknick unter direkter Aufsicht üben und bei Schwung stoppen.
Fallback: Ohne Stange mit engen Ellenbogen ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tucked-elbow practice bar row to the ribs
Summary: Guide the elbows close past the trunk during the pull
Purpose: Guide the elbows close past the trunk during the pull
Setup: Hold a light unplated practice bar in a shoulder-width overhand grip. Hinge forward and soften the knees.
Starting position: Hold a light unplated practice bar in a shoulder-width overhand grip. Hinge forward and soften the knees.
Ordered execution: 1. Hold a light unplated practice bar in a shoulder-width overhand grip. Hinge forward and soften the knees.
2. Pull both elbows close past the sides and draw the bar towards the lower ribs.
3. Lower smoothly beneath the shoulders and stand after the set.
Finish and reset: Lower smoothly beneath the shoulders and stand after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a stable hinge first and stop if swinging
Quality criteria: Keep wrists straight. Require direct supervision and a stable hinge first and stop if swinging.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Rehearse with empty hands and tucked elbows.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if swinging.
Fallback: Rehearse with empty hands and tucked elbows
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent over with one bare bar. Shoulder-width grip, elbows tightly tucked. Lower to beneath shoulders, pull to ribs, return.'),
  ('named/fir/rear-v1.png','f91dad666abd796013a9d7e90abb83adffed7b0a7e73ec493fedc60f8cab6d7d',2172,724,'barbell rear delt row','0076','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 93d12e63-f883-49db-88c1-687f0d26315f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Breites Rudern zur Brust für die hintere Schulter
Summary: Die hinteren Schultern beim breiten Zug belasten
Purpose: Die hinteren Schultern beim breiten Zug belasten
Setup: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien vorbeugen.
Starting position: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien vorbeugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien vorbeugen.
2. Die Ellenbogen beim Zug zur Brust weiter nach außen führen und knapp unter der Schulterlinie halten.
3. Die Arme gleichmäßig strecken und die Stange wieder unter die Schultern bringen.
Finish and reset: Die Arme gleichmäßig strecken und die Stange wieder unter die Schultern bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben weg von den Ohren; Unter direkter Aufsicht erst nach sicherem Rudern üben und bei Schulterdruck abbrechen
Quality criteria: Die Schultern bleiben weg von den Ohren. Unter direkter Aufsicht erst nach sicherem Rudern üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben weg von den Ohren. Den Zug ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Rudern üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Rudern üben und bei Schulterdruck abbrechen.
Fallback: Den Zug ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide rear shoulder row to the chest
Summary: Load the rear shoulders during a wide pull
Purpose: Load the rear shoulders during a wide pull
Setup: Hold a light unplated practice bar slightly wider than shoulder width with an overhand grip and hinge forward with soft knees.
Starting position: Hold a light unplated practice bar slightly wider than shoulder width with an overhand grip and hinge forward with soft knees.
Ordered execution: 1. Hold a light unplated practice bar slightly wider than shoulder width with an overhand grip and hinge forward with soft knees.
2. Guide the elbows outwards as the bar approaches the chest and keep them just below the shoulder line.
3. Straighten both arms evenly and return the bar beneath the shoulders.
Finish and reset: Straighten both arms evenly and return the bar beneath the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders away from the ears; Require direct supervision and a steady row first and stop for shoulder pressure
Quality criteria: Keep the shoulders away from the ears. Require direct supervision and a steady row first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders away from the ears. Rehearse without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady row first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a steady row first and stop for shoulder pressure.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing hip hinge, wide grip on single unloaded bar, upper arms flare to sides as bar nears chest, lower.'),
  ('named/fir/shrug-v1.png','984d20208de57bc376e1338f73ae1eaaba1d13f3289870f86589c19c77e67429',2172,724,'barbell shrug','0095','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: de848790-09ef-49d8-a024-3b661e464882

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben mit gerader Übungsstange
Summary: Die Schultern bei langen Armen anheben und senken
Purpose: Die Schultern bei langen Armen anheben und senken
Setup: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Obergriff vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Obergriff vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Obergriff vor den Oberschenkeln halten.
2. Beide Schultern gerade nach oben ziehen und den Kopf ruhig lassen.
3. Die Schultern langsam absenken und die Stange vor den Beinen ruhig halten.
Finish and reset: Die Schultern langsam absenken und die Stange vor den Beinen ruhig halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben lang; Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackendruck stoppen
Quality criteria: Die Ellenbogen bleiben lang. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben lang. Ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackendruck stoppen.
Fallback: Ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight practice bar shrug
Summary: Elevate and lower the shoulders with long arms
Purpose: Elevate and lower the shoulders with long arms
Setup: Stand tall holding a light unplated practice bar in front of the thighs with an overhand grip.
Starting position: Stand tall holding a light unplated practice bar in front of the thighs with an overhand grip.
Ordered execution: 1. Stand tall holding a light unplated practice bar in front of the thighs with an overhand grip.
2. Lift both shoulders straight up while keeping the head still.
3. Lower the shoulders slowly and steady the bar in front of the legs.
Finish and reset: Lower the shoulders slowly and steady the bar in front of the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows long; Require direct supervision and a secure hold first and stop for neck pressure
Quality criteria: Keep the elbows long. Require direct supervision and a secure hold first and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the elbows long. Practice without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure hold first and stop for neck pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a secure hold first and stop for neck pressure.
Fallback: Practice without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand, straight bare bar held at thighs with straight arms throughout. Shrug shoulders, return.'),
  ('named/fir/upright-v1.png','864375f3005433be9fe2e4dc0b90cb3e6e5a0d31d259ac8e762f565bc822b867',2172,724,'barbell wide-grip upright row','0123','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d261a2b6-829a-4f93-aed1-780378e5f1f4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzes aufrechtes Rudern im weiten Stangengriff
Summary: Die Schultern bei begrenzter Zughöhe kräftigen
Purpose: Die Schultern bei begrenzter Zughöhe kräftigen
Setup: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Starting position: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
Ordered execution: 1. Aufrecht stehen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen.
2. Die Ellenbogen seitlich nach außen führen und die Stange körpernah höchstens zu den unteren Rippen ziehen.
3. Die Stange gleichmäßig zurück vor die Beine senken.
Finish and reset: Die Stange gleichmäßig zurück vor die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben deutlich unter Schulterhöhe; Unter direkter Aufsicht erst nach freiem Zug ohne Last üben und bei Schulterdruck sofort abbrechen
Quality criteria: Die Ellenbogen bleiben deutlich unter Schulterhöhe. Unter direkter Aufsicht erst nach freiem Zug ohne Last üben und bei Schulterdruck sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben deutlich unter Schulterhöhe. Nur bis zum Bauchnabel ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freiem Zug ohne Last üben und bei Schulterdruck sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freiem Zug ohne Last üben und bei Schulterdruck sofort abbrechen.
Fallback: Nur bis zum Bauchnabel ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short upright row with a wide bar grip
Summary: Strengthen the shoulders with a limited pull height
Purpose: Strengthen the shoulders with a limited pull height
Setup: Stand tall holding a light unplated practice bar from above just outside shoulder width.
Starting position: Stand tall holding a light unplated practice bar from above just outside shoulder width.
Ordered execution: 1. Stand tall holding a light unplated practice bar from above just outside shoulder width.
2. Guide the elbows out sideways and pull the bar close to the body only to the lower ribs.
3. Return the bar evenly to the front of the legs.
Finish and reset: Return the bar evenly to the front of the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows well below shoulder height; Require direct supervision and a comfortable unloaded pull first and stop immediately for shoulder pressure
Quality criteria: Keep elbows well below shoulder height. Require direct supervision and a comfortable unloaded pull first and stop immediately for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep elbows well below shoulder height. Pull only to the navel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a comfortable unloaded pull first and stop immediately for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a comfortable unloaded pull first and stop immediately for shoulder pressure.
Fallback: Pull only to the navel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Empty practice bar in wide grip at thighs, pulls to navel level only, elbows out well below shoulders, back down.'),
  ('named/fir/ezrow-v1.png','64dbadd2b4111a2e92f9f1f11f07daec44920c689888b0efd82a85d3e155072d',2172,724,'ez bar reverse grip bent over row','1344','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 59835ce3-f3a6-4154-88e7-be3ad0613149

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern mit SZ-Stange im Untergriff
Summary: Rücken und Arme bei festem Rumpf kräftigen
Purpose: Rücken und Arme bei festem Rumpf kräftigen
Setup: Die leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und mit weichen Knien aus der Hüfte vorbeugen.
Starting position: Die leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und mit weichen Knien aus der Hüfte vorbeugen.
Ordered execution: 1. Die leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und mit weichen Knien aus der Hüfte vorbeugen.
2. Die Ellenbogen dicht am Körper nach hinten führen und die Stange zu den unteren Rippen ziehen.
3. Ruhig in den langen Arm zurückkehren und erst dann aufrichten.
Finish and reset: Ruhig in den langen Arm zurückkehren und erst dann aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hände greifen spiegelgleich; Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Zug im Ellenbogen stoppen
Quality criteria: Beide Hände greifen spiegelgleich. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Zug im Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hände greifen spiegelgleich. Weniger weit vorbeugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Zug im Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Zug im Ellenbogen stoppen.
Fallback: Weniger weit vorbeugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand bent-over EZ bar row
Summary: Strengthen the back and arms with a steady trunk
Purpose: Strengthen the back and arms with a steady trunk
Setup: Grasp the angled sections of a light unplated EZ practice bar from below and hinge with soft knees.
Starting position: Grasp the angled sections of a light unplated EZ practice bar from below and hinge with soft knees.
Ordered execution: 1. Grasp the angled sections of a light unplated EZ practice bar from below and hinge with soft knees.
2. Draw the elbows back close to the sides and bring the bar to the lower ribs.
3. Return smoothly to long arms before standing up.
Finish and reset: Return smoothly to long arms before standing up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Match the grip on both sides; Require direct supervision and a stable hinge first and stop for elbow strain
Quality criteria: Match the grip on both sides. Require direct supervision and a stable hinge first and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Match the grip on both sides. Use a shallower hinge.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop for elbow strain.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop for elbow strain.
Fallback: Use a shallower hinge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Deep forward hip hinge, palms facing forward, light zigzag EZ curl bar hangs below shoulders, row it to lower ribs, lower again.'),
  ('named/fir/seat-v1.png','2ef7e85a280941e78c279e67fc704a6e02a35ce041b64526991a4caaf37caef3',2172,724,'barbell seated overhead press','0091','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 91512ea4-c35e-4d58-a6ac-bc989a6bf7bd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Frontdrücken im Sitzen auf der Box
Summary: Die Stange aus einem ruhigen Sitz über Kopf führen
Purpose: Die Stange aus einem ruhigen Sitz über Kopf führen
Setup: Auf einer kippsicheren Box mit festen Füßen sitzen und die leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Schultern übernehmen.
Starting position: Auf einer kippsicheren Box mit festen Füßen sitzen und die leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Schultern übernehmen.
Ordered execution: 1. Auf einer kippsicheren Box mit festen Füßen sitzen und die leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff vor den Schultern übernehmen.
2. Die Stange am Gesicht vorbeiführen und über den Schultern ausbalancieren.
3. Vor dem Kopf langsam zurück zu den Schultern führen und der Aufsicht übergeben.
Finish and reset: Vor dem Kopf langsam zurück zu den Schultern führen und der Aufsicht übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße drücken in den Boden; Nur mit direkter Übergabe und nach freier Armhebung üben und bei Rücklage abbrechen
Quality criteria: Die Füße drücken in den Boden. Nur mit direkter Übergabe und nach freier Armhebung üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße drücken in den Boden. Im Sitzen ohne Stange strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe und nach freier Armhebung üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe und nach freier Armhebung üben und bei Rücklage abbrechen.
Fallback: Im Sitzen ohne Stange strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated front press on a box
Summary: Press overhead from a steady seated position
Purpose: Press overhead from a steady seated position
Setup: Sit on a stable box with feet planted and accept a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
Starting position: Sit on a stable box with feet planted and accept a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
Ordered execution: 1. Sit on a stable box with feet planted and accept a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
2. Guide the bar past the face and balance it over the shoulders.
3. Lower in front of the head to shoulder height and hand it back to the coach.
Finish and reset: Lower in front of the head to shoulder height and hand it back to the coach.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press both feet into the ground; Require a directly supervised handoff and free arm elevation first and stop for backward lean
Quality criteria: Press both feet into the ground. Require a directly supervised handoff and free arm elevation first and stop for backward lean.
Common mistakes and corrections: Control is lost. → Press both feet into the ground. Reach up seated without the bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a directly supervised handoff and free arm elevation first and stop for backward lean.
Prerequisites: Understand the stop signal. Require a directly supervised handoff and free arm elevation first and stop for backward lean.
Fallback: Reach up seated without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting upright on plain box feet grounded throughout. Bare straight bar just outside shoulder width at front shoulders, press overhead then lower in front.'),
  ('named/fir/press-v1.png','c941f48e4f4ebe1460b7ac360173ab6a911a24e78c152b24369a542eb73d27a1',2172,724,'barbell standing bradford press','0105','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 359b0687-b622-496d-8c6b-71e6b0160663

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Stand mit schulterbreitem Griff
Summary: Beide Arme ohne Beinschwung über Kopf strecken
Purpose: Beide Arme ohne Beinschwung über Kopf strecken
Setup: Im schulterbreiten Stand eine leichte Übungsstange ohne Scheiben schulterbreit im Obergriff vor den Schultern halten.
Starting position: Im schulterbreiten Stand eine leichte Übungsstange ohne Scheiben schulterbreit im Obergriff vor den Schultern halten.
Ordered execution: 1. Im schulterbreiten Stand eine leichte Übungsstange ohne Scheiben schulterbreit im Obergriff vor den Schultern halten.
2. Den Bauch anspannen und die Stange dicht vor dem Gesicht nach oben führen.
3. Die Stange über der Körpermitte ausrichten und vor dem Gesicht kontrolliert absenken.
Finish and reset: Die Stange über der Körpermitte ausrichten und vor dem Gesicht kontrolliert absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben ruhig; Erst nach sicherer Armhebung unter direkter Aufsicht üben und bei Ausweichen ins Hohlkreuz stoppen
Quality criteria: Die Knie bleiben ruhig. Erst nach sicherer Armhebung unter direkter Aufsicht üben und bei Ausweichen ins Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben ruhig. Ohne Stange strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Armhebung unter direkter Aufsicht üben und bei Ausweichen ins Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Armhebung unter direkter Aufsicht üben und bei Ausweichen ins Hohlkreuz stoppen.
Fallback: Ohne Stange strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing shoulder-width strict press
Summary: Extend both arms overhead without leg drive
Purpose: Extend both arms overhead without leg drive
Setup: Stand with feet shoulder-width apart and hold a light unplated practice bar in a shoulder-width overhand grip in front of the shoulders.
Starting position: Stand with feet shoulder-width apart and hold a light unplated practice bar in a shoulder-width overhand grip in front of the shoulders.
Ordered execution: 1. Stand with feet shoulder-width apart and hold a light unplated practice bar in a shoulder-width overhand grip in front of the shoulders.
2. Brace and guide the bar up close in front of the face.
3. Align the bar over midfoot and lower with control in front of the face.
Finish and reset: Align the bar over midfoot and lower with control in front of the face.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees still; Require direct supervision and a stable overhead reach first and stop if the back arches
Quality criteria: Keep the knees still. Require direct supervision and a stable overhead reach first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the knees still. Reach without the bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable overhead reach first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable overhead reach first and stop if the back arches.
Fallback: Reach without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, shoulder-width grip on straight bare bar, front shoulders to overhead then return.'),
  ('named/fir/close-v1.png','09dc180569f63a9b74cc2bd5a08f5fc2e745bc44e2155baf3c7e1cb9c89d2271',2172,724,'barbell standing close grip military press','1456','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ca460be2-82e8-43c5-aff2-bad92384268f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enges Schulterdrücken im Stand
Summary: Die Armstreckung mit nahen Ellenbogen kontrollieren
Purpose: Die Armstreckung mit nahen Ellenbogen kontrollieren
Setup: Eine leichte Übungsstange ohne Scheiben knapp innerhalb der Schulterbreite von oben greifen und vor den Schultern halten.
Starting position: Eine leichte Übungsstange ohne Scheiben knapp innerhalb der Schulterbreite von oben greifen und vor den Schultern halten.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben knapp innerhalb der Schulterbreite von oben greifen und vor den Schultern halten.
2. Die Ellenbogen körpernah nach vorne richten und die Stange am Gesicht vorbei nach oben drücken.
3. Mit ruhigen Beinen wieder vor den Schultern ankommen.
Finish and reset: Mit ruhigen Beinen wieder vor den Schultern ankommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur unter direkter Aufsicht nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Nur unter direkter Aufsicht nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Griff schulterbreit öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Standardgriff üben und bei Druck im Handgelenk abbrechen.
Fallback: Den Griff schulterbreit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip standing shoulder press
Summary: Control elbow extension with elbows tucked
Purpose: Control elbow extension with elbows tucked
Setup: Hold a light unplated practice bar in front of the shoulders with an overhand grip just inside shoulder width.
Starting position: Hold a light unplated practice bar in front of the shoulders with an overhand grip just inside shoulder width.
Ordered execution: 1. Hold a light unplated practice bar in front of the shoulders with an overhand grip just inside shoulder width.
2. Keep elbows close and pointing forward and press the bar up past the face.
3. Return to the front of the shoulders with quiet legs.
Finish and reset: Return to the front of the shoulders with quiet legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a secure standard grip first and stop for wrist pressure
Quality criteria: Keep wrists straight. Require direct supervision and a secure standard grip first and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Widen to shoulder width.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure standard grip first and stop for wrist pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a secure standard grip first and stop for wrist pressure.
Fallback: Widen to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, close grip with hands slightly INSIDE shoulder width, standing straight bare bar overhead press and return.'),
  ('named/fir/wide-v1.png','32ffdc4dcaf4635e0c7272173364f9994e7ad79c3c9f19e8009a4385956b5ba0',2172,724,'barbell standing wide military press','1457','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 261b32a3-5425-4fb5-8ec4-f6b0c5fcb91f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Stand mit breitem Griff
Summary: Die Stange mit leicht geöffneten Armen ausrichten
Purpose: Die Stange mit leicht geöffneten Armen ausrichten
Setup: Im festen Stand eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen und vor den Schultern halten.
Starting position: Im festen Stand eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen und vor den Schultern halten.
Ordered execution: 1. Im festen Stand eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit von oben fassen und vor den Schultern halten.
2. Mit Ellenbogen leicht vor der Stange ohne Beinschwung über Kopf drücken.
3. Beide Seiten gleichmäßig vor das Gesicht und zurück zur Schulterlinie senken.
Finish and reset: Beide Seiten gleichmäßig vor das Gesicht und zurück zur Schulterlinie senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten annähernd senkrecht; Unter direkter Aufsicht erst nach freier Überkopfbewegung üben und bei Schulterdruck stoppen
Quality criteria: Die Unterarme bleiben unten annähernd senkrecht. Unter direkter Aufsicht erst nach freier Überkopfbewegung üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten annähernd senkrecht. Den Griff auf Schulterbreite verkleinern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Überkopfbewegung üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Überkopfbewegung üben und bei Schulterdruck stoppen.
Fallback: Den Griff auf Schulterbreite verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-grip standing shoulder press
Summary: Balance the bar with arms slightly open
Purpose: Balance the bar with arms slightly open
Setup: Stand steady and hold a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
Starting position: Stand steady and hold a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
Ordered execution: 1. Stand steady and hold a light unplated practice bar in front of the shoulders with an overhand grip just outside shoulder width.
2. Keep elbows slightly ahead of the bar and press overhead without leg drive.
3. Lower both ends evenly in front of the face to the shoulder line.
Finish and reset: Lower both ends evenly in front of the face to the shoulder line.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms nearly vertical at the bottom; Require direct supervision and free overhead motion first and stop for shoulder pressure
Quality criteria: Keep forearms nearly vertical at the bottom. Require direct supervision and free overhead motion first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep forearms nearly vertical at the bottom. Narrow the grip to shoulder width.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free overhead motion first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and free overhead motion first and stop for shoulder pressure.
Fallback: Narrow the grip to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, noticeably WIDE grip beyond shoulders on straight bare bar, standing front overhead press and return.'),
  ('named/fir/ezpress-v1.png','8a5e4fafc6cae973a312493a677c85d8e9f9e59cb42beef7a57c5c49c32b7a32',2172,724,'ez barbell anti gravity press','0445','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 12168715-8375-43b4-b287-5930a6771b9a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken mit SZ-Stange im Stand
Summary: Die schräge Griffposition beim Drücken halten
Purpose: Die schräge Griffposition beim Drücken halten
Setup: Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an zwei symmetrischen Schrägen von oben vor den Schultern fassen.
Starting position: Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an zwei symmetrischen Schrägen von oben vor den Schultern fassen.
Ordered execution: 1. Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an zwei symmetrischen Schrägen von oben vor den Schultern fassen.
2. Die Stange mit festen Handgelenken vor dem Gesicht nach oben führen.
3. Beide Enden auf gleicher Höhe wieder zur Vorderseite der Schultern senken.
Finish and reset: Beide Enden auf gleicher Höhe wieder zur Vorderseite der Schultern senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur nach sicherem geradem Drücken unter direkter Aufsicht üben und bei Kippen der Stange abbrechen
Quality criteria: Die Rippen bleiben über dem Becken. Nur nach sicherem geradem Drücken unter direkter Aufsicht üben und bei Kippen der Stange abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den Griff ohne Stange nachstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem geradem Drücken unter direkter Aufsicht üben und bei Kippen der Stange abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem geradem Drücken unter direkter Aufsicht üben und bei Kippen der Stange abbrechen.
Fallback: Den Griff ohne Stange nachstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing EZ bar shoulder press
Summary: Maintain the angled grip throughout the press
Purpose: Maintain the angled grip throughout the press
Setup: Stand tall and hold a light unplated EZ practice bar in front of the shoulders with an overhand grip on matching angles.
Starting position: Stand tall and hold a light unplated EZ practice bar in front of the shoulders with an overhand grip on matching angles.
Ordered execution: 1. Stand tall and hold a light unplated EZ practice bar in front of the shoulders with an overhand grip on matching angles.
2. Guide the bar up in front of the face with steady wrists.
3. Keep both ends level and lower to the front of the shoulders.
Finish and reset: Keep both ends level and lower to the front of the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require direct supervision and a stable straight-bar press first and stop if the bar tips
Quality criteria: Keep ribs over the pelvis. Require direct supervision and a stable straight-bar press first and stop if the bar tips.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Rehearse the grip without the bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable straight-bar press first and stop if the bar tips.
Prerequisites: Understand the stop signal. Require direct supervision and a stable straight-bar press first and stop if the bar tips.
Fallback: Rehearse the grip without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing front shoulder press with distinctive bent zigzag EZ curl bar, press overhead and return.'),
  ('named/fir/roll-v1.png','19ef102a9f76f3cdc0f4669f362825c4bab64e64ac74cdaee5aae1910674783d',2172,724,'barbell rollerout','0084','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b625b8ba-0160-477b-b162-2b0efc6905ef

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Kurzes Ausrollen im Kniestand am Gymnastikball
Summary: Den Rumpf gegen Überstreckung stabilisieren
Purpose: Den Rumpf gegen Überstreckung stabilisieren
Setup: Auf einer rutschfesten Matte knien und beide Unterarme auf einen großen Gymnastikball knapp vor einer Wand legen.
Starting position: Auf einer rutschfesten Matte knien und beide Unterarme auf einen großen Gymnastikball knapp vor einer Wand legen.
Ordered execution: 1. Auf einer rutschfesten Matte knien und beide Unterarme auf einen großen Gymnastikball knapp vor einer Wand legen.
2. Hüfte und Schultern gemeinsam wenige Zentimeter vorverlagern und den Ball sanft bis zur Wand rollen.
3. Mit Druck der Unterarme den Ball zurückholen und wieder hoch knien.
Finish and reset: Mit Druck der Unterarme den Ball zurückholen und wieder hoch knien.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt zwischen Knien und Schultern in einer Linie; Nur nach stabilem Kniestütz unter direkter Aufsicht üben und bei Durchhängen abbrechen
Quality criteria: Die Hüfte bleibt zwischen Knien und Schultern in einer Linie. Nur nach stabilem Kniestütz unter direkter Aufsicht üben und bei Durchhängen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt zwischen Knien und Schultern in einer Linie. Den Wandabstand verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabilem Kniestütz unter direkter Aufsicht üben und bei Durchhängen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach stabilem Kniestütz unter direkter Aufsicht üben und bei Durchhängen abbrechen.
Fallback: Den Wandabstand verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short kneeling stability ball rollout
Summary: Resist trunk extension
Purpose: Resist trunk extension
Setup: Kneel on a nonslip mat and rest both forearms on a large stability ball just short of a wall.
Starting position: Kneel on a nonslip mat and rest both forearms on a large stability ball just short of a wall.
Ordered execution: 1. Kneel on a nonslip mat and rest both forearms on a large stability ball just short of a wall.
2. Move hips and shoulders forward together a few centimetres and gently roll the ball to the wall.
3. Press through the forearms to draw the ball back and return to tall kneeling.
Finish and reset: Press through the forearms to draw the ball back and return to tall kneeling.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips in line with knees and shoulders; Require direct supervision and a steady kneeling plank first and stop for sagging
Quality criteria: Keep hips in line with knees and shoulders. Require direct supervision and a steady kneeling plank first and stop for sagging.
Common mistakes and corrections: Control is lost. → Keep hips in line with knees and shoulders. Reduce the gap to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady kneeling plank first and stop for sagging.
Prerequisites: Understand the stop signal. Require direct supervision and a steady kneeling plank first and stop for sagging.
Fallback: Reduce the gap to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, kneel on mat facing wall, forearms resting on large exercise ball on ground. Lean slightly from knees rolling ball forward to wall then return.'),
  ('named/fir/highroll-v1.png','be1078f991bfaff40e12caccd053ba6c234d9085c09cb9a71075749f95f37b9e',2172,724,'barbell rollerout from bench','0083','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bc47662-2fe1-4a12-9fff-57399d31c64d

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Unterarmgleiten auf der Bank im Kniestand
Summary: Den Rumpf bei erhöhter Armauflage stabilisieren
Purpose: Den Rumpf bei erhöhter Armauflage stabilisieren
Setup: Am kurzen Ende einer standsicheren Flachbank auf einer Matte knien und beide Unterarme auf ein gefaltetes Handtuch auf der Bank legen.
Starting position: Am kurzen Ende einer standsicheren Flachbank auf einer Matte knien und beide Unterarme auf ein gefaltetes Handtuch auf der Bank legen.
Ordered execution: 1. Am kurzen Ende einer standsicheren Flachbank auf einer Matte knien und beide Unterarme auf ein gefaltetes Handtuch auf der Bank legen.
2. Das Tuch längs der Bank ein kleines Stück vorschieben und den Körper ab den Knien mitnehmen.
3. Weit vor dem Bankende umkehren und das Tuch kontrolliert zurückziehen.
Finish and reset: Weit vor dem Bankende umkehren und das Tuch kontrolliert zurückziehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Unterarme bleiben vollständig auf der Bank; Unter direkter Aufsicht zuerst die Gleitfläche testen und bei Rutschen der Bank oder Hohlkreuz stoppen
Quality criteria: Beide Unterarme bleiben vollständig auf der Bank. Unter direkter Aufsicht zuerst die Gleitfläche testen und bei Rutschen der Bank oder Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Unterarme bleiben vollständig auf der Bank. Weniger weit schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht zuerst die Gleitfläche testen und bei Rutschen der Bank oder Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht zuerst die Gleitfläche testen und bei Rutschen der Bank oder Hohlkreuz stoppen.
Fallback: Weniger weit schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling forearm slide on a bench
Summary: Stabilize the trunk with arms elevated
Purpose: Stabilize the trunk with arms elevated
Setup: Kneel on a mat at the short end of a stable flat bench and rest both forearms on a folded towel on top.
Starting position: Kneel on a mat at the short end of a stable flat bench and rest both forearms on a folded towel on top.
Ordered execution: 1. Kneel on a mat at the short end of a stable flat bench and rest both forearms on a folded towel on top.
2. Slide the towel a short way along the bench and lean the body forward from the knees.
3. Reverse well before the far edge and draw the towel back under control.
Finish and reset: Reverse well before the far edge and draw the towel back under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both forearms fully supported on the bench; Test the sliding surface under direct supervision first and stop if the bench shifts or the back arches
Quality criteria: Keep both forearms fully supported on the bench. Test the sliding surface under direct supervision first and stop if the bench shifts or the back arches.
Common mistakes and corrections: Control is lost. → Keep both forearms fully supported on the bench. Shorten the slide.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Test the sliding surface under direct supervision first and stop if the bench shifts or the back arches.
Prerequisites: Understand the stop signal. Test the sliding surface under direct supervision first and stop if the bench shifts or the back arches.
Fallback: Shorten the slide
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on mat facing short end of long flat bench. Forearms resting on folded towel on bench slide slightly forward on towel then return.'),
  ('named/fir/standroll-v1.png','317f648b4b692f3d3a14f483c9ba2601d59256acabc484665fb109abcf267069',2172,724,'barbell standing ab rollerout','0103','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cf925937-41be-4d19-9c2e-736c25fcbc72

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Ballrollen an der Wand im Stand
Summary: Die Körperspannung bei steigender Armhöhe halten
Purpose: Die Körperspannung bei steigender Armhöhe halten
Setup: Im festen Stand beide Unterarme auf Brusthöhe gegen einen großen Gymnastikball an der Wand legen.
Starting position: Im festen Stand beide Unterarme auf Brusthöhe gegen einen großen Gymnastikball an der Wand legen.
Ordered execution: 1. Im festen Stand beide Unterarme auf Brusthöhe gegen einen großen Gymnastikball an der Wand legen.
2. Aus den Sprunggelenken wenig vorlehnen und den Ball mit den Unterarmen eine Handbreit nach oben rollen.
3. Mit gleichmäßigem Druck zurückrollen und aufrichten.
Finish and reset: Mit gleichmäßigem Druck zurückrollen und aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben am Boden; Nur einzeln unter direkter Aufsicht nach sicherem Wandstütz üben und bei Kontaktverlust sofort aufrichten
Quality criteria: Die Fersen bleiben am Boden. Nur einzeln unter direkter Aufsicht nach sicherem Wandstütz üben und bei Kontaktverlust sofort aufrichten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben am Boden. Näher an die Wand treten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherem Wandstütz üben und bei Kontaktverlust sofort aufrichten.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherem Wandstütz üben und bei Kontaktverlust sofort aufrichten.
Fallback: Näher an die Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing ball rollout against a wall
Summary: Maintain body tension as the arms rise
Purpose: Maintain body tension as the arms rise
Setup: Stand steady with both forearms pressing a large stability ball against a wall at chest height.
Starting position: Stand steady with both forearms pressing a large stability ball against a wall at chest height.
Ordered execution: 1. Stand steady with both forearms pressing a large stability ball against a wall at chest height.
2. Lean slightly from the ankles and roll the ball a hand span up with the forearms.
3. Roll down with even pressure and return upright.
Finish and reset: Roll down with even pressure and return upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels down; Practice individually under direct supervision after a secure wall plank and stand upright immediately if contact is lost
Quality criteria: Keep heels down. Practice individually under direct supervision after a secure wall plank and stand upright immediately if contact is lost.
Common mistakes and corrections: Control is lost. → Keep heels down. Step closer to the wall.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure wall plank and stand upright immediately if contact is lost.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure wall plank and stand upright immediately if contact is lost.
Fallback: Step closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Standing facing wall, large exercise ball held between forearms and WALL at chest height off ground. Roll it a little up wall then back down.'),
  ('named/fir/pendlay-v1.png','839cc3a338acdc67f5913f41330a6402e3dbd4a3370355c877912c1cb6abf513',2172,724,'barbell pendlay row','3017','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bacd9866-7d5e-455f-893b-ac687cf839e0

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern mit Zugpause unten
Summary: Jeden Zug aus einer stabilen Vorlage neu beginnen
Purpose: Jeden Zug aus einer stabilen Vorlage neu beginnen
Setup: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien weit aus der Hüfte vorbeugen.
Starting position: Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien weit aus der Hüfte vorbeugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff halten und mit weichen Knien weit aus der Hüfte vorbeugen.
2. Aus ruhigen langen Armen die Stange ohne Schwung zum Oberbauch ziehen.
3. Die Arme ganz senken und vor dem nächsten Zug die Spannung neu aufbauen.
Finish and reset: Die Arme ganz senken und vor dem nächsten Zug die Spannung neu aufbauen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt lang und die Stange schwebt unten frei; Nur einzeln unter direkter Aufsicht nach sicherer Vorlage üben und bei Rundrücken stoppen
Quality criteria: Der Rücken bleibt lang und die Stange schwebt unten frei. Nur einzeln unter direkter Aufsicht nach sicherer Vorlage üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt lang und die Stange schwebt unten frei. Den Oberkörper höher halten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherer Vorlage üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherer Vorlage üben und bei Rundrücken stoppen.
Fallback: Den Oberkörper höher halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over row with a reset at the bottom
Summary: Restart each pull from a stable hinge
Purpose: Restart each pull from a stable hinge
Setup: Hold a light unplated practice bar just outside shoulder width with an overhand grip and hinge deeply with soft knees.
Starting position: Hold a light unplated practice bar just outside shoulder width with an overhand grip and hinge deeply with soft knees.
Ordered execution: 1. Hold a light unplated practice bar just outside shoulder width with an overhand grip and hinge deeply with soft knees.
2. From still long arms pull the bar to the upper abdomen without swinging.
3. Fully lower the arms and reset the brace before pulling again.
Finish and reset: Fully lower the arms and reset the brace before pulling again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the spine long and the bar clear of the ground; Practice individually under direct supervision after a secure hinge and stop if the back rounds
Quality criteria: Keep the spine long and the bar clear of the ground. Practice individually under direct supervision after a secure hinge and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the spine long and the bar clear of the ground. Use a higher torso position.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure hinge and stop if the back rounds.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure hinge and stop if the back rounds.
Fallback: Use a higher torso position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Deep hip hinge throughout, torso nearly horizontal. Overhand straight bare bar hangs in air with straight arms then rows to upper belly and hangs again.'),
  ('named/fir/pin-v1.png','d24c67d45634fa572f536b5adbbd4f063d0ac7d374052868781326fc53c43630',2172,724,'barbell pin presses','1751','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 61a7aa2e-df74-4448-acf2-fe26283b207b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Bodendrücken mit Pause im breiteren Griff
Summary: Die Druckbewegung nach einer ruhigen Pause neu starten
Purpose: Die Druckbewegung nach einer ruhigen Pause neu starten
Setup: Auf einer Matte in Rückenlage die Füße aufstellen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
Starting position: Auf einer Matte in Rückenlage die Füße aufstellen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße aufstellen und eine leichte Übungsstange ohne Scheiben etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
2. Mit körpernahen Ellenbogen senken und bei sanftem Kontakt der Oberarme mit der Matte kurz halten.
3. Über die Brust drücken und die Stange oben gesichert übergeben.
Finish and reset: Über die Brust drücken und die Stange oben gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben senkrecht; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Trockenablauf üben und bei Kippen abbrechen
Quality criteria: Die Unterarme bleiben senkrecht. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Trockenablauf üben und bei Kippen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben senkrecht. Ohne Stange am Boden üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Trockenablauf üben und bei Kippen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Trockenablauf üben und bei Kippen abbrechen.
Fallback: Ohne Stange am Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wider-grip paused floor press
Summary: Restart the press after a quiet pause
Purpose: Restart the press after a quiet pause
Setup: Lie face up on a mat with feet planted and accept a light unplated practice bar over the chest with an overhand grip just outside shoulder width.
Starting position: Lie face up on a mat with feet planted and accept a light unplated practice bar over the chest with an overhand grip just outside shoulder width.
Ordered execution: 1. Lie face up on a mat with feet planted and accept a light unplated practice bar over the chest with an overhand grip just outside shoulder width.
2. Lower with elbows near the sides and pause when upper arms gently touch the mat.
3. Press above the chest and hand the bar back securely at the top.
Finish and reset: Press above the chest and hand the bar back securely at the top.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical; Practice individually with direct spotting and handoff after an unloaded rehearsal and stop for any tilt
Quality criteria: Keep forearms vertical. Practice individually with direct spotting and handoff after an unloaded rehearsal and stop for any tilt.
Common mistakes and corrections: Control is lost. → Keep forearms vertical. Rehearse on the floor without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after an unloaded rehearsal and stop for any tilt.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after an unloaded rehearsal and stop for any tilt.
Fallback: Rehearse on the floor without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face up on floor mat, knees bent, both feet planted, straight bare practice bar held slightly wider than shoulders. Lower until upper arms rest on floor then press above chest.'),
  ('named/fir/rack-v1.png','10a31e3c93beebad80d25d3b068c22abf2596997e0a910fc1a9457f4959272be',2172,724,'barbell rack pull','0074','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5b2f7686-2b34-486e-8498-e6b0950d4d49

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Erhöhtes Anheben des Sandsacks von der Box
Summary: Den Hüftstrecker beim Anheben aus Kniehöhe einsetzen
Purpose: Den Hüftstrecker beim Anheben aus Kniehöhe einsetzen
Setup: Einen leichten Sandsack auf einer standsicheren kniehohen Box platzieren und dicht davor aus Hüfte und Knien beugen.
Starting position: Einen leichten Sandsack auf einer standsicheren kniehohen Box platzieren und dicht davor aus Hüfte und Knien beugen.
Ordered execution: 1. Einen leichten Sandsack auf einer standsicheren kniehohen Box platzieren und dicht davor aus Hüfte und Knien beugen.
2. Den Sack beidseitig sicher fassen und durch Strecken von Hüfte und Knien dicht am Körper aufstehen.
3. Hüfte zurückschieben und den Sack mittig kontrolliert auf die Box setzen.
Finish and reset: Hüfte zurückschieben und den Sack mittig kontrolliert auf die Box setzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben über dem Sack bis zum Abheben; Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Griffverlust sofort absetzen
Quality criteria: Die Schultern bleiben über dem Sack bis zum Abheben. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Griffverlust sofort absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben über dem Sack bis zum Abheben. Nur den Griff und die Startposition üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Griffverlust sofort absetzen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Griffverlust sofort absetzen.
Fallback: Nur den Griff und die Startposition üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Elevated sandbag lift from a box
Summary: Use hip extension to lift from knee height
Purpose: Use hip extension to lift from knee height
Setup: Place a light sandbag on a stable knee-high box and bend the hips and knees close to it.
Starting position: Place a light sandbag on a stable knee-high box and bend the hips and knees close to it.
Ordered execution: 1. Place a light sandbag on a stable knee-high box and bend the hips and knees close to it.
2. Secure the bag on both sides and straighten hips and knees to stand with the bag close.
3. Send the hips back and place the bag gently on the centre of the box.
Finish and reset: Send the hips back and place the bag gently on the centre of the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders over the bag until liftoff; Practice individually under direct supervision after a stable hinge and set down immediately if grip slips
Quality criteria: Keep shoulders over the bag until liftoff. Practice individually under direct supervision after a stable hinge and set down immediately if grip slips.
Common mistakes and corrections: Control is lost. → Keep shoulders over the bag until liftoff. Rehearse just the grip and start position.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable hinge and set down immediately if grip slips.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable hinge and set down immediately if grip slips.
Fallback: Rehearse just the grip and start position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand close to a knee high box, bend to grip one small sandbag on box. Stand tall bag close at thighs. Replace on box.'),
  ('named/fir/bench-v2.png','f9f81ba431bcdb230e308602479f5cea679e37bcb840fcb4984cb8d43efc42e9',2172,724,'barbell wide bench press','0025','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 30877851-dfc7-4056-87ef-67d4a323a31f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Breites Bankdrücken mit Übungsstange
Summary: Die Brustmuskulatur beim kontrollierten Drücken kräftigen
Purpose: Die Brustmuskulatur beim kontrollierten Drücken kräftigen
Setup: Auf einer standsicheren Flachbank mit festen Füßen in Rückenlage eine leichte Übungsstange ohne Scheiben im breiten Obergriff über der Brust übernehmen.
Starting position: Auf einer standsicheren Flachbank mit festen Füßen in Rückenlage eine leichte Übungsstange ohne Scheiben im breiten Obergriff über der Brust übernehmen.
Ordered execution: 1. Auf einer standsicheren Flachbank mit festen Füßen in Rückenlage eine leichte Übungsstange ohne Scheiben im breiten Obergriff über der Brust übernehmen.
2. Mit leicht geöffneten Ellenbogen bis knapp über die Brust senken und kurz anhalten.
3. Gleichmäßig nach oben drücken und die Stange gesichert zurückgeben.
Finish and reset: Gleichmäßig nach oben drücken und die Stange gesichert zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten senkrecht; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Bodendrücken üben und bei Schulterdruck abbrechen
Quality criteria: Die Unterarme bleiben unten senkrecht. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Bodendrücken üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten senkrecht. Auf dem Boden ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Bodendrücken üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Bodendrücken üben und bei Schulterdruck abbrechen.
Fallback: Auf dem Boden ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-grip practice bar bench press
Summary: Strengthen the chest through a controlled press
Purpose: Strengthen the chest through a controlled press
Setup: Lie face up on a stable flat bench with feet planted and accept a light unplated practice bar over the chest in a wide overhand grip.
Starting position: Lie face up on a stable flat bench with feet planted and accept a light unplated practice bar over the chest in a wide overhand grip.
Ordered execution: 1. Lie face up on a stable flat bench with feet planted and accept a light unplated practice bar over the chest in a wide overhand grip.
2. Lower to just above the chest with elbows slightly open and pause briefly.
3. Press up evenly and hand the bar back securely.
Finish and reset: Press up evenly and hand the bar back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical at the bottom; Practice individually with direct spotting and handoff after a stable floor press and stop for shoulder pressure
Quality criteria: Keep forearms vertical at the bottom. Practice individually with direct spotting and handoff after a stable floor press and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep forearms vertical at the bottom. Rehearse on the floor without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable floor press and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable floor press and stop for shoulder pressure.
Fallback: Rehearse on the floor without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face up on flat bench feet planted. Straight bare bar held wide above chest, elbows bend to lower bar just above chest, press up. Use precise side profile. Bar is directly over middle of sternum, well clear of head in every frame. Elbows bend to lower bar to sternum in frame two, then extend. No bar at neck or face.'),
  ('named/fir/reverse-v1.png','30e3fd0f5e46f49cc010389708aa17c791eb5e743252effcdcacbd1c48915851',2172,724,'barbell wide reverse grip bench press horizontal','3QgteDK','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4e875a46-bf67-418e-bb42-bd9ce190b55a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Bankdrücken im breiten Untergriff mit Handtuch
Summary: Den Druckweg mit eng geführten Ellenbogen erlernen
Purpose: Den Druckweg mit eng geführten Ellenbogen erlernen
Setup: Auf einer stabilen Flachbank in Rückenlage die Füße aufstellen und ein Handtuch etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust spannen.
Starting position: Auf einer stabilen Flachbank in Rückenlage die Füße aufstellen und ein Handtuch etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust spannen.
Ordered execution: 1. Auf einer stabilen Flachbank in Rückenlage die Füße aufstellen und ein Handtuch etwas weiter als schulterbreit mit Handflächen zum Gesicht über der Brust spannen.
2. Mit körpernahen Ellenbogen das Tuch langsam zur unteren Brust führen.
3. Das Tuch gleichmäßig wieder über die Brust schieben und gespannt halten.
Finish and reset: Das Tuch gleichmäßig wieder über die Brust schieben und gespannt halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Handgelenkdruck stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Handgelenkdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Bewegung ohne Tuch andeuten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Handgelenkdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Handgelenkdruck stoppen.
Fallback: Die Bewegung ohne Tuch andeuten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide reverse-grip towel bench press
Summary: Learn the press path with tucked elbows
Purpose: Learn the press path with tucked elbows
Setup: Lie face up on a stable flat bench with feet planted and stretch a towel above the chest just outside shoulder width with palms facing the face.
Starting position: Lie face up on a stable flat bench with feet planted and stretch a towel above the chest just outside shoulder width with palms facing the face.
Ordered execution: 1. Lie face up on a stable flat bench with feet planted and stretch a towel above the chest just outside shoulder width with palms facing the face.
2. Keep elbows close to the sides and bring the towel slowly toward the lower chest.
3. Push the towel evenly back above the chest while keeping it taut.
Finish and reset: Push the towel evenly back above the chest while keeping it taut.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually under direct supervision after free forearm rotation and stop for wrist pressure
Quality criteria: Keep wrists straight. Practice individually under direct supervision after free forearm rotation and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Trace the path without the towel.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after free forearm rotation and stop for wrist pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after free forearm rotation and stop for wrist pressure.
Fallback: Trace the path without the towel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face up on bench feet planted. Hold long stretched white towel palms towards face, lower toward chest then extend above chest.'),
  ('named/fir/prone-v1.png','7670a2f3ac42d8fdbbe04d9a25fe5e62569dc4d2a7447608a4e414ab3775e8f6',2172,724,'cambered bar lying row','0248','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d46e1e5-4479-46bc-a80d-fed3d80bc43f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Brustgestütztes Rudern auf der Flachbank
Summary: Den oberen Rücken bei aufliegendem Brustkorb kräftigen
Purpose: Den oberen Rücken bei aufliegendem Brustkorb kräftigen
Setup: Auf einer kippsicheren Flachbank in Bauchlage mit festen Füßen die leichte Übungsstange ohne Scheiben im Obergriff unter der Bank übernehmen.
Starting position: Auf einer kippsicheren Flachbank in Bauchlage mit festen Füßen die leichte Übungsstange ohne Scheiben im Obergriff unter der Bank übernehmen.
Ordered execution: 1. Auf einer kippsicheren Flachbank in Bauchlage mit festen Füßen die leichte Übungsstange ohne Scheiben im Obergriff unter der Bank übernehmen.
2. Mit aufliegendem Brustkorb die Ellenbogen zurückziehen und vor der Bankunterseite stoppen.
3. Die Arme langsam wieder strecken und die Stange gesichert abgeben.
Finish and reset: Die Arme langsam wieder strecken und die Stange gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang; Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Berührung von Bank oder Boden stoppen
Quality criteria: Der Nacken bleibt lang. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Berührung von Bank oder Boden stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang. Ohne Stange rudern.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Berührung von Bank oder Boden stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Übergabe nach Prüfung des freien Stangenwegs üben und bei Berührung von Bank oder Boden stoppen.
Fallback: Ohne Stange rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-supported flat bench row
Summary: Strengthen the upper back with chest support
Purpose: Strengthen the upper back with chest support
Setup: Lie face down on a stable flat bench with feet braced and accept a light unplated practice bar under the bench in an overhand grip.
Starting position: Lie face down on a stable flat bench with feet braced and accept a light unplated practice bar under the bench in an overhand grip.
Ordered execution: 1. Lie face down on a stable flat bench with feet braced and accept a light unplated practice bar under the bench in an overhand grip.
2. Keep the chest supported and draw elbows back stopping short of the underside of the bench.
3. Slowly extend the arms and hand the bar back securely.
Finish and reset: Slowly extend the arms and hand the bar back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Practice individually with a directly supervised handoff after checking bar clearance and stop for bench or floor contact
Quality criteria: Keep the neck long. Practice individually with a directly supervised handoff after checking bar clearance and stop for bench or floor contact.
Common mistakes and corrections: Control is lost. → Keep the neck long. Row without the bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually with a directly supervised handoff after checking bar clearance and stop for bench or floor contact.
Prerequisites: Understand the stop signal. Practice individually with a directly supervised handoff after checking bar clearance and stop for bench or floor contact.
Fallback: Row without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest flat face DOWN on bench throughout. Straight empty bar below bench hangs in hands off ground, draw up just underneath seat, lower.'),
  ('named/fir/back-v1.png','e1dfb08f60050ec82cf06669e16b49472b0ce56a0310698e4dc51f9faf915670',2149,732,'standing behind neck press','0788','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b2fc41ad-c74b-4255-bb3e-080bec5847fe

Category and type: balance-agility; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Stehende Frontführung mit breitem Handtuch
Summary: Den Schulterweg vor dem Kopf kontrollieren
Purpose: Den Schulterweg vor dem Kopf kontrollieren
Setup: Aufrecht stehen und ein Handtuch mit weitem Obergriff vor den Schlüsselbeinen spannen.
Starting position: Aufrecht stehen und ein Handtuch mit weitem Obergriff vor den Schlüsselbeinen spannen.
Ordered execution: 1. Aufrecht stehen und ein Handtuch mit weitem Obergriff vor den Schlüsselbeinen spannen.
2. Das Tuch in einem kleinen Bogen vor dem Gesicht bis knapp über die Stirn schieben.
3. Den Weg vor dem Kopf umkehren und das Tuch wieder vor der Brust spannen.
Finish and reset: Den Weg vor dem Kopf umkehren und das Tuch wieder vor der Brust spannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch bleibt immer sichtbar; Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen
Quality criteria: Das Tuch bleibt immer sichtbar. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch bleibt immer sichtbar. Auf Augenhöhe umkehren.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Armhebung üben und bei Nackendruck stoppen.
Fallback: Auf Augenhöhe umkehren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing wide towel press in front
Summary: Control the shoulder path in front of the head
Purpose: Control the shoulder path in front of the head
Setup: Stand tall and stretch a towel in a wide overhand grip in front of the collarbones.
Starting position: Stand tall and stretch a towel in a wide overhand grip in front of the collarbones.
Ordered execution: 1. Stand tall and stretch a towel in a wide overhand grip in front of the collarbones.
2. Push the towel in a shallow arc in front of the face to just above the forehead.
3. Reverse in front of the head and tension the towel again at chest level.
Finish and reset: Reverse in front of the head and tension the towel again at chest level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the towel in view throughout; Practice individually under direct supervision after a free arm raise and stop for neck pressure
Quality criteria: Keep the towel in view throughout. Practice individually under direct supervision after a free arm raise and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the towel in view throughout. Reverse at eye level.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a free arm raise and stop for neck pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a free arm raise and stop for neck pressure.
Fallback: Reverse at eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing wide grip holding white towel in front of collarbones, raise just above forehead then return in front.'),
  ('named/fir/cleanpress-v1.png','86ab6c0ccd3545a6519ce04979e72a03f5d7b1e7b2f7f969230e0e7b5aeb320b',2172,724,'barbell clean and press','0028','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0399872d-0b29-4071-a7e9-90d279066363

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Umsetzen aus dem Hang mit getrenntem Frontdrücken
Summary: Schulteraufnahme und anschließendes Drücken verbinden
Purpose: Schulteraufnahme und anschließendes Drücken verbinden
Setup: Eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schultern am oberen Oberschenkel halten und die Hüfte leicht beugen.
Starting position: Eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schultern am oberen Oberschenkel halten und die Hüfte leicht beugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben im Obergriff knapp außerhalb der Schultern am oberen Oberschenkel halten und die Hüfte leicht beugen.
2. Hüfte und Knie zügig strecken und die Stange körpernah mit vorgeführten Ellenbogen auf den Schultern aufnehmen.
3. Stabil aufstehen und erst nach einer Pause vor dem Gesicht über Kopf drücken und über die Schultern zurückführen.
Finish and reset: Stabil aufstehen und erst nach einer Pause vor dem Gesicht über Kopf drücken und über die Schultern zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben bei der Druckphase ruhig; Nur einzeln unter direkter Fachaufsicht nach sicherem Umsetzen und Drücken üben und bei instabiler Aufnahme abbrechen
Quality criteria: Die Füße bleiben bei der Druckphase ruhig. Nur einzeln unter direkter Fachaufsicht nach sicherem Umsetzen und Drücken üben und bei instabiler Aufnahme abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben bei der Druckphase ruhig. Beide Bewegungen getrennt ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem Umsetzen und Drücken üben und bei instabiler Aufnahme abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem Umsetzen und Drücken üben und bei instabiler Aufnahme abbrechen.
Fallback: Beide Bewegungen getrennt ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hang clean with a separate strict press
Summary: Link the shoulder catch to a subsequent press
Purpose: Link the shoulder catch to a subsequent press
Setup: Hold a light unplated practice bar at the upper thighs with an overhand grip just outside the shoulders and hinge slightly.
Starting position: Hold a light unplated practice bar at the upper thighs with an overhand grip just outside the shoulders and hinge slightly.
Ordered execution: 1. Hold a light unplated practice bar at the upper thighs with an overhand grip just outside the shoulders and hinge slightly.
2. Extend hips and knees briskly and keep the bar close as the elbows come forward to receive it on the shoulders.
3. Stand steady and pause before pressing overhead in front of the face and returning via the shoulders.
Finish and reset: Stand steady and pause before pressing overhead in front of the face and returning via the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet still during the press; Practice individually under direct specialist supervision after secure cleans and presses and stop for an unstable catch
Quality criteria: Keep the feet still during the press. Practice individually under direct specialist supervision after secure cleans and presses and stop for an unstable catch.
Common mistakes and corrections: Control is lost. → Keep the feet still during the press. Rehearse both movements separately without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after secure cleans and presses and stop for an unstable catch.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after secure cleans and presses and stop for an unstable catch.
Fallback: Rehearse both movements separately without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing straight bare bar at upper thighs. Clean to front shoulders with elbows forward, then press overhead.'),
  ('named/fir/snatchone-v1.png','15812bdcb23f90f527e662338595f1329f262b96c221955aa66f58ba321f0ed5',2149,732,'barbell one arm snatch','0067','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fadccdd7-01ca-4343-b7ab-15cb81019b67

Category and type: balance-agility; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmige Reißbewegung mit Softball
Summary: Den einarmigen Weg in die Überkopfposition koordinieren
Purpose: Den einarmigen Weg in die Überkopfposition koordinieren
Setup: Im stabilen Stand einen kleinen leichten Softball mit einer Hand am Oberschenkel halten und Knie und Hüfte etwas beugen.
Starting position: Im stabilen Stand einen kleinen leichten Softball mit einer Hand am Oberschenkel halten und Knie und Hüfte etwas beugen.
Ordered execution: 1. Im stabilen Stand einen kleinen leichten Softball mit einer Hand am Oberschenkel halten und Knie und Hüfte etwas beugen.
2. Die Beine strecken und den Ball körpernah hochführen und mit leicht gebeugten Knien am langen Arm über der Schulter stabilisieren.
3. Aufrichten und den Ball langsam über die Schulter zurückführen und die Seite wechseln.
Finish and reset: Aufrichten und den Ball langsam über die Schulter zurückführen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Ball durchgehend festhalten; Nur einzeln unter direkter Fachaufsicht nach stabilem Überkopfhalt üben und bei seitlichem Ausweichen abbrechen
Quality criteria: Den Ball durchgehend festhalten. Nur einzeln unter direkter Fachaufsicht nach stabilem Überkopfhalt üben und bei seitlichem Ausweichen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Ball durchgehend festhalten. Den Weg ohne Ball nachzeichnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach stabilem Überkopfhalt üben und bei seitlichem Ausweichen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach stabilem Überkopfhalt üben und bei seitlichem Ausweichen abbrechen.
Fallback: Den Weg ohne Ball nachzeichnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm soft ball snatch drill
Summary: Coordinate a one-arm path into overhead support
Purpose: Coordinate a one-arm path into overhead support
Setup: Stand steady with a small light soft ball in one hand at the thigh and bend hips and knees slightly.
Starting position: Stand steady with a small light soft ball in one hand at the thigh and bend hips and knees slightly.
Ordered execution: 1. Stand steady with a small light soft ball in one hand at the thigh and bend hips and knees slightly.
2. Straighten the legs and guide the ball close to the body then stabilize it above the shoulder with a long arm and softly bent knees.
3. Stand upright and lower the ball slowly via the shoulder before switching sides.
Finish and reset: Stand upright and lower the ball slowly via the shoulder before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold the ball throughout; Practice individually under direct specialist supervision after a stable overhead hold and stop for sideways lean
Quality criteria: Hold the ball throughout. Practice individually under direct specialist supervision after a stable overhead hold and stop for sideways lean.
Common mistakes and corrections: Control is lost. → Hold the ball throughout. Trace the path without the ball.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a stable overhead hold and stop for sideways lean.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a stable overhead hold and stop for sideways lean.
Fallback: Trace the path without the ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small red softball in right hand at thigh in shallow hinge, extend up, receive ball above right shoulder in slight squat then stand tall.'),
  ('named/fir/clean-v1.png','4409526da2d824c4525d3c1eb5e3fb1cd38c786a9f77896698435e5666435501',2172,724,'power clean','0648','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4771068e-b698-4fff-a791-3a5a5d7ceb3f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Trapezmuskel / Trapezius

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Umsetzen aus dem Hang in die Frontkniebeuge
Summary: Die Schulteraufnahme mit der Kniebeuge abstimmen
Purpose: Die Schulteraufnahme mit der Kniebeuge abstimmen
Setup: Eine leichte Übungsstange ohne Scheiben im Obergriff etwas weiter als schulterbreit am oberen Oberschenkel halten und die Hüfte leicht beugen.
Starting position: Eine leichte Übungsstange ohne Scheiben im Obergriff etwas weiter als schulterbreit am oberen Oberschenkel halten und die Hüfte leicht beugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben im Obergriff etwas weiter als schulterbreit am oberen Oberschenkel halten und die Hüfte leicht beugen.
2. Aus Hüfte und Knien zügig strecken und unter die körpernahe Stange gehen und sie mit hohen Ellenbogen vorn auf den Schultern in der Kniebeuge aufnehmen.
3. Aus der sicheren Tiefe aufstehen und die Stange kontrolliert zum Oberschenkel zurückbringen.
Finish and reset: Aus der sicheren Tiefe aufstehen und die Stange kontrolliert zum Oberschenkel zurückbringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen in Richtung der Fußspitzen; Nur einzeln unter direkter Fachaufsicht nach sicherer Frontkniebeuge und hoher Aufnahme üben und bei sinkenden Ellenbogen abbrechen
Quality criteria: Die Knie zeigen in Richtung der Fußspitzen. Nur einzeln unter direkter Fachaufsicht nach sicherer Frontkniebeuge und hoher Aufnahme üben und bei sinkenden Ellenbogen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen in Richtung der Fußspitzen. Die Aufnahme in kleiner Kniebeuge üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Frontkniebeuge und hoher Aufnahme üben und bei sinkenden Ellenbogen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Frontkniebeuge und hoher Aufnahme üben und bei sinkenden Ellenbogen abbrechen.
Fallback: Die Aufnahme in kleiner Kniebeuge üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hang squat clean
Summary: Coordinate the shoulder catch with the squat
Purpose: Coordinate the shoulder catch with the squat
Setup: Hold a light unplated practice bar at the upper thighs in an overhand grip just outside shoulder width and hinge slightly.
Starting position: Hold a light unplated practice bar at the upper thighs in an overhand grip just outside shoulder width and hinge slightly.
Ordered execution: 1. Hold a light unplated practice bar at the upper thighs in an overhand grip just outside shoulder width and hinge slightly.
2. Extend hips and knees briskly and move under the close bar to receive it on the front shoulders with elbows high in a squat.
3. Stand from a secure depth and guide the bar back to the thighs.
Finish and reset: Stand from a secure depth and guide the bar back to the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees toward the toes; Practice individually under direct specialist supervision after a secure front squat and high catch and stop if elbows drop
Quality criteria: Track knees toward the toes. Practice individually under direct specialist supervision after a secure front squat and high catch and stop if elbows drop.
Common mistakes and corrections: Control is lost. → Track knees toward the toes. Practice a shallow catch.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure front squat and high catch and stop if elbows drop.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure front squat and high catch and stop if elbows drop.
Fallback: Practice a shallow catch
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Light straight practice bar at thighs, catch at FRONT shoulders elbows forward in squat, stand with bar on front shoulders.'),
  ('named/fir/snatch-v1.png','e2c5a73fb3015fe7b16a8142e3f635cb9859da6c2aea7de9e3dd40c836cf0cee',2172,724,'snatch pull','0776','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21b4e3f0-7498-4500-b5e1-6ae955157a9a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Reißen aus dem Hang mit Aufnahme in der Kniebeuge
Summary: Die Überkopfaufnahme in der Kniebeuge stabilisieren
Purpose: Die Überkopfaufnahme in der Kniebeuge stabilisieren
Setup: Eine leichte Übungsstange ohne Scheiben im weiten Obergriff an der Hüftfalte halten und die Hüfte leicht beugen.
Starting position: Eine leichte Übungsstange ohne Scheiben im weiten Obergriff an der Hüftfalte halten und die Hüfte leicht beugen.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben im weiten Obergriff an der Hüftfalte halten und die Hüfte leicht beugen.
2. Hüfte und Knie zügig strecken und unter die körpernah geführte Stange in eine sichere Kniebeuge gehen und sie mit langen Armen über Kopf stabilisieren.
3. Mit der Stange über der Fußmitte aufstehen und sie nach Anleitung kontrolliert zurückführen.
Finish and reset: Mit der Stange über der Fußmitte aufstehen und sie nach Anleitung kontrolliert zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nur so tief gehen wie die Stange ruhig bleibt; Nur einzeln unter direkter Fachaufsicht nach sicherem Reißen und Überkopfkniebeugen üben und bei instabiler Aufnahme abbrechen
Quality criteria: Nur so tief gehen wie die Stange ruhig bleibt. Nur einzeln unter direkter Fachaufsicht nach sicherem Reißen und Überkopfkniebeugen üben und bei instabiler Aufnahme abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Nur so tief gehen wie die Stange ruhig bleibt. Die Aufnahme ohne Stange proben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem Reißen und Überkopfkniebeugen üben und bei instabiler Aufnahme abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem Reißen und Überkopfkniebeugen üben und bei instabiler Aufnahme abbrechen.
Fallback: Die Aufnahme ohne Stange proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hang snatch with a squat catch
Summary: Stabilize an overhead catch in a squat
Purpose: Stabilize an overhead catch in a squat
Setup: Hold a light unplated practice bar in a wide overhand grip at the hip crease and hinge slightly.
Starting position: Hold a light unplated practice bar in a wide overhand grip at the hip crease and hinge slightly.
Ordered execution: 1. Hold a light unplated practice bar in a wide overhand grip at the hip crease and hinge slightly.
2. Extend hips and knees briskly and move under the close bar into a secure squat with long arms holding the bar steady overhead.
3. Stand with the bar over midfoot and lower it under coaching guidance.
Finish and reset: Stand with the bar over midfoot and lower it under coaching guidance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Descend only as far as the bar stays steady; Practice individually under direct specialist supervision after secure snatches and overhead squats and stop for an unstable catch
Quality criteria: Descend only as far as the bar stays steady. Practice individually under direct specialist supervision after secure snatches and overhead squats and stop for an unstable catch.
Common mistakes and corrections: Control is lost. → Descend only as far as the bar stays steady. Rehearse the catch without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after secure snatches and overhead squats and stop for an unstable catch.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after secure snatches and overhead squats and stop for an unstable catch.
Fallback: Rehearse the catch without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Snatch. Wide grip straight bare bar at hip crease, catch bar overhead in squat with arms straight, stand with bar overhead.'),
  ('named/fir/jerk-v1.png','8fa071db00f5e546c5617088d3074a628c80b437e3f98ff053c67a92fde67c4e',2172,724,'squat jerk','0786','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6f31e6b0-d153-4fd1-88e0-cd2013446f11

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Fangen / Catch, Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Ausfallschritt beim Ausstoßen mit Handtuch
Summary: Die Schrittstellung und Rückkehr beim Ausstoßen koordinieren
Purpose: Die Schrittstellung und Rückkehr beim Ausstoßen koordinieren
Setup: Auf einer freien ebenen Fläche ein Handtuch etwas weiter als schulterbreit vor den Schultern spannen und die Knie kurz beugen.
Starting position: Auf einer freien ebenen Fläche ein Handtuch etwas weiter als schulterbreit vor den Schultern spannen und die Knie kurz beugen.
Ordered execution: 1. Auf einer freien ebenen Fläche ein Handtuch etwas weiter als schulterbreit vor den Schultern spannen und die Knie kurz beugen.
2. Aus den Beinen strecken und in eine stabile Schrittstellung wechseln und das Tuch über Kopf halten.
3. Den vorderen Fuß etwas zurücknehmen und mit dem hinteren Fuß aufschließen und erst im Parallelstand das Tuch senken.
Finish and reset: Den vorderen Fuß etwas zurücknehmen und mit dem hinteren Fuß aufschließen und erst im Parallelstand das Tuch senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das hintere Knie bleibt deutlich über dem Boden; Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand und Überkopfhalt üben und bei Gleichgewichtsverlust abbrechen
Quality criteria: Das hintere Knie bleibt deutlich über dem Boden. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand und Überkopfhalt üben und bei Gleichgewichtsverlust abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das hintere Knie bleibt deutlich über dem Boden. Nur die Schritte langsam üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand und Überkopfhalt üben und bei Gleichgewichtsverlust abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem Schrittstand und Überkopfhalt üben und bei Gleichgewichtsverlust abbrechen.
Fallback: Nur die Schritte langsam üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Towel split jerk footwork
Summary: Coordinate the split stance and recovery in a jerk
Purpose: Coordinate the split stance and recovery in a jerk
Setup: On clear level ground stretch a towel just outside shoulder width in front of the shoulders and dip the knees briefly.
Starting position: On clear level ground stretch a towel just outside shoulder width in front of the shoulders and dip the knees briefly.
Ordered execution: 1. On clear level ground stretch a towel just outside shoulder width in front of the shoulders and dip the knees briefly.
2. Drive through the legs and move into a stable split stance holding the towel overhead.
3. Step the front foot partly back and bring the rear foot in then lower the towel only with feet parallel.
Finish and reset: Step the front foot partly back and bring the rear foot in then lower the towel only with feet parallel.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the rear knee well clear of the ground; Practice individually under direct specialist supervision after a steady split stance and overhead hold and stop for loss of balance
Quality criteria: Keep the rear knee well clear of the ground. Practice individually under direct specialist supervision after a steady split stance and overhead hold and stop for loss of balance.
Common mistakes and corrections: Control is lost. → Keep the rear knee well clear of the ground. Practice the steps slowly on their own.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a steady split stance and overhead hold and stop for loss of balance.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a steady split stance and overhead hold and stop for loss of balance.
Fallback: Practice the steps slowly on their own
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Towel at front shoulders in slight knee bend, front-back split stance rear knee high off ground towel overhead, feet together towel overhead.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (130,'outdoor_barbell');

COMMIT;
