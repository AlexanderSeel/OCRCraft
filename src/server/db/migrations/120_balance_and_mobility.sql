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

INSERT INTO equipment (seed_key,name_de,name_en,quantity_available)
SELECT 'hand-towel','Handtuch','Hand towel',0
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key='hand-towel')
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name='assisted standing triceps extension (with towel)');

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('assisted hanging knee raise','300966149a140071d65c312a9d77b1d8b2902612924bf1e9d6d371869f94944f','0011','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted hanging knee raise with throw down','ac1548aee6ed54aaa20e271b16fdc1fe4ac0a9b30a3e4dfa731c52146176c013','0010','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted lying calves stretch','dd2fe9ef744b3cf533698dc8adf3d530ba1d6a1ebecd34a246c2102cd4ffa6e6','1708','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted lying glutes stretch','4ace6053ad4cdacadc089b18e7694dc123b7cd1197d668b5918686d635e9504e','1709','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted lying gluteus and piriformis stretch','e00021750a519fcd93875ef38b03225d9fbb810df52491b6343d3339691e5ed2','1710','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted lying leg raise with lateral throw down','f880e7c92e09d37082d01f73a078e5b37c9d9d5a4372b4b7c90e4b1b16e086dd','0012','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted prone lying quads stretch','227713f01cac9f54088c66402c927cb3c4084eeb023933539dff7c4781c0ed20','1713','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted prone rectus femoris stretch','04b2f81466c8d0a0181d0179684ddb049a08986912fd9b27ea3465a6e8f4aed9','1714','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted side lying adductor stretch','0d3985d72cb9ea9478c7476c28f29ed67c7605bcba1f2b62523bbffe3fb601df','1712','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted sit-up','c8710787e2cf70f176ae11ef53fa71487a108fad5a32387b0704247a1e15ca63','1758','external-assisted',NULL,'approved','resistance-band','low'),
  ('assisted standing triceps extension (with towel)','efea74ee5ac860e17968422fc8391a66213073f35e97eb5d4243aefab289eae6','0018','external-assisted',NULL,'approved','resistance-band','low'),
  ('back extension on exercise ball','0dce9137ed59fe08c4efaa305ebd2d1a8fcab24e04ef2c4bff5a5fbf0938578e','1314','external-stability-ball',NULL,'approved','mat','low'),
  ('behind head chest stretch','c7d32d9d9081567ffa1491967fb44876f318749a968a4e17b03fd31d4d49a545','1259','external-assisted',NULL,'approved','resistance-band','low'),
  ('chest stretch with exercise ball','9a277d18354fe770ae78996755f52d89122daba91b798927123517a7b47f8407','1272','external-stability-ball',NULL,'approved','mat','low'),
  ('crunch (on stability ball)','f5454ad09cad961ed64ea5e1416eebdc897821362e54eae7209863fa294d6667','0271','external-stability-ball',NULL,'approved','mat','low'),
  ('crunch (on stability ball, arms straight)','f368e665cdd7da66856c69be82df2fe11adf15b2517f170c0e1c61e439c76d94','0272','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball alternating arm ups','baa3148068e32a71c729ba1405b51ee63d09bf1ea289e5068788a3b166152ad5','1332','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball alternating arm ups with fast','afdd056244671b8089f225a3d016e8eabe8ecd4dd55eda6a3e0adb9ba75876df','b5uBMv2','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball back extension with arms extended','58d67c3373d9ad750ba4f0bf7dd8946b943cc0bfc6e99f61714dff2e08813a6f','1333','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball back extension with hands behind head','1130b00e6106d29cd87863d89d614c5aecb20a66856d7e63cf6d68f1972b5d10','1334','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball back extension with knees off ground','bed3f7a589f71c0e2b89c8407e757844c02276633a5c17e18de21190bee827a1','1335','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball back extension with rotation','afead73e6d6f809e68446aa0b5d22e1e5c671866457109950660cead3ae878c5','1336','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball hip flexor stretch pointed','fd00d5de7d86cbdcc203b4aa74be6427e4fdd0df92684da8073dcd0c41b9ed4d','1559','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball hug','426ae4f86975209a4fa12f97a74dbf57f0340f34514da9fa6de131516080bb0b','1338','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball lat stretch','2177f50d10db5779dd176774372aff215eca61d00ff240dff713085404088221','1339','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball lower back stretch (pyramid)','0aee5fed2e7c764de4985bd123f43b205ca1bdcb7b7d8456f89a7e67d728691e','1341','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball lying side lat stretch','4779c9fdcf021101f1dd1c084db1aa72d60db05fcbfa3406f220cfe20db1a82b','1342','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball one leg prone lower body rotation fierce','796ebf0db4146903a3bbaf5fd4cb7b7d8e977a4546619e145d2a1ea4009642b7','kKYTkjJ','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball one legged diagonal kick hamstring curl','f27c9f926ec4cd9e854cf6bd3646dc6aa4c4bcde94753e3c706a401a70036c67','1417','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball pike push up','95b07d61afe43f15b314a50f067d1ed5a55c79f481419679081f914915fb2e2a','1296','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball prone leg raise','573b7b842395dfe550cb87cb3ee52c291ad71cf73e76ec7c04d92a078672ded0','1343','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball seated hamstring stretch','a9cfa1ab983545a0cb14c909d1b7d73379ebb338e67b970bf7122f6c620a200f','1560','external-stability-ball',NULL,'approved','mat','low'),
  ('exercise ball seated triceps stretch wide','2ac28fb735cd8d1511362faf85127fcd7d8aeaf5a691c8e09229e11a13c54f33','1745','external-stability-ball',NULL,'approved','mat','low'),
  ('flexible assisted prone hamstring','3a19cfd69ee97d0e3cf25b809887768e21ca5f7c20092157c2aff32bb1a980d1','0016','external-assisted',NULL,'approved','resistance-band','low'),
  ('isolation assisted seated pectoralis major stretch with stability ball','8be0e494fa4c5673174e3b2e1c505fee90356c72c4415460d5c8b76c3d07e0c9','Aj9vWh7','external-assisted',NULL,'approved','resistance-band','low'),
  ('narrow push-up on exercise ball','08a990577611d1e0deeac8ffa74089c682f19ba829f9616970c58fb296443f83','2328','external-stability-ball',NULL,'approved','mat','low'),
  ('prone twist on stability ball','52cc9ee6515975dc48f73139246c5dbd37a2086f43e445de3c832509605cb6a8','1707','external-stability-ball',NULL,'approved','mat','low'),
  ('pull-in (on stability ball)','eba3d7aacafe983275f386ec25c2d71c9d59e11714b85847952ecf6e4e5e1e2c','0650','external-stability-ball',NULL,'approved','mat','low'),
  ('push up on bosu ball with improved','82b4d3bf35f323879b2a44f5f3268b81af9ca5d50e2cb43793ed3002ac001cee','P7zSvul','external-bosu-ball',NULL,'approved','mat','low'),
  ('push-up (bosu ball)','8ce7bcb53615cec62434d41eaf16a2b3b98c40802b811f86bcc695a0d60b9fa3','0653','external-bosu-ball',NULL,'approved','mat','low'),
  ('push-up (on stability ball)','a1ae00ba0e890239ab49b5fe80a89fa28a788522c46f47583f96cb31bc2eadae','0655','external-stability-ball',NULL,'approved','mat','low'),
  ('reverse hyper extension (on stability ball)','1fffaf9c8dda59a53655b520c352afa6c54eb937055967f579e4b6c41a7929bf','0675','external-stability-ball',NULL,'approved','mat','low'),
  ('roller back stretch','97481d459585fd29a3815df96a876a8684d516ee47824b2a573b29a825fcf955','2208','external-roller',NULL,'catalog','mat','low'),
  ('roller body saw','7e44c5fa04d88c5a4565e2bf12f6d5ab6a30b1dc648a8642ee7c117478e8eab5','2204','external-roller',NULL,'catalog','mat','low'),
  ('roller hip lat stretch','32b96677289a38a827a247c160ac61b56a437db2679d01748b3192e414d68ce5','0L2KwtI','external-roller',NULL,'catalog','mat','low'),
  ('roller hip stretch','97740f1d03f9a15f7f217c877604671a4ab4fcc0d1b5562161db606a39c44e72','2202','external-roller',NULL,'catalog','mat','low'),
  ('roller reverse crunch','53fafdf10c458b0be7c647260a7a47d4a71754838d8c1da39753871e05c25e3d','2206','external-roller',NULL,'catalog','mat','low'),
  ('roller seated single leg shoulder flexor depresor retractor','df5f6c071b2ae254f1738b6a2a9604516f1dc5585bd552943bbe19a11d9b424d','2203','external-roller',NULL,'catalog','mat','low'),
  ('roller side lat stretch','e888df886c5ce8e846afad1c685fad1ff54c5e209add8c9afdfbca9ca839061d','2207','external-roller',NULL,'catalog','mat','low'),
  ('squat on bosu ball','bf492604987b42c9b07f025f3b202790f604ceda7d242a7778e116787eba69b5','1705','external-bosu-ball',NULL,'approved','mat','low'),
  ('stability ball crunch (full range hands behind head)','e087a0ad34d63751f99928f6e317d9e573e615c87efb193bf58474748a22c409','2297','external-stability-ball',NULL,'approved','mat','low'),
  ('standing wheel rollerout','3e77a528fbb10bd6be78afaf33b6a2abfa31b836385bb69db74b3cbc2e9bbbf4','0796','external-wheel-roller',NULL,'approved','mat','low'),
  ('wheel rollerout','dbfee4e402041462958e07865084235c82c9c2f77d4fc638bbee0a7c43e9c9f6','0857','external-wheel-roller',NULL,'approved','mat','low')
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
  ('Hanging Knee Raise','6afac191777279b0dc39d266f056463f7a268609a37b4598e7dba3dea1c6b8ef','hanging-knee-raise',12,'pullup-bar')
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
  ('assisted lying glutes stretch','assisted lying gluteus and piriformis stretch','Gleiche Rückenlage, Knöchel über dem anderen Oberschenkel und identischer Griff an der Oberschenkelrückseite.'),
  ('assisted prone lying quads stretch','assisted prone rectus femoris stretch','Beide Texte dehnen die Oberschenkelvorderseite in Bauchlage mit gleichseitigem Griff zum Fuß. Nur die Startseite wechselt.'),
  ('back extension on exercise ball','exercise ball back extension with knees off ground','Gleicher Ball unter der Hüfte, Füße an der Wand und Aufrichten bis zur Linie Kopf–Fersen. Die Knie haben in beiden Abläufen keinen Bodenkontakt.'),
  ('crunch (on stability ball)','crunch (on stability ball, arms straight)','Beide Sprachfassungen beschreiben verschränkte Arme oder Hände am Kopf und dasselbe Aufrollen. Gestreckte Arme kommen nur im Titel vor.'),
  ('exercise ball alternating arm ups','exercise ball alternating arm ups with fast','Der Zusatz schnell ändert weder Sitz, Griff noch Bewegungsweg. Beide Fassungen verlangen langsames Heben und Senken.'),
  ('push-up (bosu ball)','push up on bosu ball with improved','Gleicher Liegestütz am Rand der umgedrehten Halbkugel. Der Zusatz verbessert benennt keine abweichende Position.'),
  ('chest stretch with exercise ball','isolation assisted seated pectoralis major stretch with stability ball','In beiden Texten wird im Sitz ein Ball von vorn zur Brust geführt. Der Zusatz isoliert beschreibt keine eigene Bewegung.'),
  ('exercise ball back extension with rotation','prone twist on stability ball','Gleiche Bauchlage auf dem Ball, Füße am Boden und abwechselnde kleine Drehung des angehobenen Oberkörpers.'),
  ('Hanging Knee Raise','assisted hanging knee raise','Laut beiden Sprachfassungen beidbeiniges Knieheben an der Stange ohne Hilfsperson, Band oder Maschine. Die Vereinskarte enthält den kontrollierten Ablauf.')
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
  ('openchest','1259','behind head chest stretch','c7d32d9d9081567ffa1491967fb44876f318749a968a4e17b03fd31d4d49a545',6,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','chest,shoulders,upper-back','bilateral','transverse',1,'','low','low','low'),
  ('toesback','1708','assisted lying calves stretch','dd2fe9ef744b3cf533698dc8adf3d530ba1d6a1ebecd34a246c2102cd4ffa6e6',6,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','calves,ankles-feet,tibialis','alternating','sagittal',1,'mat','low','low','low'),
  ('fourfloor','1709','assisted lying glutes stretch','4ace6053ad4cdacadc089b18e7694dc123b7cd1197d668b5918686d635e9504e',9,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','glutes,hips','alternating','multiplanar',1,'mat','low','low','low'),
  ('heelhold','1713','assisted prone lying quads stretch','227713f01cac9f54088c66402c927cb3c4084eeb023933539dff7c4781c0ed20',10,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','quadriceps,hip-flexors','alternating','sagittal',1,'mat','low','low','low'),
  ('innerside','1712','assisted side lying adductor stretch','0d3985d72cb9ea9478c7476c28f29ed67c7605bcba1f2b62523bbffe3fb601df',12,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','adductors,hips','alternating','frontal',1,'mat,box','low','medium','low'),
  ('heelbend','0016','flexible assisted prone hamstring','3a19cfd69ee97d0e3cf25b809887768e21ca5f7c20092157c2aff32bb1a980d1',6,'warmup','skill','balance-agility','coordination,strength_endurance','mobility,brace','hamstrings,glutes,core','alternating','sagittal',1,'mat','low','low','low'),
  ('curlassist','1758','assisted sit-up','c8710787e2cf70f176ae11ef53fa71487a108fad5a32387b0704247a1e15ca63',10,'main','strength','core','strength_endurance,strength','brace','abs,core,hip-flexors','bilateral','sagittal',1,'mat','low','low','low'),
  ('sidetilt','0012','assisted lying leg raise with lateral throw down','f880e7c92e09d37082d01f73a078e5b37c9d9d5a4372b4b7c90e4b1b16e086dd',14,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,core,hips','alternating','transverse',1,'mat','low','medium','low'),
  ('lowerslow','0010','assisted hanging knee raise with throw down','ac1548aee6ed54aaa20e271b16fdc1fe4ac0a9b30a3e4dfa731c52146176c013',18,'main','strength','grip-rig','grip,strength','hang,brace','abs,hip-flexors,forearms-grip,lats,shoulders','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('towelpress','0018','assisted standing triceps extension (with towel)','efea74ee5ac860e17968422fc8391a66213073f35e97eb5d4243aefab289eae6',14,'main','strength','strength','strength','push,brace','triceps,upper-arms,shoulders,forearms-grip','alternating','sagittal',1,'hand-towel','low','medium','low'),
  ('ballopen','1272','chest stretch with exercise ball','9a277d18354fe770ae78996755f52d89122daba91b798927123517a7b47f8407',10,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','chest,shoulders,upper-back','bilateral','sagittal',1,'external-stability-ball,box','low','low','low'),
  ('huground','1338','exercise ball hug','426ae4f86975209a4fa12f97a74dbf57f0340f34514da9fa6de131516080bb0b',8,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','upper-back,shoulders,lats','bilateral','sagittal',1,'external-stability-ball,mat','low','low','low'),
  ('kneelhip','1559','exercise ball hip flexor stretch pointed','fd00d5de7d86cbdcc203b4aa74be6427e4fdd0df92684da8073dcd0c41b9ed4d',12,'cooldown','mobility','mobility','mobility,recovery','lunge,stretch','hip-flexors,quadriceps,glutes,hips','alternating','sagittal',1,'external-stability-ball,mat,wall','low','medium','low'),
  ('sidelean','1339','exercise ball lat stretch','2177f50d10db5779dd176774372aff215eca61d00ff240dff713085404088221',14,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','lats,obliques,shoulders','alternating','frontal',1,'external-stability-ball,wall','low','medium','low'),
  ('ballslide','1341','exercise ball lower back stretch (pyramid)','0aee5fed2e7c764de4985bd123f43b205ca1bdcb7b7d8456f89a7e67d728691e',10,'cooldown','mobility','mobility','mobility,recovery','stretch,hinge','lats,upper-back,lower-back,shoulders','bilateral','sagittal',1,'external-stability-ball,mat','low','low','low'),
  ('sideground','1342','exercise ball lying side lat stretch','4779c9fdcf021101f1dd1c084db1aa72d60db05fcbfa3406f220cfe20db1a82b',12,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','lats,obliques,shoulders','alternating','frontal',1,'external-stability-ball,mat','low','medium','low'),
  ('seatheel','1560','exercise ball seated hamstring stretch','a9cfa1ab983545a0cb14c909d1b7d73379ebb338e67b970bf7122f6c620a200f',12,'cooldown','mobility','mobility','mobility,recovery','stretch,hinge','hamstrings,calves,hips','alternating','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('seatelbow','1745','exercise ball seated triceps stretch wide','2ac28fb735cd8d1511362faf85127fcd7d8aeaf5a691c8e09229e11a13c54f33',14,'cooldown','mobility','mobility','mobility,recovery','stretch,mobility','triceps,shoulders,lats','alternating','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('seatreach','1332','exercise ball alternating arm ups','baa3148068e32a71c729ba1405b51ee63d09bf1ea289e5068788a3b166152ad5',12,'main','skill','balance-agility','balance,coordination','balance,brace','shoulders,core,upper-back','alternating','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('backcross','1314','back extension on exercise ball','0dce9137ed59fe08c4efaa305ebd2d1a8fcab24e04ef2c4bff5a5fbf0938578e',16,'main','strength','core','strength_endurance,strength','hinge,brace','lower-back,glutes,hamstrings,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('backlong','1333','exercise ball back extension with arms extended','58d67c3373d9ad750ba4f0bf7dd8946b943cc0bfc6e99f61714dff2e08813a6f',18,'main','strength','core','strength_endurance,strength','hinge,brace','lower-back,shoulders,glutes,hamstrings,core','bilateral','sagittal',1,'external-stability-ball,wall','low','high','low'),
  ('backears','1334','exercise ball back extension with hands behind head','1130b00e6106d29cd87863d89d614c5aecb20a66856d7e63cf6d68f1972b5d10',16,'main','strength','core','strength_endurance,strength','hinge,brace','lower-back,upper-back,glutes,hamstrings,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('backturn','1336','exercise ball back extension with rotation','afead73e6d6f809e68446aa0b5d22e1e5c671866457109950660cead3ae878c5',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,lower-back,core,glutes','alternating','transverse',1,'external-stability-ball,wall','low','high','low'),
  ('curlcross','0271','crunch (on stability ball)','f5454ad09cad961ed64ea5e1416eebdc897821362e54eae7209863fa294d6667',16,'main','strength','core','strength_endurance,strength','brace','abs,core,obliques','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('curlseat','2297','stability ball crunch (full range hands behind head)','e087a0ad34d63751f99928f6e317d9e573e615c87efb193bf58474748a22c409',14,'main','strength','core','strength_endurance,strength','balance,brace','abs,core,obliques','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('seattuck','0650','pull-in (on stability ball)','eba3d7aacafe983275f386ec25c2d71c9d59e11714b85847952ecf6e4e5e1e2c',14,'main','strength','core','strength_endurance,strength','balance,brace','hip-flexors,abs,core,obliques','alternating','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('leghip','kKYTkjJ','exercise ball one leg prone lower body rotation fierce','796ebf0db4146903a3bbaf5fd4cb7b7d8e977a4546619e145d2a1ea4009642b7',16,'main','strength','strength','strength','rotate,brace','glutes,hips,core,shoulders','alternating','transverse',1,'external-stability-ball,mat','low','medium','low'),
  ('heelcurl','1417','exercise ball one legged diagonal kick hamstring curl','f27c9f926ec4cd9e854cf6bd3646dc6aa4c4bcde94753e3c706a401a70036c67',18,'main','strength','strength','strength','pull,brace','hamstrings,glutes,core,hips','alternating','multiplanar',1,'external-stability-ball,mat','low','high','low'),
  ('pronetoe','1343','exercise ball prone leg raise','573b7b842395dfe550cb87cb3ee52c291ad71cf73e76ec7c04d92a078672ded0',14,'main','strength','strength','strength','brace','glutes,hamstrings,core','alternating','sagittal',1,'external-stability-ball,mat','low','medium','low'),
  ('proneboth','0675','reverse hyper extension (on stability ball)','1fffaf9c8dda59a53655b520c352afa6c54eb937055967f579e4b6c41a7929bf',18,'main','strength','strength','strength','brace,balance','glutes,hamstrings,lower-back,core,shoulders','bilateral','sagittal',1,'external-stability-ball,mat','low','high','low'),
  ('pikeprep','1296','exercise ball pike push up','95b07d61afe43f15b314a50f067d1ed5a55c79f481419679081f914915fb2e2a',18,'main','strength','core','strength_endurance,strength','brace,push','abs,hip-flexors,shoulders,triceps,core','bilateral','sagittal',1,'external-stability-ball,mat','low','high','low'),
  ('ballpress','0655','push-up (on stability ball)','a1ae00ba0e890239ab49b5fe80a89fa28a788522c46f47583f96cb31bc2eadae',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('ballclose','2328','narrow push-up on exercise ball','08a990577611d1e0deeac8ffa74089c682f19ba829f9616970c58fb296443f83',16,'main','strength','strength','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('domepress','0653','push-up (bosu ball)','8ce7bcb53615cec62434d41eaf16a2b3b98c40802b811f86bcc695a0d60b9fa3',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'external-bosu-ball,mat','low','medium','low'),
  ('domebend','1705','squat on bosu ball','bf492604987b42c9b07f025f3b202790f604ceda7d242a7778e116787eba69b5',16,'main','skill','balance-agility','balance,coordination','squat,balance','quadriceps,glutes,ankles-feet,core','bilateral','sagittal',1,'external-bosu-ball,wall','low','medium','low'),
  ('upperroll','2208','roller back stretch','97481d459585fd29a3815df96a876a8684d516ee47824b2a573b29a825fcf955',14,'cooldown','mobility','mobility','mobility,recovery','mobility','upper-back,shoulders','bilateral','sagittal',1,'external-roller,mat','low','medium','low'),
  ('rollreach','0L2KwtI','roller hip lat stretch','32b96677289a38a827a247c160ac61b56a437db2679d01748b3192e414d68ce5',8,'cooldown','mobility','mobility','mobility,recovery','stretch,hinge','lats,shoulders,hips,glutes','bilateral','sagittal',1,'external-roller,mat','low','low','low'),
  ('seatroll','2202','roller hip stretch','97740f1d03f9a15f7f217c877604671a4ab4fcc0d1b5562161db606a39c44e72',14,'cooldown','mobility','mobility','mobility,recovery','mobility','glutes,hips','alternating','frontal',1,'external-roller,mat','low','medium','low'),
  ('rolllift','2203','roller seated single leg shoulder flexor depresor retractor','df5f6c071b2ae254f1738b6a2a9604516f1dc5585bd552943bbe19a11d9b424d',6,'warmup','skill','balance-agility','coordination,strength_endurance','mobility,brace','shoulders,upper-back,core','bilateral','sagittal',1,'external-roller,mat','low','low','low'),
  ('rollsidearm','2207','roller side lat stretch','e888df886c5ce8e846afad1c685fad1ff54c5e209add8c9afdfbca9ca839061d',10,'cooldown','mobility','mobility','mobility,recovery','stretch,hinge','lats,obliques,shoulders','alternating','multiplanar',1,'external-roller','low','low','low'),
  ('rollsaw','2204','roller body saw','7e44c5fa04d88c5a4565e2bf12f6d5ab6a30b1dc648a8642ee7c117478e8eab5',18,'main','strength','core','strength_endurance,strength','brace,push','abs,core,shoulders,lats','bilateral','sagittal',1,'external-roller,mat','low','high','low'),
  ('rolltuck','2206','roller reverse crunch','53fafdf10c458b0be7c647260a7a47d4a71754838d8c1da39753871e05c25e3d',16,'main','strength','core','strength_endurance,strength','brace','abs,core,hip-flexors,adductors','bilateral','sagittal',1,'external-roller,mat','low','medium','low'),
  ('wheelshort','0857','wheel rollerout','dbfee4e402041462958e07865084235c82c9c2f77d4fc638bbee0a7c43e9c9f6',18,'main','strength','core','strength_endurance,strength','brace,push','abs,core,lats,shoulders,triceps','bilateral','sagittal',1,'external-wheel-roller,mat','low','high','low'),
  ('wheelstand','0796','standing wheel rollerout','3e77a528fbb10bd6be78afaf33b6a2abfa31b836385bb69db74b3cbc2e9bbbf4',18,'main','strength','core','strength_endurance,strength','hinge,brace','abs,core,lats,shoulders,hamstrings','bilateral','sagittal',1,'external-wheel-roller,wall','low','high','low')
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
  ('openchest','de','Brust öffnen mit Händen neben den Ohren','Die Brust im aufrechten Stand sanft dehnen','Mit Platz zu beiden Seiten hüftbreit stehen und die Hände locker neben die Ohren heben.','Die Ellenbogen langsam zur Seite öffnen und die Schulterblätter leicht zueinander führen.','Einen ruhigen Atemzug halten, dann die Arme wieder ablegen.','Die Rippen über der Hüfte lassen','Den Kopf frei lassen und nur bis zu einem leichten Zug öffnen','Die Hände an die Schultern legen','Zwei ruhige Atemzüge halten'),
  ('openchest','en','Standing chest stretch with hands beside ears','Gently stretch the chest while standing tall','Stand hip-width apart with room to either side and float the hands beside the ears.','Open the elbows slowly out to the sides and ease the shoulder blades together.','Hold for one relaxed breath and lower the arms.','Keep ribs over hips','Leave the head free and stop at a gentle stretch','Rest hands on the shoulders','Hold for two easy breaths'),
  ('toesback','de','Aktive Wadendehnung in Rückenlage','Den Fuß mit eigener Kraft zum Schienbein führen','Auf einer Matte in Rückenlage den linken Fuß aufstellen und das rechte Bein lang ablegen.','Die rechte Ferse liegen lassen und den Vorfuß langsam zum Schienbein ziehen.','Einen Atemzug halten, den Fuß locker lassen und die Beine wechseln.','Die Zehen entspannt lassen','Nur mit eigener Kraft und ohne Schmerz bewegen','Den Fuß nur wenig anziehen','Die Position zwei Atemzüge halten'),
  ('toesback','en','Active calf stretch lying on the back','Draw the foot towards the shin under its own power','Lie face up on a mat with the left foot planted and the right leg resting long.','Keep the right heel down and slowly draw the forefoot towards the shin.','Hold for a breath, relax the foot and switch legs.','Keep toes relaxed','Use only active movement within a pain-free range','Draw the foot back a little','Hold for two breaths'),
  ('fourfloor','de','Gesäßdehnung in Rückenlage mit überkreuztem Knöchel','Das Gesäß bei entspanntem Rücken dehnen','Auf der Matte beide Füße aufstellen und den rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen.','Den linken Oberschenkel von hinten mit beiden Händen fassen und behutsam heranziehen.','Einen Atemzug halten, den linken Fuß abstellen und die Beine lösen, dann wechseln.','Kopf und Schultern ablegen','Das rechte Knie frei lassen und bei Kniedruck sofort lösen','Den linken Fuß am Boden lassen','Zwei ruhige Atemzüge halten'),
  ('fourfloor','en','Supine figure four glute stretch','Stretch the glutes with a relaxed back','Lie on a mat with both feet planted and rest the right ankle on the left thigh above the knee.','Hold the back of the left thigh in both hands and gently draw it closer.','Hold for one breath, set the left foot down and uncross before switching.','Rest the head and shoulders down','Keep the right knee free and release immediately for knee pressure','Leave the left foot down','Hold for two easy breaths'),
  ('heelhold','de','Oberschenkelvorderseite in Bauchlage dehnen','Den vorderen Oberschenkel bei ruhiger Hüfte dehnen','Auf einer Matte in Bauchlage die Stirn am linken Unterarm ablegen und das rechte Knie beugen.','Bei bequem erreichbarem Fuß mit der rechten Hand das Fußgelenk fassen und die Ferse sanft zum Gesäß führen.','Kurz ruhig atmen, den Griff lösen und das Bein langsam ablegen, dann wechseln.','Beide Beckenseiten liegen auf','Nur bei frei erreichbarem Fuß üben und bei Knieschmerz sofort lösen','Das Knie ohne Handkontakt beugen','Einen zweiten Atemzug halten'),
  ('heelhold','en','Prone front thigh stretch','Stretch the front thigh with steady hips','Lie face down on a mat with the forehead resting on the left forearm and bend the right knee.','If the foot is easily within reach hold the right ankle with the right hand and gently guide the heel towards the buttocks.','Breathe calmly, release the ankle and lower the leg slowly before switching.','Keep both hips down','Require easy reach and release immediately for knee pain','Bend the knee without holding it','Stay for a second breath'),
  ('innerside','de','Innenschenkel in Seitenlage auf niedriger Box dehnen','Den oberen Innenschenkel entspannt öffnen','Links auf einer Matte liegen, den Kopf auf dem linken Arm ablegen und das untere Knie beugen.','Das rechte Bein leicht nach vorn führen und den Unterschenkel auf einer festen niedrigen Box ablegen.','Ruhig atmen, das Bein leicht anheben und vor der Box ablegen, dann wechseln.','Das Becken seitlich gestapelt lassen','Nur eine kippsichere niedrige Auflage nutzen und nie auf das Knie drücken','Das obere Knie etwas beugen','Einen Atemzug länger ruhen'),
  ('innerside','en','Side-lying inner thigh stretch on a low box','Relax the upper inner thigh in a supported position','Lie on the left side on a mat with head resting on the left arm and bottom knee bent.','Move the right leg slightly forward and rest the lower leg on a solid low box.','Breathe calmly, lift the leg slightly and lower it in front of the box before changing sides.','Keep hips stacked','Use a low stable support and never press on the knee','Bend the top knee slightly','Rest for an extra breath'),
  ('heelbend','de','Fersenwechsel in Bauchlage','Die Beinrückseite im Wechsel aktivieren','Auf einer Matte in Bauchlage die Stirn auf die Unterarme legen und beide Beine lang lassen.','Ein Knie langsam beugen und die Ferse in Richtung Gesäß führen, der Oberschenkel bleibt liegen.','Den Fuß behutsam ablegen und die andere Ferse heben.','Das Becken ruhig halten','Die Füße frei bewegen und bei unangenehmem Zug früher umkehren','Die Ferse nur wenig anheben','Den Fuß langsamer ablegen'),
  ('heelbend','en','Alternating prone heel curls','Activate the backs of the thighs in turn','Lie face down on a mat with forehead on the forearms and both legs long.','Slowly bend one knee and guide the heel towards the buttocks with the thigh resting down.','Ease the foot down and lift the other heel.','Keep the pelvis still','Let the feet move freely and turn back early if uncomfortable','Lift the heel only a little','Lower the foot more slowly'),
  ('curlassist','de','Kurzes Aufrollen mit den Händen an den Oberschenkeln','Das Aufrollen mit den eigenen Händen unterstützen','Auf der Matte in Rückenlage beide Füße aufstellen und mit den Händen die Oberschenkelrückseiten locker fassen.','Ausatmen und die Schulterblätter mit leichter Hilfe der Hände ein kleines Stück anheben.','Den Oberkörper langsam ablegen und erst dann den Griff lösen.','Zwischen Kinn und Brust Platz lassen','Füße frei aufstellen und nur ohne Nackenbeschwerden üben','Nur den Bauch anspannen','Die Hilfe der Hände verringern'),
  ('curlassist','en','Short thigh-assisted curl','Use the hands to assist a small curl','Lie on a mat with both feet planted and hold the backs of the thighs lightly.','Exhale and lift the shoulder blades a short way with gentle assistance from the hands.','Lower the upper body slowly before releasing the grip.','Keep space between chin and chest','Leave the feet unrestrained and stop for neck discomfort','Brace without lifting','Use less help from the hands'),
  ('sidetilt','de','Seitliches Absenken gebeugter Beine in Rückenlage','Die Drehung der Beine mit dem Rumpf bremsen','In Rückenlage auf der Matte die Arme seitlich ablegen und die gebeugten Beine nacheinander anheben.','Beide Knie zusammen ein kleines Stück nach rechts neigen, beide Schultern bleiben am Boden.','Zur Mitte zurückkehren, links wiederholen und die Füße einzeln abstellen.','Den Weg klein halten','Erst nach sicherem Beinheben üben und die Beine nie fallen lassen','Die Füße aufgestellt lassen','Den Rückweg verlangsamen'),
  ('sidetilt','en','Small supine bent-knee side lowers','Use the trunk to brake rotation of the legs','Lie face up on a mat with arms out and raise the bent legs one at a time.','Tilt both knees together a short way to the right while keeping both shoulders grounded.','Return to centre, repeat to the left and lower one foot at a time.','Keep the range small','Master leg raises first and never drop the legs','Keep both feet planted','Slow the return'),
  ('lowerslow','de','Knieheben im Hang mit gebremstem Absenken','Das Absenken ohne Pendeln kontrollieren','Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Knie aus dem aktiven Hang bis Hüfthöhe heben.','Beide Knie über drei ruhige Zählschritte senken und die Beine gebeugt lassen.','Beide Füße sicher auf die Matte setzen und erst dann loslassen.','Die Schultern aktiv halten','Nur unter direkter Aufsicht nach stabilem Knieheben üben und bei Griffverlust oder Schwung sofort absetzen','Die Füße früher abstellen','Vor dem Absenken kurz halten'),
  ('lowerslow','en','Hanging knee raise with a slow lowering phase','Control the descent without swinging','Grip a checked reachable bar over a mat overhand and raise the knees to hip level from an active hang.','Lower both knees over three steady counts keeping the legs bent.','Plant both feet securely on the mat before letting go.','Keep shoulders engaged','Require direct supervision and a stable hanging knee raise and set feet down at the first sign of grip loss or swinging','Set feet down sooner','Pause before lowering'),
  ('towelpress','de','Einarmiges Ellenbogenstrecken mit Handtuch','Den Ellenbogen gegen sanften eigenen Widerstand strecken','Aufrecht stehen und ein Handtuch hinter der rechten Schulter oben rechts und unten links fassen.','Den rechten Ellenbogen langsam strecken und mit der linken Hand leicht nachgeben.','Den Ellenbogen wieder beugen und erst ohne Zug den Griff wechseln.','Den Oberarm neben dem Ohr halten','Nur mit schmerzfreier Schulter üben und das Handtuch seitlich vom Hals lassen','Ohne Gegenzug üben','Den Rückweg verlangsamen'),
  ('towelpress','en','Single-arm elbow extension with a towel','Extend the elbow against gentle self-resistance','Stand upright holding a towel behind the right shoulder with the right hand high and left hand low.','Slowly extend the right elbow while the left hand yields slightly.','Bend the elbow again and switch the grip only once tension is gone.','Keep the upper arm beside the ear','Require pain-free shoulders and keep the towel to the side of the neck','Use no counterpressure','Slow the return'),
  ('ballopen','de','Brustöffnung im Boxsitz mit Gymnastikball','Die Schultern beim Öffnen der Brust entspannen','Auf einer festen Box sitzen und die Hände seitlich auf einen Gymnastikball vor den Knien legen.','Den Ball ein Stück heranrollen und dabei die Ellenbogen seitlich öffnen.','Einen Atemzug halten und den Ball langsam wieder vorrollen.','Das Brustbein leicht anheben','Den Ball mit beiden Händen führen und das Gewicht auf der Box lassen','Die Ellenbogen weniger öffnen','Zwei Atemzüge halten'),
  ('ballopen','en','Seated chest opening with a stability ball and box','Relax the shoulders as the chest opens','Sit on a solid box and place the hands on the sides of a stability ball in front of the knees.','Roll the ball closer a short way while opening the elbows out to the sides.','Hold for a breath and slowly roll the ball forward again.','Lift the breastbone slightly','Guide the ball with both hands and keep weight on the box','Open the elbows less','Hold for two breaths'),
  ('huground','de','Gymnastikball im Kniestand umarmen','Den oberen Rücken behutsam runden','Auf einer Matte vor einem Gymnastikball knien und das Gesäß zu den Fersen führen.','Den Ball locker mit beiden Armen umfassen und die Schulterblätter auseinander gleiten lassen.','Ruhig ausatmen, den Griff lockern und wieder aufrichten.','Den Kopf frei halten','Das Gesäß tief lassen und den Ball ohne Körpergewicht umfassen','Die Hände nur seitlich auflegen','Einen zweiten Atemzug bleiben'),
  ('huground','en','Kneeling stability ball hug','Gently round the upper back','Kneel on a mat facing a stability ball and settle hips towards heels.','Wrap both arms loosely around the ball and let the shoulder blades spread.','Exhale calmly, relax the arms and sit upright again.','Keep the head free','Keep hips low and hug the ball without putting body weight on it','Just rest the hands on the sides','Stay for another breath'),
  ('kneelhip','de','Hüftbeuger dehnen im Halbkniestand am gesicherten Ball','Die Vorderseite der hinteren Hüfte verlängern','Im Halbkniestand auf der Matte den rechten Fuß vorn aufstellen und die Hände auf einen an der Wand gesicherten Gymnastikball legen.','Das Becken leicht aufrichten und als Ganzes ein kleines Stück nach vorn schieben.','Ruhig atmen, zur Mitte zurückgehen und die Beine wechseln.','Den Oberkörper aufrecht halten','Den vorderen Fuß flach aufstellen und den Ball nur als Orientierung berühren','Ohne Vorschieben im Halbkniestand bleiben','Einen Atemzug länger halten'),
  ('kneelhip','en','Half-kneeling hip flexor stretch with a secured ball','Lengthen the front of the trailing hip','Half kneel on a mat with the right foot forward and rest the hands on a stability ball secured against a wall.','Tuck the pelvis slightly and glide a short way forward as a unit.','Breathe calmly, return to centre and switch legs.','Keep the torso tall','Plant the front foot flat and touch the ball only as a guide','Stay in half kneeling without gliding','Hold for an extra breath'),
  ('sidelean','de','Flankendehnung im gesicherten Ballsitz','Die Seite unterhalb der Achsel sanft dehnen','Auf einem zur Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und die linke Hand am Oberschenkel ablegen.','Den rechten Arm heben und den Oberkörper leicht nach links neigen.','Einen Atemzug halten, aufrichten und mit der anderen Seite wiederholen.','Beide Sitzbeine belasten','Nur bei sicherem Ballsitz und ohne Zusatzlast üben','Die rechte Hand auf die Schulter legen','Den Arm länger nach oben führen'),
  ('sidelean','en','Side stretch seated on a secured ball','Gently stretch the side below the armpit','Sit on a stability ball secured against a wall with feet wide and left hand on the thigh.','Raise the right arm and lean the torso slightly left.','Hold for one breath, sit tall and repeat on the other side.','Stay evenly seated','Require a steady seat on the ball and keep the hands empty','Rest the right hand on the shoulder','Reach the arm taller'),
  ('ballslide','de','Vorrollen des Gymnastikballs im Fersensitz','Den Rücken beim Vorreichen lang machen','Im Fersensitz auf der Matte beide Hände oben auf einen Gymnastikball legen.','Den Ball mit beiden Händen vorrollen und den langen Oberkörper aus der Hüfte nach vorn neigen.','Ruhig ausatmen und den Ball beim Aufrichten zurückführen.','Die Hüfte bleibt hinten','Nur so weit rollen, dass die Hände leicht aufliegen und die Knie bequem bleiben','Weniger weit vorrollen','Einen zweiten Atemzug bleiben'),
  ('ballslide','en','Forward ball roll from heel sitting','Lengthen the back while reaching forward','Sit towards the heels on a mat with both hands on top of a stability ball.','Roll the ball forwards with both hands and tip the long torso from the hips.','Breathe out slowly and roll the ball back while sitting up.','Keep the hips back','Roll only as far as the hands can rest lightly and the knees stay comfortable','Shorten the roll','Stay for another breath'),
  ('sideground','de','Seitliches Ballrollen in Seitenlage','Die obere Flanke durch langes Reichen dehnen','Auf einer Matte links liegen, Knie beugen und den Kopf auf dem linken Arm ablegen, die rechte Hand liegt auf einem Gymnastikball vor der Brust.','Den Ball mit der rechten Hand leicht in Richtung Kopfende rollen und die rechte Seite lang machen.','Den Ball langsam zurückholen und die Seite wechseln.','Die Hüften übereinander lassen','Kopf und Rumpf auf der Matte lassen und den Ball stets mit einer Hand führen','Den Weg verkürzen','Die lange Position einen Atemzug halten'),
  ('sideground','en','Side-lying ball reach','Stretch the upper flank with a long reach','Lie on the left side on a mat with knees bent, head on the left arm and right hand resting on a stability ball in front of the chest.','Roll the ball a little towards the head end of the mat with the right hand and lengthen the right side.','Slowly bring the ball back and switch sides.','Stack the hips','Rest the head and trunk on the mat and keep a guiding hand on the ball','Shorten the reach','Hold the long position for one breath'),
  ('seatheel','de','Beinrückseite im gesicherten Ballsitz dehnen','Die Oberschenkelrückseite mit langem Rücken dehnen','Auf einem an der Wand gesicherten Gymnastikball sitzen und die rechte Ferse etwas vor dem linken Fuß aufsetzen.','Das rechte Knie weich lassen und den Oberkörper mit langem Rücken aus der Hüfte leicht nach vorn neigen.','Ruhig atmen, aufrichten und die Füße wechseln.','Die Hände locker auf den Oberschenkeln ablegen','Nur im stabilen Sitz mit flachem linkem Fuß und sicherer rechter Ferse üben','Die Ferse näher heranstellen','Einen weiteren Atemzug halten'),
  ('seatheel','en','Hamstring stretch seated on a secured ball','Stretch the back of the thigh with a long spine','Sit on a stability ball secured against a wall and place the right heel slightly ahead of the left foot.','Keep the right knee soft and tip forwards slightly from the hips with a long back.','Breathe calmly, sit tall and change feet.','Rest hands lightly on thighs','Require a stable seat with left foot flat and right heel secure','Bring the heel closer','Stay for one more breath'),
  ('seatelbow','de','Trizepsdehnung im gesicherten Ballsitz','Den hinteren Oberarm im stabilen Sitz dehnen','Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen.','Den rechten Arm anheben und den Ellenbogen beugen, bis die Hand locker zum oberen Rücken sinkt.','Ruhig ausatmen, den Arm lösen und die Seite wechseln.','Die freie Hand auf dem Oberschenkel lassen','Ohne Gewicht und ohne Zug am Ellenbogen nur bei stabilem Sitz üben','Den Oberarm weniger hoch heben','Die Dehnung zwei Atemzüge halten'),
  ('seatelbow','en','Triceps stretch seated on a secured ball','Stretch the back of the upper arm from a steady seat','Sit on a stability ball secured against a wall and plant both feet wide apart.','Raise the right arm and bend the elbow so the hand rests loosely towards the upper back.','Exhale gently, lower the arm and change sides.','Leave the free hand on the thigh','Require steady sitting with no load or pulling on the elbow','Lift the upper arm less','Hold for two breaths'),
  ('seatreach','de','Wechselndes Armheben im stabilen Ballsitz','Das Gleichgewicht beim einseitigen Armheben halten','Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen und beide Füße breit aufstellen, die Arme hängen seitlich.','Einen Arm mit leicht gebeugtem Ellenbogen nach vorn bis Schulterhöhe heben.','Den Arm langsam absenken und mit dem anderen Arm wiederholen.','Den Brustkorb mittig über dem Becken halten','Nur bei sicherem Sitz mit leeren Händen und beiden Füßen am Boden üben','Den Arm nur halb heben','Vor dem Absenken kurz warten'),
  ('seatreach','en','Alternating arm lifts seated on a secure ball','Balance during single arm lifts','Sit upright on a stability ball secured against a wall with both feet planted wide and arms by the sides.','Raise one arm forwards to shoulder level with the elbow slightly bent.','Lower the arm slowly and repeat with the other arm.','Centre the chest over the pelvis','Require stable sitting with empty hands and both feet grounded','Lift only halfway','Pause before lowering'),
  ('backcross','de','Rückenstrecken am Gymnastikball mit verschränkten Armen','Den Oberkörper bis zur Körperlinie aufrichten','Den Bauch auf einem geprüften Gymnastikball ablegen, beide Füße an der Wand abstützen und die Arme vor der Brust verschränken.','Den Oberkörper langsam bis zur geraden Linie zwischen Kopf und Fersen anheben.','Zur Auflage am Ball zurückkehren und mit beiden Händen am Boden abstützen.','Den Nacken lang halten','Erst nach sicherem Halten am Ball üben und nie über die Körperlinie heben','Die Hände am Boden lassen','An der Körperlinie kurz halten'),
  ('backcross','en','Ball back extension with arms folded','Raise the torso to body alignment','Rest the abdomen on a checked stability ball with feet braced against a wall and arms folded across the chest.','Lift the torso slowly to a straight line from head to heels.','Lower onto the ball and place both hands on the floor for support.','Keep the neck long','Master a stable ball hold first and never lift beyond body alignment','Keep hands down','Pause briefly in line'),
  ('backlong','de','Rückenstrecken am Gymnastikball mit langem Armhebel','Den Rumpf bei vorgestreckten Armen stabilisieren','In Bauchlage den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme nach vorn führen.','Mit langem Rücken und vorgestreckten Armen bis zur Körperlinie aufrichten.','Den Oberkörper langsam ablegen und die Hände sicher aufsetzen.','Die Rippen unten halten','Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Überstreckung üben','Die Arme vor der Brust verschränken','Den Rückweg verlangsamen'),
  ('backlong','en','Ball back extension with long forward reach','Stabilise the trunk with arms reaching forwards','Rest face down over a checked stability ball with abdomen supported and feet braced against the wall, reaching arms forwards.','Lift to body alignment with a long spine and arms reaching forward.','Lower the upper body slowly and plant the hands securely.','Keep ribs down','Require direct supervision and a stable ball back extension and avoid arching past neutral','Fold the arms across the chest','Slow the return'),
  ('backears','de','Rückenstrecken am Gymnastikball mit Händen neben den Ohren','Die Körperlinie mit geöffneten Ellenbogen finden','Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Hände locker neben die Ohren heben.','Den Oberkörper mit seitlich geöffneten Ellenbogen bis zur Körperlinie anheben.','Langsam zum Ball zurückkehren und die Hände am Boden absetzen.','Den Blick schräg nach unten richten','Erst mit sicherem Halt üben und niemals am Kopf ziehen','Die Arme vor der Brust kreuzen','Oben kurz ruhig bleiben'),
  ('backears','en','Ball back extension with hands beside ears','Find a straight body line with elbows open','Rest the abdomen on a checked stability ball with feet braced against a wall and hands lightly beside the ears.','Raise the upper body to alignment with elbows open to the sides.','Return slowly to the ball and set the hands down.','Look diagonally down','Require steady support and never pull on the head','Fold the arms over the chest','Pause briefly at the top'),
  ('backturn','de','Kleine Brustkorbdrehung in Bauchlage auf dem Ball','Den Rumpf bei einer kleinen Drehung stabilisieren','Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme vor der Brust kreuzen.','Bis zur Körperlinie aufrichten und den Brustkorb ein kleines Stück nach rechts drehen.','Zur Mitte zurückkehren und den Oberkörper wieder ablegen, dann links wiederholen.','Beide Beckenseiten bleiben auf dem Ball','Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Schwung üben','Die Drehung weglassen','Vor dem Ablegen kurz mittig halten'),
  ('backturn','en','Small prone chest turn on a stability ball','Stabilise the trunk during a small turn','Rest the abdomen on a checked stability ball with feet braced against a wall and arms crossed over the chest.','Lift to body alignment and turn the chest slightly to the right.','Return to centre and rest the upper body down before repeating left.','Keep both hips on the ball','Require direct supervision and a steady ball back extension without momentum','Leave out the turn','Pause briefly at centre before lowering'),
  ('curlcross','de','Kurzer Crunch mit Rückenauflage am Gymnastikball','Den oberen Rücken kontrolliert vom Ball lösen','Auf dem Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen, die Füße breit aufstellen und die Arme vor der Brust kreuzen.','Die Rippen zum Becken führen und nur den oberen Rücken etwas vom Ball lösen.','Den Rücken langsam anlegen und mit Hilfe der Hände aufrichten.','Das Kinn locker lassen','Nur mit sicherer Rückenauflage und rutschfestem Stand üben und bei Ballbewegung stoppen','Die Arme nach vorn führen','Das Absenken verlangsamen'),
  ('curlcross','en','Short back-supported stability ball crunch','Curl the upper back slightly away from the ball','Sit on the ground, lean the back against a stability ball secured against a wall, plant both feet wide and cross the arms over the chest.','Draw ribs towards the pelvis and lift just the upper back a little away from the ball.','Slowly rest back and use the hands to come upright.','Keep the chin relaxed','Require secure back support and non-slip footing and stop if the ball moves','Reach arms forwards','Slow the lowering phase'),
  ('curlseat','de','Kleines Aufrollen im aufrechten Ballsitz','Den Rumpf im Sitz gezielt beugen','Auf einem an der Wand gesicherten Gymnastikball mit breitem Stand sitzen und die Hände neben die Ohren halten.','Ausatmen und die Rippen ein kleines Stück in Richtung Becken einrollen.','Langsam zum aufrechten Sitz zurückkehren und die Arme ablegen.','Das Becken mittig halten','Nur im stabilen Sitz und ohne Handdruck am Kopf üben','Die Hände auf die Oberschenkel legen','Die Rückkehr verlangsamen'),
  ('curlseat','en','Small upright seated ball curl','Control trunk flexion in sitting','Sit on a stability ball secured against a wall with both feet wide and hands beside ears.','Exhale and curl the ribs a short way towards the pelvis.','Return slowly to upright sitting and lower the arms.','Keep the pelvis centred','Require steady sitting and no hand pressure on the head','Rest hands on the thighs','Slow the return'),
  ('seattuck','de','Ein Knie im gesicherten Ballsitz anziehen','Das Becken beim einseitigen Knieheben stabilisieren','Auf einem an der Wand gesicherten Gymnastikball sitzen und den Ball seitlich mit beiden Händen fassen.','Den linken Fuß flach stehen lassen und das rechte Knie ein kleines Stück anheben.','Den Fuß langsam abstellen, beide Füße stabilisieren und erst dann wechseln.','Das Gewicht mittig halten','Nur im sicheren Sitz beginnen und stets einen Fuß fest am Boden lassen','Nur die Ferse anheben','Das Knie kurz halten'),
  ('seattuck','en','Single knee tuck seated on a secured ball','Steady the pelvis during a single knee lift','Sit on a stability ball secured against a wall with hands holding the sides of the ball.','Keep the left foot planted and lift the right knee a short way.','Slowly set the foot down and steady both feet before switching.','Keep weight centred','Require steady sitting and keep one foot firmly grounded at all times','Raise only the heel','Pause briefly with the knee lifted'),
  ('leghip','de','Kleine Hüftdrehung in Bauchlage auf dem Ball','Ein Bein bei ruhigem Becken nach außen drehen','Den Bauch auf einem geprüften Gymnastikball ablegen und beide Hände und Fußspitzen auf der Matte aufsetzen.','Den rechten Fuß leicht lösen und das lange Bein ein kleines Stück aus der Hüfte nach außen drehen.','Das Bein zurückdrehen, die Fußspitze absetzen und die Seite wechseln.','Das Becken mittig auf dem Ball lassen','Erst nach sicherem Vierpunktkontakt üben und das Bein unter Hüfthöhe halten','Die Fußspitze am Boden lassen','Vor dem Absetzen kurz halten'),
  ('leghip','en','Small prone hip turn on a stability ball','Turn one leg out with a steady pelvis','Rest the abdomen on a checked stability ball and plant both hands and toes on the mat.','Float the right foot just clear and turn the long leg slightly out from the hip.','Turn back, set the toes down and change sides.','Centre the pelvis on the ball','Master four points of contact first and keep the leg below hip level','Keep toes grounded','Pause before setting down'),
  ('heelcurl','de','Kurzer einbeiniger Fersenzug am Gymnastikball','Die Beinrückseite bei waagerechtem Becken einsetzen','Auf einer Matte in Rückenlage beide Fersen auf einen geprüften Gymnastikball legen, die Arme seitlich abstützen und das Becken wenig anheben.','Die rechte Ferse leicht lösen und den Ball mit der linken Ferse nur wenige Zentimeter heranziehen.','Die rechte Ferse auflegen, den Ball mit beiden Füßen zurückführen und das Becken vor dem Wechsel ablegen.','Die Hüften auf gleicher Höhe halten','Nur unter direkter Aufsicht nach stabilem beidbeinigem Fersenzug üben und bei seitlichem Wegrollen ablegen','Beide Fersen am Ball lassen','Den kurzen Rückweg verlangsamen'),
  ('heelcurl','en','Short single-heel stability ball curl','Work the hamstrings with level hips','Lie face up on a mat with both heels on a checked stability ball, arms down at the sides and hips lifted slightly.','Float the right heel and draw the ball in just a few centimetres with the left heel.','Replace the right heel, roll back with both feet and rest the hips down before switching.','Keep hips level','Require direct supervision and a stable two-leg curl and lower hips if the ball drifts sideways','Keep both heels on the ball','Slow the short return'),
  ('pronetoe','de','Wechselndes Beinheben in Bauchlage vom kleinen Ball','Die Hüftstreckung bei abgestütztem Bauch kontrollieren','In Bauchlage auf der Matte die Unterschenkel auf einem niedrigen Gymnastikball ablegen und die Stirn auf die Unterarme legen.','Ein Bein lang lassen und den Unterschenkel kurz leicht vom Ball lösen, das andere Bein hält Kontakt.','Langsam ablegen und die andere Seite übernehmen lassen.','Die Hüfte bleibt auf der Matte','Nur einen kleinen Ball nutzen und bei Ausweichen im Rücken sofort ablegen','Nur den Druck eines Beins verringern','Vor dem Ablegen kurz warten'),
  ('pronetoe','en','Alternating prone leg lift from a low ball','Control hip extension with the abdomen supported','Lie face down on a mat with shins resting on a low stability ball and forehead on the forearms.','Keep one leg long and lift the shin just off the ball while the other leg stays in contact.','Lower slowly and repeat on the other side.','Keep hips on the mat','Use a small ball and lower immediately if the back starts to arch','Just lighten the pressure of one leg','Pause before setting down'),
  ('proneboth','de','Beidbeiniges Anheben in Bauchlage auf dem Ball','Beide Hüften bei stabilem Rumpf strecken','Das Becken in Bauchlage auf einem geprüften Gymnastikball abstützen und die Hände breit und die Fußspitzen auf der Matte aufsetzen.','Beide Beine langsam gemeinsam anheben und spätestens auf Rumpfhöhe stoppen.','Die Fußspitzen kontrolliert absetzen und die Hände am Boden lassen.','Den Kopf in Verlängerung des Rückens halten','Nur unter direkter Aufsicht nach sicherem einbeinigem Heben üben und bei rollendem Ball stoppen','Einen Fuß am Boden lassen','Den Rückweg verlangsamen'),
  ('proneboth','en','Two-leg lift prone over a stability ball','Extend both hips with a steady trunk','Lie face down with pelvis on a checked stability ball, hands wide on the mat and toes grounded.','Slowly lift both legs together stopping no higher than the torso.','Lower the toes under control with hands still down.','Keep the head in line with the back','Require direct supervision and steady single-leg lifts first and stop if the ball rolls','Keep one foot down','Slow the return'),
  ('pikeprep','de','Kleines Hüftheben im Stütz mit Schienbeinen auf dem Ball','Die Hüfte im Stütz kontrolliert anheben','Mit Hilfe der Aufsicht einen stabilen Handstütz auf der Matte einnehmen, die Schienbeine liegen auf einem geprüften Gymnastikball.','Die Hüfte etwas anheben und den Ball nur ein kleines Stück mit den Schienbeinen heranrollen.','Langsam in den Stütz zurückkehren und mit Hilfe der Aufsicht die Knie sicher absetzen.','Die Schultern über den Händen halten','Nur unter direkter Sicherung nach stabilem Ballstütz üben und bei Kontrollverlust sofort unterstützt aussteigen','Im Stütz ohne Rollen bleiben','Den Rückweg verlangsamen'),
  ('pikeprep','en','Small pike from a shin-supported ball plank','Lift the hips under control from a plank','With a spotter take a stable plank on the hands on a mat with shins resting on a checked stability ball.','Lift the hips slightly and roll the ball a short distance in with the shins.','Return slowly to plank and with help lower the knees safely.','Keep shoulders over hands','Require hands-on spotting and a stable ball plank first and use an assisted exit at any loss of control','Hold the plank without rolling','Slow the return'),
  ('ballpress','de','Stehender Liegestütz am Gymnastikball an der Wand','Beide Arme am gesicherten Ball gleichmäßig belasten','Einen geprüften Gymnastikball mit schulterbreiten Händen auf Brusthöhe an der Wand halten und einen kleinen Schritt zurücktreten.','Beide Ellenbogen leicht beugen und die Brust mit geradem Körper etwas zum Ball führen.','Gleichmäßig wegdrücken und zum Abnehmen des Balls wieder herantreten.','Die Füße stehen rutschfest','Zuerst den Wandliegestütz beherrschen und bei seitlicher Ballbewegung sofort herantreten','Näher an der Wand stehen','Das Beugen verlangsamen'),
  ('ballpress','en','Standing wall push-up on a stability ball','Load both arms evenly on a secured ball','Hold a checked stability ball against a wall at chest level with hands shoulder-width apart and step back slightly.','Bend both elbows a little and move the chest towards the ball with the body straight.','Press away evenly and step in to remove the ball.','Keep a non-slip stance','Master wall push-ups first and step in immediately if the ball shifts sideways','Stand closer to the wall','Slow the bend'),
  ('ballclose','de','Enger Wandliegestütz am Gymnastikball','Die Ellenbogen beim Drücken nah am Körper führen','Einen geprüften Gymnastikball mit etwas weniger als schulterbreitem Handabstand vor der Brust an die Wand drücken und den Stand leicht zurückversetzen.','Die Ellenbogen nach hinten beugen und die Brust wenige Zentimeter zum Ball führen.','Beide Arme kontrolliert strecken und vor dem Lösen an die Wand herantreten.','Den Körper in einer Linie halten','Erst nach sicherem breitem Ballstütz üben und bei Verrutschen sofort herantreten','Die Hände schulterbreit auflegen','Oben kurz stabilisieren'),
  ('ballclose','en','Narrow wall push-up on a stability ball','Keep elbows close to the sides when pressing','Hold a checked stability ball against the wall at chest height with hands slightly inside shoulder-width and step back a little.','Bend elbows back and guide the chest a few centimetres towards the ball.','Extend both arms under control and step in before releasing.','Keep the body in line','Master a wider ball hold first and step in immediately if the ball slips','Set hands shoulder-width apart','Steady briefly at the top'),
  ('domepress','de','Knieliegestütz auf der Wölbung der Balancehalbkugel','Den Druck auf einer nachgiebigen Auflage steuern','Eine geprüfte Balancehalbkugel mit flacher Seite auf festen Boden legen und im Kniestütz auf der Matte beide Hände auf der Wölbung aufsetzen.','Den Körper von den Knien bis zum Kopf lang halten und die Ellenbogen ein kleines Stück beugen.','Gleichmäßig hochdrücken und die Hüfte zum Entlasten nach hinten führen.','Die Hände symmetrisch auflegen','Erst nach sicheren Knieliegestützen üben und bei wegrutschenden Händen stoppen','Nur die Ausgangslage halten','Das Beugen verlangsamen'),
  ('domepress','en','Kneeling push-up on the curved side of a balance dome','Control pressure on a yielding surface','Place a checked balance dome flat side down on firm ground and kneel on a mat with both hands on the curved surface.','Keep the body long from knees to head and bend the elbows a short way.','Press up evenly and move hips back to unload the hands.','Set the hands symmetrically','Master kneeling push-ups first and stop if the hands slip','Hold only the start position','Slow the bend'),
  ('domebend','de','Kleine Kniebeuge mit Wandkontakt auf der Balancehalbkugel','Die Knie auf nachgiebigem Untergrund kontrollieren','Die geprüfte Balancehalbkugel flach vor der Wand aufstellen und mit beiden Händen an der Wand unter Sicherung auf die Wölbung steigen.','Bei sicherem Stand beide Knie leicht beugen und die Hüfte ein Stück nach hinten führen.','Die Beine langsam strecken und unter Sicherung mit Wandkontakt einzeln absteigen.','Die Knie zeigen zu den Fußspitzen','Nur bei sicherem Stand mit direkter Sicherung üben und beide Hände an der Wand lassen','Auf festem Boden beugen','In der kleinen Beuge kurz halten'),
  ('domebend','en','Shallow wall-supported squat on a balance dome','Control knee alignment on a yielding surface','Set a checked balance dome flat side down facing a wall and with a spotter step onto the curve keeping both hands on the wall.','Once steady bend both knees slightly and move hips back a little.','Straighten slowly and with spotting step off one foot at a time maintaining wall contact.','Track knees towards toes','Require a steady stance with direct spotting and keep both hands on the wall','Squat on firm ground','Pause in the shallow bend'),
  ('upperroll','de','Kurzes Rollen am oberen Rücken','Den Bereich der Schulterblätter behutsam bewegen','Auf der Matte mit aufgestellten Füßen eine weiche Rolle quer unter die Schulterblätter legen und den Kopf mit beiden Händen stützen.','Das Becken wenig anheben und den oberen Rücken wenige Zentimeter über die Rolle bewegen.','Zur Ausgangslage zurückrollen, das Becken absetzen und über die Seite aufstehen.','Den Kopf in den Händen ruhen lassen','Nur bei angenehmem Druck im Bereich der Schulterblätter bleiben und Nacken und Lendenbereich aussparen','Das Becken abgesetzt lassen','Den kurzen Weg langsamer rollen'),
  ('upperroll','en','Short upper back roll','Gently move the shoulder blade area','On a mat with feet planted set a soft foam roller across the shoulder blades and support the head in both hands.','Lift the hips slightly and move the upper back a few centimetres over the roller.','Roll back, set hips down and get up through the side.','Rest the head in the hands','Keep pressure comfortable around the shoulder blades and stay clear of neck and lower back','Rest hips on the mat','Roll the short distance more slowly'),
  ('rollreach','de','Vorstrecken im Kniestand mit Schaumstoffrolle','Die Flanken bei ruhiger Hüfte verlängern','Auf einer Matte knien, das Gesäß zu den Fersen führen und beide Hände auf eine quer liegende Schaumstoffrolle legen.','Mit beiden Händen ein Stück nach vorn rollen und den Oberkörper aus der Hüfte neigen.','Einen Atemzug bleiben und die Rolle wieder zu den Knien führen.','Die Hüfte bleibt weit hinten','Die Hände nur leicht auflegen und nie mit dem Körpergewicht auf die Rolle stützen','Weniger weit rollen','Die Arme einen zweiten Atemzug lang lassen'),
  ('rollreach','en','Kneeling foam roller reach','Lengthen the flanks with steady hips','Kneel on a mat with hips towards heels and both hands resting on a foam roller set across the mat.','Roll forwards a short way with both hands and tip the torso from the hips.','Stay for one breath and roll back towards the knees.','Keep hips well back','Rest the hands lightly and keep body weight off the roller','Roll a shorter way','Reach for a second breath'),
  ('seatroll','de','Sanftes Rollen der Gesäßmuskulatur im Sitz','Den Druck am Gesäß mit Händen und Füßen dosieren','Auf der Matte auf einer quer liegenden weichen Rolle sitzen und beide Füße und Hände fest aufsetzen.','Das Gewicht leicht nach rechts verlagern und über die rechte Gesäßmuskulatur wenige Zentimeter rollen.','Zur Mitte zurückkehren, die Hände belasten und zur anderen Seite wechseln.','Den Druck über die Stützpunkte regulieren','Nur auf weichem Muskelgewebe bleiben und bei Kribbeln oder Schmerz sofort entlasten','Mit beiden Füßen stärker abstützen','Den kurzen Rollweg langsamer ausführen'),
  ('seatroll','en','Gentle seated glute roll','Adjust pressure on the glutes using hands and feet','Sit on a soft foam roller across a mat with both feet and both hands planted firmly.','Shift weight slightly to the right and roll a few centimetres over the right glute.','Return to centre, take weight through the hands and switch sides.','Use the contact points to moderate pressure','Stay on soft muscle tissue and unload immediately for tingling or pain','Take more weight through both feet','Slow the short rolling motion'),
  ('rolllift','de','Leichte Schaumstoffrolle im Langsitz anheben','Beide Arme im Sitz gleichmäßig führen','Auf einer Matte mit langen leicht gebeugten Beinen sitzen und eine leichte Schaumstoffrolle quer auf die Oberschenkel legen.','Die Rolle mit beiden Händen fassen und mit weichen Ellenbogen bis höchstens Schulterhöhe heben.','Die Rolle langsam wieder auf den Oberschenkeln ablegen.','Den Rücken aufrecht halten','Nur eine leichte griffige Rolle verwenden und mit beiden Händen festhalten','Die Rolle nur knapp anheben','Auf halbem Weg kurz stoppen'),
  ('rolllift','en','Light foam roller lift in long sitting','Guide both arms evenly while seated','Sit on a mat with legs long and knees soft and rest a light foam roller across the thighs.','Hold the roller in both hands and raise it no higher than shoulder level with elbows soft.','Lower the roller slowly onto the thighs.','Keep the back upright','Use only a light easy-grip roller and hold it with both hands','Lift the roller just off the thighs','Pause halfway up'),
  ('rollsidearm','de','Diagonales Vorreichen mit Rolle im Stand','Die Flanke in einer kleinen Hüftbeuge dehnen','Hüftbreit stehen und eine leichte Schaumstoffrolle quer mit beiden Händen vor dem Bauch halten.','Die Hüfte leicht nach hinten schieben und die Rolle mit langen Armen schräg nach links vorn führen.','Nach einem Atemzug mittig aufrichten und zur anderen Seite wechseln.','Beide Füße gleichmäßig belasten','Die Rolle mit beiden Händen sicher unter Schulterhöhe halten und den Rücken lang lassen','Gerade nach vorn reichen','Einen zweiten Atemzug bleiben'),
  ('rollsidearm','en','Standing diagonal reach with a foam roller','Stretch the flank in a small hip hinge','Stand hip-width apart holding a light foam roller horizontally in both hands at waist level.','Move the hips slightly back and reach the roller diagonally forwards to the left with long arms.','After a breath return upright at centre and switch sides.','Load both feet evenly','Hold the roller securely with both hands below shoulder level and keep the spine long','Reach straight ahead','Stay for another breath'),
  ('rollsaw','de','Kurzes Vorrollen im Unterarmstütz auf den Knien','Die Rumpfspannung gegen das Vorrollen halten','Im Kniestütz auf einer Matte beide Unterarme parallel auf eine quer liegende feste Schaumstoffrolle legen.','Die Rolle mit beiden Unterarmen wenige Zentimeter vorschieben und von den Knien bis zum Kopf lang bleiben.','Die Ellenbogen langsam unter die Schultern zurückführen und die Hüfte nach hinten absetzen.','Den Bauch aktiv halten','Nur unter direkter Aufsicht nach stabilem Unterarmstütz üben und vor dem Durchhängen abbrechen','Die Unterarme auf der Matte lassen','Den kurzen Rückweg verlangsamen'),
  ('rollsaw','en','Short kneeling forearm roller saw','Hold trunk tension against a forward roll','Kneel on a mat and rest both forearms parallel on a firm foam roller set across the mat.','Move the roller forwards a few centimetres with the forearms while keeping a long line from knees to head.','Bring elbows slowly under shoulders and sit hips back.','Keep the abdomen engaged','Require direct supervision and a stable forearm plank first and stop before the hips sag','Plant forearms on the mat','Slow the short return'),
  ('rolltuck','de','Kleines Beckeneinrollen mit weicher Rolle zwischen den Knien','Den Unterbauch bei sanftem Knieschluss einsetzen','Auf der Matte in Rückenlage eine kurze weiche Schaumstoffrolle zwischen den Knien halten und die gebeugten Beine anheben.','Beide Arme auf der Matte lassen und das Becken mit einer kleinen Bewegung in Richtung Rippen einrollen.','Langsam ablegen und beide Füße aufsetzen, dann die Rolle entnehmen.','Die Knie nur leicht zusammendrücken','Nur nach sicherem Beckeneinrollen üben und die Rolle weit vom Gesicht halten','Die Füße aufgestellt lassen','Den Rückweg verlangsamen'),
  ('rolltuck','en','Small pelvic curl with a soft roller between knees','Engage the lower abdominals with light knee pressure','Lie face up on a mat holding a short soft foam roller between the knees and raise the bent legs.','Keep arms on the mat and curl the pelvis a little towards the ribs.','Lower slowly and set both feet down before removing the roller.','Squeeze the knees only lightly','Master pelvic curls first and keep the roller well away from the face','Keep feet planted','Slow the return'),
  ('wheelshort','de','Freies kurzes Ausrollen auf den Knien','Den Rollweg ohne Anschlag selbst begrenzen','Auf einer Matte knien und ein geprüftes Bauchrad mit beiden Händen unter den Schultern fassen.','Das Rad langsam nur eine Handbreit vorrollen und die Hüfte mitführen, der Rücken bleibt ruhig.','Das Rad unter die Schultern zurückziehen und die Hüfte zu den Fersen bewegen.','Schultern und Hüfte bewegen sich gemeinsam','Nur unter direkter Aufsicht nach sicherem Ausrollen bis zum Wandanschlag üben und vor dem Hohlkreuz stoppen','Im Kniestütz ohne Rollen bleiben','Die Rückkehr verlangsamen'),
  ('wheelshort','en','Short free kneeling ab wheel rollout','Control rolling distance without a stop','Kneel on a mat and grip a checked ab wheel in both hands under the shoulders.','Roll the wheel forward only a hand span slowly moving the hips along while keeping the back steady.','Pull the wheel under the shoulders and ease hips towards heels.','Move shoulders and hips together','Require direct supervision and a stable wall-limited rollout first and stop before the back arches','Stay in kneeling support without rolling','Slow the return'),
  ('wheelstand','de','Begrenztes Ausrollen aus tiefer Hüftbeuge zur Wand','Das Bauchrad aus einer stabilen Hüftbeuge bremsen','Im hüftbreiten Stand mit gebeugten Knien aus der Hüfte vorbeugen und das geprüfte Bauchrad wenige Zentimeter vor einer festen Wand sicher fassen.','Mit beiden Füßen fest am Boden das Rad langsam bis zur Wand rollen und die Hüfte hoch halten.','Das Rad zum Ausgangspunkt zurückziehen und erst im sicheren Stand ohne Belastung loslassen.','Den Rücken lang halten','Nur unter direkter Sicherung nach sicherem freiem Ausrollen im Kniestand und bei bequemem Bodenkontakt üben, bei Kontrollverlust abbrechen','Ohne Rad die Hüftbeuge üben','Den Rückweg verlangsamen'),
  ('wheelstand','en','Wall-limited ab wheel roll from a deep standing hinge','Brake the wheel from a stable hip hinge','Stand hip-width apart with knees bent, fold from the hips and grip a checked ab wheel just a few centimetres from a solid wall.','Keeping both feet firmly down roll slowly to the wall with hips high.','Draw the wheel back to the start and release only once balanced and unloaded.','Keep the spine long','Require direct spotting, a steady free kneeling rollout and easy floor reach and stop for loss of control','Practise the hinge without the wheel','Slow the return')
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
  ('named/maple/openchest-v1.png','68fd3e95b1effb7542529e8f803d09e0107438953ad728dbb00cc983fd198b01',2095,751,'behind head chest stretch','1259','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 02e286bc-3fe5-4249-8d14-885628d87c58

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Brust öffnen mit Händen neben den Ohren
Summary: Die Brust im aufrechten Stand sanft dehnen
Purpose: Die Brust im aufrechten Stand sanft dehnen
Setup: Mit Platz zu beiden Seiten hüftbreit stehen und die Hände locker neben die Ohren heben.
Starting position: Mit Platz zu beiden Seiten hüftbreit stehen und die Hände locker neben die Ohren heben.
Ordered execution: 1. Mit Platz zu beiden Seiten hüftbreit stehen und die Hände locker neben die Ohren heben.
2. Die Ellenbogen langsam zur Seite öffnen und die Schulterblätter leicht zueinander führen.
3. Einen ruhigen Atemzug halten, dann die Arme wieder ablegen.
Finish and reset: Einen ruhigen Atemzug halten, dann die Arme wieder ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über der Hüfte lassen; Den Kopf frei lassen und nur bis zu einem leichten Zug öffnen
Quality criteria: Die Rippen über der Hüfte lassen. Den Kopf frei lassen und nur bis zu einem leichten Zug öffnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über der Hüfte lassen. Die Hände an die Schultern legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Kopf frei lassen und nur bis zu einem leichten Zug öffnen.
Prerequisites: Stoppsignal verstehen. Den Kopf frei lassen und nur bis zu einem leichten Zug öffnen.
Fallback: Die Hände an die Schultern legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing chest stretch with hands beside ears
Summary: Gently stretch the chest while standing tall
Purpose: Gently stretch the chest while standing tall
Setup: Stand hip-width apart with room to either side and float the hands beside the ears.
Starting position: Stand hip-width apart with room to either side and float the hands beside the ears.
Ordered execution: 1. Stand hip-width apart with room to either side and float the hands beside the ears.
2. Open the elbows slowly out to the sides and ease the shoulder blades together.
3. Hold for one relaxed breath and lower the arms.
Finish and reset: Hold for one relaxed breath and lower the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over hips; Leave the head free and stop at a gentle stretch
Quality criteria: Keep ribs over hips. Leave the head free and stop at a gentle stretch.
Common mistakes and corrections: Control is lost. → Keep ribs over hips. Rest hands on the shoulders.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Leave the head free and stop at a gentle stretch.
Prerequisites: Understand the stop signal. Leave the head free and stop at a gentle stretch.
Fallback: Rest hands on the shoulders
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands float beside ears, never behind head. Elbows gently open sideways then arms down.'),
  ('named/maple/toesback-v1.png','48c2aac4a6ca9916eae629070daa6ddcc94c98097743cd4fdeaf83d0857b0e12',2172,724,'assisted lying calves stretch','1708','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bd8934c9-1e53-4598-b1ef-ed83f969929a

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Schienbein / Tibialis / Tibialis Anterior

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Aktive Wadendehnung in Rückenlage
Summary: Den Fuß mit eigener Kraft zum Schienbein führen
Purpose: Den Fuß mit eigener Kraft zum Schienbein führen
Setup: Auf einer Matte in Rückenlage den linken Fuß aufstellen und das rechte Bein lang ablegen.
Starting position: Auf einer Matte in Rückenlage den linken Fuß aufstellen und das rechte Bein lang ablegen.
Ordered execution: 1. Auf einer Matte in Rückenlage den linken Fuß aufstellen und das rechte Bein lang ablegen.
2. Die rechte Ferse liegen lassen und den Vorfuß langsam zum Schienbein ziehen.
3. Einen Atemzug halten, den Fuß locker lassen und die Beine wechseln.
Finish and reset: Einen Atemzug halten, den Fuß locker lassen und die Beine wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Zehen entspannt lassen; Nur mit eigener Kraft und ohne Schmerz bewegen
Quality criteria: Die Zehen entspannt lassen. Nur mit eigener Kraft und ohne Schmerz bewegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Zehen entspannt lassen. Den Fuß nur wenig anziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit eigener Kraft und ohne Schmerz bewegen.
Prerequisites: Stoppsignal verstehen. Nur mit eigener Kraft und ohne Schmerz bewegen.
Fallback: Den Fuß nur wenig anziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Active calf stretch lying on the back
Summary: Draw the foot towards the shin under its own power
Purpose: Draw the foot towards the shin under its own power
Setup: Lie face up on a mat with the left foot planted and the right leg resting long.
Starting position: Lie face up on a mat with the left foot planted and the right leg resting long.
Ordered execution: 1. Lie face up on a mat with the left foot planted and the right leg resting long.
2. Keep the right heel down and slowly draw the forefoot towards the shin.
3. Hold for a breath, relax the foot and switch legs.
Finish and reset: Hold for a breath, relax the foot and switch legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep toes relaxed; Use only active movement within a pain-free range
Quality criteria: Keep toes relaxed. Use only active movement within a pain-free range.
Common mistakes and corrections: Control is lost. → Keep toes relaxed. Draw the foot back a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only active movement within a pain-free range.
Prerequisites: Understand the stop signal. Use only active movement within a pain-free range.
Fallback: Draw the foot back a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Full body side view, head down. One knee bent and other leg flat on mat. Foot of LONG leg angles toes up towards shin then relaxes, heel stays down.'),
  ('named/maple/fourfloor-v2.png','6399e1b6293275e3fb3c102563243a92f09cf0556122dfa087819b426583a141',2172,724,'assisted lying glutes stretch','1709','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f68699b6-1cc3-4235-8d6e-1750a150a21f

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Gesäßdehnung in Rückenlage mit überkreuztem Knöchel
Summary: Das Gesäß bei entspanntem Rücken dehnen
Purpose: Das Gesäß bei entspanntem Rücken dehnen
Setup: Auf der Matte beide Füße aufstellen und den rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen.
Starting position: Auf der Matte beide Füße aufstellen und den rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen.
Ordered execution: 1. Auf der Matte beide Füße aufstellen und den rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen.
2. Den linken Oberschenkel von hinten mit beiden Händen fassen und behutsam heranziehen.
3. Einen Atemzug halten, den linken Fuß abstellen und die Beine lösen, dann wechseln.
Finish and reset: Einen Atemzug halten, den linken Fuß abstellen und die Beine lösen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Schultern ablegen; Das rechte Knie frei lassen und bei Kniedruck sofort lösen
Quality criteria: Kopf und Schultern ablegen. Das rechte Knie frei lassen und bei Kniedruck sofort lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Schultern ablegen. Den linken Fuß am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das rechte Knie frei lassen und bei Kniedruck sofort lösen.
Prerequisites: Stoppsignal verstehen. Das rechte Knie frei lassen und bei Kniedruck sofort lösen.
Fallback: Den linken Fuß am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine figure four glute stretch
Summary: Stretch the glutes with a relaxed back
Purpose: Stretch the glutes with a relaxed back
Setup: Lie on a mat with both feet planted and rest the right ankle on the left thigh above the knee.
Starting position: Lie on a mat with both feet planted and rest the right ankle on the left thigh above the knee.
Ordered execution: 1. Lie on a mat with both feet planted and rest the right ankle on the left thigh above the knee.
2. Hold the back of the left thigh in both hands and gently draw it closer.
3. Hold for one breath, set the left foot down and uncross before switching.
Finish and reset: Hold for one breath, set the left foot down and uncross before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head and shoulders down; Keep the right knee free and release immediately for knee pressure
Quality criteria: Rest the head and shoulders down. Keep the right knee free and release immediately for knee pressure.
Common mistakes and corrections: Control is lost. → Rest the head and shoulders down. Leave the left foot down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the right knee free and release immediately for knee pressure.
Prerequisites: Understand the stop signal. Keep the right knee free and release immediately for knee pressure.
Fallback: Leave the left foot down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back, right ankle crosses left thigh forming a figure four. Grasp behind LEFT thigh, never push down on knee. All frames have the back of the head resting flush on the mat, eyes up, neck fully relaxed, no crunch. One ankle across opposite thigh.'),
  ('named/maple/heelhold-v1.png','9c461500cd3ddbeed054eda008a423c25391c045b58a4f82917dc580b9cc7645',2172,724,'assisted prone lying quads stretch','1713','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 939edf72-7af1-47a6-aaaf-d09117b71c11

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Oberschenkelvorderseite in Bauchlage dehnen
Summary: Den vorderen Oberschenkel bei ruhiger Hüfte dehnen
Purpose: Den vorderen Oberschenkel bei ruhiger Hüfte dehnen
Setup: Auf einer Matte in Bauchlage die Stirn am linken Unterarm ablegen und das rechte Knie beugen.
Starting position: Auf einer Matte in Bauchlage die Stirn am linken Unterarm ablegen und das rechte Knie beugen.
Ordered execution: 1. Auf einer Matte in Bauchlage die Stirn am linken Unterarm ablegen und das rechte Knie beugen.
2. Bei bequem erreichbarem Fuß mit der rechten Hand das Fußgelenk fassen und die Ferse sanft zum Gesäß führen.
3. Kurz ruhig atmen, den Griff lösen und das Bein langsam ablegen, dann wechseln.
Finish and reset: Kurz ruhig atmen, den Griff lösen und das Bein langsam ablegen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten liegen auf; Nur bei frei erreichbarem Fuß üben und bei Knieschmerz sofort lösen
Quality criteria: Beide Beckenseiten liegen auf. Nur bei frei erreichbarem Fuß üben und bei Knieschmerz sofort lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten liegen auf. Das Knie ohne Handkontakt beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei frei erreichbarem Fuß üben und bei Knieschmerz sofort lösen.
Prerequisites: Stoppsignal verstehen. Nur bei frei erreichbarem Fuß üben und bei Knieschmerz sofort lösen.
Fallback: Das Knie ohne Handkontakt beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone front thigh stretch
Summary: Stretch the front thigh with steady hips
Purpose: Stretch the front thigh with steady hips
Setup: Lie face down on a mat with the forehead resting on the left forearm and bend the right knee.
Starting position: Lie face down on a mat with the forehead resting on the left forearm and bend the right knee.
Ordered execution: 1. Lie face down on a mat with the forehead resting on the left forearm and bend the right knee.
2. If the foot is easily within reach hold the right ankle with the right hand and gently guide the heel towards the buttocks.
3. Breathe calmly, release the ankle and lower the leg slowly before switching.
Finish and reset: Breathe calmly, release the ankle and lower the leg slowly before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hips down; Require easy reach and release immediately for knee pain
Quality criteria: Keep both hips down. Require easy reach and release immediately for knee pain.
Common mistakes and corrections: Control is lost. → Keep both hips down. Bend the knee without holding it.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require easy reach and release immediately for knee pain.
Prerequisites: Understand the stop signal. Require easy reach and release immediately for knee pain.
Fallback: Bend the knee without holding it
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone on mat, forehead resting on left forearm. Right hand holds same side ankle gently in centre then releases.'),
  ('named/maple/innerside-v1.png','ac42d8acb064c2126f2cea1b3dff5f0f93ef5a8b8c340ab152ce4895f6ad5c02',2172,724,'assisted side lying adductor stretch','1712','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 68ec425b-6926-43f4-8c94-b66f844d7609

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Innenschenkel in Seitenlage auf niedriger Box dehnen
Summary: Den oberen Innenschenkel entspannt öffnen
Purpose: Den oberen Innenschenkel entspannt öffnen
Setup: Links auf einer Matte liegen, den Kopf auf dem linken Arm ablegen und das untere Knie beugen.
Starting position: Links auf einer Matte liegen, den Kopf auf dem linken Arm ablegen und das untere Knie beugen.
Ordered execution: 1. Links auf einer Matte liegen, den Kopf auf dem linken Arm ablegen und das untere Knie beugen.
2. Das rechte Bein leicht nach vorn führen und den Unterschenkel auf einer festen niedrigen Box ablegen.
3. Ruhig atmen, das Bein leicht anheben und vor der Box ablegen, dann wechseln.
Finish and reset: Ruhig atmen, das Bein leicht anheben und vor der Box ablegen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken seitlich gestapelt lassen; Nur eine kippsichere niedrige Auflage nutzen und nie auf das Knie drücken
Quality criteria: Das Becken seitlich gestapelt lassen. Nur eine kippsichere niedrige Auflage nutzen und nie auf das Knie drücken.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken seitlich gestapelt lassen. Das obere Knie etwas beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur eine kippsichere niedrige Auflage nutzen und nie auf das Knie drücken.
Prerequisites: Stoppsignal verstehen. Nur eine kippsichere niedrige Auflage nutzen und nie auf das Knie drücken.
Fallback: Das obere Knie etwas beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying inner thigh stretch on a low box
Summary: Relax the upper inner thigh in a supported position
Purpose: Relax the upper inner thigh in a supported position
Setup: Lie on the left side on a mat with head resting on the left arm and bottom knee bent.
Starting position: Lie on the left side on a mat with head resting on the left arm and bottom knee bent.
Ordered execution: 1. Lie on the left side on a mat with head resting on the left arm and bottom knee bent.
2. Move the right leg slightly forward and rest the lower leg on a solid low box.
3. Breathe calmly, lift the leg slightly and lower it in front of the box before changing sides.
Finish and reset: Breathe calmly, lift the leg slightly and lower it in front of the box before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips stacked; Use a low stable support and never press on the knee
Quality criteria: Keep hips stacked. Use a low stable support and never press on the knee.
Common mistakes and corrections: Control is lost. → Keep hips stacked. Bend the top knee slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a low stable support and never press on the knee.
Prerequisites: Understand the stop signal. Use a low stable support and never press on the knee.
Fallback: Bend the top knee slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side lying on mat, bottom leg bent, upper leg supported by a low solid box under calf in middle panel.'),
  ('named/maple/heelbend-v1.png','061ab1d66635485786bc3522cbfcc4be286730bf8f524c948bc200a485e6384b',2172,724,'flexible assisted prone hamstring','0016','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d9d984f-f6ae-412a-9d69-ee85a117fec2

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Fersenwechsel in Bauchlage
Summary: Die Beinrückseite im Wechsel aktivieren
Purpose: Die Beinrückseite im Wechsel aktivieren
Setup: Auf einer Matte in Bauchlage die Stirn auf die Unterarme legen und beide Beine lang lassen.
Starting position: Auf einer Matte in Bauchlage die Stirn auf die Unterarme legen und beide Beine lang lassen.
Ordered execution: 1. Auf einer Matte in Bauchlage die Stirn auf die Unterarme legen und beide Beine lang lassen.
2. Ein Knie langsam beugen und die Ferse in Richtung Gesäß führen, der Oberschenkel bleibt liegen.
3. Den Fuß behutsam ablegen und die andere Ferse heben.
Finish and reset: Den Fuß behutsam ablegen und die andere Ferse heben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken ruhig halten; Die Füße frei bewegen und bei unangenehmem Zug früher umkehren
Quality criteria: Das Becken ruhig halten. Die Füße frei bewegen und bei unangenehmem Zug früher umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken ruhig halten. Die Ferse nur wenig anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Füße frei bewegen und bei unangenehmem Zug früher umkehren.
Prerequisites: Stoppsignal verstehen. Die Füße frei bewegen und bei unangenehmem Zug früher umkehren.
Fallback: Die Ferse nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating prone heel curls
Summary: Activate the backs of the thighs in turn
Purpose: Activate the backs of the thighs in turn
Setup: Lie face down on a mat with forehead on the forearms and both legs long.
Starting position: Lie face down on a mat with forehead on the forearms and both legs long.
Ordered execution: 1. Lie face down on a mat with forehead on the forearms and both legs long.
2. Slowly bend one knee and guide the heel towards the buttocks with the thigh resting down.
3. Ease the foot down and lift the other heel.
Finish and reset: Ease the foot down and lift the other heel.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Let the feet move freely and turn back early if uncomfortable
Quality criteria: Keep the pelvis still. Let the feet move freely and turn back early if uncomfortable.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Lift the heel only a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Let the feet move freely and turn back early if uncomfortable.
Prerequisites: Understand the stop signal. Let the feet move freely and turn back early if uncomfortable.
Fallback: Lift the heel only a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face down throughout. Forehead on folded forearms. One knee bends to bring heel up, thigh down, switch sides.'),
  ('named/maple/curlassist-v1.png','879a3a38e43a371815410a42288bfb92b7deb25572054a2c239336a594dc3ac1',2172,724,'assisted sit-up','1758','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b87fd145-2128-450d-9f1e-ff2895781b74

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzes Aufrollen mit den Händen an den Oberschenkeln
Summary: Das Aufrollen mit den eigenen Händen unterstützen
Purpose: Das Aufrollen mit den eigenen Händen unterstützen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und mit den Händen die Oberschenkelrückseiten locker fassen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und mit den Händen die Oberschenkelrückseiten locker fassen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und mit den Händen die Oberschenkelrückseiten locker fassen.
2. Ausatmen und die Schulterblätter mit leichter Hilfe der Hände ein kleines Stück anheben.
3. Den Oberkörper langsam ablegen und erst dann den Griff lösen.
Finish and reset: Den Oberkörper langsam ablegen und erst dann den Griff lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Zwischen Kinn und Brust Platz lassen; Füße frei aufstellen und nur ohne Nackenbeschwerden üben
Quality criteria: Zwischen Kinn und Brust Platz lassen. Füße frei aufstellen und nur ohne Nackenbeschwerden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Zwischen Kinn und Brust Platz lassen. Nur den Bauch anspannen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Füße frei aufstellen und nur ohne Nackenbeschwerden üben.
Prerequisites: Stoppsignal verstehen. Füße frei aufstellen und nur ohne Nackenbeschwerden üben.
Fallback: Nur den Bauch anspannen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short thigh-assisted curl
Summary: Use the hands to assist a small curl
Purpose: Use the hands to assist a small curl
Setup: Lie on a mat with both feet planted and hold the backs of the thighs lightly.
Starting position: Lie on a mat with both feet planted and hold the backs of the thighs lightly.
Ordered execution: 1. Lie on a mat with both feet planted and hold the backs of the thighs lightly.
2. Exhale and lift the shoulder blades a short way with gentle assistance from the hands.
3. Lower the upper body slowly before releasing the grip.
Finish and reset: Lower the upper body slowly before releasing the grip.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep space between chin and chest; Leave the feet unrestrained and stop for neck discomfort
Quality criteria: Keep space between chin and chest. Leave the feet unrestrained and stop for neck discomfort.
Common mistakes and corrections: Control is lost. → Keep space between chin and chest. Brace without lifting.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Leave the feet unrestrained and stop for neck discomfort.
Prerequisites: Understand the stop signal. Leave the feet unrestrained and stop for neck discomfort.
Fallback: Brace without lifting
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, soles down, bent knees, both hands hold behind thighs to help raise shoulders just slightly.'),
  ('named/maple/sidetilt-v1.png','8702c5dc3299099ea200c5c34f91ff15a2de28079c93c6795cf38d40ee712741',2149,732,'assisted lying leg raise with lateral throw down','0012','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 514408e1-32b2-4047-8e85-a7223b2bc0a5

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Seitliches Absenken gebeugter Beine in Rückenlage
Summary: Die Drehung der Beine mit dem Rumpf bremsen
Purpose: Die Drehung der Beine mit dem Rumpf bremsen
Setup: In Rückenlage auf der Matte die Arme seitlich ablegen und die gebeugten Beine nacheinander anheben.
Starting position: In Rückenlage auf der Matte die Arme seitlich ablegen und die gebeugten Beine nacheinander anheben.
Ordered execution: 1. In Rückenlage auf der Matte die Arme seitlich ablegen und die gebeugten Beine nacheinander anheben.
2. Beide Knie zusammen ein kleines Stück nach rechts neigen, beide Schultern bleiben am Boden.
3. Zur Mitte zurückkehren, links wiederholen und die Füße einzeln abstellen.
Finish and reset: Zur Mitte zurückkehren, links wiederholen und die Füße einzeln abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Weg klein halten; Erst nach sicherem Beinheben üben und die Beine nie fallen lassen
Quality criteria: Den Weg klein halten. Erst nach sicherem Beinheben üben und die Beine nie fallen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Weg klein halten. Die Füße aufgestellt lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Beinheben üben und die Beine nie fallen lassen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Beinheben üben und die Beine nie fallen lassen.
Fallback: Die Füße aufgestellt lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small supine bent-knee side lowers
Summary: Use the trunk to brake rotation of the legs
Purpose: Use the trunk to brake rotation of the legs
Setup: Lie face up on a mat with arms out and raise the bent legs one at a time.
Starting position: Lie face up on a mat with arms out and raise the bent legs one at a time.
Ordered execution: 1. Lie face up on a mat with arms out and raise the bent legs one at a time.
2. Tilt both knees together a short way to the right while keeping both shoulders grounded.
3. Return to centre, repeat to the left and lower one foot at a time.
Finish and reset: Return to centre, repeat to the left and lower one foot at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the range small; Master leg raises first and never drop the legs
Quality criteria: Keep the range small. Master leg raises first and never drop the legs.
Common mistakes and corrections: Control is lost. → Keep the range small. Keep both feet planted.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master leg raises first and never drop the legs.
Prerequisites: Understand the stop signal. Master leg raises first and never drop the legs.
Fallback: Keep both feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. From foot end. Lying supine with arms wide. Bent knees together upright then small tilt right, centre.'),
  ('named/maple/lowerslow-v1.png','ad79382fb0bffda2a2374eaf9afa9eb5b047fad4b4920b119d81db63ca29de74',2172,724,'assisted hanging knee raise with throw down','0010','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fafe94a1-db9f-4b1f-91af-39deab6ff768

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Knieheben im Hang mit gebremstem Absenken
Summary: Das Absenken ohne Pendeln kontrollieren
Purpose: Das Absenken ohne Pendeln kontrollieren
Setup: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Knie aus dem aktiven Hang bis Hüfthöhe heben.
Starting position: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Knie aus dem aktiven Hang bis Hüfthöhe heben.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Knie aus dem aktiven Hang bis Hüfthöhe heben.
2. Beide Knie über drei ruhige Zählschritte senken und die Beine gebeugt lassen.
3. Beide Füße sicher auf die Matte setzen und erst dann loslassen.
Finish and reset: Beide Füße sicher auf die Matte setzen und erst dann loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern aktiv halten; Nur unter direkter Aufsicht nach stabilem Knieheben üben und bei Griffverlust oder Schwung sofort absetzen
Quality criteria: Die Schultern aktiv halten. Nur unter direkter Aufsicht nach stabilem Knieheben üben und bei Griffverlust oder Schwung sofort absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern aktiv halten. Die Füße früher abstellen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Knieheben üben und bei Griffverlust oder Schwung sofort absetzen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Knieheben üben und bei Griffverlust oder Schwung sofort absetzen.
Fallback: Die Füße früher abstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging knee raise with a slow lowering phase
Summary: Control the descent without swinging
Purpose: Control the descent without swinging
Setup: Grip a checked reachable bar over a mat overhand and raise the knees to hip level from an active hang.
Starting position: Grip a checked reachable bar over a mat overhand and raise the knees to hip level from an active hang.
Ordered execution: 1. Grip a checked reachable bar over a mat overhand and raise the knees to hip level from an active hang.
2. Lower both knees over three steady counts keeping the legs bent.
3. Plant both feet securely on the mat before letting go.
Finish and reset: Plant both feet securely on the mat before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders engaged; Require direct supervision and a stable hanging knee raise and set feet down at the first sign of grip loss or swinging
Quality criteria: Keep shoulders engaged. Require direct supervision and a stable hanging knee raise and set feet down at the first sign of grip loss or swinging.
Common mistakes and corrections: Control is lost. → Keep shoulders engaged. Set feet down sooner.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hanging knee raise and set feet down at the first sign of grip loss or swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hanging knee raise and set feet down at the first sign of grip loss or swinging.
Fallback: Set feet down sooner
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reachable bar just above head and mat. Both hands hold bar while bent knees lower slowly, feet land on mat.'),
  ('named/maple/towelpress-v1.png','33277c6acedc2c621f50b38a63f74af4d921f0bd501ddddccd20222edd88df16',2172,724,'assisted standing triceps extension (with towel)','0018','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5cec1b4e-f55d-47eb-addb-c9c1c613a8cb

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Ellenbogenstrecken mit Handtuch
Summary: Den Ellenbogen gegen sanften eigenen Widerstand strecken
Purpose: Den Ellenbogen gegen sanften eigenen Widerstand strecken
Setup: Aufrecht stehen und ein Handtuch hinter der rechten Schulter oben rechts und unten links fassen.
Starting position: Aufrecht stehen und ein Handtuch hinter der rechten Schulter oben rechts und unten links fassen.
Ordered execution: 1. Aufrecht stehen und ein Handtuch hinter der rechten Schulter oben rechts und unten links fassen.
2. Den rechten Ellenbogen langsam strecken und mit der linken Hand leicht nachgeben.
3. Den Ellenbogen wieder beugen und erst ohne Zug den Griff wechseln.
Finish and reset: Den Ellenbogen wieder beugen und erst ohne Zug den Griff wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberarm neben dem Ohr halten; Nur mit schmerzfreier Schulter üben und das Handtuch seitlich vom Hals lassen
Quality criteria: Den Oberarm neben dem Ohr halten. Nur mit schmerzfreier Schulter üben und das Handtuch seitlich vom Hals lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberarm neben dem Ohr halten. Ohne Gegenzug üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit schmerzfreier Schulter üben und das Handtuch seitlich vom Hals lassen.
Prerequisites: Stoppsignal verstehen. Nur mit schmerzfreier Schulter üben und das Handtuch seitlich vom Hals lassen.
Fallback: Ohne Gegenzug üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm elbow extension with a towel
Summary: Extend the elbow against gentle self-resistance
Purpose: Extend the elbow against gentle self-resistance
Setup: Stand upright holding a towel behind the right shoulder with the right hand high and left hand low.
Starting position: Stand upright holding a towel behind the right shoulder with the right hand high and left hand low.
Ordered execution: 1. Stand upright holding a towel behind the right shoulder with the right hand high and left hand low.
2. Slowly extend the right elbow while the left hand yields slightly.
3. Bend the elbow again and switch the grip only once tension is gone.
Finish and reset: Bend the elbow again and switch the grip only once tension is gone.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm beside the ear; Require pain-free shoulders and keep the towel to the side of the neck
Quality criteria: Keep the upper arm beside the ear. Require pain-free shoulders and keep the towel to the side of the neck.
Common mistakes and corrections: Control is lost. → Keep the upper arm beside the ear. Use no counterpressure.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require pain-free shoulders and keep the towel to the side of the neck.
Prerequisites: Understand the stop signal. Require pain-free shoulders and keep the towel to the side of the neck.
Fallback: Use no counterpressure
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Rear view. A single towel hangs vertically behind right shoulder between high right hand and low left hand, upper elbow straightens.'),
  ('named/maple/ballopen-v1.png','0e927397bb4807e678c9522ebd877607ddb349515839d7d8d2c7769d02a73522',2172,724,'chest stretch with exercise ball','1272','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d343688c-49be-49f0-8b22-14dac5eb5230

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Gymnastikball / Stability ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Brustöffnung im Boxsitz mit Gymnastikball
Summary: Die Schultern beim Öffnen der Brust entspannen
Purpose: Die Schultern beim Öffnen der Brust entspannen
Setup: Auf einer festen Box sitzen und die Hände seitlich auf einen Gymnastikball vor den Knien legen.
Starting position: Auf einer festen Box sitzen und die Hände seitlich auf einen Gymnastikball vor den Knien legen.
Ordered execution: 1. Auf einer festen Box sitzen und die Hände seitlich auf einen Gymnastikball vor den Knien legen.
2. Den Ball ein Stück heranrollen und dabei die Ellenbogen seitlich öffnen.
3. Einen Atemzug halten und den Ball langsam wieder vorrollen.
Finish and reset: Einen Atemzug halten und den Ball langsam wieder vorrollen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Brustbein leicht anheben; Den Ball mit beiden Händen führen und das Gewicht auf der Box lassen
Quality criteria: Das Brustbein leicht anheben. Den Ball mit beiden Händen führen und das Gewicht auf der Box lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Brustbein leicht anheben. Die Ellenbogen weniger öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Ball mit beiden Händen führen und das Gewicht auf der Box lassen.
Prerequisites: Stoppsignal verstehen. Den Ball mit beiden Händen führen und das Gewicht auf der Box lassen.
Fallback: Die Ellenbogen weniger öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated chest opening with a stability ball and box
Summary: Relax the shoulders as the chest opens
Purpose: Relax the shoulders as the chest opens
Setup: Sit on a solid box and place the hands on the sides of a stability ball in front of the knees.
Starting position: Sit on a solid box and place the hands on the sides of a stability ball in front of the knees.
Ordered execution: 1. Sit on a solid box and place the hands on the sides of a stability ball in front of the knees.
2. Roll the ball closer a short way while opening the elbows out to the sides.
3. Hold for a breath and slowly roll the ball forward again.
Finish and reset: Hold for a breath and slowly roll the ball forward again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Lift the breastbone slightly; Guide the ball with both hands and keep weight on the box
Quality criteria: Lift the breastbone slightly. Guide the ball with both hands and keep weight on the box.
Common mistakes and corrections: Control is lost. → Lift the breastbone slightly. Open the elbows less.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Guide the ball with both hands and keep weight on the box.
Prerequisites: Understand the stop signal. Guide the ball with both hands and keep weight on the box.
Fallback: Open the elbows less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on a BOX throughout with ONE large ball on floor in front. Hands roll the ball closer as elbows open, then back.'),
  ('named/maple/huground-v1.png','f585f9885d38a8fc580434a256c1c11fd02e9d8e2b60272bea646ea9ecd05a41',2172,724,'exercise ball hug','1338','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c3744048-631e-4a05-829f-de022979510b

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Gymnastikball im Kniestand umarmen
Summary: Den oberen Rücken behutsam runden
Purpose: Den oberen Rücken behutsam runden
Setup: Auf einer Matte vor einem Gymnastikball knien und das Gesäß zu den Fersen führen.
Starting position: Auf einer Matte vor einem Gymnastikball knien und das Gesäß zu den Fersen führen.
Ordered execution: 1. Auf einer Matte vor einem Gymnastikball knien und das Gesäß zu den Fersen führen.
2. Den Ball locker mit beiden Armen umfassen und die Schulterblätter auseinander gleiten lassen.
3. Ruhig ausatmen, den Griff lockern und wieder aufrichten.
Finish and reset: Ruhig ausatmen, den Griff lockern und wieder aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf frei halten; Das Gesäß tief lassen und den Ball ohne Körpergewicht umfassen
Quality criteria: Den Kopf frei halten. Das Gesäß tief lassen und den Ball ohne Körpergewicht umfassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf frei halten. Die Hände nur seitlich auflegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Gesäß tief lassen und den Ball ohne Körpergewicht umfassen.
Prerequisites: Stoppsignal verstehen. Das Gesäß tief lassen und den Ball ohne Körpergewicht umfassen.
Fallback: Die Hände nur seitlich auflegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling stability ball hug
Summary: Gently round the upper back
Purpose: Gently round the upper back
Setup: Kneel on a mat facing a stability ball and settle hips towards heels.
Starting position: Kneel on a mat facing a stability ball and settle hips towards heels.
Ordered execution: 1. Kneel on a mat facing a stability ball and settle hips towards heels.
2. Wrap both arms loosely around the ball and let the shoulder blades spread.
3. Exhale calmly, relax the arms and sit upright again.
Finish and reset: Exhale calmly, relax the arms and sit upright again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head free; Keep hips low and hug the ball without putting body weight on it
Quality criteria: Keep the head free. Keep hips low and hug the ball without putting body weight on it.
Common mistakes and corrections: Control is lost. → Keep the head free. Just rest the hands on the sides.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep hips low and hug the ball without putting body weight on it.
Prerequisites: Understand the stop signal. Keep hips low and hug the ball without putting body weight on it.
Fallback: Just rest the hands on the sides
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees down, hips on heels. Both arms hug a SINGLE large ball on floor in front. No sitting on ball.'),
  ('named/maple/kneelhip-v1.png','ca515e81f88d7e55565439e99cbd75af8c0b0d56310191eedb35800b1b04caa6',2172,724,'exercise ball hip flexor stretch pointed','1559','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b340edc2-9cb8-4701-af58-d71de56c2d61

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Ausfallschritt / Lunge, Dehnen / Stretch

German exercise reference
Name: Hüftbeuger dehnen im Halbkniestand am gesicherten Ball
Summary: Die Vorderseite der hinteren Hüfte verlängern
Purpose: Die Vorderseite der hinteren Hüfte verlängern
Setup: Im Halbkniestand auf der Matte den rechten Fuß vorn aufstellen und die Hände auf einen an der Wand gesicherten Gymnastikball legen.
Starting position: Im Halbkniestand auf der Matte den rechten Fuß vorn aufstellen und die Hände auf einen an der Wand gesicherten Gymnastikball legen.
Ordered execution: 1. Im Halbkniestand auf der Matte den rechten Fuß vorn aufstellen und die Hände auf einen an der Wand gesicherten Gymnastikball legen.
2. Das Becken leicht aufrichten und als Ganzes ein kleines Stück nach vorn schieben.
3. Ruhig atmen, zur Mitte zurückgehen und die Beine wechseln.
Finish and reset: Ruhig atmen, zur Mitte zurückgehen und die Beine wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Den vorderen Fuß flach aufstellen und den Ball nur als Orientierung berühren
Quality criteria: Den Oberkörper aufrecht halten. Den vorderen Fuß flach aufstellen und den Ball nur als Orientierung berühren.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Ohne Vorschieben im Halbkniestand bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den vorderen Fuß flach aufstellen und den Ball nur als Orientierung berühren.
Prerequisites: Stoppsignal verstehen. Den vorderen Fuß flach aufstellen und den Ball nur als Orientierung berühren.
Fallback: Ohne Vorschieben im Halbkniestand bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Half-kneeling hip flexor stretch with a secured ball
Summary: Lengthen the front of the trailing hip
Purpose: Lengthen the front of the trailing hip
Setup: Half kneel on a mat with the right foot forward and rest the hands on a stability ball secured against a wall.
Starting position: Half kneel on a mat with the right foot forward and rest the hands on a stability ball secured against a wall.
Ordered execution: 1. Half kneel on a mat with the right foot forward and rest the hands on a stability ball secured against a wall.
2. Tuck the pelvis slightly and glide a short way forward as a unit.
3. Breathe calmly, return to centre and switch legs.
Finish and reset: Breathe calmly, return to centre and switch legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the torso tall; Plant the front foot flat and touch the ball only as a guide
Quality criteria: Keep the torso tall. Plant the front foot flat and touch the ball only as a guide.
Common mistakes and corrections: Control is lost. → Keep the torso tall. Stay in half kneeling without gliding.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Plant the front foot flat and touch the ball only as a guide.
Prerequisites: Understand the stop signal. Plant the front foot flat and touch the ball only as a guide.
Fallback: Stay in half kneeling without gliding
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Half kneeling, front foot flat and rear knee on mat, hands on large ball held against wall ahead. Small forward shift.'),
  ('named/maple/sidelean-v1.png','8711376fffc423f3536325ed9638c171797bab755cd89b1d1607b899e62b1a1e',2172,724,'exercise ball lat stretch','1339','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fd82975f-4d81-4ea9-926b-152f5bf8d635

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Flankendehnung im gesicherten Ballsitz
Summary: Die Seite unterhalb der Achsel sanft dehnen
Purpose: Die Seite unterhalb der Achsel sanft dehnen
Setup: Auf einem zur Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und die linke Hand am Oberschenkel ablegen.
Starting position: Auf einem zur Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und die linke Hand am Oberschenkel ablegen.
Ordered execution: 1. Auf einem zur Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und die linke Hand am Oberschenkel ablegen.
2. Den rechten Arm heben und den Oberkörper leicht nach links neigen.
3. Einen Atemzug halten, aufrichten und mit der anderen Seite wiederholen.
Finish and reset: Einen Atemzug halten, aufrichten und mit der anderen Seite wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeine belasten; Nur bei sicherem Ballsitz und ohne Zusatzlast üben
Quality criteria: Beide Sitzbeine belasten. Nur bei sicherem Ballsitz und ohne Zusatzlast üben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeine belasten. Die rechte Hand auf die Schulter legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Ballsitz und ohne Zusatzlast üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Ballsitz und ohne Zusatzlast üben.
Fallback: Die rechte Hand auf die Schulter legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side stretch seated on a secured ball
Summary: Gently stretch the side below the armpit
Purpose: Gently stretch the side below the armpit
Setup: Sit on a stability ball secured against a wall with feet wide and left hand on the thigh.
Starting position: Sit on a stability ball secured against a wall with feet wide and left hand on the thigh.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet wide and left hand on the thigh.
2. Raise the right arm and lean the torso slightly left.
3. Hold for one breath, sit tall and repeat on the other side.
Finish and reset: Hold for one breath, sit tall and repeat on the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay evenly seated; Require a steady seat on the ball and keep the hands empty
Quality criteria: Stay evenly seated. Require a steady seat on the ball and keep the hands empty.
Common mistakes and corrections: Control is lost. → Stay evenly seated. Rest the right hand on the shoulder.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady seat on the ball and keep the hands empty.
Prerequisites: Understand the stop signal. Require a steady seat on the ball and keep the hands empty.
Fallback: Rest the right hand on the shoulder
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on large ball against wall, wide feet. Arm overhead and gentle side lean. Empty hands.'),
  ('named/maple/ballslide-v1.png','4e3660d804ab731a0455130d31d2f8605333120677dc7cd40f51144f3de0b053',2172,724,'exercise ball lower back stretch (pyramid)','1341','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5c7dc6f1-b00a-4209-a760-fc0b00dfd820

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Unterer Rücken / Lower Back, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Vorrollen des Gymnastikballs im Fersensitz
Summary: Den Rücken beim Vorreichen lang machen
Purpose: Den Rücken beim Vorreichen lang machen
Setup: Im Fersensitz auf der Matte beide Hände oben auf einen Gymnastikball legen.
Starting position: Im Fersensitz auf der Matte beide Hände oben auf einen Gymnastikball legen.
Ordered execution: 1. Im Fersensitz auf der Matte beide Hände oben auf einen Gymnastikball legen.
2. Den Ball mit beiden Händen vorrollen und den langen Oberkörper aus der Hüfte nach vorn neigen.
3. Ruhig ausatmen und den Ball beim Aufrichten zurückführen.
Finish and reset: Ruhig ausatmen und den Ball beim Aufrichten zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt hinten; Nur so weit rollen, dass die Hände leicht aufliegen und die Knie bequem bleiben
Quality criteria: Die Hüfte bleibt hinten. Nur so weit rollen, dass die Hände leicht aufliegen und die Knie bequem bleiben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt hinten. Weniger weit vorrollen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so weit rollen, dass die Hände leicht aufliegen und die Knie bequem bleiben.
Prerequisites: Stoppsignal verstehen. Nur so weit rollen, dass die Hände leicht aufliegen und die Knie bequem bleiben.
Fallback: Weniger weit vorrollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward ball roll from heel sitting
Summary: Lengthen the back while reaching forward
Purpose: Lengthen the back while reaching forward
Setup: Sit towards the heels on a mat with both hands on top of a stability ball.
Starting position: Sit towards the heels on a mat with both hands on top of a stability ball.
Ordered execution: 1. Sit towards the heels on a mat with both hands on top of a stability ball.
2. Roll the ball forwards with both hands and tip the long torso from the hips.
3. Breathe out slowly and roll the ball back while sitting up.
Finish and reset: Breathe out slowly and roll the ball back while sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips back; Roll only as far as the hands can rest lightly and the knees stay comfortable
Quality criteria: Keep the hips back. Roll only as far as the hands can rest lightly and the knees stay comfortable.
Common mistakes and corrections: Control is lost. → Keep the hips back. Shorten the roll.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Roll only as far as the hands can rest lightly and the knees stay comfortable.
Prerequisites: Understand the stop signal. Roll only as far as the hands can rest lightly and the knees stay comfortable.
Fallback: Shorten the roll
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees on mat, hips near heels. Roll ball forwards with both hands then back.'),
  ('named/maple/sideground-v1.png','521796b0a35a534c89f2ee1a98d4bb5a928e7a59d4e58c29acb60cee44b34562',2172,724,'exercise ball lying side lat stretch','1342','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e27c94fc-ea8d-4981-aa63-28d479f50ade

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Seitliches Ballrollen in Seitenlage
Summary: Die obere Flanke durch langes Reichen dehnen
Purpose: Die obere Flanke durch langes Reichen dehnen
Setup: Auf einer Matte links liegen, Knie beugen und den Kopf auf dem linken Arm ablegen, die rechte Hand liegt auf einem Gymnastikball vor der Brust.
Starting position: Auf einer Matte links liegen, Knie beugen und den Kopf auf dem linken Arm ablegen, die rechte Hand liegt auf einem Gymnastikball vor der Brust.
Ordered execution: 1. Auf einer Matte links liegen, Knie beugen und den Kopf auf dem linken Arm ablegen, die rechte Hand liegt auf einem Gymnastikball vor der Brust.
2. Den Ball mit der rechten Hand leicht in Richtung Kopfende rollen und die rechte Seite lang machen.
3. Den Ball langsam zurückholen und die Seite wechseln.
Finish and reset: Den Ball langsam zurückholen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften übereinander lassen; Kopf und Rumpf auf der Matte lassen und den Ball stets mit einer Hand führen
Quality criteria: Die Hüften übereinander lassen. Kopf und Rumpf auf der Matte lassen und den Ball stets mit einer Hand führen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften übereinander lassen. Den Weg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kopf und Rumpf auf der Matte lassen und den Ball stets mit einer Hand führen.
Prerequisites: Stoppsignal verstehen. Kopf und Rumpf auf der Matte lassen und den Ball stets mit einer Hand führen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying ball reach
Summary: Stretch the upper flank with a long reach
Purpose: Stretch the upper flank with a long reach
Setup: Lie on the left side on a mat with knees bent, head on the left arm and right hand resting on a stability ball in front of the chest.
Starting position: Lie on the left side on a mat with knees bent, head on the left arm and right hand resting on a stability ball in front of the chest.
Ordered execution: 1. Lie on the left side on a mat with knees bent, head on the left arm and right hand resting on a stability ball in front of the chest.
2. Roll the ball a little towards the head end of the mat with the right hand and lengthen the right side.
3. Slowly bring the ball back and switch sides.
Finish and reset: Slowly bring the ball back and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack the hips; Rest the head and trunk on the mat and keep a guiding hand on the ball
Quality criteria: Stack the hips. Rest the head and trunk on the mat and keep a guiding hand on the ball.
Common mistakes and corrections: Control is lost. → Stack the hips. Shorten the reach.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Rest the head and trunk on the mat and keep a guiding hand on the ball.
Prerequisites: Understand the stop signal. Rest the head and trunk on the mat and keep a guiding hand on the ball.
Fallback: Shorten the reach
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side lying knees bent, head supported on lower arm throughout. Upper hand rolls large ball on floor towards head end.'),
  ('named/maple/seatheel-v1.png','1a2f64b046ee92846b534acf5a6f3560adc957680ba15f3f406d6731fe80b537',2172,724,'exercise ball seated hamstring stretch','1560','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2566c0f3-b979-456e-b4f2-3bf94e0dbbd3

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Beinrückseite im gesicherten Ballsitz dehnen
Summary: Die Oberschenkelrückseite mit langem Rücken dehnen
Purpose: Die Oberschenkelrückseite mit langem Rücken dehnen
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und die rechte Ferse etwas vor dem linken Fuß aufsetzen.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und die rechte Ferse etwas vor dem linken Fuß aufsetzen.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und die rechte Ferse etwas vor dem linken Fuß aufsetzen.
2. Das rechte Knie weich lassen und den Oberkörper mit langem Rücken aus der Hüfte leicht nach vorn neigen.
3. Ruhig atmen, aufrichten und die Füße wechseln.
Finish and reset: Ruhig atmen, aufrichten und die Füße wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände locker auf den Oberschenkeln ablegen; Nur im stabilen Sitz mit flachem linkem Fuß und sicherer rechter Ferse üben
Quality criteria: Die Hände locker auf den Oberschenkeln ablegen. Nur im stabilen Sitz mit flachem linkem Fuß und sicherer rechter Ferse üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände locker auf den Oberschenkeln ablegen. Die Ferse näher heranstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur im stabilen Sitz mit flachem linkem Fuß und sicherer rechter Ferse üben.
Prerequisites: Stoppsignal verstehen. Nur im stabilen Sitz mit flachem linkem Fuß und sicherer rechter Ferse üben.
Fallback: Die Ferse näher heranstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hamstring stretch seated on a secured ball
Summary: Stretch the back of the thigh with a long spine
Purpose: Stretch the back of the thigh with a long spine
Setup: Sit on a stability ball secured against a wall and place the right heel slightly ahead of the left foot.
Starting position: Sit on a stability ball secured against a wall and place the right heel slightly ahead of the left foot.
Ordered execution: 1. Sit on a stability ball secured against a wall and place the right heel slightly ahead of the left foot.
2. Keep the right knee soft and tip forwards slightly from the hips with a long back.
3. Breathe calmly, sit tall and change feet.
Finish and reset: Breathe calmly, sit tall and change feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest hands lightly on thighs; Require a stable seat with left foot flat and right heel secure
Quality criteria: Rest hands lightly on thighs. Require a stable seat with left foot flat and right heel secure.
Common mistakes and corrections: Control is lost. → Rest hands lightly on thighs. Bring the heel closer.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable seat with left foot flat and right heel secure.
Prerequisites: Understand the stop signal. Require a stable seat with left foot flat and right heel secure.
Fallback: Bring the heel closer
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated throughout on ball against wall. Right heel extended forward on ground, toes up. Small forward hinge.'),
  ('named/maple/seatelbow-v1.png','35292394a640d997d5e7a75062e347a01b519c656a33f0be5fa16b9debb534dd',2172,724,'exercise ball seated triceps stretch wide','1745','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 03276a44-a4bc-4973-bb05-f04a2d30e878

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Trizepsdehnung im gesicherten Ballsitz
Summary: Den hinteren Oberarm im stabilen Sitz dehnen
Purpose: Den hinteren Oberarm im stabilen Sitz dehnen
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen.
2. Den rechten Arm anheben und den Ellenbogen beugen, bis die Hand locker zum oberen Rücken sinkt.
3. Ruhig ausatmen, den Arm lösen und die Seite wechseln.
Finish and reset: Ruhig ausatmen, den Arm lösen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand auf dem Oberschenkel lassen; Ohne Gewicht und ohne Zug am Ellenbogen nur bei stabilem Sitz üben
Quality criteria: Die freie Hand auf dem Oberschenkel lassen. Ohne Gewicht und ohne Zug am Ellenbogen nur bei stabilem Sitz üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand auf dem Oberschenkel lassen. Den Oberarm weniger hoch heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Gewicht und ohne Zug am Ellenbogen nur bei stabilem Sitz üben.
Prerequisites: Stoppsignal verstehen. Ohne Gewicht und ohne Zug am Ellenbogen nur bei stabilem Sitz üben.
Fallback: Den Oberarm weniger hoch heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Triceps stretch seated on a secured ball
Summary: Stretch the back of the upper arm from a steady seat
Purpose: Stretch the back of the upper arm from a steady seat
Setup: Sit on a stability ball secured against a wall and plant both feet wide apart.
Starting position: Sit on a stability ball secured against a wall and plant both feet wide apart.
Ordered execution: 1. Sit on a stability ball secured against a wall and plant both feet wide apart.
2. Raise the right arm and bend the elbow so the hand rests loosely towards the upper back.
3. Exhale gently, lower the arm and change sides.
Finish and reset: Exhale gently, lower the arm and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Leave the free hand on the thigh; Require steady sitting with no load or pulling on the elbow
Quality criteria: Leave the free hand on the thigh. Require steady sitting with no load or pulling on the elbow.
Common mistakes and corrections: Control is lost. → Leave the free hand on the thigh. Lift the upper arm less.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady sitting with no load or pulling on the elbow.
Prerequisites: Understand the stop signal. Require steady sitting with no load or pulling on the elbow.
Fallback: Lift the upper arm less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on ball against wall. Bend elbow high, hand towards upper back, free hand rests on thigh, no weights.'),
  ('named/maple/seatreach-v2.png','ee8393955faff9400b902a57e05a72c2d37f2a9eeb96609668136241a5285667',2172,724,'exercise ball alternating arm ups','1332','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dccfde98-f774-4f95-b483-5e03035501c3

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Wechselndes Armheben im stabilen Ballsitz
Summary: Das Gleichgewicht beim einseitigen Armheben halten
Purpose: Das Gleichgewicht beim einseitigen Armheben halten
Setup: Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen und beide Füße breit aufstellen, die Arme hängen seitlich.
Starting position: Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen und beide Füße breit aufstellen, die Arme hängen seitlich.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball aufrecht sitzen und beide Füße breit aufstellen, die Arme hängen seitlich.
2. Einen Arm mit leicht gebeugtem Ellenbogen nach vorn bis Schulterhöhe heben.
3. Den Arm langsam absenken und mit dem anderen Arm wiederholen.
Finish and reset: Den Arm langsam absenken und mit dem anderen Arm wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb mittig über dem Becken halten; Nur bei sicherem Sitz mit leeren Händen und beiden Füßen am Boden üben
Quality criteria: Den Brustkorb mittig über dem Becken halten. Nur bei sicherem Sitz mit leeren Händen und beiden Füßen am Boden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb mittig über dem Becken halten. Den Arm nur halb heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Sitz mit leeren Händen und beiden Füßen am Boden üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Sitz mit leeren Händen und beiden Füßen am Boden üben.
Fallback: Den Arm nur halb heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating arm lifts seated on a secure ball
Summary: Balance during single arm lifts
Purpose: Balance during single arm lifts
Setup: Sit upright on a stability ball secured against a wall with both feet planted wide and arms by the sides.
Starting position: Sit upright on a stability ball secured against a wall with both feet planted wide and arms by the sides.
Ordered execution: 1. Sit upright on a stability ball secured against a wall with both feet planted wide and arms by the sides.
2. Raise one arm forwards to shoulder level with the elbow slightly bent.
3. Lower the arm slowly and repeat with the other arm.
Finish and reset: Lower the arm slowly and repeat with the other arm.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Centre the chest over the pelvis; Require stable sitting with empty hands and both feet grounded
Quality criteria: Centre the chest over the pelvis. Require stable sitting with empty hands and both feet grounded.
Common mistakes and corrections: Control is lost. → Centre the chest over the pelvis. Lift only halfway.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable sitting with empty hands and both feet grounded.
Prerequisites: Understand the stop signal. Require stable sitting with empty hands and both feet grounded.
Fallback: Lift only halfway
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball against wall. Empty hands, lift one arm straight forward then alternate. Clear front view. Frame ONE both hands down at sides. Frame TWO only right arm raised forward. Frame THREE right hand DOWN and only the other arm (left) raised forward. Both feet grounded.'),
  ('named/maple/backcross-v1.png','7e231fd07d3825401491acba48cd43017309c963cb14d929568153de2b066d59',2172,724,'back extension on exercise ball','1314','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 98cf088d-e7f0-43f4-bd13-3ff8e6d4b08a

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rückenstrecken am Gymnastikball mit verschränkten Armen
Summary: Den Oberkörper bis zur Körperlinie aufrichten
Purpose: Den Oberkörper bis zur Körperlinie aufrichten
Setup: Den Bauch auf einem geprüften Gymnastikball ablegen, beide Füße an der Wand abstützen und die Arme vor der Brust verschränken.
Starting position: Den Bauch auf einem geprüften Gymnastikball ablegen, beide Füße an der Wand abstützen und die Arme vor der Brust verschränken.
Ordered execution: 1. Den Bauch auf einem geprüften Gymnastikball ablegen, beide Füße an der Wand abstützen und die Arme vor der Brust verschränken.
2. Den Oberkörper langsam bis zur geraden Linie zwischen Kopf und Fersen anheben.
3. Zur Auflage am Ball zurückkehren und mit beiden Händen am Boden abstützen.
Finish and reset: Zur Auflage am Ball zurückkehren und mit beiden Händen am Boden abstützen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Erst nach sicherem Halten am Ball üben und nie über die Körperlinie heben
Quality criteria: Den Nacken lang halten. Erst nach sicherem Halten am Ball üben und nie über die Körperlinie heben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Die Hände am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Halten am Ball üben und nie über die Körperlinie heben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Halten am Ball üben und nie über die Körperlinie heben.
Fallback: Die Hände am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball back extension with arms folded
Summary: Raise the torso to body alignment
Purpose: Raise the torso to body alignment
Setup: Rest the abdomen on a checked stability ball with feet braced against a wall and arms folded across the chest.
Starting position: Rest the abdomen on a checked stability ball with feet braced against a wall and arms folded across the chest.
Ordered execution: 1. Rest the abdomen on a checked stability ball with feet braced against a wall and arms folded across the chest.
2. Lift the torso slowly to a straight line from head to heels.
3. Lower onto the ball and place both hands on the floor for support.
Finish and reset: Lower onto the ball and place both hands on the floor for support.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Master a stable ball hold first and never lift beyond body alignment
Quality criteria: Keep the neck long. Master a stable ball hold first and never lift beyond body alignment.
Common mistakes and corrections: Control is lost. → Keep the neck long. Keep hands down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a stable ball hold first and never lift beyond body alignment.
Prerequisites: Understand the stop signal. Master a stable ball hold first and never lift beyond body alignment.
Fallback: Keep hands down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone over ball, feet braced against wall behind. Arms folded at chest, torso lifts just to straight body line.'),
  ('named/maple/backlong-v1.png','094e94a270f7760600676cfe6e361f5c7e51c7707740961b5e3b353f9dc021a8',2172,724,'exercise ball back extension with arms extended','1333','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3315052a-8136-480a-bd81-6af4f952cd12

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rückenstrecken am Gymnastikball mit langem Armhebel
Summary: Den Rumpf bei vorgestreckten Armen stabilisieren
Purpose: Den Rumpf bei vorgestreckten Armen stabilisieren
Setup: In Bauchlage den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme nach vorn führen.
Starting position: In Bauchlage den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme nach vorn führen.
Ordered execution: 1. In Bauchlage den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme nach vorn führen.
2. Mit langem Rücken und vorgestreckten Armen bis zur Körperlinie aufrichten.
3. Den Oberkörper langsam ablegen und die Hände sicher aufsetzen.
Finish and reset: Den Oberkörper langsam ablegen und die Hände sicher aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen unten halten; Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Überstreckung üben
Quality criteria: Die Rippen unten halten. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Überstreckung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen unten halten. Die Arme vor der Brust verschränken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Überstreckung üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Überstreckung üben.
Fallback: Die Arme vor der Brust verschränken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball back extension with long forward reach
Summary: Stabilise the trunk with arms reaching forwards
Purpose: Stabilise the trunk with arms reaching forwards
Setup: Rest face down over a checked stability ball with abdomen supported and feet braced against the wall, reaching arms forwards.
Starting position: Rest face down over a checked stability ball with abdomen supported and feet braced against the wall, reaching arms forwards.
Ordered execution: 1. Rest face down over a checked stability ball with abdomen supported and feet braced against the wall, reaching arms forwards.
2. Lift to body alignment with a long spine and arms reaching forward.
3. Lower the upper body slowly and plant the hands securely.
Finish and reset: Lower the upper body slowly and plant the hands securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs down; Require direct supervision and a stable ball back extension and avoid arching past neutral
Quality criteria: Keep ribs down. Require direct supervision and a stable ball back extension and avoid arching past neutral.
Common mistakes and corrections: Control is lost. → Keep ribs down. Fold the arms across the chest.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable ball back extension and avoid arching past neutral.
Prerequisites: Understand the stop signal. Require direct supervision and a stable ball back extension and avoid arching past neutral.
Fallback: Fold the arms across the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Prone over ball, feet against wall behind. BOTH arms reach forward in line with trunk in middle panel.'),
  ('named/maple/backears-v1.png','50e85114fa2061eb3186871ce1087898cf88e6cbfa1c0f7b70039f9bce4ab285',2149,732,'exercise ball back extension with hands behind head','1334','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 30913a44-3425-4389-9bc3-d31b593f7d05

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rückenstrecken am Gymnastikball mit Händen neben den Ohren
Summary: Die Körperlinie mit geöffneten Ellenbogen finden
Purpose: Die Körperlinie mit geöffneten Ellenbogen finden
Setup: Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Hände locker neben die Ohren heben.
Starting position: Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Hände locker neben die Ohren heben.
Ordered execution: 1. Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Hände locker neben die Ohren heben.
2. Den Oberkörper mit seitlich geöffneten Ellenbogen bis zur Körperlinie anheben.
3. Langsam zum Ball zurückkehren und die Hände am Boden absetzen.
Finish and reset: Langsam zum Ball zurückkehren und die Hände am Boden absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick schräg nach unten richten; Erst mit sicherem Halt üben und niemals am Kopf ziehen
Quality criteria: Den Blick schräg nach unten richten. Erst mit sicherem Halt üben und niemals am Kopf ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick schräg nach unten richten. Die Arme vor der Brust kreuzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst mit sicherem Halt üben und niemals am Kopf ziehen.
Prerequisites: Stoppsignal verstehen. Erst mit sicherem Halt üben und niemals am Kopf ziehen.
Fallback: Die Arme vor der Brust kreuzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball back extension with hands beside ears
Summary: Find a straight body line with elbows open
Purpose: Find a straight body line with elbows open
Setup: Rest the abdomen on a checked stability ball with feet braced against a wall and hands lightly beside the ears.
Starting position: Rest the abdomen on a checked stability ball with feet braced against a wall and hands lightly beside the ears.
Ordered execution: 1. Rest the abdomen on a checked stability ball with feet braced against a wall and hands lightly beside the ears.
2. Raise the upper body to alignment with elbows open to the sides.
3. Return slowly to the ball and set the hands down.
Finish and reset: Return slowly to the ball and set the hands down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look diagonally down; Require steady support and never pull on the head
Quality criteria: Look diagonally down. Require steady support and never pull on the head.
Common mistakes and corrections: Control is lost. → Look diagonally down. Fold the arms over the chest.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady support and never pull on the head.
Prerequisites: Understand the stop signal. Require steady support and never pull on the head.
Fallback: Fold the arms over the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone over ball, feet braced on wall. Both hands beside ears, elbows open, straightening back only to neutral.'),
  ('named/maple/backturn-v2.png','09580986c864e4245776319472cc2d480ff9b7f32eca17f19d7aa9814dfae553',2172,724,'exercise ball back extension with rotation','1336','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 47883d75-3aa3-45db-9785-03486269fdce

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kleine Brustkorbdrehung in Bauchlage auf dem Ball
Summary: Den Rumpf bei einer kleinen Drehung stabilisieren
Purpose: Den Rumpf bei einer kleinen Drehung stabilisieren
Setup: Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme vor der Brust kreuzen.
Starting position: Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme vor der Brust kreuzen.
Ordered execution: 1. Den Bauch auf einem geprüften Gymnastikball und die Füße an der Wand abstützen, die Arme vor der Brust kreuzen.
2. Bis zur Körperlinie aufrichten und den Brustkorb ein kleines Stück nach rechts drehen.
3. Zur Mitte zurückkehren und den Oberkörper wieder ablegen, dann links wiederholen.
Finish and reset: Zur Mitte zurückkehren und den Oberkörper wieder ablegen, dann links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten bleiben auf dem Ball; Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Schwung üben
Quality criteria: Beide Beckenseiten bleiben auf dem Ball. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten bleiben auf dem Ball. Die Drehung weglassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Rückenstrecken am Ball und ohne Schwung üben.
Fallback: Die Drehung weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small prone chest turn on a stability ball
Summary: Stabilise the trunk during a small turn
Purpose: Stabilise the trunk during a small turn
Setup: Rest the abdomen on a checked stability ball with feet braced against a wall and arms crossed over the chest.
Starting position: Rest the abdomen on a checked stability ball with feet braced against a wall and arms crossed over the chest.
Ordered execution: 1. Rest the abdomen on a checked stability ball with feet braced against a wall and arms crossed over the chest.
2. Lift to body alignment and turn the chest slightly to the right.
3. Return to centre and rest the upper body down before repeating left.
Finish and reset: Return to centre and rest the upper body down before repeating left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hips on the ball; Require direct supervision and a steady ball back extension without momentum
Quality criteria: Keep both hips on the ball. Require direct supervision and a steady ball back extension without momentum.
Common mistakes and corrections: Control is lost. → Keep both hips on the ball. Leave out the turn.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady ball back extension without momentum.
Prerequisites: Understand the stop signal. Require direct supervision and a steady ball back extension without momentum.
Fallback: Leave out the turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter view, prone over ball. Feet braced against wall, arms crossed over chest. Slight chest turn, hips stay still. Show a very small twist ONLY, entire body nearly horizontal on ball, centre frame shoulders NO HIGHER than hips, hips and heels all in one straight line, no arch. Both shoes at same height as hips against wall.'),
  ('named/maple/curlcross-v2.png','bd620599ec34a737a0863906ad77bbdd4036654d526a757bc933e46b3e219697',2172,724,'crunch (on stability ball)','0271','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b3f516bf-cdbe-4fa4-a04b-3914426cc5dc

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzer Crunch mit Rückenauflage am Gymnastikball
Summary: Den oberen Rücken kontrolliert vom Ball lösen
Purpose: Den oberen Rücken kontrolliert vom Ball lösen
Setup: Auf dem Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen, die Füße breit aufstellen und die Arme vor der Brust kreuzen.
Starting position: Auf dem Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen, die Füße breit aufstellen und die Arme vor der Brust kreuzen.
Ordered execution: 1. Auf dem Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen, die Füße breit aufstellen und die Arme vor der Brust kreuzen.
2. Die Rippen zum Becken führen und nur den oberen Rücken etwas vom Ball lösen.
3. Den Rücken langsam anlegen und mit Hilfe der Hände aufrichten.
Finish and reset: Den Rücken langsam anlegen und mit Hilfe der Hände aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Kinn locker lassen; Nur mit sicherer Rückenauflage und rutschfestem Stand üben und bei Ballbewegung stoppen
Quality criteria: Das Kinn locker lassen. Nur mit sicherer Rückenauflage und rutschfestem Stand üben und bei Ballbewegung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Kinn locker lassen. Die Arme nach vorn führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherer Rückenauflage und rutschfestem Stand üben und bei Ballbewegung stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit sicherer Rückenauflage und rutschfestem Stand üben und bei Ballbewegung stoppen.
Fallback: Die Arme nach vorn führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short back-supported stability ball crunch
Summary: Curl the upper back slightly away from the ball
Purpose: Curl the upper back slightly away from the ball
Setup: Sit on the ground, lean the back against a stability ball secured against a wall, plant both feet wide and cross the arms over the chest.
Starting position: Sit on the ground, lean the back against a stability ball secured against a wall, plant both feet wide and cross the arms over the chest.
Ordered execution: 1. Sit on the ground, lean the back against a stability ball secured against a wall, plant both feet wide and cross the arms over the chest.
2. Draw ribs towards the pelvis and lift just the upper back a little away from the ball.
3. Slowly rest back and use the hands to come upright.
Finish and reset: Slowly rest back and use the hands to come upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chin relaxed; Require secure back support and non-slip footing and stop if the ball moves
Quality criteria: Keep the chin relaxed. Require secure back support and non-slip footing and stop if the ball moves.
Common mistakes and corrections: Control is lost. → Keep the chin relaxed. Reach arms forwards.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require secure back support and non-slip footing and stop if the ball moves.
Prerequisites: Understand the stop signal. Require secure back support and non-slip footing and stop if the ball moves.
Fallback: Reach arms forwards
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Strict side view, sitting ON THE FLOOR, buttocks must visibly touch floor in all three panels. A single stability ball rests on the floor between back and wall. Both knees bent feet planted. Small shoulder curl, arms crossed. No floating ball. Both the ball and hips rest firmly on the ground throughout.'),
  ('named/maple/curlseat-v1.png','9a96cd4b3b3f17da690ac56805f07a2c911d35dabeba47f4d592c6d32752a063',2172,724,'stability ball crunch (full range hands behind head)','2297','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c770b22a-0485-483c-bce7-6c44c356c761

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Seitlicher Core / Obliques

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Kleines Aufrollen im aufrechten Ballsitz
Summary: Den Rumpf im Sitz gezielt beugen
Purpose: Den Rumpf im Sitz gezielt beugen
Setup: Auf einem an der Wand gesicherten Gymnastikball mit breitem Stand sitzen und die Hände neben die Ohren halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball mit breitem Stand sitzen und die Hände neben die Ohren halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball mit breitem Stand sitzen und die Hände neben die Ohren halten.
2. Ausatmen und die Rippen ein kleines Stück in Richtung Becken einrollen.
3. Langsam zum aufrechten Sitz zurückkehren und die Arme ablegen.
Finish and reset: Langsam zum aufrechten Sitz zurückkehren und die Arme ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken mittig halten; Nur im stabilen Sitz und ohne Handdruck am Kopf üben
Quality criteria: Das Becken mittig halten. Nur im stabilen Sitz und ohne Handdruck am Kopf üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken mittig halten. Die Hände auf die Oberschenkel legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur im stabilen Sitz und ohne Handdruck am Kopf üben.
Prerequisites: Stoppsignal verstehen. Nur im stabilen Sitz und ohne Handdruck am Kopf üben.
Fallback: Die Hände auf die Oberschenkel legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small upright seated ball curl
Summary: Control trunk flexion in sitting
Purpose: Control trunk flexion in sitting
Setup: Sit on a stability ball secured against a wall with both feet wide and hands beside ears.
Starting position: Sit on a stability ball secured against a wall with both feet wide and hands beside ears.
Ordered execution: 1. Sit on a stability ball secured against a wall with both feet wide and hands beside ears.
2. Exhale and curl the ribs a short way towards the pelvis.
3. Return slowly to upright sitting and lower the arms.
Finish and reset: Return slowly to upright sitting and lower the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis centred; Require steady sitting and no hand pressure on the head
Quality criteria: Keep the pelvis centred. Require steady sitting and no hand pressure on the head.
Common mistakes and corrections: Control is lost. → Keep the pelvis centred. Rest hands on the thighs.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady sitting and no hand pressure on the head.
Prerequisites: Understand the stop signal. Require steady sitting and no hand pressure on the head.
Fallback: Rest hands on the thighs
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit ON TOP of large ball touching wall, elbows open and hands beside ears. Small upper body curl forward then tall.'),
  ('named/maple/seattuck-v1.png','9594f1ad24fd73706fb56c56d6001ad25dfdf69a2decd32c9080c16906a89922',2172,724,'pull-in (on stability ball)','0650','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 43255402-cdc5-4725-93ae-9ccc4d06975d

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Seitlicher Core / Obliques

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Ein Knie im gesicherten Ballsitz anziehen
Summary: Das Becken beim einseitigen Knieheben stabilisieren
Purpose: Das Becken beim einseitigen Knieheben stabilisieren
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und den Ball seitlich mit beiden Händen fassen.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und den Ball seitlich mit beiden Händen fassen.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und den Ball seitlich mit beiden Händen fassen.
2. Den linken Fuß flach stehen lassen und das rechte Knie ein kleines Stück anheben.
3. Den Fuß langsam abstellen, beide Füße stabilisieren und erst dann wechseln.
Finish and reset: Den Fuß langsam abstellen, beide Füße stabilisieren und erst dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gewicht mittig halten; Nur im sicheren Sitz beginnen und stets einen Fuß fest am Boden lassen
Quality criteria: Das Gewicht mittig halten. Nur im sicheren Sitz beginnen und stets einen Fuß fest am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gewicht mittig halten. Nur die Ferse anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur im sicheren Sitz beginnen und stets einen Fuß fest am Boden lassen.
Prerequisites: Stoppsignal verstehen. Nur im sicheren Sitz beginnen und stets einen Fuß fest am Boden lassen.
Fallback: Nur die Ferse anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single knee tuck seated on a secured ball
Summary: Steady the pelvis during a single knee lift
Purpose: Steady the pelvis during a single knee lift
Setup: Sit on a stability ball secured against a wall with hands holding the sides of the ball.
Starting position: Sit on a stability ball secured against a wall with hands holding the sides of the ball.
Ordered execution: 1. Sit on a stability ball secured against a wall with hands holding the sides of the ball.
2. Keep the left foot planted and lift the right knee a short way.
3. Slowly set the foot down and steady both feet before switching.
Finish and reset: Slowly set the foot down and steady both feet before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weight centred; Require steady sitting and keep one foot firmly grounded at all times
Quality criteria: Keep weight centred. Require steady sitting and keep one foot firmly grounded at all times.
Common mistakes and corrections: Control is lost. → Keep weight centred. Raise only the heel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady sitting and keep one foot firmly grounded at all times.
Prerequisites: Understand the stop signal. Require steady sitting and keep one foot firmly grounded at all times.
Fallback: Raise only the heel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball touching wall throughout, hands at sides of ball. Only one foot lifts slightly in middle panel.'),
  ('named/maple/leghip-v1.png','809c9475a835a3f452bfafebd7e5cf76458bb9cf212da020de070211bf8ab6a3',2172,724,'exercise ball one leg prone lower body rotation fierce','kKYTkjJ','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0c69972c-4468-4c08-9966-57f270d276b0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kleine Hüftdrehung in Bauchlage auf dem Ball
Summary: Ein Bein bei ruhigem Becken nach außen drehen
Purpose: Ein Bein bei ruhigem Becken nach außen drehen
Setup: Den Bauch auf einem geprüften Gymnastikball ablegen und beide Hände und Fußspitzen auf der Matte aufsetzen.
Starting position: Den Bauch auf einem geprüften Gymnastikball ablegen und beide Hände und Fußspitzen auf der Matte aufsetzen.
Ordered execution: 1. Den Bauch auf einem geprüften Gymnastikball ablegen und beide Hände und Fußspitzen auf der Matte aufsetzen.
2. Den rechten Fuß leicht lösen und das lange Bein ein kleines Stück aus der Hüfte nach außen drehen.
3. Das Bein zurückdrehen, die Fußspitze absetzen und die Seite wechseln.
Finish and reset: Das Bein zurückdrehen, die Fußspitze absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken mittig auf dem Ball lassen; Erst nach sicherem Vierpunktkontakt üben und das Bein unter Hüfthöhe halten
Quality criteria: Das Becken mittig auf dem Ball lassen. Erst nach sicherem Vierpunktkontakt üben und das Bein unter Hüfthöhe halten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken mittig auf dem Ball lassen. Die Fußspitze am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Vierpunktkontakt üben und das Bein unter Hüfthöhe halten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Vierpunktkontakt üben und das Bein unter Hüfthöhe halten.
Fallback: Die Fußspitze am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small prone hip turn on a stability ball
Summary: Turn one leg out with a steady pelvis
Purpose: Turn one leg out with a steady pelvis
Setup: Rest the abdomen on a checked stability ball and plant both hands and toes on the mat.
Starting position: Rest the abdomen on a checked stability ball and plant both hands and toes on the mat.
Ordered execution: 1. Rest the abdomen on a checked stability ball and plant both hands and toes on the mat.
2. Float the right foot just clear and turn the long leg slightly out from the hip.
3. Turn back, set the toes down and change sides.
Finish and reset: Turn back, set the toes down and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Centre the pelvis on the ball; Master four points of contact first and keep the leg below hip level
Quality criteria: Centre the pelvis on the ball. Master four points of contact first and keep the leg below hip level.
Common mistakes and corrections: Control is lost. → Centre the pelvis on the ball. Keep toes grounded.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master four points of contact first and keep the leg below hip level.
Prerequisites: Understand the stop signal. Master four points of contact first and keep the leg below hip level.
Fallback: Keep toes grounded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone with belly on ball and both palms flat on mat. One foot lifts slightly and rotates out, toes of other foot stay down.'),
  ('named/maple/heelcurl-v1.png','94c0256db4c33d0be3cf121b8fafe910fcf681dc763c7084099bf858e8ab55c8',2172,724,'exercise ball one legged diagonal kick hamstring curl','1417','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b5cc185c-70c8-47a2-95ab-a1e011a43b50

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Kurzer einbeiniger Fersenzug am Gymnastikball
Summary: Die Beinrückseite bei waagerechtem Becken einsetzen
Purpose: Die Beinrückseite bei waagerechtem Becken einsetzen
Setup: Auf einer Matte in Rückenlage beide Fersen auf einen geprüften Gymnastikball legen, die Arme seitlich abstützen und das Becken wenig anheben.
Starting position: Auf einer Matte in Rückenlage beide Fersen auf einen geprüften Gymnastikball legen, die Arme seitlich abstützen und das Becken wenig anheben.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Fersen auf einen geprüften Gymnastikball legen, die Arme seitlich abstützen und das Becken wenig anheben.
2. Die rechte Ferse leicht lösen und den Ball mit der linken Ferse nur wenige Zentimeter heranziehen.
3. Die rechte Ferse auflegen, den Ball mit beiden Füßen zurückführen und das Becken vor dem Wechsel ablegen.
Finish and reset: Die rechte Ferse auflegen, den Ball mit beiden Füßen zurückführen und das Becken vor dem Wechsel ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften auf gleicher Höhe halten; Nur unter direkter Aufsicht nach stabilem beidbeinigem Fersenzug üben und bei seitlichem Wegrollen ablegen
Quality criteria: Die Hüften auf gleicher Höhe halten. Nur unter direkter Aufsicht nach stabilem beidbeinigem Fersenzug üben und bei seitlichem Wegrollen ablegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften auf gleicher Höhe halten. Beide Fersen am Ball lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem beidbeinigem Fersenzug üben und bei seitlichem Wegrollen ablegen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem beidbeinigem Fersenzug üben und bei seitlichem Wegrollen ablegen.
Fallback: Beide Fersen am Ball lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short single-heel stability ball curl
Summary: Work the hamstrings with level hips
Purpose: Work the hamstrings with level hips
Setup: Lie face up on a mat with both heels on a checked stability ball, arms down at the sides and hips lifted slightly.
Starting position: Lie face up on a mat with both heels on a checked stability ball, arms down at the sides and hips lifted slightly.
Ordered execution: 1. Lie face up on a mat with both heels on a checked stability ball, arms down at the sides and hips lifted slightly.
2. Float the right heel and draw the ball in just a few centimetres with the left heel.
3. Replace the right heel, roll back with both feet and rest the hips down before switching.
Finish and reset: Replace the right heel, roll back with both feet and rest the hips down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Require direct supervision and a stable two-leg curl and lower hips if the ball drifts sideways
Quality criteria: Keep hips level. Require direct supervision and a stable two-leg curl and lower hips if the ball drifts sideways.
Common mistakes and corrections: Control is lost. → Keep hips level. Keep both heels on the ball.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable two-leg curl and lower hips if the ball drifts sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a stable two-leg curl and lower hips if the ball drifts sideways.
Fallback: Keep both heels on the ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back. Heels on one ball. Lift one heel slightly while other heel draws ball a short way in, then lower hips.'),
  ('named/maple/pronetoe-v1.png','a73a5f69fe66de7a948e8dae808b6ef10224779af3b0a1406e2f425b39848fb4',2172,724,'exercise ball prone leg raise','1343','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8339806f-f7fc-473e-b717-972788a14e65

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Wechselndes Beinheben in Bauchlage vom kleinen Ball
Summary: Die Hüftstreckung bei abgestütztem Bauch kontrollieren
Purpose: Die Hüftstreckung bei abgestütztem Bauch kontrollieren
Setup: In Bauchlage auf der Matte die Unterschenkel auf einem niedrigen Gymnastikball ablegen und die Stirn auf die Unterarme legen.
Starting position: In Bauchlage auf der Matte die Unterschenkel auf einem niedrigen Gymnastikball ablegen und die Stirn auf die Unterarme legen.
Ordered execution: 1. In Bauchlage auf der Matte die Unterschenkel auf einem niedrigen Gymnastikball ablegen und die Stirn auf die Unterarme legen.
2. Ein Bein lang lassen und den Unterschenkel kurz leicht vom Ball lösen, das andere Bein hält Kontakt.
3. Langsam ablegen und die andere Seite übernehmen lassen.
Finish and reset: Langsam ablegen und die andere Seite übernehmen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt auf der Matte; Nur einen kleinen Ball nutzen und bei Ausweichen im Rücken sofort ablegen
Quality criteria: Die Hüfte bleibt auf der Matte. Nur einen kleinen Ball nutzen und bei Ausweichen im Rücken sofort ablegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt auf der Matte. Nur den Druck eines Beins verringern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einen kleinen Ball nutzen und bei Ausweichen im Rücken sofort ablegen.
Prerequisites: Stoppsignal verstehen. Nur einen kleinen Ball nutzen und bei Ausweichen im Rücken sofort ablegen.
Fallback: Nur den Druck eines Beins verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating prone leg lift from a low ball
Summary: Control hip extension with the abdomen supported
Purpose: Control hip extension with the abdomen supported
Setup: Lie face down on a mat with shins resting on a low stability ball and forehead on the forearms.
Starting position: Lie face down on a mat with shins resting on a low stability ball and forehead on the forearms.
Ordered execution: 1. Lie face down on a mat with shins resting on a low stability ball and forehead on the forearms.
2. Keep one leg long and lift the shin just off the ball while the other leg stays in contact.
3. Lower slowly and repeat on the other side.
Finish and reset: Lower slowly and repeat on the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips on the mat; Use a small ball and lower immediately if the back starts to arch
Quality criteria: Keep hips on the mat. Use a small ball and lower immediately if the back starts to arch.
Common mistakes and corrections: Control is lost. → Keep hips on the mat. Just lighten the pressure of one leg.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a small ball and lower immediately if the back starts to arch.
Prerequisites: Understand the stop signal. Use a small ball and lower immediately if the back starts to arch.
Fallback: Just lighten the pressure of one leg
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone, abdomen, forehead and hips on mat, small low ball under shins only. One leg floats very slightly off ball.'),
  ('named/maple/proneboth-v1.png','a145583549497434b21f20c900773f924233a7358106b558ec8e6f55893f9ec6',2172,724,'reverse hyper extension (on stability ball)','0675','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eafb36d2-425e-4c6a-a1e3-57bc8fc8f97d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Beidbeiniges Anheben in Bauchlage auf dem Ball
Summary: Beide Hüften bei stabilem Rumpf strecken
Purpose: Beide Hüften bei stabilem Rumpf strecken
Setup: Das Becken in Bauchlage auf einem geprüften Gymnastikball abstützen und die Hände breit und die Fußspitzen auf der Matte aufsetzen.
Starting position: Das Becken in Bauchlage auf einem geprüften Gymnastikball abstützen und die Hände breit und die Fußspitzen auf der Matte aufsetzen.
Ordered execution: 1. Das Becken in Bauchlage auf einem geprüften Gymnastikball abstützen und die Hände breit und die Fußspitzen auf der Matte aufsetzen.
2. Beide Beine langsam gemeinsam anheben und spätestens auf Rumpfhöhe stoppen.
3. Die Fußspitzen kontrolliert absetzen und die Hände am Boden lassen.
Finish and reset: Die Fußspitzen kontrolliert absetzen und die Hände am Boden lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Verlängerung des Rückens halten; Nur unter direkter Aufsicht nach sicherem einbeinigem Heben üben und bei rollendem Ball stoppen
Quality criteria: Den Kopf in Verlängerung des Rückens halten. Nur unter direkter Aufsicht nach sicherem einbeinigem Heben üben und bei rollendem Ball stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Verlängerung des Rückens halten. Einen Fuß am Boden lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einbeinigem Heben üben und bei rollendem Ball stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einbeinigem Heben üben und bei rollendem Ball stoppen.
Fallback: Einen Fuß am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg lift prone over a stability ball
Summary: Extend both hips with a steady trunk
Purpose: Extend both hips with a steady trunk
Setup: Lie face down with pelvis on a checked stability ball, hands wide on the mat and toes grounded.
Starting position: Lie face down with pelvis on a checked stability ball, hands wide on the mat and toes grounded.
Ordered execution: 1. Lie face down with pelvis on a checked stability ball, hands wide on the mat and toes grounded.
2. Slowly lift both legs together stopping no higher than the torso.
3. Lower the toes under control with hands still down.
Finish and reset: Lower the toes under control with hands still down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the back; Require direct supervision and steady single-leg lifts first and stop if the ball rolls
Quality criteria: Keep the head in line with the back. Require direct supervision and steady single-leg lifts first and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep the head in line with the back. Keep one foot down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady single-leg lifts first and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision and steady single-leg lifts first and stop if the ball rolls.
Fallback: Keep one foot down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face down, pelvis ON TOP of large ball, both hands stay on mat, straight legs lift together only to horizontal then toes down.'),
  ('named/maple/pikeprep-v1.png','dbbdbca64205a0a308ab96aa3636452cfe78c95afe94661373c09e0757710c6e',2170,725,'exercise ball pike push up','1296','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bfc4cb2-15a5-4417-b18f-05e161ee2a1c

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kleines Hüftheben im Stütz mit Schienbeinen auf dem Ball
Summary: Die Hüfte im Stütz kontrolliert anheben
Purpose: Die Hüfte im Stütz kontrolliert anheben
Setup: Mit Hilfe der Aufsicht einen stabilen Handstütz auf der Matte einnehmen, die Schienbeine liegen auf einem geprüften Gymnastikball.
Starting position: Mit Hilfe der Aufsicht einen stabilen Handstütz auf der Matte einnehmen, die Schienbeine liegen auf einem geprüften Gymnastikball.
Ordered execution: 1. Mit Hilfe der Aufsicht einen stabilen Handstütz auf der Matte einnehmen, die Schienbeine liegen auf einem geprüften Gymnastikball.
2. Die Hüfte etwas anheben und den Ball nur ein kleines Stück mit den Schienbeinen heranrollen.
3. Langsam in den Stütz zurückkehren und mit Hilfe der Aufsicht die Knie sicher absetzen.
Finish and reset: Langsam in den Stütz zurückkehren und mit Hilfe der Aufsicht die Knie sicher absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern über den Händen halten; Nur unter direkter Sicherung nach stabilem Ballstütz üben und bei Kontrollverlust sofort unterstützt aussteigen
Quality criteria: Die Schultern über den Händen halten. Nur unter direkter Sicherung nach stabilem Ballstütz üben und bei Kontrollverlust sofort unterstützt aussteigen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern über den Händen halten. Im Stütz ohne Rollen bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Sicherung nach stabilem Ballstütz üben und bei Kontrollverlust sofort unterstützt aussteigen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Sicherung nach stabilem Ballstütz üben und bei Kontrollverlust sofort unterstützt aussteigen.
Fallback: Im Stütz ohne Rollen bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small pike from a shin-supported ball plank
Summary: Lift the hips under control from a plank
Purpose: Lift the hips under control from a plank
Setup: With a spotter take a stable plank on the hands on a mat with shins resting on a checked stability ball.
Starting position: With a spotter take a stable plank on the hands on a mat with shins resting on a checked stability ball.
Ordered execution: 1. With a spotter take a stable plank on the hands on a mat with shins resting on a checked stability ball.
2. Lift the hips slightly and roll the ball a short distance in with the shins.
3. Return slowly to plank and with help lower the knees safely.
Finish and reset: Return slowly to plank and with help lower the knees safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders over hands; Require hands-on spotting and a stable ball plank first and use an assisted exit at any loss of control
Quality criteria: Keep shoulders over hands. Require hands-on spotting and a stable ball plank first and use an assisted exit at any loss of control.
Common mistakes and corrections: Control is lost. → Keep shoulders over hands. Hold the plank without rolling.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require hands-on spotting and a stable ball plank first and use an assisted exit at any loss of control.
Prerequisites: Understand the stop signal. Require hands-on spotting and a stable ball plank first and use an assisted exit at any loss of control.
Fallback: Hold the plank without rolling
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One main athlete hands on mat shins on large ball, small hip lift then kneel down. One adult spotter to the side steadies ball with hands.'),
  ('named/maple/ballpress-v1.png','d2f5639a74b542ea5fd0f01ab8231bb75ecbee0d522df0e941ca065b27cbb2f7',2172,724,'push-up (on stability ball)','0655','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2baac0a4-eea3-4695-ab97-135ed5489d3e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Stehender Liegestütz am Gymnastikball an der Wand
Summary: Beide Arme am gesicherten Ball gleichmäßig belasten
Purpose: Beide Arme am gesicherten Ball gleichmäßig belasten
Setup: Einen geprüften Gymnastikball mit schulterbreiten Händen auf Brusthöhe an der Wand halten und einen kleinen Schritt zurücktreten.
Starting position: Einen geprüften Gymnastikball mit schulterbreiten Händen auf Brusthöhe an der Wand halten und einen kleinen Schritt zurücktreten.
Ordered execution: 1. Einen geprüften Gymnastikball mit schulterbreiten Händen auf Brusthöhe an der Wand halten und einen kleinen Schritt zurücktreten.
2. Beide Ellenbogen leicht beugen und die Brust mit geradem Körper etwas zum Ball führen.
3. Gleichmäßig wegdrücken und zum Abnehmen des Balls wieder herantreten.
Finish and reset: Gleichmäßig wegdrücken und zum Abnehmen des Balls wieder herantreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße stehen rutschfest; Zuerst den Wandliegestütz beherrschen und bei seitlicher Ballbewegung sofort herantreten
Quality criteria: Die Füße stehen rutschfest. Zuerst den Wandliegestütz beherrschen und bei seitlicher Ballbewegung sofort herantreten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße stehen rutschfest. Näher an der Wand stehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Zuerst den Wandliegestütz beherrschen und bei seitlicher Ballbewegung sofort herantreten.
Prerequisites: Stoppsignal verstehen. Zuerst den Wandliegestütz beherrschen und bei seitlicher Ballbewegung sofort herantreten.
Fallback: Näher an der Wand stehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing wall push-up on a stability ball
Summary: Load both arms evenly on a secured ball
Purpose: Load both arms evenly on a secured ball
Setup: Hold a checked stability ball against a wall at chest level with hands shoulder-width apart and step back slightly.
Starting position: Hold a checked stability ball against a wall at chest level with hands shoulder-width apart and step back slightly.
Ordered execution: 1. Hold a checked stability ball against a wall at chest level with hands shoulder-width apart and step back slightly.
2. Bend both elbows a little and move the chest towards the ball with the body straight.
3. Press away evenly and step in to remove the ball.
Finish and reset: Press away evenly and step in to remove the ball.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a non-slip stance; Master wall push-ups first and step in immediately if the ball shifts sideways
Quality criteria: Keep a non-slip stance. Master wall push-ups first and step in immediately if the ball shifts sideways.
Common mistakes and corrections: Control is lost. → Keep a non-slip stance. Stand closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master wall push-ups first and step in immediately if the ball shifts sideways.
Prerequisites: Understand the stop signal. Master wall push-ups first and step in immediately if the ball shifts sideways.
Fallback: Stand closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, feet on floor. Both hands shoulder-width on ball held against wall at chest height, slight bend elbows.'),
  ('named/maple/ballclose-v1.png','f33ad4f005c2164bec37f6d45b879701da0cda0afa7e9eb0a36b11c401cf2610',2172,724,'narrow push-up on exercise ball','2328','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 77dc7706-c846-442b-b06b-549cf1ae4bbf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enger Wandliegestütz am Gymnastikball
Summary: Die Ellenbogen beim Drücken nah am Körper führen
Purpose: Die Ellenbogen beim Drücken nah am Körper führen
Setup: Einen geprüften Gymnastikball mit etwas weniger als schulterbreitem Handabstand vor der Brust an die Wand drücken und den Stand leicht zurückversetzen.
Starting position: Einen geprüften Gymnastikball mit etwas weniger als schulterbreitem Handabstand vor der Brust an die Wand drücken und den Stand leicht zurückversetzen.
Ordered execution: 1. Einen geprüften Gymnastikball mit etwas weniger als schulterbreitem Handabstand vor der Brust an die Wand drücken und den Stand leicht zurückversetzen.
2. Die Ellenbogen nach hinten beugen und die Brust wenige Zentimeter zum Ball führen.
3. Beide Arme kontrolliert strecken und vor dem Lösen an die Wand herantreten.
Finish and reset: Beide Arme kontrolliert strecken und vor dem Lösen an die Wand herantreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper in einer Linie halten; Erst nach sicherem breitem Ballstütz üben und bei Verrutschen sofort herantreten
Quality criteria: Den Körper in einer Linie halten. Erst nach sicherem breitem Ballstütz üben und bei Verrutschen sofort herantreten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper in einer Linie halten. Die Hände schulterbreit auflegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem breitem Ballstütz üben und bei Verrutschen sofort herantreten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem breitem Ballstütz üben und bei Verrutschen sofort herantreten.
Fallback: Die Hände schulterbreit auflegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow wall push-up on a stability ball
Summary: Keep elbows close to the sides when pressing
Purpose: Keep elbows close to the sides when pressing
Setup: Hold a checked stability ball against the wall at chest height with hands slightly inside shoulder-width and step back a little.
Starting position: Hold a checked stability ball against the wall at chest height with hands slightly inside shoulder-width and step back a little.
Ordered execution: 1. Hold a checked stability ball against the wall at chest height with hands slightly inside shoulder-width and step back a little.
2. Bend elbows back and guide the chest a few centimetres towards the ball.
3. Extend both arms under control and step in before releasing.
Finish and reset: Extend both arms under control and step in before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the body in line; Master a wider ball hold first and step in immediately if the ball slips
Quality criteria: Keep the body in line. Master a wider ball hold first and step in immediately if the ball slips.
Common mistakes and corrections: Control is lost. → Keep the body in line. Set hands shoulder-width apart.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a wider ball hold first and step in immediately if the ball slips.
Prerequisites: Understand the stop signal. Master a wider ball hold first and step in immediately if the ball slips.
Fallback: Set hands shoulder-width apart
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, feet on floor. Both hands close together on ball held against wall, elbows tucked close to ribs.'),
  ('named/maple/domepress-v1.png','4bf32bbcef7f31c84126cb10f1c5360a0ff9ccf095df0009eb89e849f39f57ff',2172,724,'push-up (bosu ball)','0653','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4290fdfb-b0b8-45b2-9f08-cfd73b4bbb0e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Balance-Halbkugel / Balance dome (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Knieliegestütz auf der Wölbung der Balancehalbkugel
Summary: Den Druck auf einer nachgiebigen Auflage steuern
Purpose: Den Druck auf einer nachgiebigen Auflage steuern
Setup: Eine geprüfte Balancehalbkugel mit flacher Seite auf festen Boden legen und im Kniestütz auf der Matte beide Hände auf der Wölbung aufsetzen.
Starting position: Eine geprüfte Balancehalbkugel mit flacher Seite auf festen Boden legen und im Kniestütz auf der Matte beide Hände auf der Wölbung aufsetzen.
Ordered execution: 1. Eine geprüfte Balancehalbkugel mit flacher Seite auf festen Boden legen und im Kniestütz auf der Matte beide Hände auf der Wölbung aufsetzen.
2. Den Körper von den Knien bis zum Kopf lang halten und die Ellenbogen ein kleines Stück beugen.
3. Gleichmäßig hochdrücken und die Hüfte zum Entlasten nach hinten führen.
Finish and reset: Gleichmäßig hochdrücken und die Hüfte zum Entlasten nach hinten führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände symmetrisch auflegen; Erst nach sicheren Knieliegestützen üben und bei wegrutschenden Händen stoppen
Quality criteria: Die Hände symmetrisch auflegen. Erst nach sicheren Knieliegestützen üben und bei wegrutschenden Händen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände symmetrisch auflegen. Nur die Ausgangslage halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Knieliegestützen üben und bei wegrutschenden Händen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Knieliegestützen üben und bei wegrutschenden Händen stoppen.
Fallback: Nur die Ausgangslage halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling push-up on the curved side of a balance dome
Summary: Control pressure on a yielding surface
Purpose: Control pressure on a yielding surface
Setup: Place a checked balance dome flat side down on firm ground and kneel on a mat with both hands on the curved surface.
Starting position: Place a checked balance dome flat side down on firm ground and kneel on a mat with both hands on the curved surface.
Ordered execution: 1. Place a checked balance dome flat side down on firm ground and kneel on a mat with both hands on the curved surface.
2. Keep the body long from knees to head and bend the elbows a short way.
3. Press up evenly and move hips back to unload the hands.
Finish and reset: Press up evenly and move hips back to unload the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Set the hands symmetrically; Master kneeling push-ups first and stop if the hands slip
Quality criteria: Set the hands symmetrically. Master kneeling push-ups first and stop if the hands slip.
Common mistakes and corrections: Control is lost. → Set the hands symmetrically. Hold only the start position.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master kneeling push-ups first and stop if the hands slip.
Prerequisites: Understand the stop signal. Master kneeling push-ups first and stop if the hands slip.
Fallback: Hold only the start position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees stay on mat, both hands on curved blue half dome, FLAT base on floor. Small elbow bend.'),
  ('named/maple/domebend-v1.png','5a8b46053876215d8e44293013c7bb2b71ac20b92ecbed38549fc7f448eb25ab',2149,732,'squat on bosu ball','1705','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 761c96b0-7aa5-4f27-af0a-898480a13aa4

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Balance-Halbkugel / Balance dome (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit Wandkontakt auf der Balancehalbkugel
Summary: Die Knie auf nachgiebigem Untergrund kontrollieren
Purpose: Die Knie auf nachgiebigem Untergrund kontrollieren
Setup: Die geprüfte Balancehalbkugel flach vor der Wand aufstellen und mit beiden Händen an der Wand unter Sicherung auf die Wölbung steigen.
Starting position: Die geprüfte Balancehalbkugel flach vor der Wand aufstellen und mit beiden Händen an der Wand unter Sicherung auf die Wölbung steigen.
Ordered execution: 1. Die geprüfte Balancehalbkugel flach vor der Wand aufstellen und mit beiden Händen an der Wand unter Sicherung auf die Wölbung steigen.
2. Bei sicherem Stand beide Knie leicht beugen und die Hüfte ein Stück nach hinten führen.
3. Die Beine langsam strecken und unter Sicherung mit Wandkontakt einzeln absteigen.
Finish and reset: Die Beine langsam strecken und unter Sicherung mit Wandkontakt einzeln absteigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen zu den Fußspitzen; Nur bei sicherem Stand mit direkter Sicherung üben und beide Hände an der Wand lassen
Quality criteria: Die Knie zeigen zu den Fußspitzen. Nur bei sicherem Stand mit direkter Sicherung üben und beide Hände an der Wand lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen zu den Fußspitzen. Auf festem Boden beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Stand mit direkter Sicherung üben und beide Hände an der Wand lassen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Stand mit direkter Sicherung üben und beide Hände an der Wand lassen.
Fallback: Auf festem Boden beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow wall-supported squat on a balance dome
Summary: Control knee alignment on a yielding surface
Purpose: Control knee alignment on a yielding surface
Setup: Set a checked balance dome flat side down facing a wall and with a spotter step onto the curve keeping both hands on the wall.
Starting position: Set a checked balance dome flat side down facing a wall and with a spotter step onto the curve keeping both hands on the wall.
Ordered execution: 1. Set a checked balance dome flat side down facing a wall and with a spotter step onto the curve keeping both hands on the wall.
2. Once steady bend both knees slightly and move hips back a little.
3. Straighten slowly and with spotting step off one foot at a time maintaining wall contact.
Finish and reset: Straighten slowly and with spotting step off one foot at a time maintaining wall contact.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees towards toes; Require a steady stance with direct spotting and keep both hands on the wall
Quality criteria: Track knees towards toes. Require a steady stance with direct spotting and keep both hands on the wall.
Common mistakes and corrections: Control is lost. → Track knees towards toes. Squat on firm ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady stance with direct spotting and keep both hands on the wall.
Prerequisites: Understand the stop signal. Require a steady stance with direct spotting and keep both hands on the wall.
Fallback: Squat on firm ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands on wall throughout. Both feet on blue dome rounded side UP and flat base DOWN. Small squat then step off. One adult spotter at side.'),
  ('named/maple/upperroll-v1.png','b56790d1b6dd4237dd433c2a842bf03305cb40c977b7e934135b1e5369a27716',2172,724,'roller back stretch','2208','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 79193bd9-712b-4cb0-b3a7-763d55bd6341

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Kurzes Rollen am oberen Rücken
Summary: Den Bereich der Schulterblätter behutsam bewegen
Purpose: Den Bereich der Schulterblätter behutsam bewegen
Setup: Auf der Matte mit aufgestellten Füßen eine weiche Rolle quer unter die Schulterblätter legen und den Kopf mit beiden Händen stützen.
Starting position: Auf der Matte mit aufgestellten Füßen eine weiche Rolle quer unter die Schulterblätter legen und den Kopf mit beiden Händen stützen.
Ordered execution: 1. Auf der Matte mit aufgestellten Füßen eine weiche Rolle quer unter die Schulterblätter legen und den Kopf mit beiden Händen stützen.
2. Das Becken wenig anheben und den oberen Rücken wenige Zentimeter über die Rolle bewegen.
3. Zur Ausgangslage zurückrollen, das Becken absetzen und über die Seite aufstehen.
Finish and reset: Zur Ausgangslage zurückrollen, das Becken absetzen und über die Seite aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in den Händen ruhen lassen; Nur bei angenehmem Druck im Bereich der Schulterblätter bleiben und Nacken und Lendenbereich aussparen
Quality criteria: Den Kopf in den Händen ruhen lassen. Nur bei angenehmem Druck im Bereich der Schulterblätter bleiben und Nacken und Lendenbereich aussparen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in den Händen ruhen lassen. Das Becken abgesetzt lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei angenehmem Druck im Bereich der Schulterblätter bleiben und Nacken und Lendenbereich aussparen.
Prerequisites: Stoppsignal verstehen. Nur bei angenehmem Druck im Bereich der Schulterblätter bleiben und Nacken und Lendenbereich aussparen.
Fallback: Das Becken abgesetzt lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short upper back roll
Summary: Gently move the shoulder blade area
Purpose: Gently move the shoulder blade area
Setup: On a mat with feet planted set a soft foam roller across the shoulder blades and support the head in both hands.
Starting position: On a mat with feet planted set a soft foam roller across the shoulder blades and support the head in both hands.
Ordered execution: 1. On a mat with feet planted set a soft foam roller across the shoulder blades and support the head in both hands.
2. Lift the hips slightly and move the upper back a few centimetres over the roller.
3. Roll back, set hips down and get up through the side.
Finish and reset: Roll back, set hips down and get up through the side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head in the hands; Keep pressure comfortable around the shoulder blades and stay clear of neck and lower back
Quality criteria: Rest the head in the hands. Keep pressure comfortable around the shoulder blades and stay clear of neck and lower back.
Common mistakes and corrections: Control is lost. → Rest the head in the hands. Rest hips on the mat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep pressure comfortable around the shoulder blades and stay clear of neck and lower back.
Prerequisites: Understand the stop signal. Keep pressure comfortable around the shoulder blades and stay clear of neck and lower back.
Fallback: Rest hips on the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying back, knees bent, both hands support head. One foam cylinder across UPPER back beneath shoulder blades only. Short roll.'),
  ('named/maple/rollreach-v1.png','0ccf0fcd571941cd1a7b5e5be11c0a6c8a6b441d44d9048acbb5ff45a3857dce',2172,724,'roller hip lat stretch','0L2KwtI','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e5e2cb0d-fc2d-42b7-8c7f-1caa5365aa25

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Vorstrecken im Kniestand mit Schaumstoffrolle
Summary: Die Flanken bei ruhiger Hüfte verlängern
Purpose: Die Flanken bei ruhiger Hüfte verlängern
Setup: Auf einer Matte knien, das Gesäß zu den Fersen führen und beide Hände auf eine quer liegende Schaumstoffrolle legen.
Starting position: Auf einer Matte knien, das Gesäß zu den Fersen führen und beide Hände auf eine quer liegende Schaumstoffrolle legen.
Ordered execution: 1. Auf einer Matte knien, das Gesäß zu den Fersen führen und beide Hände auf eine quer liegende Schaumstoffrolle legen.
2. Mit beiden Händen ein Stück nach vorn rollen und den Oberkörper aus der Hüfte neigen.
3. Einen Atemzug bleiben und die Rolle wieder zu den Knien führen.
Finish and reset: Einen Atemzug bleiben und die Rolle wieder zu den Knien führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt weit hinten; Die Hände nur leicht auflegen und nie mit dem Körpergewicht auf die Rolle stützen
Quality criteria: Die Hüfte bleibt weit hinten. Die Hände nur leicht auflegen und nie mit dem Körpergewicht auf die Rolle stützen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt weit hinten. Weniger weit rollen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Hände nur leicht auflegen und nie mit dem Körpergewicht auf die Rolle stützen.
Prerequisites: Stoppsignal verstehen. Die Hände nur leicht auflegen und nie mit dem Körpergewicht auf die Rolle stützen.
Fallback: Weniger weit rollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling foam roller reach
Summary: Lengthen the flanks with steady hips
Purpose: Lengthen the flanks with steady hips
Setup: Kneel on a mat with hips towards heels and both hands resting on a foam roller set across the mat.
Starting position: Kneel on a mat with hips towards heels and both hands resting on a foam roller set across the mat.
Ordered execution: 1. Kneel on a mat with hips towards heels and both hands resting on a foam roller set across the mat.
2. Roll forwards a short way with both hands and tip the torso from the hips.
3. Stay for one breath and roll back towards the knees.
Finish and reset: Stay for one breath and roll back towards the knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips well back; Rest the hands lightly and keep body weight off the roller
Quality criteria: Keep hips well back. Rest the hands lightly and keep body weight off the roller.
Common mistakes and corrections: Control is lost. → Keep hips well back. Roll a shorter way.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Rest the hands lightly and keep body weight off the roller.
Prerequisites: Understand the stop signal. Rest the hands lightly and keep body weight off the roller.
Fallback: Roll a shorter way
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees down, hips stay near heels. Both palms on one horizontal foam cylinder on mat, pushing forwards then back.'),
  ('named/maple/seatroll-v1.png','59d73371f76f0205a24d03e346ba036ed2f309f38b60aa24027ecffcc50d0ed0',2172,724,'roller hip stretch','2202','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fe04701b-d3c3-4675-82ad-e50ee03e8d9b

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Sanftes Rollen der Gesäßmuskulatur im Sitz
Summary: Den Druck am Gesäß mit Händen und Füßen dosieren
Purpose: Den Druck am Gesäß mit Händen und Füßen dosieren
Setup: Auf der Matte auf einer quer liegenden weichen Rolle sitzen und beide Füße und Hände fest aufsetzen.
Starting position: Auf der Matte auf einer quer liegenden weichen Rolle sitzen und beide Füße und Hände fest aufsetzen.
Ordered execution: 1. Auf der Matte auf einer quer liegenden weichen Rolle sitzen und beide Füße und Hände fest aufsetzen.
2. Das Gewicht leicht nach rechts verlagern und über die rechte Gesäßmuskulatur wenige Zentimeter rollen.
3. Zur Mitte zurückkehren, die Hände belasten und zur anderen Seite wechseln.
Finish and reset: Zur Mitte zurückkehren, die Hände belasten und zur anderen Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Druck über die Stützpunkte regulieren; Nur auf weichem Muskelgewebe bleiben und bei Kribbeln oder Schmerz sofort entlasten
Quality criteria: Den Druck über die Stützpunkte regulieren. Nur auf weichem Muskelgewebe bleiben und bei Kribbeln oder Schmerz sofort entlasten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Druck über die Stützpunkte regulieren. Mit beiden Füßen stärker abstützen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur auf weichem Muskelgewebe bleiben und bei Kribbeln oder Schmerz sofort entlasten.
Prerequisites: Stoppsignal verstehen. Nur auf weichem Muskelgewebe bleiben und bei Kribbeln oder Schmerz sofort entlasten.
Fallback: Mit beiden Füßen stärker abstützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Gentle seated glute roll
Summary: Adjust pressure on the glutes using hands and feet
Purpose: Adjust pressure on the glutes using hands and feet
Setup: Sit on a soft foam roller across a mat with both feet and both hands planted firmly.
Starting position: Sit on a soft foam roller across a mat with both feet and both hands planted firmly.
Ordered execution: 1. Sit on a soft foam roller across a mat with both feet and both hands planted firmly.
2. Shift weight slightly to the right and roll a few centimetres over the right glute.
3. Return to centre, take weight through the hands and switch sides.
Finish and reset: Return to centre, take weight through the hands and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use the contact points to moderate pressure; Stay on soft muscle tissue and unload immediately for tingling or pain
Quality criteria: Use the contact points to moderate pressure. Stay on soft muscle tissue and unload immediately for tingling or pain.
Common mistakes and corrections: Control is lost. → Use the contact points to moderate pressure. Take more weight through both feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stay on soft muscle tissue and unload immediately for tingling or pain.
Prerequisites: Understand the stop signal. Stay on soft muscle tissue and unload immediately for tingling or pain.
Fallback: Take more weight through both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both palms planted behind hips on mat, feet flat. One small horizontal foam cylinder under buttocks, short rolling shift.'),
  ('named/maple/rolllift-v1.png','0005e58ee9300e247e520e274402af1b95f69ae963f2bece24c82d3b97792710',2172,724,'roller seated single leg shoulder flexor depresor retractor','2203','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b62a310f-8316-4079-8c4e-b5c70394d033

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Leichte Schaumstoffrolle im Langsitz anheben
Summary: Beide Arme im Sitz gleichmäßig führen
Purpose: Beide Arme im Sitz gleichmäßig führen
Setup: Auf einer Matte mit langen leicht gebeugten Beinen sitzen und eine leichte Schaumstoffrolle quer auf die Oberschenkel legen.
Starting position: Auf einer Matte mit langen leicht gebeugten Beinen sitzen und eine leichte Schaumstoffrolle quer auf die Oberschenkel legen.
Ordered execution: 1. Auf einer Matte mit langen leicht gebeugten Beinen sitzen und eine leichte Schaumstoffrolle quer auf die Oberschenkel legen.
2. Die Rolle mit beiden Händen fassen und mit weichen Ellenbogen bis höchstens Schulterhöhe heben.
3. Die Rolle langsam wieder auf den Oberschenkeln ablegen.
Finish and reset: Die Rolle langsam wieder auf den Oberschenkeln ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken aufrecht halten; Nur eine leichte griffige Rolle verwenden und mit beiden Händen festhalten
Quality criteria: Den Rücken aufrecht halten. Nur eine leichte griffige Rolle verwenden und mit beiden Händen festhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken aufrecht halten. Die Rolle nur knapp anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur eine leichte griffige Rolle verwenden und mit beiden Händen festhalten.
Prerequisites: Stoppsignal verstehen. Nur eine leichte griffige Rolle verwenden und mit beiden Händen festhalten.
Fallback: Die Rolle nur knapp anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light foam roller lift in long sitting
Summary: Guide both arms evenly while seated
Purpose: Guide both arms evenly while seated
Setup: Sit on a mat with legs long and knees soft and rest a light foam roller across the thighs.
Starting position: Sit on a mat with legs long and knees soft and rest a light foam roller across the thighs.
Ordered execution: 1. Sit on a mat with legs long and knees soft and rest a light foam roller across the thighs.
2. Hold the roller in both hands and raise it no higher than shoulder level with elbows soft.
3. Lower the roller slowly onto the thighs.
Finish and reset: Lower the roller slowly onto the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back upright; Use only a light easy-grip roller and hold it with both hands
Quality criteria: Keep the back upright. Use only a light easy-grip roller and hold it with both hands.
Common mistakes and corrections: Control is lost. → Keep the back upright. Lift the roller just off the thighs.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a light easy-grip roller and hold it with both hands.
Prerequisites: Understand the stop signal. Use only a light easy-grip roller and hold it with both hands.
Fallback: Lift the roller just off the thighs
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated legs extended. ONE light foam cylinder held by both hands lifted from thighs up to shoulder level then down.'),
  ('named/maple/rollsidearm-v1.png','b769a943a19b5ff3f5cfe11161ded6f12e0c1da184da0ab25e1eb3f6e351a59c',2172,724,'roller side lat stretch','2207','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bad58c3c-ce2b-4f25-b115-13f9557b881b

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Diagonales Vorreichen mit Rolle im Stand
Summary: Die Flanke in einer kleinen Hüftbeuge dehnen
Purpose: Die Flanke in einer kleinen Hüftbeuge dehnen
Setup: Hüftbreit stehen und eine leichte Schaumstoffrolle quer mit beiden Händen vor dem Bauch halten.
Starting position: Hüftbreit stehen und eine leichte Schaumstoffrolle quer mit beiden Händen vor dem Bauch halten.
Ordered execution: 1. Hüftbreit stehen und eine leichte Schaumstoffrolle quer mit beiden Händen vor dem Bauch halten.
2. Die Hüfte leicht nach hinten schieben und die Rolle mit langen Armen schräg nach links vorn führen.
3. Nach einem Atemzug mittig aufrichten und zur anderen Seite wechseln.
Finish and reset: Nach einem Atemzug mittig aufrichten und zur anderen Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße gleichmäßig belasten; Die Rolle mit beiden Händen sicher unter Schulterhöhe halten und den Rücken lang lassen
Quality criteria: Beide Füße gleichmäßig belasten. Die Rolle mit beiden Händen sicher unter Schulterhöhe halten und den Rücken lang lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße gleichmäßig belasten. Gerade nach vorn reichen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Rolle mit beiden Händen sicher unter Schulterhöhe halten und den Rücken lang lassen.
Prerequisites: Stoppsignal verstehen. Die Rolle mit beiden Händen sicher unter Schulterhöhe halten und den Rücken lang lassen.
Fallback: Gerade nach vorn reichen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing diagonal reach with a foam roller
Summary: Stretch the flank in a small hip hinge
Purpose: Stretch the flank in a small hip hinge
Setup: Stand hip-width apart holding a light foam roller horizontally in both hands at waist level.
Starting position: Stand hip-width apart holding a light foam roller horizontally in both hands at waist level.
Ordered execution: 1. Stand hip-width apart holding a light foam roller horizontally in both hands at waist level.
2. Move the hips slightly back and reach the roller diagonally forwards to the left with long arms.
3. After a breath return upright at centre and switch sides.
Finish and reset: After a breath return upright at centre and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Load both feet evenly; Hold the roller securely with both hands below shoulder level and keep the spine long
Quality criteria: Load both feet evenly. Hold the roller securely with both hands below shoulder level and keep the spine long.
Common mistakes and corrections: Control is lost. → Load both feet evenly. Reach straight ahead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Hold the roller securely with both hands below shoulder level and keep the spine long.
Prerequisites: Understand the stop signal. Hold the roller securely with both hands below shoulder level and keep the spine long.
Fallback: Reach straight ahead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing both hands hold a light horizontal foam cylinder, small hinge reaching diagonally forwards then return.'),
  ('named/maple/rollsaw-v1.png','98a79648e0c4a261186b97459efe7433ca76fa376878d57025f38eec7b37e5d4',2172,724,'roller body saw','2204','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 643f240a-5066-4c52-a7da-9049842decf7

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzes Vorrollen im Unterarmstütz auf den Knien
Summary: Die Rumpfspannung gegen das Vorrollen halten
Purpose: Die Rumpfspannung gegen das Vorrollen halten
Setup: Im Kniestütz auf einer Matte beide Unterarme parallel auf eine quer liegende feste Schaumstoffrolle legen.
Starting position: Im Kniestütz auf einer Matte beide Unterarme parallel auf eine quer liegende feste Schaumstoffrolle legen.
Ordered execution: 1. Im Kniestütz auf einer Matte beide Unterarme parallel auf eine quer liegende feste Schaumstoffrolle legen.
2. Die Rolle mit beiden Unterarmen wenige Zentimeter vorschieben und von den Knien bis zum Kopf lang bleiben.
3. Die Ellenbogen langsam unter die Schultern zurückführen und die Hüfte nach hinten absetzen.
Finish and reset: Die Ellenbogen langsam unter die Schultern zurückführen und die Hüfte nach hinten absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Bauch aktiv halten; Nur unter direkter Aufsicht nach stabilem Unterarmstütz üben und vor dem Durchhängen abbrechen
Quality criteria: Den Bauch aktiv halten. Nur unter direkter Aufsicht nach stabilem Unterarmstütz üben und vor dem Durchhängen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Bauch aktiv halten. Die Unterarme auf der Matte lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Unterarmstütz üben und vor dem Durchhängen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Unterarmstütz üben und vor dem Durchhängen abbrechen.
Fallback: Die Unterarme auf der Matte lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short kneeling forearm roller saw
Summary: Hold trunk tension against a forward roll
Purpose: Hold trunk tension against a forward roll
Setup: Kneel on a mat and rest both forearms parallel on a firm foam roller set across the mat.
Starting position: Kneel on a mat and rest both forearms parallel on a firm foam roller set across the mat.
Ordered execution: 1. Kneel on a mat and rest both forearms parallel on a firm foam roller set across the mat.
2. Move the roller forwards a few centimetres with the forearms while keeping a long line from knees to head.
3. Bring elbows slowly under shoulders and sit hips back.
Finish and reset: Bring elbows slowly under shoulders and sit hips back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the abdomen engaged; Require direct supervision and a stable forearm plank first and stop before the hips sag
Quality criteria: Keep the abdomen engaged. Require direct supervision and a stable forearm plank first and stop before the hips sag.
Common mistakes and corrections: Control is lost. → Keep the abdomen engaged. Plant forearms on the mat.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable forearm plank first and stop before the hips sag.
Prerequisites: Understand the stop signal. Require direct supervision and a stable forearm plank first and stop before the hips sag.
Fallback: Plant forearms on the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees down throughout. Forearms resting on horizontal foam cylinder on mat, very small roll forward then reset.'),
  ('named/maple/rolltuck-v1.png','f0acbe0f5b18cce3f32df87931ee2b6d575f07cf296200ef9792de4c4cf14cec',2172,724,'roller reverse crunch','2206','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7ca44aff-8ea5-4c18-a78e-7fc8a06868a1

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Rolle / Roller (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleines Beckeneinrollen mit weicher Rolle zwischen den Knien
Summary: Den Unterbauch bei sanftem Knieschluss einsetzen
Purpose: Den Unterbauch bei sanftem Knieschluss einsetzen
Setup: Auf der Matte in Rückenlage eine kurze weiche Schaumstoffrolle zwischen den Knien halten und die gebeugten Beine anheben.
Starting position: Auf der Matte in Rückenlage eine kurze weiche Schaumstoffrolle zwischen den Knien halten und die gebeugten Beine anheben.
Ordered execution: 1. Auf der Matte in Rückenlage eine kurze weiche Schaumstoffrolle zwischen den Knien halten und die gebeugten Beine anheben.
2. Beide Arme auf der Matte lassen und das Becken mit einer kleinen Bewegung in Richtung Rippen einrollen.
3. Langsam ablegen und beide Füße aufsetzen, dann die Rolle entnehmen.
Finish and reset: Langsam ablegen und beide Füße aufsetzen, dann die Rolle entnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie nur leicht zusammendrücken; Nur nach sicherem Beckeneinrollen üben und die Rolle weit vom Gesicht halten
Quality criteria: Die Knie nur leicht zusammendrücken. Nur nach sicherem Beckeneinrollen üben und die Rolle weit vom Gesicht halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie nur leicht zusammendrücken. Die Füße aufgestellt lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Beckeneinrollen üben und die Rolle weit vom Gesicht halten.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Beckeneinrollen üben und die Rolle weit vom Gesicht halten.
Fallback: Die Füße aufgestellt lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small pelvic curl with a soft roller between knees
Summary: Engage the lower abdominals with light knee pressure
Purpose: Engage the lower abdominals with light knee pressure
Setup: Lie face up on a mat holding a short soft foam roller between the knees and raise the bent legs.
Starting position: Lie face up on a mat holding a short soft foam roller between the knees and raise the bent legs.
Ordered execution: 1. Lie face up on a mat holding a short soft foam roller between the knees and raise the bent legs.
2. Keep arms on the mat and curl the pelvis a little towards the ribs.
3. Lower slowly and set both feet down before removing the roller.
Finish and reset: Lower slowly and set both feet down before removing the roller.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Squeeze the knees only lightly; Master pelvic curls first and keep the roller well away from the face
Quality criteria: Squeeze the knees only lightly. Master pelvic curls first and keep the roller well away from the face.
Common mistakes and corrections: Control is lost. → Squeeze the knees only lightly. Keep feet planted.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master pelvic curls first and keep the roller well away from the face.
Prerequisites: Understand the stop signal. Master pelvic curls first and keep the roller well away from the face.
Fallback: Keep feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, both arms DOWN. Short foam cylinder held between knees not feet. Very small reverse crunch, then feet down.'),
  ('named/maple/wheelshort-v1.png','4b29332febd977056d4245fd536173a7bc21f439a2d9a60d60c599358582daed',2172,724,'wheel rollerout','0857','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 06f71362-d6a4-454e-99e6-ebe68f9f759d

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Bauchroller / Ab wheel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Freies kurzes Ausrollen auf den Knien
Summary: Den Rollweg ohne Anschlag selbst begrenzen
Purpose: Den Rollweg ohne Anschlag selbst begrenzen
Setup: Auf einer Matte knien und ein geprüftes Bauchrad mit beiden Händen unter den Schultern fassen.
Starting position: Auf einer Matte knien und ein geprüftes Bauchrad mit beiden Händen unter den Schultern fassen.
Ordered execution: 1. Auf einer Matte knien und ein geprüftes Bauchrad mit beiden Händen unter den Schultern fassen.
2. Das Rad langsam nur eine Handbreit vorrollen und die Hüfte mitführen, der Rücken bleibt ruhig.
3. Das Rad unter die Schultern zurückziehen und die Hüfte zu den Fersen bewegen.
Finish and reset: Das Rad unter die Schultern zurückziehen und die Hüfte zu den Fersen bewegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern und Hüfte bewegen sich gemeinsam; Nur unter direkter Aufsicht nach sicherem Ausrollen bis zum Wandanschlag üben und vor dem Hohlkreuz stoppen
Quality criteria: Schultern und Hüfte bewegen sich gemeinsam. Nur unter direkter Aufsicht nach sicherem Ausrollen bis zum Wandanschlag üben und vor dem Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern und Hüfte bewegen sich gemeinsam. Im Kniestütz ohne Rollen bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Ausrollen bis zum Wandanschlag üben und vor dem Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Ausrollen bis zum Wandanschlag üben und vor dem Hohlkreuz stoppen.
Fallback: Im Kniestütz ohne Rollen bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short free kneeling ab wheel rollout
Summary: Control rolling distance without a stop
Purpose: Control rolling distance without a stop
Setup: Kneel on a mat and grip a checked ab wheel in both hands under the shoulders.
Starting position: Kneel on a mat and grip a checked ab wheel in both hands under the shoulders.
Ordered execution: 1. Kneel on a mat and grip a checked ab wheel in both hands under the shoulders.
2. Roll the wheel forward only a hand span slowly moving the hips along while keeping the back steady.
3. Pull the wheel under the shoulders and ease hips towards heels.
Finish and reset: Pull the wheel under the shoulders and ease hips towards heels.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move shoulders and hips together; Require direct supervision and a stable wall-limited rollout first and stop before the back arches
Quality criteria: Move shoulders and hips together. Require direct supervision and a stable wall-limited rollout first and stop before the back arches.
Common mistakes and corrections: Control is lost. → Move shoulders and hips together. Stay in kneeling support without rolling.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable wall-limited rollout first and stop before the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable wall-limited rollout first and stop before the back arches.
Fallback: Stay in kneeling support without rolling
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneel throughout on mat, grip small ab wheel below shoulders, tiny short roll and back. No wall.'),
  ('named/maple/wheelstand-v1.png','b9d90d77369c1a5a2d1c94ae6c2833d96025b1fb77ff0742ea6f4cfc55d4c64b',2172,724,'standing wheel rollerout','0796','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6035dcc9-853b-44c2-a5d6-47635cb53a4d

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Bauchroller / Ab wheel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Begrenztes Ausrollen aus tiefer Hüftbeuge zur Wand
Summary: Das Bauchrad aus einer stabilen Hüftbeuge bremsen
Purpose: Das Bauchrad aus einer stabilen Hüftbeuge bremsen
Setup: Im hüftbreiten Stand mit gebeugten Knien aus der Hüfte vorbeugen und das geprüfte Bauchrad wenige Zentimeter vor einer festen Wand sicher fassen.
Starting position: Im hüftbreiten Stand mit gebeugten Knien aus der Hüfte vorbeugen und das geprüfte Bauchrad wenige Zentimeter vor einer festen Wand sicher fassen.
Ordered execution: 1. Im hüftbreiten Stand mit gebeugten Knien aus der Hüfte vorbeugen und das geprüfte Bauchrad wenige Zentimeter vor einer festen Wand sicher fassen.
2. Mit beiden Füßen fest am Boden das Rad langsam bis zur Wand rollen und die Hüfte hoch halten.
3. Das Rad zum Ausgangspunkt zurückziehen und erst im sicheren Stand ohne Belastung loslassen.
Finish and reset: Das Rad zum Ausgangspunkt zurückziehen und erst im sicheren Stand ohne Belastung loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten; Nur unter direkter Sicherung nach sicherem freiem Ausrollen im Kniestand und bei bequemem Bodenkontakt üben, bei Kontrollverlust abbrechen
Quality criteria: Den Rücken lang halten. Nur unter direkter Sicherung nach sicherem freiem Ausrollen im Kniestand und bei bequemem Bodenkontakt üben, bei Kontrollverlust abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten. Ohne Rad die Hüftbeuge üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Sicherung nach sicherem freiem Ausrollen im Kniestand und bei bequemem Bodenkontakt üben, bei Kontrollverlust abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Sicherung nach sicherem freiem Ausrollen im Kniestand und bei bequemem Bodenkontakt üben, bei Kontrollverlust abbrechen.
Fallback: Ohne Rad die Hüftbeuge üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-limited ab wheel roll from a deep standing hinge
Summary: Brake the wheel from a stable hip hinge
Purpose: Brake the wheel from a stable hip hinge
Setup: Stand hip-width apart with knees bent, fold from the hips and grip a checked ab wheel just a few centimetres from a solid wall.
Starting position: Stand hip-width apart with knees bent, fold from the hips and grip a checked ab wheel just a few centimetres from a solid wall.
Ordered execution: 1. Stand hip-width apart with knees bent, fold from the hips and grip a checked ab wheel just a few centimetres from a solid wall.
2. Keeping both feet firmly down roll slowly to the wall with hips high.
3. Draw the wheel back to the start and release only once balanced and unloaded.
Finish and reset: Draw the wheel back to the start and release only once balanced and unloaded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the spine long; Require direct spotting, a steady free kneeling rollout and easy floor reach and stop for loss of control
Quality criteria: Keep the spine long. Require direct spotting, a steady free kneeling rollout and easy floor reach and stop for loss of control.
Common mistakes and corrections: Control is lost. → Keep the spine long. Practise the hinge without the wheel.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct spotting, a steady free kneeling rollout and easy floor reach and stop for loss of control.
Prerequisites: Understand the stop signal. Require direct spotting, a steady free kneeling rollout and easy floor reach and stop for loss of control.
Fallback: Practise the hinge without the wheel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Strict profile looking towards wall. Standing on feet with hips HIGH and bent knees throughout, hands gripping a small ab wheel on the floor, roll it to wall close by and back. No kneeling.')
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
INSERT INTO schema_migrations(version,name) VALUES (120,'balance_and_mobility');
