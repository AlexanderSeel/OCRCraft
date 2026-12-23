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
  ('cable alternate shoulder press','573105eba0dc772d8d256d8b6fec9d16c9275cc47403773bf0fa3d50aeef28ae','0148','external-cable',NULL,'approved','resistance-band','low'),
  ('cable bench press','8d1261932d69f2e47dedbb80ecb6679682d05ee1f4ee1a8430b06f71e1994a06','0151','external-cable',NULL,'approved','resistance-band','low'),
  ('cable cross-over revers fly','eac058f06dab4538c283a9ca613cd768a5475945f94ccb4ce4308669dfe5429f','0154','external-cable',NULL,'approved','resistance-band','low'),
  ('cable cross-over variation','89dd3fa50c7f6575b66c1446cae263dd0f66246f4f7265a102af4e95c1ac9c7e','0155','external-cable',NULL,'approved','resistance-band','low'),
  ('cable decline fly','8074439cb9c1d253e9d0a0b910c70811b33fee5b5c4699f698108cc285514992','0158','external-cable',NULL,'approved','resistance-band','low'),
  ('cable decline one arm press','2c3ded95d2d67b748d2fdc4d0d8c7ed611d6fba6c658e9391ecb065451cc248a','1260','external-cable,external-decline-bench',NULL,'approved','resistance-band','low'),
  ('cable decline press','ad5b2e1a264cd3fc9ff49ae2a151c291dcc7089959976f7177ca3ad8ff0425ef','1261','external-cable,external-decline-bench',NULL,'approved','resistance-band','low'),
  ('cable forward raise','87fdb9435ddc4a4f5f859017712c21f4bf44f01a39c69b04ca90b8efa7741f4f','0161','external-cable',NULL,'approved','resistance-band','low'),
  ('cable front raise','d357ed75603fdce4b5781dfa3d3082e8c1af3158e8edae90e62b1a37573fbb66','0162','external-cable',NULL,'approved','resistance-band','low'),
  ('cable incline bench press','bc830dff5a40e2864c400c4773502fbb7bf474a560d3f3c4365913ffae438107','0169','external-cable',NULL,'approved','resistance-band','low'),
  ('cable incline fly','dac04fdedb909fd0d6a65af3c8147a36a9b9077cfa3e506945ea3b41042ea09e','0171','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable incline fly (on stability ball)','5f92c2d7d19cf5bbae6c2e0be9a3c3dc1019ba9d7bc16b7f686cd0b2806e4db4','0170','external-cable,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable low fly','d72f1ae4ac1eca43475cfb2d5585897692cf59fb684a7ae763c2671eeb7494a7','0179','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lying extension pullover (with rope attachment)','e79ff1959a2ea2b67602a5700768a992700b79f520953b8711f0aeecb19136e3','0184','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lying fly','0fb5d8b8fbe7b997df6cb7e53452c474848eeb9b47737f342220da5c7d4e8ff8','0185','external-cable',NULL,'approved','resistance-band','low'),
  ('cable middle fly','33b3a2bcb5a7ba752d15f4e9ebd7dd31440d7aa992d464718011d1ce68043fe2','0188','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm decline chest fly','a020f45d363f8ef16a4a66980d64e0ce277c3f05a4f2622e62d64b44cdd96ab4','1262','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm incline fly on exercise ball','df2f99be6287305024ed55c8281477638c2df5871e2e6e74d208ba39f2ed0a55','1264','external-cable,external-incline-bench,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable one arm incline press','5a584dee3981ddb9107778d21d3b32cd4192ec86dec5f5b6008cbee089fdbca4','1265','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable one arm incline press on exercise ball','eb788e4ec104445fcb3bdb59285e587b4719bd85e8ed121216a6d0ff7fad5b96','1266','external-cable,external-incline-bench,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable one arm lateral bent-over','e6ebfa8c49c51dc5f365da6534a0dd8fc4c8c87277a7c609d224bc975c10ba4d','0191','external-cable',NULL,'approved','resistance-band','low'),
  ('cable press on exercise ball','f816c96b5e82e5d55db044e4cd9fb07d4166c9cf1a4b721091260b0e75990c75','1268','external-cable,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable rear drive','320a6fc4383472d84d46e98759eca9d22af81f0215f546e47404fdf8ab423afb','0204','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated chest press','52d0bf8a5f8eee7f418a4c4e85e630dd2aa16f96137a59abe343298fae66b4b2','2144','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated rear lateral raise','2cf2b053c8240d7977500904851a6e0c862205f088686f92c0ac412d04471444','0215','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated shoulder internal rotation','e63f7dd78b2c6a644e09e40575783d9e45d70ba91b5c099d4b104e978b3cd47e','0216','external-cable',NULL,'approved','resistance-band','low'),
  ('cable shrug','fb9d508da9621e6ab19fe462b8a33e1c6a7f68b5e6b4eb8c96664b10ef583d5a','0220','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing cross-over high reverse fly','a2e4edc38ba6f7fed11d6046362a53460a815d68f3de38692e57c5d2b5d62756','0225','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing fly','e85c324fe5fc2ca7ad8ea5b80af531e27cb2d7c20b5d15b947de86d5a976957c','0227','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing shoulder external rotation','553edd8ccf362ed519539d2da8f9be1ce71c55da7a644caae487e6c762e3941b','0235','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing up straight crossovers','0e1558f8aecc0ce9067f6f7770004348a154a1da2bba0fe3b12681257860fa9b','1269','external-cable',NULL,'approved','resistance-band','low'),
  ('cable supine reverse fly','f4bb0f41e56cea74d9df05a0f307e6f610eefc51d8f944451d7e63a278da07e6','0240','external-cable',NULL,'approved','resistance-band','low'),
  ('cable upper chest crossovers','40430c47d33b58a2996e59e550f5d4f360920454ddb951f9d57df085e6801ca2','1270','external-cable',NULL,'approved','resistance-band','low'),
  ('tough cable one arm lateral raise','9b8e8acf424f0e2936c3817f5797944c2a190f6baf4f450bb5a44b0f50e590cd','0192','external-cable',NULL,'approved','resistance-band','low')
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
  ('cable front raise','cable forward raise','Beide Quellen beschreiben beidarmiges Frontheben im Obergriff bis auf Schulterhöhe.'),
  ('cable middle fly','cable cross-over variation','Beide führen die leicht gebeugten Arme aus seitlicher Position im Schrittstand vor der Brust zusammen.'),
  ('cable middle fly','cable standing fly','Gleiche Brusthöhe und gleiche Zugbahn im Obergriff. Auch diese Variante beschreibt einen Schritt nach vorne.')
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
  ('press','0151','cable bench press','8d1261932d69f2e47dedbb80ecb6679682d05ee1f4ee1a8430b06f71e1994a06',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('down','1260','cable decline one arm press','2c3ded95d2d67b748d2fdc4d0d8c7ed611d6fba6c658e9391ecb065451cc248a',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('decline','1261','cable decline press','ad5b2e1a264cd3fc9ff49ae2a151c291dcc7089959976f7177ca3ad8ff0425ef',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'cable-handle,external-cable,external-decline-bench','low','high','low'),
  ('incline','0169','cable incline bench press','bc830dff5a40e2864c400c4773502fbb7bf474a560d3f3c4365913ffae438107',18,'main','strength','strength','strength','push','chest,shoulders,triceps','bilateral','sagittal',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('single','1265','cable one arm incline press','5a584dee3981ddb9107778d21d3b32cd4192ec86dec5f5b6008cbee089fdbca4',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('partial','1266','cable one arm incline press on exercise ball','eb788e4ec104445fcb3bdb59285e587b4719bd85e8ed121216a6d0ff7fad5b96',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('upright','1268','cable press on exercise ball','f816c96b5e82e5d55db044e4cd9fb07d4166c9cf1a4b721091260b0e75990c75',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('seat','2144','cable seated chest press','52d0bf8a5f8eee7f418a4c4e85e630dd2aa16f96137a59abe343298fae66b4b2',16,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'cable-handle,external-cable,external-incline-bench','low','medium','low'),
  ('fly','0188','cable middle fly','33b3a2bcb5a7ba752d15f4e9ebd7dd31440d7aa992d464718011d1ce68043fe2',16,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'cable-handle,external-cable','low','medium','low'),
  ('low','0158','cable decline fly','8074439cb9c1d253e9d0a0b910c70811b33fee5b5c4699f698108cc285514992',18,'main','strength','strength','strength','push','chest,shoulders,core','bilateral','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('rise','0179','cable low fly','d72f1ae4ac1eca43475cfb2d5585897692cf59fb684a7ae763c2671eeb7494a7',18,'main','strength','strength','strength','push','chest,shoulders,core','bilateral','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('level','1269','cable standing up straight crossovers','0e1558f8aecc0ce9067f6f7770004348a154a1da2bba0fe3b12681257860fa9b',18,'main','strength','strength','strength','push','chest,shoulders,core','bilateral','transverse',1,'cable-handle,external-cable','low','high','low'),
  ('upper','1270','cable upper chest crossovers','40430c47d33b58a2996e59e550f5d4f360920454ddb951f9d57df085e6801ca2',18,'main','strength','strength','strength','push','chest,shoulders,core','bilateral','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('flat','0185','cable lying fly','0fb5d8b8fbe7b997df6cb7e53452c474848eeb9b47737f342220da5c7d4e8ff8',18,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('fall','1262','cable one arm decline chest fly','a020f45d363f8ef16a4a66980d64e0ce277c3f05a4f2622e62d64b44cdd96ab4',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','unilateral','transverse',1,'cable-handle,external-cable,external-decline-bench','low','high','low'),
  ('slope','0171','cable incline fly','dac04fdedb909fd0d6a65af3c8147a36a9b9077cfa3e506945ea3b41042ea09e',18,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('short','0170','cable incline fly (on stability ball)','5f92c2d7d19cf5bbae6c2e0be9a3c3dc1019ba9d7bc16b7f686cd0b2806e4db4',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','bilateral','transverse',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('one','1264','cable one arm incline fly on exercise ball','df2f99be6287305024ed55c8281477638c2df5871e2e6e74d208ba39f2ed0a55',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','unilateral','transverse',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('rope','0184','cable lying extension pullover (with rope attachment)','e79ff1959a2ea2b67602a5700768a992700b79f520953b8711f0aeecb19136e3',18,'main','strength','strength','strength','pull','lats,triceps,chest,core','bilateral','sagittal',1,'cable-rope,external-cable,flat-bench','low','high','low'),
  ('alternate','0148','cable alternate shoulder press','573105eba0dc772d8d256d8b6fec9d16c9275cc47403773bf0fa3d50aeef28ae',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core','alternating','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('front','0162','cable front raise','d357ed75603fdce4b5781dfa3d3082e8c1af3158e8edae90e62b1a37573fbb66',16,'main','strength','strength','strength','push','shoulders,chest,core','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('side','0192','tough cable one arm lateral raise','9b8e8acf424f0e2936c3817f5797944c2a190f6baf4f450bb5a44b0f50e590cd',16,'main','strength','strength','strength','push','shoulders,traps','unilateral','frontal',1,'cable-handle,external-cable','low','medium','low'),
  ('bent','0191','cable one arm lateral bent-over','e6ebfa8c49c51dc5f365da6534a0dd8fc4c8c87277a7c609d224bc975c10ba4d',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,core','unilateral','transverse',1,'cable-handle,external-cable','low','high','low'),
  ('rear','0215','cable seated rear lateral raise','2cf2b053c8240d7977500904851a6e0c862205f088686f92c0ac412d04471444',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,traps','bilateral','transverse',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('hinge','0154','cable cross-over revers fly','eac058f06dab4538c283a9ca613cd768a5475945f94ccb4ce4308669dfe5429f',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,core','bilateral','transverse',1,'cable-handle,external-cable','low','high','low'),
  ('open','0225','cable standing cross-over high reverse fly','a2e4edc38ba6f7fed11d6046362a53460a815d68f3de38692e57c5d2b5d62756',18,'main','strength','strength','strength','pull','rear-delts,upper-back,traps','bilateral','transverse',1,'cable-handle,external-cable','low','high','low'),
  ('prone','0240','cable supine reverse fly','f4bb0f41e56cea74d9df05a0f307e6f610eefc51d8f944451d7e63a278da07e6',18,'main','strength','strength','strength','pull','rear-delts,upper-back,traps','bilateral','transverse',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('in','0216','cable seated shoulder internal rotation','e63f7dd78b2c6a644e09e40575783d9e45d70ba91b5c099d4b104e978b3cd47e',16,'main','strength','strength','strength','rotate','shoulders,chest','unilateral','transverse',1,'cable-handle,external-cable,flat-bench','low','medium','low'),
  ('out','0235','cable standing shoulder external rotation','553edd8ccf362ed519539d2da8f9be1ce71c55da7a644caae487e6c762e3941b',16,'main','strength','strength','strength','rotate','shoulders,rear-delts','unilateral','transverse',1,'cable-handle,external-cable','low','medium','low'),
  ('shrug','0220','cable shrug','fb9d508da9621e6ab19fe462b8a33e1c6a7f68b5e6b4eb8c96664b10ef583d5a',16,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','frontal',1,'cable-handle,external-cable','low','medium','low'),
  ('drive','0204','cable rear drive','320a6fc4383472d84d46e98759eca9d22af81f0215f546e47404fdf8ab423afb',18,'main','strength','strength','strength','push,brace','triceps,shoulders,core','unilateral','sagittal',1,'cable-handle,external-cable','low','high','low')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN selected_imports e ON p.original=e.original AND p.digest=e.digest AND p.source_id=e.source_id
WHERE NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(age>=18,IF(locale='de','Nur für Erwachsene. ','Adults only. '),'')||
  IF(locale='de','Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(risk='high',IF(locale='de','Nur Einzelversuche mit voller Erholung und direkter Aufsicht.','Single attempts with full recovery and direct supervision only.'),
    IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.')) AS rest
FROM import_proposals p JOIN (VALUES
  ('press','de','Brustdruck im Schrittstand am Doppelkabel','Beide Arme bei stabilem Stand nach vorne drücken','Mit dem Rücken zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und beide Griffe neben der Brust halten.','Die Hände gerade nach vorne drücken bis beide Arme fast gestreckt sind.','Beide Ellenbogen kontrolliert zurückführen und neben dem Rumpf anhalten.','Die Rippen bleiben über dem Becken','Unter direkter Aufsicht mit sicherer Griffübergabe beginnen und bei Gleichgewichtsverlust abbrechen','Den Druckweg verkürzen','Die Rückkehr langsamer gestalten'),
  ('press','en','Split-stance twin-cable chest press','Press both arms forward while standing steady','Stand in a short split stance facing away from two chest-height pulleys holding the grips beside the chest.','Press the hands straight forward until both arms are nearly extended.','Guide both elbows back under control stopping beside the trunk.','Keep the ribs above the pelvis','Start under direct supervision with a safe handoff and stop for loss of balance','Shorten the press','Slow the return'),
  ('down','de','Einarmiger Kabeldruck im Stand schräg abwärts','Den Brustmuskel beim einseitigen Druck nach unten einsetzen','Im Schrittstand mit dem Rücken zur erhöhten Rolle den Einzelgriff neben der Brust übernehmen.','Den Griff schräg nach vorne unten drücken und die freie Hand an der Hüfte lassen.','Die Hand gebremst zur Brust zurückbringen und den Griff vor dem Wechsel sichern.','Beide Beckenseiten zeigen nach vorne','Nur unter direkter Aufsicht nach stabilem beidarmigem Druck üben und bei Verdrehen anhalten','Die Rolle etwas tiefer einstellen lassen','Den kurzen Rückweg verlangsamen'),
  ('down','en','Standing single-arm downward cable press','Engage the chest on a one-sided downward press','Take a staggered stance facing away from a raised pulley receiving the single grip beside the chest.','Press diagonally forward and down keeping the free hand on the hip.','Return the hand slowly to the chest and secure the grip before switching sides.','Keep both hips facing forward','Require direct supervision after steady two-arm pressing and stop for twisting','Have the pulley set a little lower','Slow the short return'),
  ('decline','de','Beidarmiges Kabeldrücken auf der Negativbank','Die Brust in leichter Negativlage kräftigen','Auf der gesicherten Negativbank mit fixierten Füßen beide Griffe der seitlichen tiefen Kabel neben der Brust übernehmen.','Die Hände über der unteren Brust nach oben drücken und die Ellenbogen weich lassen.','Die Griffe seitlich bis zum bequemen Brustwinkel absenken und gesichert abgeben.','Der Kopf liegt vollständig auf der Bank','Nur mit direkter Fachsicherung nach geübter Griffübergabe üben und bei Schwindel stoppen','Die Neigung reduzieren','Die Druckphase gleichmäßiger ausführen'),
  ('decline','en','Two-arm decline bench cable press','Strengthen the chest on a slight decline','Lie on a secured decline bench with feet fixed and receive both low side cable grips beside the chest.','Press the hands upward above the lower chest leaving the elbows soft.','Lower the handles beside the chest to a comfortable angle and hand them back securely.','Support the entire head on the bench','Require direct expert spotting after a rehearsed handoff and stop for dizziness','Reduce the decline','Press more evenly'),
  ('incline','de','Beidarmiger Kabeldruck auf der Schrägbank','Die obere Brust über eine ansteigende Druckbahn belasten','Die Schrägbank zwischen den tiefen Rollen sichern und mit angelehntem Rücken die Griffe neben der oberen Brust fassen.','Die Hände schräg nach vorne oben führen bis die Arme fast gestreckt sind.','Beide Griffe langsam absenken und vor starkem Schulterzug stoppen.','Die Füße drücken gleichmäßig in den Boden','Nur unter direkter Aufsicht mit freier Kabelführung üben und bei abhebendem Rücken anhalten','Mit geringerer Steigung beginnen','Die Rückbewegung verlangsamen'),
  ('incline','en','Two-arm incline bench cable press','Work the upper chest on an upward press path','Secure the incline bench between the low pulleys and support the back holding the grips beside the upper chest.','Press forward and upward until the arms are nearly straight.','Lower both handles slowly stopping before strong shoulder tension.','Press evenly through both feet','Use direct supervision with a clear cable path and stop if the back lifts away','Start at a lower incline','Slow the return'),
  ('single','de','Einarmiges Kabeldrücken an der Schrägbank','Einseitig drücken und den Brustkorb mittig halten','Auf der festen Schrägbank mit beiden Füßen am Boden einen tiefen Kabelgriff neben die Schulter bringen.','Einen Arm vorwärts aufwärts strecken und mit der freien Hand die Sitzkante sichern.','Den Griff zur Schulter zurückführen und vor dem Seitenwechsel kontrolliert abgeben.','Beide Schulterblätter behalten Bankkontakt','Nur unter direkter Aufsicht nach sicherem beidarmigem Schrägdrücken beginnen und bei Rumpfdrehung abbrechen','Den Weg zur Schulter verkürzen','Die Rückkehr kurz unterbrechen'),
  ('single','en','Single-arm incline bench cable press','Press on one side keeping the chest centered','Sit on a secured incline bench with feet planted and bring one low cable handle beside the shoulder.','Press one arm forward and upward holding the seat edge with the free hand.','Return to shoulder level and hand off the grip securely before switching sides.','Maintain bench contact with both shoulder blades','Require direct supervision after steady two-arm incline pressing and stop for torso rotation','Shorten the return to the shoulder','Pause briefly on the return'),
  ('partial','de','Kurzer einarmiger Kabeldruck mit fester Schräglehne','Den letzten Teil der Druckbewegung stabilisieren','Auf dem festen Sitz der Schrägbank einen tiefen Kabelgriff vor der Brust mit fast gestrecktem Arm sichern.','Den Ellenbogen nur wenig beugen und den Griff eine Handbreit zur Brust führen.','Mit ruhigem Rücken wieder in die hohe Stellung drücken und vor dem Wechsel entlasten.','Die freie Hand liegt auf dem Oberschenkel','Nur unter direkter Aufsicht mit festem Sitz und sicherer Übernahme beginnen und bei Beckenkippen stoppen','Mit beiden Händen an getrennten Griffen üben','Die Teilbewegung langsamer bremsen'),
  ('partial','en','Short single-arm cable press with fixed incline support','Stabilize the final portion of the press','Sit on the fixed incline bench seat holding one low cable grip in front of the chest with the arm nearly extended.','Bend the elbow just a little bringing the grip a hand span toward the chest.','Press back to the high position with a steady back and unload before switching sides.','Rest the free hand on the thigh','Require direct supervision with fixed seating and safe pickup and stop for pelvic tilt','Practice with both hands on separate grips','Brake the partial movement more slowly'),
  ('upright','de','Freier Sitz auf der Flachbank beim Kabeldrücken','Den Rumpf beim beidarmigen Druck im Sitz stabilisieren','Auf einer gesicherten Flachbank aufrecht sitzen und die zwei hinteren Kabel auf Brusthöhe mit fest aufgestellten Füßen übernehmen.','Die Griffe gleichzeitig nach vorne drücken und das Becken mittig halten.','Die Hände gebremst zu den Rippen führen und die Arme vor dem Aufstehen entlasten.','Der Oberkörper bleibt senkrecht','Nur unter direkter Aufsicht nach sicherem Druck mit Rückenstütze üben und bei Rücklage abbrechen','Eine feste Rückenstütze nutzen','Kurz vor voller Armstreckung pausieren'),
  ('upright','en','Unsupported seated cable press on a flat bench','Stabilize the torso while pressing with both arms seated','Sit upright on a secured flat bench with feet planted receiving both rear cables at chest height.','Press both grips forward together keeping the pelvis centered.','Bring the hands slowly toward the ribs and unload the arms before standing up.','Keep the trunk vertical','Use direct supervision after steady pressing with back support and stop for backward lean','Use a solid backrest','Pause just before full extension'),
  ('seat','de','Kabelbrustdruck im Sitz mit steiler Rückenstütze','Mit angelehntem Rücken waagerecht drücken','Die Schrägbank mit nahezu senkrechter Lehne zwischen den brusthohen Kabeln sichern und beide Griffe mit gebeugten Armen nehmen.','Die Hände gerade bis vor die Brust drücken und die Schulterblätter an der Lehne lassen.','Die Arme langsam öffnen bis die Ellenbogen neben dem Körper liegen.','Die Unterarme bleiben in Zugrichtung','Nur unter direkter Aufsicht mit freiem Kabelweg neben der Lehne üben und bei Schulterdruck stoppen','Die Griffe weniger weit zurückführen','Die Vorwärtsbewegung kurz anhalten'),
  ('seat','en','Seated cable chest press with steep backrest','Press horizontally with back support','Secure an incline bench with nearly vertical backrest between chest-height cables and take both grips with arms bent.','Press straight ahead in front of the chest keeping shoulder blade contact with the backrest.','Open the arms slowly until the elbows are beside the body.','Keep the forearms aligned with the cables','Use direct supervision with clear cables beside the backrest and stop for shoulder pressure','Bring the grips back less far','Pause briefly while pressing forward'),
  ('fly','de','Kabel-Fliegende im Schrittstand auf Brusthöhe','Die Arme im Bogen vor dem Brustkorb schließen','Zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und die Griffe seitlich mit leicht gebeugten Armen halten.','Beide Hände in einem weiten Bogen bis knapp vor der Brust zusammenführen.','Die Arme langsam wieder öffnen und vor starkem Zug an der Schulter stoppen.','Der Ellenbogenwinkel bleibt nahezu gleich','Nur unter direkter Aufsicht mit sicherer Übernahme beider Griffe üben und bei Rücklage abbrechen','Die Öffnungsweite verkleinern','Den Weg nach außen verlangsamen'),
  ('fly','en','Chest-height split-stance cable fly','Close the arms in an arc in front of the chest','Take a short staggered stance between chest-height pulleys holding both grips out to the sides with soft elbows.','Sweep both hands in a wide arc until almost together in front of the chest.','Reopen the arms slowly stopping before strong shoulder tension.','Keep the elbow angle nearly constant','Require direct supervision with a safe two-handle pickup and stop for backward lean','Reduce the opening width','Slow the outward path'),
  ('low','de','Abwärts gerichtete Kabel-Fliegende im Stand','Die Brust beim Öffnen gegen den hohen Zug belasten','Im stabilen Stand zwischen zwei hohen Rollen die Griffe mit weichen Armen vor dem unteren Brustkorb halten.','Die Arme gebremst seitlich bis knapp unter Schulterhöhe öffnen.','Beide Griffe im Bogen abwärts vor die unteren Rippen führen.','Die Schultern bleiben tief und die Handgelenke gerade','Nur unter direkter Aufsicht nach stabilem Brustzug üben und bei Ziehen im Schultergelenk anhalten','Die Arme weniger weit öffnen','Das Öffnen mit kurzer Pause bremsen'),
  ('low','en','Downward standing cable fly','Load the chest while opening against high cables','Stand securely between two high pulleys holding the grips with soft arms in front of the lower chest.','Open the arms slowly to the sides just below shoulder height.','Sweep both handles down in front of the lower ribs.','Keep the shoulders low and wrists straight','Require direct supervision after steady chest work and stop for pulling at the shoulder joint','Open the arms less','Brake the opening with a brief pause'),
  ('rise','de','Kabel-Fliegende von unten zur Brust im Stand','Die obere Brust über einen aufsteigenden Bogen belasten','Im Schrittstand zwischen den tiefen Kabeln die Einzelgriffe neben den Hüften mit leicht gebeugten Ellenbogen übernehmen.','Die Hände in einem Bogen nach vorne oben bis auf Brusthöhe führen.','Die Griffe langsam seitlich zu den Hüften sinken lassen und den Stand halten.','Die Daumen zeigen leicht nach außen','Nur unter direkter Aufsicht mit freier Zugbahn beginnen und bei Anheben der Schultern anhalten','Die Hände weniger hoch führen','Die Rückkehr zu den Hüften verlangsamen'),
  ('rise','en','Standing low-to-chest cable fly','Load the upper chest through a rising arc','Take a staggered stance between low cables receiving one grip beside each hip with elbows soft.','Sweep the hands forward and up to chest height.','Let the handles descend slowly beside the hips maintaining the stance.','Angle the thumbs slightly outward','Use direct supervision with clear cable travel and stop if the shoulders lift','Raise the hands less','Slow the return to hip level'),
  ('level','de','Kurzes Zusammenführen am Doppelkabel im Parallelstand','Die Brustspannung in der vorderen Bewegungshälfte halten','Mit parallelen Füßen zwischen den brusthohen Rollen stehen und die Griffe vor den Schultern mit fast langen Armen halten.','Die Hände auf gleicher Höhe bis knapp voreinander führen und getrennt halten.','Die Griffe nur bis zur Schulterbreite auseinanderführen und den Stand stabilisieren.','Die Kabel laufen frei neben den Armen','Nur unter direkter Aufsicht mit leichtem Zug üben und bei Nachgeben im Rücken abbrechen','Im Schrittstand beginnen','Die geschlossene Stellung kurz halten'),
  ('level','en','Short parallel-stance twin-cable fly','Keep chest tension in the front half of the movement','Stand with parallel feet between chest-height pulleys and hold the grips in front of the shoulders with arms nearly long.','Bring the hands close at the same height keeping them apart.','Reopen only to shoulder width and steady the stance.','Keep both cables clear of the arms','Require direct supervision with light tension and stop if the back gives way','Start in a split stance','Hold the closed position briefly'),
  ('upper','de','Kabel-Fliegende zur oberen Brust im Schrittstand','Die Hände auf einer leicht steigenden Linie zusammenführen','Im Schrittstand zwischen den seitlichen Rollen die Griffe auf Brusthöhe mit leicht gebeugten Armen öffnen.','Beide Griffe etwas ansteigend bis vor die obere Brust führen und eine Handbreit Abstand halten.','Gleichmäßig nach außen unten zurückkehren und die Hände vor der Rumpflinie stoppen.','Die Arme bleiben unter Schulterhöhe','Unter direkter Aufsicht mit gleich hohen Rollen beginnen und bei Schulterdruck anhalten','Die Hände tiefer zusammenführen','Die obere Stellung kurz stabilisieren'),
  ('upper','en','Split-stance cable fly toward the upper chest','Bring the hands together on a slightly rising line','Stand staggered between side pulleys opening the handles at chest height with slightly bent arms.','Sweep the grips slightly upward to the upper chest keeping them a hand span apart.','Return evenly out and down stopping just ahead of the torso.','Keep the arms below shoulder height','Use direct supervision with pulleys at equal heights and stop for shoulder pressure','Bring the hands together lower','Steady briefly at the top'),
  ('flat','de','Fliegende in Rückenlage auf der Flachbank am Kabel','Die Brust beim Öffnen auf der Bank kontrolliert belasten','Auf der ausgerichteten Flachbank zwischen tiefen Kabeln liegen und die Griffe mit weichen Ellenbogen über der Brust halten.','Die Arme im weiten Bogen öffnen und oberhalb der Bankebene anhalten.','Die Hände wieder über der Brust annähern und die Griffe gesichert abgeben.','Die Füße bleiben fest aufgestellt','Nur mit direkter Fachsicherung und geübter Griffübergabe üben und bei Schulterziehen abbrechen','Den Öffnungsbogen verkleinern','Das Absenken verlangsamen'),
  ('flat','en','Supine flat bench cable fly','Load the chest under control when opening on a bench','Lie on an aligned flat bench between low cables holding the handles above the chest with soft elbows.','Open the arms in a wide arc stopping above bench level.','Bring the hands close again above the chest and hand off the grips securely.','Keep the feet firmly planted','Require direct expert spotting after a rehearsed handoff and stop for shoulder pulling','Reduce the opening arc','Lower more slowly'),
  ('fall','de','Einarmige Kabel-Fliegende auf der Negativbank','Die Brust gegen einseitigen Zug in leichter Negativlage stabilisieren','Mit gesicherten Füßen auf der Negativbank einen tiefen Kabelgriff über der Brust halten und die freie Hand an die Bank legen.','Den leicht gebeugten Arm nur ein kurzes Stück zur Seite öffnen und beide Schultern angelegt lassen.','Den Griff über die Brust zurückführen und vor dem Seitenwechsel gesichert abgeben.','Das Becken bleibt ruhig auf der Auflage','Nur mit direkter Fachsicherung nach sicherer beidarmiger Ausführung üben und bei Schwindel stoppen','Auf die waagerechte Lage wechseln','Die kurze Öffnung langsamer bremsen'),
  ('fall','en','Single-arm decline bench cable fly','Stabilize the chest against a one-sided pull on a slight decline','Secure the feet on a decline bench holding one low cable grip above the chest and the other hand on the bench.','Open the softly bent arm a short way sideways keeping both shoulders supported.','Return the grip over the chest and hand it off safely before changing sides.','Keep the pelvis still on the pad','Use direct expert spotting after steady two-arm practice and stop for dizziness','Change to a horizontal position','Brake the short opening more slowly'),
  ('slope','de','Kabel-Fliegende auf der festen Schrägbank','Die Brust mit stabiler Schräglage belasten','Mit angelehntem Rücken zwischen den tiefen Kabeln auf der Schrägbank sitzen und beide Griffe über der oberen Brust nehmen.','Die Arme mit leichter Beugung seitlich öffnen und vor der Ebene der Rückenlehne abbremsen.','Die Hände im Bogen wieder oberhalb der Brust annähern.','Die Ellenbogen bleiben leicht unter der Schulterlinie','Unter direkter Aufsicht mit sicherer Griffrückgabe üben und bei Hohlkreuz anhalten','Mit kleinerer Öffnung beginnen','Den Bogen langsamer schließen'),
  ('slope','en','Fixed incline bench cable fly','Load the chest with stable incline support','Sit supported on an incline bench between low pulleys holding both handles above the upper chest.','Open the arms sideways with a slight bend braking ahead of the backrest plane.','Sweep the hands back together above the chest.','Keep the elbows just below the shoulder line','Use direct supervision with a safe handle return and stop if the back arches','Begin with a narrower opening','Close the arc more slowly'),
  ('short','de','Kurze Kabel-Fliegende im freien Sitz auf der Flachbank','Beim Öffnen im Sitz die Mitte stabil halten','Auf der festen Flachbank mit beiden Füßen breit am Boden sitzen und die seitlichen Griffe vor dem Brustbein halten.','Die Arme mit weichen Ellenbogen nur bis knapp über Schulterbreite öffnen.','Die Hände bis auf eine Handbreit vor der Brust zusammenführen und den Rumpf ruhig halten.','Die Sitzposition bleibt aufrecht','Nur unter direkter Aufsicht nach sicherem Sitztest beginnen und bei Wackeln stoppen','Am Gerät mit Rückenstütze üben','Die geöffnete Stellung kurz stabilisieren'),
  ('short','en','Short unsupported seated flat bench cable fly','Stabilize the trunk while opening in sitting','Sit on a fixed flat bench with feet wide on the floor holding the side grips in front of the sternum.','Open the arms with soft elbows to just beyond shoulder width.','Bring the hands to a hand span apart in front of the chest and hold the trunk still.','Stay upright on the seat','Require direct supervision after a steady seated test and stop if wobbling starts','Use a station with back support','Steady briefly with the arms open'),
  ('one','de','Einarmige Kabel-Fliegende mit fester Schräglehne','Einen Arm öffnen und die Brust mittig halten','Auf der Schrägbank sitzen und einen tiefen Kabelgriff vor der Brust halten während die freie Hand die Sitzkante fasst.','Den Arm mit gleichbleibender Beugung etwas zur Seite führen und das Brustbein nach vorne richten.','Im Bogen zur Mitte zurückkommen und den Griff vor dem Wechsel gesichert abgeben.','Die Schulterblätter bleiben an der Lehne','Nur unter direkter Aufsicht nach beidarmiger Kontrolle üben und bei Aufdrehen abbrechen','Einen kleineren Bogen nutzen','Den Arm langsamer zur Seite führen'),
  ('one','en','Single-arm cable fly with a fixed incline backrest','Open one arm with the chest centered','Sit on an incline bench holding a low cable grip in front of the chest while the free hand holds the seat edge.','Move the arm a little sideways with a constant bend keeping the breastbone forward.','Sweep back to center and hand off the grip securely before switching sides.','Maintain shoulder blade contact with the backrest','Use direct supervision after two-arm control and stop for torso rotation','Use a smaller arc','Move the arm outward more slowly'),
  ('rope','de','Seilüberzug in Rückenlage am Kabel auf der Flachbank','Die Arme gegen den Seilzug zur Brust führen','Auf der Flachbank mit dem Kopf zur Rolle liegen und beide Seilenden mit weichen Armen über der Brust übernehmen.','Die Hände nur bis oberhalb der Stirn führen und den Rücken aufliegen lassen.','Das Seil im kurzen Bogen wieder über die Brust ziehen und gesichert abgeben.','Das Seil verläuft frei oberhalb des Kopfes','Nur mit direkter Fachsicherung bei sicherer Übergabe und freier Seilbahn üben und bei Schulterdruck stoppen','Den oberen Winkel reduzieren','Den Zugweg langsamer umkehren'),
  ('rope','en','Supine flat bench rope cable pullover','Bring the arms toward the chest against cable tension','Lie on a flat bench with head toward the pulley receiving both rope ends above the chest with elbows soft.','Move the hands only to above the forehead maintaining back contact.','Pull the rope back above the chest in a short arc and hand it off securely.','Keep the cable clear above the head','Require direct expert spotting with a safe handoff and clear rope path and stop for shoulder pressure','Reduce the overhead angle','Reverse the arc more slowly'),
  ('alternate','de','Schulterdrücken im Wechsel am tiefen Doppelkabel','Die Arme abwechselnd bei stabilem Rumpf nach oben drücken','Im Schrittstand zwischen zwei tiefen Rollen je einen Griff vor der Schulter mit gebeugten Armen halten.','Einen Arm nach oben und leicht nach vorne drücken und die andere Hand an der Schulter lassen.','Den Griff langsam zurückführen und erst bei ruhigem Stand den Arm wechseln.','Beide Beckenseiten bleiben auf gleicher Höhe','Nur unter direkter Aufsicht mit freier Überkopfbewegung beginnen und bei Rücklage abbrechen','Beide Griffe mit weniger Last bewegen','Das Absenken einer Seite verlangsamen'),
  ('alternate','en','Alternating shoulder press at twin low pulleys','Press alternate arms upward with a stable trunk','Take a staggered stance between two low pulleys with one handle in front of each shoulder and elbows bent.','Press one arm up and slightly forward keeping the other hand at the shoulder.','Return the grip slowly and switch arms only from a steady stance.','Keep both hips level','Require direct supervision with free overhead motion and stop for backward lean','Use less resistance on both handles','Slow the lowering on one side'),
  ('front','de','Beidarmiges Frontheben mit Stange am Kabel','Die vorderen Schultern beim Anheben der Stange einsetzen','Mit Blick zur tiefen Rolle die kurze gerade Stange schulterbreit von oben vor den Oberschenkeln fassen.','Die Arme bei weichen Ellenbogen nach vorne bis knapp unter Schulterhöhe heben.','Die Stange gebremst vor die Oberschenkel zurückbringen.','Die Knie bleiben weich und der Rumpf ruhig','Unter direkter Aufsicht mit freier Stangenbahn üben und bei Schwungholen stoppen','Weniger hoch anheben','Den unteren Weg langsamer ausführen'),
  ('front','en','Two-arm front raise with a cable bar','Engage the front shoulders while lifting a bar','Face the low pulley holding a short straight bar overhand at shoulder width in front of the thighs.','Raise the arms forward with soft elbows to just below shoulder height.','Brake the bar back to the front of the thighs.','Keep knees soft and trunk still','Use direct supervision with a clear bar path and stop if swinging begins','Raise to a lower height','Slow the bottom portion'),
  ('side','de','Einarmiges Seitheben am tiefen Kabel','Die seitliche Schulter ohne Schwung anheben','Seitlich zur tiefen Rolle stehen und mit der weiter entfernten Hand den Einzelgriff vor dem Körper nehmen.','Den Arm mit leichter Beugung seitlich bis unter Schulterhöhe führen.','Die Hand kontrolliert vor die Hüfte senken und vor dem Seitenwechsel den Griff sichern.','Der Nacken bleibt lang','Unter direkter Aufsicht bei freiem Kabelweg vor den Beinen üben und bei Schulterklemmen abbrechen','Den Arm weniger weit öffnen','Den Rückweg stärker bremsen'),
  ('side','en','Single-arm low cable lateral raise','Lift the side of the shoulder without momentum','Stand sideways to the low pulley and take the grip in front with the hand farther from the pulley.','Raise the softly bent arm to the side below shoulder height.','Lower the hand in front of the hip and secure the handle before changing sides.','Keep the neck long','Use direct supervision with clear cable travel in front of the legs and stop if the shoulder pinches','Open the arm less','Brake the descent more slowly'),
  ('bent','de','Einarmiges Öffnen in Vorlage am tiefen Kabel','Die hintere Schulter bei festem Rumpf belasten','Vor der tiefen Rolle mit gebeugten Knien aus der Hüfte vorneigen und den Einzelgriff mit einer Hand übernehmen.','Den leicht gebeugten Arm seitlich bis unter die Rückenlinie öffnen und die freie Hand am Oberschenkel abstützen.','Den Griff langsam unter die Schulter zurückführen und vor dem Wechsel ablegen.','Der Brustkorb bleibt zum Boden geneigt','Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Mitdrehen stoppen','Den seitlichen Bogen verkürzen','Die Armrückkehr verlangsamen'),
  ('bent','en','Single-arm bent-over low cable fly','Work the rear shoulder with a stable trunk','Hinge at the hips on bent knees in front of the low pulley taking one handle in one hand.','Open the softly bent arm sideways below back level supporting the free hand on the thigh.','Guide the grip slowly below the shoulder and park it before switching sides.','Keep the chest angled toward the floor','Require direct supervision after a steady hinge and stop if turning with the arm','Reduce the sideways arc','Slow the return of the arm'),
  ('rear','de','Rückwärtiges Armöffnen im vorgebeugten Sitz am Doppelkabel','Den hinteren Schulterbereich im Sitz ansteuern','Auf der gesicherten Flachbank vor den tiefen Rollen aus den Hüften vorbeugen und die Griffe unter den Schultern halten.','Die Arme mit leichter Beugung seitlich bis knapp unter Schulterhöhe anheben.','Beide Hände langsam unter die Schultern zurückführen und die Füße aufgestellt lassen.','Der Rücken bleibt in der Vorlage lang','Nur unter direkter Aufsicht bei freiem Zug neben den Beinen üben und bei Rundung stoppen','Die Arme weniger hoch anheben','Die Außenstellung kurz halten'),
  ('rear','en','Seated bent-over twin-cable reverse fly','Engage the rear shoulders while seated','Sit on a secured flat bench facing low pulleys and hinge from the hips holding the grips beneath the shoulders.','Raise both softly bent arms out to the sides just below shoulder height.','Bring both hands slowly under the shoulders keeping the feet planted.','Keep the back long in the hinge','Require direct supervision with cable clearance beside the legs and stop for rounding','Lift the arms less high','Pause with arms open'),
  ('hinge','de','Vorgebeugtes Armöffnen am gekreuzten Doppelkabel','Beide hinteren Schultern in stabiler Vorlage einsetzen','Zwischen den tiefen Rollen mit kontrolliert übergebenen gegenüberliegenden Griffen aus der Hüfte vorbeugen.','Die Hände bei leicht gebeugten Ellenbogen seitlich auseinanderführen und den Rücken ruhig halten.','Beide Griffe gebremst unter die Brust zurückführen und gesichert abgeben.','Die Seile kreuzen sich mit Abstand ohne Reibung','Nur unter direkter Aufsicht mit getrennten Seilbahnen üben und bei Kabelkontakt sofort stoppen','Ungekreuzt mit paralleler Führung beginnen','Das Schließen langsamer führen'),
  ('hinge','en','Bent-over crossed twin-cable reverse fly','Use both rear shoulders in a stable hinge','Stand between low pulleys and hinge at the hips after receiving the opposite grips under control.','Separate the hands sideways with elbows soft keeping the back steady.','Guide both grips back beneath the chest and hand them off securely.','Route crossing cables with clearance to avoid friction','Require direct supervision with separate cable paths and stop immediately for cable contact','Start with parallel uncrossed handles','Slow the closing phase'),
  ('open','de','Rückwärtiges Armöffnen im aufrechten Stand am Doppelkabel','Die Arme auf Schulterhöhe nach außen führen','Mit Blick zu den schulterhohen Rollen aufrecht stehen und die gegenüberliegenden Griffe vor der Brust halten.','Beide Hände seitlich öffnen und vor der Schulterlinie abbremsen.','Die Hände vor dem Brustbein annähern und die Griffe gesichert zurückgeben.','Die Arme bleiben leicht gebeugt','Nur unter direkter Aufsicht mit versetzten reibungsfreien Seilbahnen üben und bei Kontakt abbrechen','Den Öffnungsweg reduzieren','Mit offenen Armen kurz stabilisieren'),
  ('open','en','Standing upright twin-cable reverse fly','Open the arms outward at shoulder level','Stand tall facing shoulder-height pulleys holding the opposite handles in front of the chest.','Open both hands sideways braking just ahead of the shoulder line.','Bring the hands close in front of the breastbone and hand the grips back securely.','Keep a slight elbow bend','Use direct supervision with offset friction-free cable paths and stop for contact','Reduce the opening range','Steady briefly with the arms open'),
  ('prone','de','Rückwärtige Kabel-Fliegende in Bauchlage auf der Flachbank','Die hinteren Schultern bei aufliegendem Rumpf belasten','Bäuchlings auf einer gesicherten Flachbank zwischen tiefen Rollen liegen und beide Griffe unter den Schultern übernehmen.','Mit ruhigem Brustkontakt beide Arme leicht gebeugt seitlich bis knapp unter Bankhöhe führen.','Die Griffe langsam zum Boden senken und gesichert abgeben.','Der Kopf bleibt in Verlängerung des Rückens','Nur mit direkter Fachsicherung und freier Bodenhöhe üben und bei Bankkontakt der Kabel stoppen','Einen kleineren Bogen nutzen','Das Absenken gleichmäßiger bremsen'),
  ('prone','en','Prone flat bench reverse cable fly','Load the rear shoulders with the torso supported','Lie face down on a secured flat bench between low pulleys receiving both handles beneath the shoulders.','Maintain chest contact and raise both softly bent arms sideways just below bench level.','Lower the grips slowly toward the floor and hand them back securely.','Keep the head in line with the back','Require direct expert spotting with clear floor space and stop for cables touching the bench','Use a smaller arc','Brake the descent more evenly'),
  ('in','de','Schulterinnenrotation im Sitz am Kabel','Den Unterarm bei festem Ellenbogen nach innen drehen','Seitlich auf der gesicherten Flachbank sitzen und den Griff der ellenbogenhohen Rolle mit der näheren Hand bei rechtwinkligem Ellenbogen halten.','Den Unterarm zur Bauchmitte drehen und den Oberarm seitlich am Rumpf lassen.','Die Hand langsam bis vor den Ellenbogen zurückbringen und vor dem Wechsel entlasten.','Das Handgelenk bleibt gerade','Nur unter direkter Aufsicht mit sehr leichtem Zug und freier Drehung üben und bei Schmerz sofort stoppen','Den Drehbogen verkürzen','Die Mitte kurz stabilisieren'),
  ('in','en','Seated cable shoulder internal rotation','Turn the forearm inward with a steady elbow','Sit sideways on a secured flat bench taking the elbow-height grip in the nearer hand with elbow bent at a right angle.','Turn the forearm toward the abdomen keeping the upper arm beside the trunk.','Return the hand slowly to just ahead of the elbow and unload before switching sides.','Keep the wrist straight','Require direct supervision with very light tension and free rotation and stop immediately for pain','Shorten the rotation','Steady briefly at center'),
  ('out','de','Schulteraußenrotation im Stand am Kabel','Den Unterarm kontrolliert nach außen drehen','Seitlich zur ellenbogenhohen Rolle stehen und den Griff mit der entfernteren Hand vor dem Bauch bei gebeugtem Ellenbogen halten.','Die Hand in kleinem Bogen nach außen führen und den Ellenbogen bei etwa neunzig Grad am Rumpf halten.','Die Hand langsam vor den Bauch bringen und vor dem Wechsel das Kabel entlasten.','Das Brustbein zeigt weiter nach vorne','Nur unter direkter Aufsicht mit sehr leichtem Widerstand üben und bei Ausweichen oder Schmerz stoppen','Nur bis zur neutralen Stellung drehen','Den Rückweg verlangsamen'),
  ('out','en','Standing cable shoulder external rotation','Rotate the forearm outward under control','Stand sideways to the elbow-high pulley holding the grip in front of the abdomen with the farther hand and elbow bent.','Move the hand outward in a small arc keeping the elbow at about ninety degrees against the side.','Return slowly to the abdomen and unload the cable before switching sides.','Keep the breastbone facing forward','Use direct supervision with very light resistance and stop for compensation or pain','Rotate only to neutral','Slow the inward return'),
  ('shrug','de','Schulterheben im Stand am tiefen Doppelkabel','Die oberen Trapezmuskeln mit langen Armen belasten','Zwischen den tiefen Rollen aufrecht stehen und die Griffe seitlich neben den Oberschenkeln halten.','Beide Schultern gerade ein Stück anheben und dabei die Arme lang lassen.','Die Schultern langsam absenken und die Gewichte ruhig zurückführen.','Der Kopf bleibt mittig ohne Schulterkreisen','Unter direkter Aufsicht nur bei sicherem Griff üben und bei Nackendruck stoppen','Die Schultern weniger hoch ziehen','Die obere Position kurz halten'),
  ('shrug','en','Standing low twin-cable shrug','Load the upper trapezius with long arms','Stand tall between low pulleys holding the grips beside the thighs.','Raise both shoulders straight up a short distance keeping the arms long.','Lower the shoulders slowly bringing the weights back quietly.','Keep the head centered without shoulder rolls','Use direct supervision with a firm grip and stop for neck pressure','Lift the shoulders less','Pause briefly at the top'),
  ('drive','de','Einarmiges Vorwärtsstrecken gegen den hinteren Kabelzug','Den Trizeps bei ruhigem Oberarm einsetzen','Im Schrittstand mit dem Rücken zur Rolle einen Einzelgriff bei gebeugtem Ellenbogen neben der Brust übernehmen.','Den Unterarm bei ruhigem Oberarm nach vorne strecken und das Handgelenk gerade lassen.','Den Griff langsam wieder zur Brust bringen und vor dem Seitenwechsel gesichert abgeben.','Die freie Hand bleibt an der Hüfte','Nur unter direkter Aufsicht mit Kabel außerhalb der Schulter üben und bei Ellenbogendruck stoppen','Nur den mittleren Teil der Streckung nutzen','Die Rückbewegung verlangsamen'),
  ('drive','en','Single-arm forward elbow extension against a rear cable','Use the triceps with the upper arm steady','Stand staggered facing away from the pulley taking a single grip beside the chest with elbow bent.','Extend the forearm forward with a steady upper arm and straight wrist.','Return the grip slowly toward the chest and hand it off securely before switching sides.','Rest the free hand on the hip','Require direct supervision with the cable outside the shoulder and stop for elbow pressure','Use the middle part of extension','Slow the return')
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
SELECT p.id,q.id,IF(q.seed_key='cable-handle' AND p.laterality IN ('bilateral','alternating'),2,1)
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
  ('named/aspen/press-v1.png','9c0d27946e0461beb70ea32f22b5b86586346bc9de5efff9a6ef27e946c03b4e',2061,763,'cable bench press','0151','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c6abdbc9-0c8e-4c2c-a328-68380f01cf5f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdruck im Schrittstand am Doppelkabel
Summary: Beide Arme bei stabilem Stand nach vorne drücken
Purpose: Beide Arme bei stabilem Stand nach vorne drücken
Setup: Mit dem Rücken zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und beide Griffe neben der Brust halten.
Starting position: Mit dem Rücken zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und beide Griffe neben der Brust halten.
Ordered execution: 1. Mit dem Rücken zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und beide Griffe neben der Brust halten.
2. Die Hände gerade nach vorne drücken bis beide Arme fast gestreckt sind.
3. Beide Ellenbogen kontrolliert zurückführen und neben dem Rumpf anhalten.
Finish and reset: Beide Ellenbogen kontrolliert zurückführen und neben dem Rumpf anhalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Unter direkter Aufsicht mit sicherer Griffübergabe beginnen und bei Gleichgewichtsverlust abbrechen
Quality criteria: Die Rippen bleiben über dem Becken. Unter direkter Aufsicht mit sicherer Griffübergabe beginnen und bei Gleichgewichtsverlust abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den Druckweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicherer Griffübergabe beginnen und bei Gleichgewichtsverlust abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicherer Griffübergabe beginnen und bei Gleichgewichtsverlust abbrechen.
Fallback: Den Druckweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split-stance twin-cable chest press
Summary: Press both arms forward while standing steady
Purpose: Press both arms forward while standing steady
Setup: Stand in a short split stance facing away from two chest-height pulleys holding the grips beside the chest.
Starting position: Stand in a short split stance facing away from two chest-height pulleys holding the grips beside the chest.
Ordered execution: 1. Stand in a short split stance facing away from two chest-height pulleys holding the grips beside the chest.
2. Press the hands straight forward until both arms are nearly extended.
3. Guide both elbows back under control stopping beside the trunk.
Finish and reset: Guide both elbows back under control stopping beside the trunk.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs above the pelvis; Start under direct supervision with a safe handoff and stop for loss of balance
Quality criteria: Keep the ribs above the pelvis. Start under direct supervision with a safe handoff and stop for loss of balance.
Common mistakes and corrections: Control is lost. → Keep the ribs above the pelvis. Shorten the press.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Start under direct supervision with a safe handoff and stop for loss of balance.
Prerequisites: Understand the stop signal. Start under direct supervision with a safe handoff and stop for loss of balance.
Fallback: Shorten the press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing short staggered stance, handles on two rear chest-height cables. Bent elbows, press straight forward, return.'),
  ('named/aspen/down-v1.png','4515d3a31cbcde021c618adc28d1e06b1097e3107ddf9f67e010d7c5fb06a7b2',2149,732,'cable decline one arm press','1260','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2464e038-b5a0-4a81-b998-933aecda83ae

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiger Kabeldruck im Stand schräg abwärts
Summary: Den Brustmuskel beim einseitigen Druck nach unten einsetzen
Purpose: Den Brustmuskel beim einseitigen Druck nach unten einsetzen
Setup: Im Schrittstand mit dem Rücken zur erhöhten Rolle den Einzelgriff neben der Brust übernehmen.
Starting position: Im Schrittstand mit dem Rücken zur erhöhten Rolle den Einzelgriff neben der Brust übernehmen.
Ordered execution: 1. Im Schrittstand mit dem Rücken zur erhöhten Rolle den Einzelgriff neben der Brust übernehmen.
2. Den Griff schräg nach vorne unten drücken und die freie Hand an der Hüfte lassen.
3. Die Hand gebremst zur Brust zurückbringen und den Griff vor dem Wechsel sichern.
Finish and reset: Die Hand gebremst zur Brust zurückbringen und den Griff vor dem Wechsel sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten zeigen nach vorne; Nur unter direkter Aufsicht nach stabilem beidarmigem Druck üben und bei Verdrehen anhalten
Quality criteria: Beide Beckenseiten zeigen nach vorne. Nur unter direkter Aufsicht nach stabilem beidarmigem Druck üben und bei Verdrehen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten zeigen nach vorne. Die Rolle etwas tiefer einstellen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem beidarmigem Druck üben und bei Verdrehen anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem beidarmigem Druck üben und bei Verdrehen anhalten.
Fallback: Die Rolle etwas tiefer einstellen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm downward cable press
Summary: Engage the chest on a one-sided downward press
Purpose: Engage the chest on a one-sided downward press
Setup: Take a staggered stance facing away from a raised pulley receiving the single grip beside the chest.
Starting position: Take a staggered stance facing away from a raised pulley receiving the single grip beside the chest.
Ordered execution: 1. Take a staggered stance facing away from a raised pulley receiving the single grip beside the chest.
2. Press diagonally forward and down keeping the free hand on the hip.
3. Return the hand slowly to the chest and secure the grip before switching sides.
Finish and reset: Return the hand slowly to the chest and secure the grip before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hips facing forward; Require direct supervision after steady two-arm pressing and stop for twisting
Quality criteria: Keep both hips facing forward. Require direct supervision after steady two-arm pressing and stop for twisting.
Common mistakes and corrections: Control is lost. → Keep both hips facing forward. Have the pulley set a little lower.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady two-arm pressing and stop for twisting.
Prerequisites: Understand the stop signal. Require direct supervision after steady two-arm pressing and stop for twisting.
Fallback: Have the pulley set a little lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter front view, high cable behind right side. Right hand presses from chest diagonally down then comes back. Left hand resting on hip in all views.'),
  ('named/aspen/decline-v2.png','68933bacffa98059af19a6590aa59ee183b06c2f3b814824a6621a2522fffe10',2172,724,'cable decline press','1261','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e5be298-b711-4dcc-9c2b-cd7e7852d738

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Kabeldrücken auf der Negativbank
Summary: Die Brust in leichter Negativlage kräftigen
Purpose: Die Brust in leichter Negativlage kräftigen
Setup: Auf der gesicherten Negativbank mit fixierten Füßen beide Griffe der seitlichen tiefen Kabel neben der Brust übernehmen.
Starting position: Auf der gesicherten Negativbank mit fixierten Füßen beide Griffe der seitlichen tiefen Kabel neben der Brust übernehmen.
Ordered execution: 1. Auf der gesicherten Negativbank mit fixierten Füßen beide Griffe der seitlichen tiefen Kabel neben der Brust übernehmen.
2. Die Hände über der unteren Brust nach oben drücken und die Ellenbogen weich lassen.
3. Die Griffe seitlich bis zum bequemen Brustwinkel absenken und gesichert abgeben.
Finish and reset: Die Griffe seitlich bis zum bequemen Brustwinkel absenken und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf liegt vollständig auf der Bank; Nur mit direkter Fachsicherung nach geübter Griffübergabe üben und bei Schwindel stoppen
Quality criteria: Der Kopf liegt vollständig auf der Bank. Nur mit direkter Fachsicherung nach geübter Griffübergabe üben und bei Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf liegt vollständig auf der Bank. Die Neigung reduzieren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach geübter Griffübergabe üben und bei Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach geübter Griffübergabe üben und bei Schwindel stoppen.
Fallback: Die Neigung reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm decline bench cable press
Summary: Strengthen the chest on a slight decline
Purpose: Strengthen the chest on a slight decline
Setup: Lie on a secured decline bench with feet fixed and receive both low side cable grips beside the chest.
Starting position: Lie on a secured decline bench with feet fixed and receive both low side cable grips beside the chest.
Ordered execution: 1. Lie on a secured decline bench with feet fixed and receive both low side cable grips beside the chest.
2. Press the hands upward above the lower chest leaving the elbows soft.
3. Lower the handles beside the chest to a comfortable angle and hand them back securely.
Finish and reset: Lower the handles beside the chest to a comfortable angle and hand them back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Support the entire head on the bench; Require direct expert spotting after a rehearsed handoff and stop for dizziness
Quality criteria: Support the entire head on the bench. Require direct expert spotting after a rehearsed handoff and stop for dizziness.
Common mistakes and corrections: Control is lost. → Support the entire head on the bench. Reduce the decline.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after a rehearsed handoff and stop for dizziness.
Prerequisites: Understand the stop signal. Require direct expert spotting after a rehearsed handoff and stop for dizziness.
Fallback: Reduce the decline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on decline bench with head end slightly lower and feet secured. Low cables either side. Handles by chest, press upward then lower. Important: DECLINE means head LOWER than the hips. Side view. Head on thin flat pad low on left almost at floor, torso slopes UP to knees and feet high at right with raised foot restraint. Both low pulley cables lead from the floor. No upright backrest.'),
  ('named/aspen/incline-v1.png','07869cc05542ff6caf6fa24665dc9f02a4f0f6774583f7396d2c013a35172ef9',2172,724,'cable incline bench press','0169','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 02c5ebb5-229f-4117-9198-76b384c58e08

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiger Kabeldruck auf der Schrägbank
Summary: Die obere Brust über eine ansteigende Druckbahn belasten
Purpose: Die obere Brust über eine ansteigende Druckbahn belasten
Setup: Die Schrägbank zwischen den tiefen Rollen sichern und mit angelehntem Rücken die Griffe neben der oberen Brust fassen.
Starting position: Die Schrägbank zwischen den tiefen Rollen sichern und mit angelehntem Rücken die Griffe neben der oberen Brust fassen.
Ordered execution: 1. Die Schrägbank zwischen den tiefen Rollen sichern und mit angelehntem Rücken die Griffe neben der oberen Brust fassen.
2. Die Hände schräg nach vorne oben führen bis die Arme fast gestreckt sind.
3. Beide Griffe langsam absenken und vor starkem Schulterzug stoppen.
Finish and reset: Beide Griffe langsam absenken und vor starkem Schulterzug stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße drücken gleichmäßig in den Boden; Nur unter direkter Aufsicht mit freier Kabelführung üben und bei abhebendem Rücken anhalten
Quality criteria: Die Füße drücken gleichmäßig in den Boden. Nur unter direkter Aufsicht mit freier Kabelführung üben und bei abhebendem Rücken anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße drücken gleichmäßig in den Boden. Mit geringerer Steigung beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Kabelführung üben und bei abhebendem Rücken anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Kabelführung üben und bei abhebendem Rücken anhalten.
Fallback: Mit geringerer Steigung beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm incline bench cable press
Summary: Work the upper chest on an upward press path
Purpose: Work the upper chest on an upward press path
Setup: Secure the incline bench between the low pulleys and support the back holding the grips beside the upper chest.
Starting position: Secure the incline bench between the low pulleys and support the back holding the grips beside the upper chest.
Ordered execution: 1. Secure the incline bench between the low pulleys and support the back holding the grips beside the upper chest.
2. Press forward and upward until the arms are nearly straight.
3. Lower both handles slowly stopping before strong shoulder tension.
Finish and reset: Lower both handles slowly stopping before strong shoulder tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press evenly through both feet; Use direct supervision with a clear cable path and stop if the back lifts away
Quality criteria: Press evenly through both feet. Use direct supervision with a clear cable path and stop if the back lifts away.
Common mistakes and corrections: Control is lost. → Press evenly through both feet. Start at a lower incline.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a clear cable path and stop if the back lifts away.
Prerequisites: Understand the stop signal. Use direct supervision with a clear cable path and stop if the back lifts away.
Fallback: Start at a lower incline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On incline bench with head high between low cable towers, two grips rise from upper chest to nearly straight arms and lower.'),
  ('named/aspen/single-v1.png','31737ad9b717fb1b9f6941fdb468e0623378792d019b63fd9788d211fdcb27a9',2172,724,'cable one arm incline press','1265','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9529868c-1b77-40bd-a605-7c7316c56801

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Kabeldrücken an der Schrägbank
Summary: Einseitig drücken und den Brustkorb mittig halten
Purpose: Einseitig drücken und den Brustkorb mittig halten
Setup: Auf der festen Schrägbank mit beiden Füßen am Boden einen tiefen Kabelgriff neben die Schulter bringen.
Starting position: Auf der festen Schrägbank mit beiden Füßen am Boden einen tiefen Kabelgriff neben die Schulter bringen.
Ordered execution: 1. Auf der festen Schrägbank mit beiden Füßen am Boden einen tiefen Kabelgriff neben die Schulter bringen.
2. Einen Arm vorwärts aufwärts strecken und mit der freien Hand die Sitzkante sichern.
3. Den Griff zur Schulter zurückführen und vor dem Seitenwechsel kontrolliert abgeben.
Finish and reset: Den Griff zur Schulter zurückführen und vor dem Seitenwechsel kontrolliert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schulterblätter behalten Bankkontakt; Nur unter direkter Aufsicht nach sicherem beidarmigem Schrägdrücken beginnen und bei Rumpfdrehung abbrechen
Quality criteria: Beide Schulterblätter behalten Bankkontakt. Nur unter direkter Aufsicht nach sicherem beidarmigem Schrägdrücken beginnen und bei Rumpfdrehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schulterblätter behalten Bankkontakt. Den Weg zur Schulter verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem beidarmigem Schrägdrücken beginnen und bei Rumpfdrehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem beidarmigem Schrägdrücken beginnen und bei Rumpfdrehung abbrechen.
Fallback: Den Weg zur Schulter verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm incline bench cable press
Summary: Press on one side keeping the chest centered
Purpose: Press on one side keeping the chest centered
Setup: Sit on a secured incline bench with feet planted and bring one low cable handle beside the shoulder.
Starting position: Sit on a secured incline bench with feet planted and bring one low cable handle beside the shoulder.
Ordered execution: 1. Sit on a secured incline bench with feet planted and bring one low cable handle beside the shoulder.
2. Press one arm forward and upward holding the seat edge with the free hand.
3. Return to shoulder level and hand off the grip securely before switching sides.
Finish and reset: Return to shoulder level and hand off the grip securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain bench contact with both shoulder blades; Require direct supervision after steady two-arm incline pressing and stop for torso rotation
Quality criteria: Maintain bench contact with both shoulder blades. Require direct supervision after steady two-arm incline pressing and stop for torso rotation.
Common mistakes and corrections: Control is lost. → Maintain bench contact with both shoulder blades. Shorten the return to the shoulder.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady two-arm incline pressing and stop for torso rotation.
Prerequisites: Understand the stop signal. Require direct supervision after steady two-arm incline pressing and stop for torso rotation.
Fallback: Shorten the return to the shoulder
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On incline bench, right hand holding low cable grip at shoulder presses up then back, left hand stays on seat edge.'),
  ('named/aspen/partial-v2.png','e3fbd6c3ce8cfb3d64be6589eb0a7b912a2d42d2bba69f98a481c1e2d002c1be',2172,724,'cable one arm incline press on exercise ball','1266','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2e56eab5-d361-4116-8382-1d5ba868a4a5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer einarmiger Kabeldruck mit fester Schräglehne
Summary: Den letzten Teil der Druckbewegung stabilisieren
Purpose: Den letzten Teil der Druckbewegung stabilisieren
Setup: Auf dem festen Sitz der Schrägbank einen tiefen Kabelgriff vor der Brust mit fast gestrecktem Arm sichern.
Starting position: Auf dem festen Sitz der Schrägbank einen tiefen Kabelgriff vor der Brust mit fast gestrecktem Arm sichern.
Ordered execution: 1. Auf dem festen Sitz der Schrägbank einen tiefen Kabelgriff vor der Brust mit fast gestrecktem Arm sichern.
2. Den Ellenbogen nur wenig beugen und den Griff eine Handbreit zur Brust führen.
3. Mit ruhigem Rücken wieder in die hohe Stellung drücken und vor dem Wechsel entlasten.
Finish and reset: Mit ruhigem Rücken wieder in die hohe Stellung drücken und vor dem Wechsel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand liegt auf dem Oberschenkel; Nur unter direkter Aufsicht mit festem Sitz und sicherer Übernahme beginnen und bei Beckenkippen stoppen
Quality criteria: Die freie Hand liegt auf dem Oberschenkel. Nur unter direkter Aufsicht mit festem Sitz und sicherer Übernahme beginnen und bei Beckenkippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand liegt auf dem Oberschenkel. Mit beiden Händen an getrennten Griffen üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit festem Sitz und sicherer Übernahme beginnen und bei Beckenkippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit festem Sitz und sicherer Übernahme beginnen und bei Beckenkippen stoppen.
Fallback: Mit beiden Händen an getrennten Griffen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short single-arm cable press with fixed incline support
Summary: Stabilize the final portion of the press
Purpose: Stabilize the final portion of the press
Setup: Sit on the fixed incline bench seat holding one low cable grip in front of the chest with the arm nearly extended.
Starting position: Sit on the fixed incline bench seat holding one low cable grip in front of the chest with the arm nearly extended.
Ordered execution: 1. Sit on the fixed incline bench seat holding one low cable grip in front of the chest with the arm nearly extended.
2. Bend the elbow just a little bringing the grip a hand span toward the chest.
3. Press back to the high position with a steady back and unload before switching sides.
Finish and reset: Press back to the high position with a steady back and unload before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the thigh; Require direct supervision with fixed seating and safe pickup and stop for pelvic tilt
Quality criteria: Rest the free hand on the thigh. Require direct supervision with fixed seating and safe pickup and stop for pelvic tilt.
Common mistakes and corrections: Control is lost. → Rest the free hand on the thigh. Practice with both hands on separate grips.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with fixed seating and safe pickup and stop for pelvic tilt.
Prerequisites: Understand the stop signal. Require direct supervision with fixed seating and safe pickup and stop for pelvic tilt.
Fallback: Practice with both hands on separate grips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Fixed incline bench. Left hand resting on thigh in every frame. Right hand with cable handle high, slight elbow bend lowering only a little then press back high. Clearly a tiny top partial press. Fixed left hand on thigh throughout. Right arm straight and high, then elbow bends ONLY ten degrees lowering grip by ten centimeters, then straighten. No arrow graphics.'),
  ('named/aspen/upright-v1.png','651b5a6a1cc9338d93d8896d0875190e71d7199057df466404377d15f298d125',2172,724,'cable press on exercise ball','1268','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b2d011e3-cde0-4d1e-bc45-52ada11f8284

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Freier Sitz auf der Flachbank beim Kabeldrücken
Summary: Den Rumpf beim beidarmigen Druck im Sitz stabilisieren
Purpose: Den Rumpf beim beidarmigen Druck im Sitz stabilisieren
Setup: Auf einer gesicherten Flachbank aufrecht sitzen und die zwei hinteren Kabel auf Brusthöhe mit fest aufgestellten Füßen übernehmen.
Starting position: Auf einer gesicherten Flachbank aufrecht sitzen und die zwei hinteren Kabel auf Brusthöhe mit fest aufgestellten Füßen übernehmen.
Ordered execution: 1. Auf einer gesicherten Flachbank aufrecht sitzen und die zwei hinteren Kabel auf Brusthöhe mit fest aufgestellten Füßen übernehmen.
2. Die Griffe gleichzeitig nach vorne drücken und das Becken mittig halten.
3. Die Hände gebremst zu den Rippen führen und die Arme vor dem Aufstehen entlasten.
Finish and reset: Die Hände gebremst zu den Rippen führen und die Arme vor dem Aufstehen entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberkörper bleibt senkrecht; Nur unter direkter Aufsicht nach sicherem Druck mit Rückenstütze üben und bei Rücklage abbrechen
Quality criteria: Der Oberkörper bleibt senkrecht. Nur unter direkter Aufsicht nach sicherem Druck mit Rückenstütze üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberkörper bleibt senkrecht. Eine feste Rückenstütze nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Druck mit Rückenstütze üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Druck mit Rückenstütze üben und bei Rücklage abbrechen.
Fallback: Eine feste Rückenstütze nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unsupported seated cable press on a flat bench
Summary: Stabilize the torso while pressing with both arms seated
Purpose: Stabilize the torso while pressing with both arms seated
Setup: Sit upright on a secured flat bench with feet planted receiving both rear cables at chest height.
Starting position: Sit upright on a secured flat bench with feet planted receiving both rear cables at chest height.
Ordered execution: 1. Sit upright on a secured flat bench with feet planted receiving both rear cables at chest height.
2. Press both grips forward together keeping the pelvis centered.
3. Bring the hands slowly toward the ribs and unload the arms before standing up.
Finish and reset: Bring the hands slowly toward the ribs and unload the arms before standing up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk vertical; Use direct supervision after steady pressing with back support and stop for backward lean
Quality criteria: Keep the trunk vertical. Use direct supervision after steady pressing with back support and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep the trunk vertical. Use a solid backrest.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after steady pressing with back support and stop for backward lean.
Prerequisites: Understand the stop signal. Use direct supervision after steady pressing with back support and stop for backward lean.
Fallback: Use a solid backrest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit upright on flat bench without backrest. Two cables from behind at chest level. Press forward then return.'),
  ('named/aspen/seat-v1.png','20e3d1c6b221b1376b7094ffbdd55d8632e9a540cba988b33fa6f8ad6238c960',2172,724,'cable seated chest press','2144','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2053c7de-128b-4630-a52b-9739c1d23548

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Kabelbrustdruck im Sitz mit steiler Rückenstütze
Summary: Mit angelehntem Rücken waagerecht drücken
Purpose: Mit angelehntem Rücken waagerecht drücken
Setup: Die Schrägbank mit nahezu senkrechter Lehne zwischen den brusthohen Kabeln sichern und beide Griffe mit gebeugten Armen nehmen.
Starting position: Die Schrägbank mit nahezu senkrechter Lehne zwischen den brusthohen Kabeln sichern und beide Griffe mit gebeugten Armen nehmen.
Ordered execution: 1. Die Schrägbank mit nahezu senkrechter Lehne zwischen den brusthohen Kabeln sichern und beide Griffe mit gebeugten Armen nehmen.
2. Die Hände gerade bis vor die Brust drücken und die Schulterblätter an der Lehne lassen.
3. Die Arme langsam öffnen bis die Ellenbogen neben dem Körper liegen.
Finish and reset: Die Arme langsam öffnen bis die Ellenbogen neben dem Körper liegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben in Zugrichtung; Nur unter direkter Aufsicht mit freiem Kabelweg neben der Lehne üben und bei Schulterdruck stoppen
Quality criteria: Die Unterarme bleiben in Zugrichtung. Nur unter direkter Aufsicht mit freiem Kabelweg neben der Lehne üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben in Zugrichtung. Die Griffe weniger weit zurückführen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freiem Kabelweg neben der Lehne üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freiem Kabelweg neben der Lehne üben und bei Schulterdruck stoppen.
Fallback: Die Griffe weniger weit zurückführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated cable chest press with steep backrest
Summary: Press horizontally with back support
Purpose: Press horizontally with back support
Setup: Secure an incline bench with nearly vertical backrest between chest-height cables and take both grips with arms bent.
Starting position: Secure an incline bench with nearly vertical backrest between chest-height cables and take both grips with arms bent.
Ordered execution: 1. Secure an incline bench with nearly vertical backrest between chest-height cables and take both grips with arms bent.
2. Press straight ahead in front of the chest keeping shoulder blade contact with the backrest.
3. Open the arms slowly until the elbows are beside the body.
Finish and reset: Open the arms slowly until the elbows are beside the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms aligned with the cables; Use direct supervision with clear cables beside the backrest and stop for shoulder pressure
Quality criteria: Keep the forearms aligned with the cables. Use direct supervision with clear cables beside the backrest and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the forearms aligned with the cables. Bring the grips back less far.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with clear cables beside the backrest and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Use direct supervision with clear cables beside the backrest and stop for shoulder pressure.
Fallback: Bring the grips back less far
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated nearly vertical backrest between cable pulleys behind shoulders. Press both handles forward at chest height then return.'),
  ('named/aspen/fly-v1.png','7a383b13bf27e6683debecb39839804e52f4d9fce3a812bb8765fceeaf25df04',2172,724,'cable middle fly','0188','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c25f0c56-e0c2-4e42-ab9e-e916af083619

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kabel-Fliegende im Schrittstand auf Brusthöhe
Summary: Die Arme im Bogen vor dem Brustkorb schließen
Purpose: Die Arme im Bogen vor dem Brustkorb schließen
Setup: Zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und die Griffe seitlich mit leicht gebeugten Armen halten.
Starting position: Zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und die Griffe seitlich mit leicht gebeugten Armen halten.
Ordered execution: 1. Zwischen den brusthohen Rollen in einen kleinen Schrittstand gehen und die Griffe seitlich mit leicht gebeugten Armen halten.
2. Beide Hände in einem weiten Bogen bis knapp vor der Brust zusammenführen.
3. Die Arme langsam wieder öffnen und vor starkem Zug an der Schulter stoppen.
Finish and reset: Die Arme langsam wieder öffnen und vor starkem Zug an der Schulter stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt nahezu gleich; Nur unter direkter Aufsicht mit sicherer Übernahme beider Griffe üben und bei Rücklage abbrechen
Quality criteria: Der Ellenbogenwinkel bleibt nahezu gleich. Nur unter direkter Aufsicht mit sicherer Übernahme beider Griffe üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt nahezu gleich. Die Öffnungsweite verkleinern.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherer Übernahme beider Griffe üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherer Übernahme beider Griffe üben und bei Rücklage abbrechen.
Fallback: Die Öffnungsweite verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-height split-stance cable fly
Summary: Close the arms in an arc in front of the chest
Purpose: Close the arms in an arc in front of the chest
Setup: Take a short staggered stance between chest-height pulleys holding both grips out to the sides with soft elbows.
Starting position: Take a short staggered stance between chest-height pulleys holding both grips out to the sides with soft elbows.
Ordered execution: 1. Take a short staggered stance between chest-height pulleys holding both grips out to the sides with soft elbows.
2. Sweep both hands in a wide arc until almost together in front of the chest.
3. Reopen the arms slowly stopping before strong shoulder tension.
Finish and reset: Reopen the arms slowly stopping before strong shoulder tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle nearly constant; Require direct supervision with a safe two-handle pickup and stop for backward lean
Quality criteria: Keep the elbow angle nearly constant. Require direct supervision with a safe two-handle pickup and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep the elbow angle nearly constant. Reduce the opening width.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a safe two-handle pickup and stop for backward lean.
Prerequisites: Understand the stop signal. Require direct supervision with a safe two-handle pickup and stop for backward lean.
Fallback: Reduce the opening width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing split stance between two cable towers, soft arms wide, sweep hands together forward at chest height then open.'),
  ('named/aspen/low-v1.png','3b8d9cc040247157ef9591f36031d3c341ac28df52d4106bcf1c3348e8368e4a',2172,724,'cable decline fly','0158','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7938cd3a-2d83-4c9d-ac11-4cfeb3d36d09

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Abwärts gerichtete Kabel-Fliegende im Stand
Summary: Die Brust beim Öffnen gegen den hohen Zug belasten
Purpose: Die Brust beim Öffnen gegen den hohen Zug belasten
Setup: Im stabilen Stand zwischen zwei hohen Rollen die Griffe mit weichen Armen vor dem unteren Brustkorb halten.
Starting position: Im stabilen Stand zwischen zwei hohen Rollen die Griffe mit weichen Armen vor dem unteren Brustkorb halten.
Ordered execution: 1. Im stabilen Stand zwischen zwei hohen Rollen die Griffe mit weichen Armen vor dem unteren Brustkorb halten.
2. Die Arme gebremst seitlich bis knapp unter Schulterhöhe öffnen.
3. Beide Griffe im Bogen abwärts vor die unteren Rippen führen.
Finish and reset: Beide Griffe im Bogen abwärts vor die unteren Rippen führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief und die Handgelenke gerade; Nur unter direkter Aufsicht nach stabilem Brustzug üben und bei Ziehen im Schultergelenk anhalten
Quality criteria: Die Schultern bleiben tief und die Handgelenke gerade. Nur unter direkter Aufsicht nach stabilem Brustzug üben und bei Ziehen im Schultergelenk anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief und die Handgelenke gerade. Die Arme weniger weit öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Brustzug üben und bei Ziehen im Schultergelenk anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Brustzug üben und bei Ziehen im Schultergelenk anhalten.
Fallback: Die Arme weniger weit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Downward standing cable fly
Summary: Load the chest while opening against high cables
Purpose: Load the chest while opening against high cables
Setup: Stand securely between two high pulleys holding the grips with soft arms in front of the lower chest.
Starting position: Stand securely between two high pulleys holding the grips with soft arms in front of the lower chest.
Ordered execution: 1. Stand securely between two high pulleys holding the grips with soft arms in front of the lower chest.
2. Open the arms slowly to the sides just below shoulder height.
3. Sweep both handles down in front of the lower ribs.
Finish and reset: Sweep both handles down in front of the lower ribs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders low and wrists straight; Require direct supervision after steady chest work and stop for pulling at the shoulder joint
Quality criteria: Keep the shoulders low and wrists straight. Require direct supervision after steady chest work and stop for pulling at the shoulder joint.
Common mistakes and corrections: Control is lost. → Keep the shoulders low and wrists straight. Open the arms less.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady chest work and stop for pulling at the shoulder joint.
Prerequisites: Understand the stop signal. Require direct supervision after steady chest work and stop for pulling at the shoulder joint.
Fallback: Open the arms less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing high cables either side. Grips in front of lower chest, open arms wide then sweep down to lower ribs.'),
  ('named/aspen/rise-v1.png','350792db6df4965ae2e56977e616b78422402b369628d26c6ee63073c59ad224',2149,732,'cable low fly','0179','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2dd62ed7-7dfc-47dd-a467-445ef9e4c03a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kabel-Fliegende von unten zur Brust im Stand
Summary: Die obere Brust über einen aufsteigenden Bogen belasten
Purpose: Die obere Brust über einen aufsteigenden Bogen belasten
Setup: Im Schrittstand zwischen den tiefen Kabeln die Einzelgriffe neben den Hüften mit leicht gebeugten Ellenbogen übernehmen.
Starting position: Im Schrittstand zwischen den tiefen Kabeln die Einzelgriffe neben den Hüften mit leicht gebeugten Ellenbogen übernehmen.
Ordered execution: 1. Im Schrittstand zwischen den tiefen Kabeln die Einzelgriffe neben den Hüften mit leicht gebeugten Ellenbogen übernehmen.
2. Die Hände in einem Bogen nach vorne oben bis auf Brusthöhe führen.
3. Die Griffe langsam seitlich zu den Hüften sinken lassen und den Stand halten.
Finish and reset: Die Griffe langsam seitlich zu den Hüften sinken lassen und den Stand halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Daumen zeigen leicht nach außen; Nur unter direkter Aufsicht mit freier Zugbahn beginnen und bei Anheben der Schultern anhalten
Quality criteria: Die Daumen zeigen leicht nach außen. Nur unter direkter Aufsicht mit freier Zugbahn beginnen und bei Anheben der Schultern anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Daumen zeigen leicht nach außen. Die Hände weniger hoch führen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Zugbahn beginnen und bei Anheben der Schultern anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Zugbahn beginnen und bei Anheben der Schultern anhalten.
Fallback: Die Hände weniger hoch führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing low-to-chest cable fly
Summary: Load the upper chest through a rising arc
Purpose: Load the upper chest through a rising arc
Setup: Take a staggered stance between low cables receiving one grip beside each hip with elbows soft.
Starting position: Take a staggered stance between low cables receiving one grip beside each hip with elbows soft.
Ordered execution: 1. Take a staggered stance between low cables receiving one grip beside each hip with elbows soft.
2. Sweep the hands forward and up to chest height.
3. Let the handles descend slowly beside the hips maintaining the stance.
Finish and reset: Let the handles descend slowly beside the hips maintaining the stance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Angle the thumbs slightly outward; Use direct supervision with clear cable travel and stop if the shoulders lift
Quality criteria: Angle the thumbs slightly outward. Use direct supervision with clear cable travel and stop if the shoulders lift.
Common mistakes and corrections: Control is lost. → Angle the thumbs slightly outward. Raise the hands less.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with clear cable travel and stop if the shoulders lift.
Prerequisites: Understand the stop signal. Use direct supervision with clear cable travel and stop if the shoulders lift.
Fallback: Raise the hands less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing staggered feet with low cables either side. Handles by hips, sweep arms up in front at chest level then lower.'),
  ('named/aspen/level-v1.png','6dce61382865233613d7e8d1323ab1450f74ab54220e02a708bf9d2ae138cc65',2172,724,'cable standing up straight crossovers','1269','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 64281be1-dd5d-406b-a640-460ca29e9c3c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kurzes Zusammenführen am Doppelkabel im Parallelstand
Summary: Die Brustspannung in der vorderen Bewegungshälfte halten
Purpose: Die Brustspannung in der vorderen Bewegungshälfte halten
Setup: Mit parallelen Füßen zwischen den brusthohen Rollen stehen und die Griffe vor den Schultern mit fast langen Armen halten.
Starting position: Mit parallelen Füßen zwischen den brusthohen Rollen stehen und die Griffe vor den Schultern mit fast langen Armen halten.
Ordered execution: 1. Mit parallelen Füßen zwischen den brusthohen Rollen stehen und die Griffe vor den Schultern mit fast langen Armen halten.
2. Die Hände auf gleicher Höhe bis knapp voreinander führen und getrennt halten.
3. Die Griffe nur bis zur Schulterbreite auseinanderführen und den Stand stabilisieren.
Finish and reset: Die Griffe nur bis zur Schulterbreite auseinanderführen und den Stand stabilisieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Kabel laufen frei neben den Armen; Nur unter direkter Aufsicht mit leichtem Zug üben und bei Nachgeben im Rücken abbrechen
Quality criteria: Die Kabel laufen frei neben den Armen. Nur unter direkter Aufsicht mit leichtem Zug üben und bei Nachgeben im Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Kabel laufen frei neben den Armen. Im Schrittstand beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit leichtem Zug üben und bei Nachgeben im Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit leichtem Zug üben und bei Nachgeben im Rücken abbrechen.
Fallback: Im Schrittstand beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short parallel-stance twin-cable fly
Summary: Keep chest tension in the front half of the movement
Purpose: Keep chest tension in the front half of the movement
Setup: Stand with parallel feet between chest-height pulleys and hold the grips in front of the shoulders with arms nearly long.
Starting position: Stand with parallel feet between chest-height pulleys and hold the grips in front of the shoulders with arms nearly long.
Ordered execution: 1. Stand with parallel feet between chest-height pulleys and hold the grips in front of the shoulders with arms nearly long.
2. Bring the hands close at the same height keeping them apart.
3. Reopen only to shoulder width and steady the stance.
Finish and reset: Reopen only to shoulder width and steady the stance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both cables clear of the arms; Require direct supervision with light tension and stop if the back gives way
Quality criteria: Keep both cables clear of the arms. Require direct supervision with light tension and stop if the back gives way.
Common mistakes and corrections: Control is lost. → Keep both cables clear of the arms. Start in a split stance.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with light tension and stop if the back gives way.
Prerequisites: Understand the stop signal. Require direct supervision with light tension and stop if the back gives way.
Fallback: Start in a split stance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand parallel feet between cables. Long arms out front shoulder width, draw hands close then back to shoulder width.'),
  ('named/aspen/upper-v1.png','5bc0a7b31c32fba423f1293e84bb4388d27205846c813ed29cef0e94cb044315',2172,724,'cable upper chest crossovers','1270','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 783de5c8-feb7-468e-b437-5ddb0e4c1af9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kabel-Fliegende zur oberen Brust im Schrittstand
Summary: Die Hände auf einer leicht steigenden Linie zusammenführen
Purpose: Die Hände auf einer leicht steigenden Linie zusammenführen
Setup: Im Schrittstand zwischen den seitlichen Rollen die Griffe auf Brusthöhe mit leicht gebeugten Armen öffnen.
Starting position: Im Schrittstand zwischen den seitlichen Rollen die Griffe auf Brusthöhe mit leicht gebeugten Armen öffnen.
Ordered execution: 1. Im Schrittstand zwischen den seitlichen Rollen die Griffe auf Brusthöhe mit leicht gebeugten Armen öffnen.
2. Beide Griffe etwas ansteigend bis vor die obere Brust führen und eine Handbreit Abstand halten.
3. Gleichmäßig nach außen unten zurückkehren und die Hände vor der Rumpflinie stoppen.
Finish and reset: Gleichmäßig nach außen unten zurückkehren und die Hände vor der Rumpflinie stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme bleiben unter Schulterhöhe; Unter direkter Aufsicht mit gleich hohen Rollen beginnen und bei Schulterdruck anhalten
Quality criteria: Die Arme bleiben unter Schulterhöhe. Unter direkter Aufsicht mit gleich hohen Rollen beginnen und bei Schulterdruck anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme bleiben unter Schulterhöhe. Die Hände tiefer zusammenführen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit gleich hohen Rollen beginnen und bei Schulterdruck anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit gleich hohen Rollen beginnen und bei Schulterdruck anhalten.
Fallback: Die Hände tiefer zusammenführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split-stance cable fly toward the upper chest
Summary: Bring the hands together on a slightly rising line
Purpose: Bring the hands together on a slightly rising line
Setup: Stand staggered between side pulleys opening the handles at chest height with slightly bent arms.
Starting position: Stand staggered between side pulleys opening the handles at chest height with slightly bent arms.
Ordered execution: 1. Stand staggered between side pulleys opening the handles at chest height with slightly bent arms.
2. Sweep the grips slightly upward to the upper chest keeping them a hand span apart.
3. Return evenly out and down stopping just ahead of the torso.
Finish and reset: Return evenly out and down stopping just ahead of the torso.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the arms below shoulder height; Use direct supervision with pulleys at equal heights and stop for shoulder pressure
Quality criteria: Keep the arms below shoulder height. Use direct supervision with pulleys at equal heights and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the arms below shoulder height. Bring the hands together lower.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with pulleys at equal heights and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Use direct supervision with pulleys at equal heights and stop for shoulder pressure.
Fallback: Bring the hands together lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Split stance between two chest-height cables, arms open, sweep hands slightly upward together at top of chest then open.'),
  ('named/aspen/flat-v1.png','f8698443c07009aaa78b56d25b97ce20e5ee92c7aba8ba23e2715da704e1eb11',2172,724,'cable lying fly','0185','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 01f0bcab-9b70-4b49-a0e2-3d96314e3734

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Fliegende in Rückenlage auf der Flachbank am Kabel
Summary: Die Brust beim Öffnen auf der Bank kontrolliert belasten
Purpose: Die Brust beim Öffnen auf der Bank kontrolliert belasten
Setup: Auf der ausgerichteten Flachbank zwischen tiefen Kabeln liegen und die Griffe mit weichen Ellenbogen über der Brust halten.
Starting position: Auf der ausgerichteten Flachbank zwischen tiefen Kabeln liegen und die Griffe mit weichen Ellenbogen über der Brust halten.
Ordered execution: 1. Auf der ausgerichteten Flachbank zwischen tiefen Kabeln liegen und die Griffe mit weichen Ellenbogen über der Brust halten.
2. Die Arme im weiten Bogen öffnen und oberhalb der Bankebene anhalten.
3. Die Hände wieder über der Brust annähern und die Griffe gesichert abgeben.
Finish and reset: Die Hände wieder über der Brust annähern und die Griffe gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben fest aufgestellt; Nur mit direkter Fachsicherung und geübter Griffübergabe üben und bei Schulterziehen abbrechen
Quality criteria: Die Füße bleiben fest aufgestellt. Nur mit direkter Fachsicherung und geübter Griffübergabe üben und bei Schulterziehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben fest aufgestellt. Den Öffnungsbogen verkleinern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung und geübter Griffübergabe üben und bei Schulterziehen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung und geübter Griffübergabe üben und bei Schulterziehen abbrechen.
Fallback: Den Öffnungsbogen verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine flat bench cable fly
Summary: Load the chest under control when opening on a bench
Purpose: Load the chest under control when opening on a bench
Setup: Lie on an aligned flat bench between low cables holding the handles above the chest with soft elbows.
Starting position: Lie on an aligned flat bench between low cables holding the handles above the chest with soft elbows.
Ordered execution: 1. Lie on an aligned flat bench between low cables holding the handles above the chest with soft elbows.
2. Open the arms in a wide arc stopping above bench level.
3. Bring the hands close again above the chest and hand off the grips securely.
Finish and reset: Bring the hands close again above the chest and hand off the grips securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet firmly planted; Require direct expert spotting after a rehearsed handoff and stop for shoulder pulling
Quality criteria: Keep the feet firmly planted. Require direct expert spotting after a rehearsed handoff and stop for shoulder pulling.
Common mistakes and corrections: Control is lost. → Keep the feet firmly planted. Reduce the opening arc.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after a rehearsed handoff and stop for shoulder pulling.
Prerequisites: Understand the stop signal. Require direct expert spotting after a rehearsed handoff and stop for shoulder pulling.
Fallback: Reduce the opening arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face up on flat bench between low cables. Arms above chest, open wide then close.'),
  ('named/aspen/fall-v2.png','3770b3db2d8daf3d1474c5d29f4fef5fe33fea09f7a4bf469a5ab25378bd4e6b',2172,724,'cable one arm decline chest fly','1262','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 66e6de96-38fb-4e86-b669-e9dd5d515c4b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Negativbank / Decline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmige Kabel-Fliegende auf der Negativbank
Summary: Die Brust gegen einseitigen Zug in leichter Negativlage stabilisieren
Purpose: Die Brust gegen einseitigen Zug in leichter Negativlage stabilisieren
Setup: Mit gesicherten Füßen auf der Negativbank einen tiefen Kabelgriff über der Brust halten und die freie Hand an die Bank legen.
Starting position: Mit gesicherten Füßen auf der Negativbank einen tiefen Kabelgriff über der Brust halten und die freie Hand an die Bank legen.
Ordered execution: 1. Mit gesicherten Füßen auf der Negativbank einen tiefen Kabelgriff über der Brust halten und die freie Hand an die Bank legen.
2. Den leicht gebeugten Arm nur ein kurzes Stück zur Seite öffnen und beide Schultern angelegt lassen.
3. Den Griff über die Brust zurückführen und vor dem Seitenwechsel gesichert abgeben.
Finish and reset: Den Griff über die Brust zurückführen und vor dem Seitenwechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt ruhig auf der Auflage; Nur mit direkter Fachsicherung nach sicherer beidarmiger Ausführung üben und bei Schwindel stoppen
Quality criteria: Das Becken bleibt ruhig auf der Auflage. Nur mit direkter Fachsicherung nach sicherer beidarmiger Ausführung üben und bei Schwindel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt ruhig auf der Auflage. Auf die waagerechte Lage wechseln.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach sicherer beidarmiger Ausführung üben und bei Schwindel stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach sicherer beidarmiger Ausführung üben und bei Schwindel stoppen.
Fallback: Auf die waagerechte Lage wechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm decline bench cable fly
Summary: Stabilize the chest against a one-sided pull on a slight decline
Purpose: Stabilize the chest against a one-sided pull on a slight decline
Setup: Secure the feet on a decline bench holding one low cable grip above the chest and the other hand on the bench.
Starting position: Secure the feet on a decline bench holding one low cable grip above the chest and the other hand on the bench.
Ordered execution: 1. Secure the feet on a decline bench holding one low cable grip above the chest and the other hand on the bench.
2. Open the softly bent arm a short way sideways keeping both shoulders supported.
3. Return the grip over the chest and hand it off safely before changing sides.
Finish and reset: Return the grip over the chest and hand it off safely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still on the pad; Use direct expert spotting after steady two-arm practice and stop for dizziness
Quality criteria: Keep the pelvis still on the pad. Use direct expert spotting after steady two-arm practice and stop for dizziness.
Common mistakes and corrections: Control is lost. → Keep the pelvis still on the pad. Change to a horizontal position.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct expert spotting after steady two-arm practice and stop for dizziness.
Prerequisites: Understand the stop signal. Use direct expert spotting after steady two-arm practice and stop for dizziness.
Fallback: Change to a horizontal position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on decline bench head slightly lower feet secured. Left hand on bench throughout. Right arm holds cable above chest, opens sideways then closes. Head firmly ON the low end of the bench pad, neck supported, head never hanging over edge. Three-quarter view showing one arm rising vertically above chest then opening just 25 degrees sideways then back up. Other hand stays on bench at hip. Small range only.'),
  ('named/aspen/slope-v1.png','7624ee06b7bb0743d2caea2e2550de6d49394c8afadcf5f52567bfcaaefcf29a',2172,724,'cable incline fly','0171','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8405797f-05f5-435f-b456-d00201d550e1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Kabel-Fliegende auf der festen Schrägbank
Summary: Die Brust mit stabiler Schräglage belasten
Purpose: Die Brust mit stabiler Schräglage belasten
Setup: Mit angelehntem Rücken zwischen den tiefen Kabeln auf der Schrägbank sitzen und beide Griffe über der oberen Brust nehmen.
Starting position: Mit angelehntem Rücken zwischen den tiefen Kabeln auf der Schrägbank sitzen und beide Griffe über der oberen Brust nehmen.
Ordered execution: 1. Mit angelehntem Rücken zwischen den tiefen Kabeln auf der Schrägbank sitzen und beide Griffe über der oberen Brust nehmen.
2. Die Arme mit leichter Beugung seitlich öffnen und vor der Ebene der Rückenlehne abbremsen.
3. Die Hände im Bogen wieder oberhalb der Brust annähern.
Finish and reset: Die Hände im Bogen wieder oberhalb der Brust annähern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben leicht unter der Schulterlinie; Unter direkter Aufsicht mit sicherer Griffrückgabe üben und bei Hohlkreuz anhalten
Quality criteria: Die Ellenbogen bleiben leicht unter der Schulterlinie. Unter direkter Aufsicht mit sicherer Griffrückgabe üben und bei Hohlkreuz anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben leicht unter der Schulterlinie. Mit kleinerer Öffnung beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicherer Griffrückgabe üben und bei Hohlkreuz anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicherer Griffrückgabe üben und bei Hohlkreuz anhalten.
Fallback: Mit kleinerer Öffnung beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Fixed incline bench cable fly
Summary: Load the chest with stable incline support
Purpose: Load the chest with stable incline support
Setup: Sit supported on an incline bench between low pulleys holding both handles above the upper chest.
Starting position: Sit supported on an incline bench between low pulleys holding both handles above the upper chest.
Ordered execution: 1. Sit supported on an incline bench between low pulleys holding both handles above the upper chest.
2. Open the arms sideways with a slight bend braking ahead of the backrest plane.
3. Sweep the hands back together above the chest.
Finish and reset: Sweep the hands back together above the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows just below the shoulder line; Use direct supervision with a safe handle return and stop if the back arches
Quality criteria: Keep the elbows just below the shoulder line. Use direct supervision with a safe handle return and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the elbows just below the shoulder line. Begin with a narrower opening.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a safe handle return and stop if the back arches.
Prerequisites: Understand the stop signal. Use direct supervision with a safe handle return and stop if the back arches.
Fallback: Begin with a narrower opening
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supported incline bench between low cables. Soft elbows, hands above chest then open sideways then close.'),
  ('named/aspen/short-v1.png','b01a8913e4b783910c0c0a3eed35306631cae346d822e2c2782c6f8f3054069d',2172,724,'cable incline fly (on stability ball)','0170','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 604eda2d-7d91-48bd-b5b3-2492872281cc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurze Kabel-Fliegende im freien Sitz auf der Flachbank
Summary: Beim Öffnen im Sitz die Mitte stabil halten
Purpose: Beim Öffnen im Sitz die Mitte stabil halten
Setup: Auf der festen Flachbank mit beiden Füßen breit am Boden sitzen und die seitlichen Griffe vor dem Brustbein halten.
Starting position: Auf der festen Flachbank mit beiden Füßen breit am Boden sitzen und die seitlichen Griffe vor dem Brustbein halten.
Ordered execution: 1. Auf der festen Flachbank mit beiden Füßen breit am Boden sitzen und die seitlichen Griffe vor dem Brustbein halten.
2. Die Arme mit weichen Ellenbogen nur bis knapp über Schulterbreite öffnen.
3. Die Hände bis auf eine Handbreit vor der Brust zusammenführen und den Rumpf ruhig halten.
Finish and reset: Die Hände bis auf eine Handbreit vor der Brust zusammenführen und den Rumpf ruhig halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Sitzposition bleibt aufrecht; Nur unter direkter Aufsicht nach sicherem Sitztest beginnen und bei Wackeln stoppen
Quality criteria: Die Sitzposition bleibt aufrecht. Nur unter direkter Aufsicht nach sicherem Sitztest beginnen und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Sitzposition bleibt aufrecht. Am Gerät mit Rückenstütze üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Sitztest beginnen und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Sitztest beginnen und bei Wackeln stoppen.
Fallback: Am Gerät mit Rückenstütze üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short unsupported seated flat bench cable fly
Summary: Stabilize the trunk while opening in sitting
Purpose: Stabilize the trunk while opening in sitting
Setup: Sit on a fixed flat bench with feet wide on the floor holding the side grips in front of the sternum.
Starting position: Sit on a fixed flat bench with feet wide on the floor holding the side grips in front of the sternum.
Ordered execution: 1. Sit on a fixed flat bench with feet wide on the floor holding the side grips in front of the sternum.
2. Open the arms with soft elbows to just beyond shoulder width.
3. Bring the hands to a hand span apart in front of the chest and hold the trunk still.
Finish and reset: Bring the hands to a hand span apart in front of the chest and hold the trunk still.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright on the seat; Require direct supervision after a steady seated test and stop if wobbling starts
Quality criteria: Stay upright on the seat. Require direct supervision after a steady seated test and stop if wobbling starts.
Common mistakes and corrections: Control is lost. → Stay upright on the seat. Use a station with back support.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after a steady seated test and stop if wobbling starts.
Prerequisites: Understand the stop signal. Require direct supervision after a steady seated test and stop if wobbling starts.
Fallback: Use a station with back support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting upright on flat bench, twin cables coming from behind at sides. Hands together forward then open a little then close.'),
  ('named/aspen/one-v1.png','ca95e889b98978e63f798b9239ad4eeefa27018e52a39a4773beed84c3d8ba27',2172,724,'cable one arm incline fly on exercise ball','1264','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2c3c3b47-656b-4a5a-b24c-9b3cef08d88f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmige Kabel-Fliegende mit fester Schräglehne
Summary: Einen Arm öffnen und die Brust mittig halten
Purpose: Einen Arm öffnen und die Brust mittig halten
Setup: Auf der Schrägbank sitzen und einen tiefen Kabelgriff vor der Brust halten während die freie Hand die Sitzkante fasst.
Starting position: Auf der Schrägbank sitzen und einen tiefen Kabelgriff vor der Brust halten während die freie Hand die Sitzkante fasst.
Ordered execution: 1. Auf der Schrägbank sitzen und einen tiefen Kabelgriff vor der Brust halten während die freie Hand die Sitzkante fasst.
2. Den Arm mit gleichbleibender Beugung etwas zur Seite führen und das Brustbein nach vorne richten.
3. Im Bogen zur Mitte zurückkommen und den Griff vor dem Wechsel gesichert abgeben.
Finish and reset: Im Bogen zur Mitte zurückkommen und den Griff vor dem Wechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulterblätter bleiben an der Lehne; Nur unter direkter Aufsicht nach beidarmiger Kontrolle üben und bei Aufdrehen abbrechen
Quality criteria: Die Schulterblätter bleiben an der Lehne. Nur unter direkter Aufsicht nach beidarmiger Kontrolle üben und bei Aufdrehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulterblätter bleiben an der Lehne. Einen kleineren Bogen nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach beidarmiger Kontrolle üben und bei Aufdrehen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach beidarmiger Kontrolle üben und bei Aufdrehen abbrechen.
Fallback: Einen kleineren Bogen nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm cable fly with a fixed incline backrest
Summary: Open one arm with the chest centered
Purpose: Open one arm with the chest centered
Setup: Sit on an incline bench holding a low cable grip in front of the chest while the free hand holds the seat edge.
Starting position: Sit on an incline bench holding a low cable grip in front of the chest while the free hand holds the seat edge.
Ordered execution: 1. Sit on an incline bench holding a low cable grip in front of the chest while the free hand holds the seat edge.
2. Move the arm a little sideways with a constant bend keeping the breastbone forward.
3. Sweep back to center and hand off the grip securely before switching sides.
Finish and reset: Sweep back to center and hand off the grip securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain shoulder blade contact with the backrest; Use direct supervision after two-arm control and stop for torso rotation
Quality criteria: Maintain shoulder blade contact with the backrest. Use direct supervision after two-arm control and stop for torso rotation.
Common mistakes and corrections: Control is lost. → Maintain shoulder blade contact with the backrest. Use a smaller arc.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after two-arm control and stop for torso rotation.
Prerequisites: Understand the stop signal. Use direct supervision after two-arm control and stop for torso rotation.
Fallback: Use a smaller arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on incline bench. Left hand ALWAYS on seat edge. Right arm gripping cable handle opens to side then back to center.'),
  ('named/aspen/rope-v2.png','fbce5e2e07af3b3c48c49bf92ce2b88ac8ece27db0d746650965d0d5b2135958',2172,724,'cable lying extension pullover (with rope attachment)','0184','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: efbd6904-8405-4393-8689-79a38e4a819e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seilüberzug in Rückenlage am Kabel auf der Flachbank
Summary: Die Arme gegen den Seilzug zur Brust führen
Purpose: Die Arme gegen den Seilzug zur Brust führen
Setup: Auf der Flachbank mit dem Kopf zur Rolle liegen und beide Seilenden mit weichen Armen über der Brust übernehmen.
Starting position: Auf der Flachbank mit dem Kopf zur Rolle liegen und beide Seilenden mit weichen Armen über der Brust übernehmen.
Ordered execution: 1. Auf der Flachbank mit dem Kopf zur Rolle liegen und beide Seilenden mit weichen Armen über der Brust übernehmen.
2. Die Hände nur bis oberhalb der Stirn führen und den Rücken aufliegen lassen.
3. Das Seil im kurzen Bogen wieder über die Brust ziehen und gesichert abgeben.
Finish and reset: Das Seil im kurzen Bogen wieder über die Brust ziehen und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Seil verläuft frei oberhalb des Kopfes; Nur mit direkter Fachsicherung bei sicherer Übergabe und freier Seilbahn üben und bei Schulterdruck stoppen
Quality criteria: Das Seil verläuft frei oberhalb des Kopfes. Nur mit direkter Fachsicherung bei sicherer Übergabe und freier Seilbahn üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Seil verläuft frei oberhalb des Kopfes. Den oberen Winkel reduzieren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung bei sicherer Übergabe und freier Seilbahn üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung bei sicherer Übergabe und freier Seilbahn üben und bei Schulterdruck stoppen.
Fallback: Den oberen Winkel reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine flat bench rope cable pullover
Summary: Bring the arms toward the chest against cable tension
Purpose: Bring the arms toward the chest against cable tension
Setup: Lie on a flat bench with head toward the pulley receiving both rope ends above the chest with elbows soft.
Starting position: Lie on a flat bench with head toward the pulley receiving both rope ends above the chest with elbows soft.
Ordered execution: 1. Lie on a flat bench with head toward the pulley receiving both rope ends above the chest with elbows soft.
2. Move the hands only to above the forehead maintaining back contact.
3. Pull the rope back above the chest in a short arc and hand it off securely.
Finish and reset: Pull the rope back above the chest in a short arc and hand it off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the cable clear above the head; Require direct expert spotting with a safe handoff and clear rope path and stop for shoulder pressure
Quality criteria: Keep the cable clear above the head. Require direct expert spotting with a safe handoff and clear rope path and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the cable clear above the head. Reduce the overhead angle.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with a safe handoff and clear rope path and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct expert spotting with a safe handoff and clear rope path and stop for shoulder pressure.
Fallback: Reduce the overhead angle
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on flat bench, side view. Cable pulley above behind head. Arms long holding rope over chest, move over forehead then back over chest. Pullover means LONG ARMS. Keep both elbows nearly STRAIGHT in every frame. Start arms vertical above chest, then ENTIRE straight arms rotate at shoulders through 25 degrees so hands remain high in air above forehead, then return to vertical. No elbow bends near face.'),
  ('named/aspen/alternate-v1.png','1d1e5f1e1ba1636b172d3268c4c18aed9b7d5bde0292a595cd5835622d81e8ba',2149,732,'cable alternate shoulder press','0148','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ae8ab13e-f6d4-4f9f-97c3-8164845f0418

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Wechsel am tiefen Doppelkabel
Summary: Die Arme abwechselnd bei stabilem Rumpf nach oben drücken
Purpose: Die Arme abwechselnd bei stabilem Rumpf nach oben drücken
Setup: Im Schrittstand zwischen zwei tiefen Rollen je einen Griff vor der Schulter mit gebeugten Armen halten.
Starting position: Im Schrittstand zwischen zwei tiefen Rollen je einen Griff vor der Schulter mit gebeugten Armen halten.
Ordered execution: 1. Im Schrittstand zwischen zwei tiefen Rollen je einen Griff vor der Schulter mit gebeugten Armen halten.
2. Einen Arm nach oben und leicht nach vorne drücken und die andere Hand an der Schulter lassen.
3. Den Griff langsam zurückführen und erst bei ruhigem Stand den Arm wechseln.
Finish and reset: Den Griff langsam zurückführen und erst bei ruhigem Stand den Arm wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten bleiben auf gleicher Höhe; Nur unter direkter Aufsicht mit freier Überkopfbewegung beginnen und bei Rücklage abbrechen
Quality criteria: Beide Beckenseiten bleiben auf gleicher Höhe. Nur unter direkter Aufsicht mit freier Überkopfbewegung beginnen und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten bleiben auf gleicher Höhe. Beide Griffe mit weniger Last bewegen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Überkopfbewegung beginnen und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Überkopfbewegung beginnen und bei Rücklage abbrechen.
Fallback: Beide Griffe mit weniger Last bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating shoulder press at twin low pulleys
Summary: Press alternate arms upward with a stable trunk
Purpose: Press alternate arms upward with a stable trunk
Setup: Take a staggered stance between two low pulleys with one handle in front of each shoulder and elbows bent.
Starting position: Take a staggered stance between two low pulleys with one handle in front of each shoulder and elbows bent.
Ordered execution: 1. Take a staggered stance between two low pulleys with one handle in front of each shoulder and elbows bent.
2. Press one arm up and slightly forward keeping the other hand at the shoulder.
3. Return the grip slowly and switch arms only from a steady stance.
Finish and reset: Return the grip slowly and switch arms only from a steady stance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hips level; Require direct supervision with free overhead motion and stop for backward lean
Quality criteria: Keep both hips level. Require direct supervision with free overhead motion and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep both hips level. Use less resistance on both handles.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with free overhead motion and stop for backward lean.
Prerequisites: Understand the stop signal. Require direct supervision with free overhead motion and stop for backward lean.
Fallback: Use less resistance on both handles
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing between two low cables. Left handle remains at shoulder, right hand presses overhead then returns to shoulder.'),
  ('named/aspen/front-v1.png','8c4a9d1d0e43e07db0d0722ab8415cd86fdd331799b614c29626960905111de1',2172,724,'cable front raise','0162','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d109b146-7c5c-4fcb-8be0-d65375938839

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Frontheben mit Stange am Kabel
Summary: Die vorderen Schultern beim Anheben der Stange einsetzen
Purpose: Die vorderen Schultern beim Anheben der Stange einsetzen
Setup: Mit Blick zur tiefen Rolle die kurze gerade Stange schulterbreit von oben vor den Oberschenkeln fassen.
Starting position: Mit Blick zur tiefen Rolle die kurze gerade Stange schulterbreit von oben vor den Oberschenkeln fassen.
Ordered execution: 1. Mit Blick zur tiefen Rolle die kurze gerade Stange schulterbreit von oben vor den Oberschenkeln fassen.
2. Die Arme bei weichen Ellenbogen nach vorne bis knapp unter Schulterhöhe heben.
3. Die Stange gebremst vor die Oberschenkel zurückbringen.
Finish and reset: Die Stange gebremst vor die Oberschenkel zurückbringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben weich und der Rumpf ruhig; Unter direkter Aufsicht mit freier Stangenbahn üben und bei Schwungholen stoppen
Quality criteria: Die Knie bleiben weich und der Rumpf ruhig. Unter direkter Aufsicht mit freier Stangenbahn üben und bei Schwungholen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben weich und der Rumpf ruhig. Weniger hoch anheben.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit freier Stangenbahn üben und bei Schwungholen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit freier Stangenbahn üben und bei Schwungholen stoppen.
Fallback: Weniger hoch anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm front raise with a cable bar
Summary: Engage the front shoulders while lifting a bar
Purpose: Engage the front shoulders while lifting a bar
Setup: Face the low pulley holding a short straight bar overhand at shoulder width in front of the thighs.
Starting position: Face the low pulley holding a short straight bar overhand at shoulder width in front of the thighs.
Ordered execution: 1. Face the low pulley holding a short straight bar overhand at shoulder width in front of the thighs.
2. Raise the arms forward with soft elbows to just below shoulder height.
3. Brake the bar back to the front of the thighs.
Finish and reset: Brake the bar back to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees soft and trunk still; Use direct supervision with a clear bar path and stop if swinging begins
Quality criteria: Keep knees soft and trunk still. Use direct supervision with a clear bar path and stop if swinging begins.
Common mistakes and corrections: Control is lost. → Keep knees soft and trunk still. Raise to a lower height.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a clear bar path and stop if swinging begins.
Prerequisites: Understand the stop signal. Use direct supervision with a clear bar path and stop if swinging begins.
Fallback: Raise to a lower height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight short bar attached to low cable from front. Arms long raise bar from thighs to just under shoulder height then lower.'),
  ('named/aspen/side-v1.png','025d377cf5ba827ef614f906d72c50f1e08065625168f15c760b9973de9cae2a',2172,724,'tough cable one arm lateral raise','0192','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 922b9dab-b837-45d8-894c-73fdca503dd1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Seitheben am tiefen Kabel
Summary: Die seitliche Schulter ohne Schwung anheben
Purpose: Die seitliche Schulter ohne Schwung anheben
Setup: Seitlich zur tiefen Rolle stehen und mit der weiter entfernten Hand den Einzelgriff vor dem Körper nehmen.
Starting position: Seitlich zur tiefen Rolle stehen und mit der weiter entfernten Hand den Einzelgriff vor dem Körper nehmen.
Ordered execution: 1. Seitlich zur tiefen Rolle stehen und mit der weiter entfernten Hand den Einzelgriff vor dem Körper nehmen.
2. Den Arm mit leichter Beugung seitlich bis unter Schulterhöhe führen.
3. Die Hand kontrolliert vor die Hüfte senken und vor dem Seitenwechsel den Griff sichern.
Finish and reset: Die Hand kontrolliert vor die Hüfte senken und vor dem Seitenwechsel den Griff sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang; Unter direkter Aufsicht bei freiem Kabelweg vor den Beinen üben und bei Schulterklemmen abbrechen
Quality criteria: Der Nacken bleibt lang. Unter direkter Aufsicht bei freiem Kabelweg vor den Beinen üben und bei Schulterklemmen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang. Den Arm weniger weit öffnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht bei freiem Kabelweg vor den Beinen üben und bei Schulterklemmen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht bei freiem Kabelweg vor den Beinen üben und bei Schulterklemmen abbrechen.
Fallback: Den Arm weniger weit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm low cable lateral raise
Summary: Lift the side of the shoulder without momentum
Purpose: Lift the side of the shoulder without momentum
Setup: Stand sideways to the low pulley and take the grip in front with the hand farther from the pulley.
Starting position: Stand sideways to the low pulley and take the grip in front with the hand farther from the pulley.
Ordered execution: 1. Stand sideways to the low pulley and take the grip in front with the hand farther from the pulley.
2. Raise the softly bent arm to the side below shoulder height.
3. Lower the hand in front of the hip and secure the handle before changing sides.
Finish and reset: Lower the hand in front of the hip and secure the handle before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Use direct supervision with clear cable travel in front of the legs and stop if the shoulder pinches
Quality criteria: Keep the neck long. Use direct supervision with clear cable travel in front of the legs and stop if the shoulder pinches.
Common mistakes and corrections: Control is lost. → Keep the neck long. Open the arm less.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with clear cable travel in front of the legs and stop if the shoulder pinches.
Prerequisites: Understand the stop signal. Use direct supervision with clear cable travel in front of the legs and stop if the shoulder pinches.
Fallback: Open the arm less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, low pulley at viewer right. Left hand on hip throughout. Right hand raises handle sideways to viewer left, then lowers.'),
  ('named/aspen/bent-v1.png','9bee71c70a78ef0467bca0d617aeae922414277fc0c5afb461ea65b65ec3e094',2172,724,'cable one arm lateral bent-over','0191','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dee9eb41-e7d6-4a4c-ae64-436e4c7fbfcb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Öffnen in Vorlage am tiefen Kabel
Summary: Die hintere Schulter bei festem Rumpf belasten
Purpose: Die hintere Schulter bei festem Rumpf belasten
Setup: Vor der tiefen Rolle mit gebeugten Knien aus der Hüfte vorneigen und den Einzelgriff mit einer Hand übernehmen.
Starting position: Vor der tiefen Rolle mit gebeugten Knien aus der Hüfte vorneigen und den Einzelgriff mit einer Hand übernehmen.
Ordered execution: 1. Vor der tiefen Rolle mit gebeugten Knien aus der Hüfte vorneigen und den Einzelgriff mit einer Hand übernehmen.
2. Den leicht gebeugten Arm seitlich bis unter die Rückenlinie öffnen und die freie Hand am Oberschenkel abstützen.
3. Den Griff langsam unter die Schulter zurückführen und vor dem Wechsel ablegen.
Finish and reset: Den Griff langsam unter die Schulter zurückführen und vor dem Wechsel ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Brustkorb bleibt zum Boden geneigt; Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Mitdrehen stoppen
Quality criteria: Der Brustkorb bleibt zum Boden geneigt. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Mitdrehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Brustkorb bleibt zum Boden geneigt. Den seitlichen Bogen verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Mitdrehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Mitdrehen stoppen.
Fallback: Den seitlichen Bogen verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm bent-over low cable fly
Summary: Work the rear shoulder with a stable trunk
Purpose: Work the rear shoulder with a stable trunk
Setup: Hinge at the hips on bent knees in front of the low pulley taking one handle in one hand.
Starting position: Hinge at the hips on bent knees in front of the low pulley taking one handle in one hand.
Ordered execution: 1. Hinge at the hips on bent knees in front of the low pulley taking one handle in one hand.
2. Open the softly bent arm sideways below back level supporting the free hand on the thigh.
3. Guide the grip slowly below the shoulder and park it before switching sides.
Finish and reset: Guide the grip slowly below the shoulder and park it before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest angled toward the floor; Require direct supervision after a steady hinge and stop if turning with the arm
Quality criteria: Keep the chest angled toward the floor. Require direct supervision after a steady hinge and stop if turning with the arm.
Common mistakes and corrections: Control is lost. → Keep the chest angled toward the floor. Reduce the sideways arc.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after a steady hinge and stop if turning with the arm.
Prerequisites: Understand the stop signal. Require direct supervision after a steady hinge and stop if turning with the arm.
Fallback: Reduce the sideways arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter front view left hand on left thigh in every panel. Hip hinge. Right hand pulls low cable handle out to side then lowers.'),
  ('named/aspen/rear-v1.png','dd646278ac2c97178210dda3274fa41b4053ce96fcaf6fe8411379d3106c2fbb',2146,732,'cable seated rear lateral raise','0215','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 199d1d22-289b-4a1a-bf85-b2236c4e1ef1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Rückwärtiges Armöffnen im vorgebeugten Sitz am Doppelkabel
Summary: Den hinteren Schulterbereich im Sitz ansteuern
Purpose: Den hinteren Schulterbereich im Sitz ansteuern
Setup: Auf der gesicherten Flachbank vor den tiefen Rollen aus den Hüften vorbeugen und die Griffe unter den Schultern halten.
Starting position: Auf der gesicherten Flachbank vor den tiefen Rollen aus den Hüften vorbeugen und die Griffe unter den Schultern halten.
Ordered execution: 1. Auf der gesicherten Flachbank vor den tiefen Rollen aus den Hüften vorbeugen und die Griffe unter den Schultern halten.
2. Die Arme mit leichter Beugung seitlich bis knapp unter Schulterhöhe anheben.
3. Beide Hände langsam unter die Schultern zurückführen und die Füße aufgestellt lassen.
Finish and reset: Beide Hände langsam unter die Schultern zurückführen und die Füße aufgestellt lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt in der Vorlage lang; Nur unter direkter Aufsicht bei freiem Zug neben den Beinen üben und bei Rundung stoppen
Quality criteria: Der Rücken bleibt in der Vorlage lang. Nur unter direkter Aufsicht bei freiem Zug neben den Beinen üben und bei Rundung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt in der Vorlage lang. Die Arme weniger hoch anheben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei freiem Zug neben den Beinen üben und bei Rundung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei freiem Zug neben den Beinen üben und bei Rundung stoppen.
Fallback: Die Arme weniger hoch anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated bent-over twin-cable reverse fly
Summary: Engage the rear shoulders while seated
Purpose: Engage the rear shoulders while seated
Setup: Sit on a secured flat bench facing low pulleys and hinge from the hips holding the grips beneath the shoulders.
Starting position: Sit on a secured flat bench facing low pulleys and hinge from the hips holding the grips beneath the shoulders.
Ordered execution: 1. Sit on a secured flat bench facing low pulleys and hinge from the hips holding the grips beneath the shoulders.
2. Raise both softly bent arms out to the sides just below shoulder height.
3. Bring both hands slowly under the shoulders keeping the feet planted.
Finish and reset: Bring both hands slowly under the shoulders keeping the feet planted.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long in the hinge; Require direct supervision with cable clearance beside the legs and stop for rounding
Quality criteria: Keep the back long in the hinge. Require direct supervision with cable clearance beside the legs and stop for rounding.
Common mistakes and corrections: Control is lost. → Keep the back long in the hinge. Lift the arms less high.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with cable clearance beside the legs and stop for rounding.
Prerequisites: Understand the stop signal. Require direct supervision with cable clearance beside the legs and stop for rounding.
Fallback: Lift the arms less high
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated flat bench bent forward holding two low cable grips. Lift arms to sides then lower.'),
  ('named/aspen/hinge-v1.png','38a6e67e9887dd61af2db1a3503e27cbeb3d49925a5eba6cdcfbc9a715b3425f',2172,724,'cable cross-over revers fly','0154','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c678151f-88d5-439b-817a-816237c4a1aa

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Armöffnen am gekreuzten Doppelkabel
Summary: Beide hinteren Schultern in stabiler Vorlage einsetzen
Purpose: Beide hinteren Schultern in stabiler Vorlage einsetzen
Setup: Zwischen den tiefen Rollen mit kontrolliert übergebenen gegenüberliegenden Griffen aus der Hüfte vorbeugen.
Starting position: Zwischen den tiefen Rollen mit kontrolliert übergebenen gegenüberliegenden Griffen aus der Hüfte vorbeugen.
Ordered execution: 1. Zwischen den tiefen Rollen mit kontrolliert übergebenen gegenüberliegenden Griffen aus der Hüfte vorbeugen.
2. Die Hände bei leicht gebeugten Ellenbogen seitlich auseinanderführen und den Rücken ruhig halten.
3. Beide Griffe gebremst unter die Brust zurückführen und gesichert abgeben.
Finish and reset: Beide Griffe gebremst unter die Brust zurückführen und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Seile kreuzen sich mit Abstand ohne Reibung; Nur unter direkter Aufsicht mit getrennten Seilbahnen üben und bei Kabelkontakt sofort stoppen
Quality criteria: Die Seile kreuzen sich mit Abstand ohne Reibung. Nur unter direkter Aufsicht mit getrennten Seilbahnen üben und bei Kabelkontakt sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Seile kreuzen sich mit Abstand ohne Reibung. Ungekreuzt mit paralleler Führung beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit getrennten Seilbahnen üben und bei Kabelkontakt sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit getrennten Seilbahnen üben und bei Kabelkontakt sofort stoppen.
Fallback: Ungekreuzt mit paralleler Führung beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over crossed twin-cable reverse fly
Summary: Use both rear shoulders in a stable hinge
Purpose: Use both rear shoulders in a stable hinge
Setup: Stand between low pulleys and hinge at the hips after receiving the opposite grips under control.
Starting position: Stand between low pulleys and hinge at the hips after receiving the opposite grips under control.
Ordered execution: 1. Stand between low pulleys and hinge at the hips after receiving the opposite grips under control.
2. Separate the hands sideways with elbows soft keeping the back steady.
3. Guide both grips back beneath the chest and hand them off securely.
Finish and reset: Guide both grips back beneath the chest and hand them off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Route crossing cables with clearance to avoid friction; Require direct supervision with separate cable paths and stop immediately for cable contact
Quality criteria: Route crossing cables with clearance to avoid friction. Require direct supervision with separate cable paths and stop immediately for cable contact.
Common mistakes and corrections: Control is lost. → Route crossing cables with clearance to avoid friction. Start with parallel uncrossed handles.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with separate cable paths and stop immediately for cable contact.
Prerequisites: Understand the stop signal. Require direct supervision with separate cable paths and stop immediately for cable contact.
Fallback: Start with parallel uncrossed handles
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent forward between towers with crossed low cables, arms hang, open arms out then close.'),
  ('named/aspen/open-v2.png','7785014e64e93e4ebe3704dc55e50f9d77771b256da7670f80ec5d9ab35448df',2172,724,'cable standing cross-over high reverse fly','0225','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3129a17f-dd0a-4539-89ec-e94eaa22865a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rückwärtiges Armöffnen im aufrechten Stand am Doppelkabel
Summary: Die Arme auf Schulterhöhe nach außen führen
Purpose: Die Arme auf Schulterhöhe nach außen führen
Setup: Mit Blick zu den schulterhohen Rollen aufrecht stehen und die gegenüberliegenden Griffe vor der Brust halten.
Starting position: Mit Blick zu den schulterhohen Rollen aufrecht stehen und die gegenüberliegenden Griffe vor der Brust halten.
Ordered execution: 1. Mit Blick zu den schulterhohen Rollen aufrecht stehen und die gegenüberliegenden Griffe vor der Brust halten.
2. Beide Hände seitlich öffnen und vor der Schulterlinie abbremsen.
3. Die Hände vor dem Brustbein annähern und die Griffe gesichert zurückgeben.
Finish and reset: Die Hände vor dem Brustbein annähern und die Griffe gesichert zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme bleiben leicht gebeugt; Nur unter direkter Aufsicht mit versetzten reibungsfreien Seilbahnen üben und bei Kontakt abbrechen
Quality criteria: Die Arme bleiben leicht gebeugt. Nur unter direkter Aufsicht mit versetzten reibungsfreien Seilbahnen üben und bei Kontakt abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme bleiben leicht gebeugt. Den Öffnungsweg reduzieren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit versetzten reibungsfreien Seilbahnen üben und bei Kontakt abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit versetzten reibungsfreien Seilbahnen üben und bei Kontakt abbrechen.
Fallback: Den Öffnungsweg reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing upright twin-cable reverse fly
Summary: Open the arms outward at shoulder level
Purpose: Open the arms outward at shoulder level
Setup: Stand tall facing shoulder-height pulleys holding the opposite handles in front of the chest.
Starting position: Stand tall facing shoulder-height pulleys holding the opposite handles in front of the chest.
Ordered execution: 1. Stand tall facing shoulder-height pulleys holding the opposite handles in front of the chest.
2. Open both hands sideways braking just ahead of the shoulder line.
3. Bring the hands close in front of the breastbone and hand the grips back securely.
Finish and reset: Bring the hands close in front of the breastbone and hand the grips back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a slight elbow bend; Use direct supervision with offset friction-free cable paths and stop for contact
Quality criteria: Keep a slight elbow bend. Use direct supervision with offset friction-free cable paths and stop for contact.
Common mistakes and corrections: Control is lost. → Keep a slight elbow bend. Reduce the opening range.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with offset friction-free cable paths and stop for contact.
Prerequisites: Understand the stop signal. Use direct supervision with offset friction-free cable paths and stop for contact.
Fallback: Reduce the opening range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing two shoulder level pulleys. Crossed cables. Arms forward then wide then forward. Facing twin towers, BACK VIEW. Both straight arms reach forward at shoulder height to opposite handles, then open out horizontally forming a T from behind then forward again. Both arms stay long throughout.'),
  ('named/aspen/prone-v1.png','7c501d24cfe6a4beea206a24f5d06e8cdaf63b58d4bb59ecd622c89879cfeb05',2172,724,'cable supine reverse fly','0240','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 86e48498-8fe2-4b65-bcb1-b5f107cad8fb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rückwärtige Kabel-Fliegende in Bauchlage auf der Flachbank
Summary: Die hinteren Schultern bei aufliegendem Rumpf belasten
Purpose: Die hinteren Schultern bei aufliegendem Rumpf belasten
Setup: Bäuchlings auf einer gesicherten Flachbank zwischen tiefen Rollen liegen und beide Griffe unter den Schultern übernehmen.
Starting position: Bäuchlings auf einer gesicherten Flachbank zwischen tiefen Rollen liegen und beide Griffe unter den Schultern übernehmen.
Ordered execution: 1. Bäuchlings auf einer gesicherten Flachbank zwischen tiefen Rollen liegen und beide Griffe unter den Schultern übernehmen.
2. Mit ruhigem Brustkontakt beide Arme leicht gebeugt seitlich bis knapp unter Bankhöhe führen.
3. Die Griffe langsam zum Boden senken und gesichert abgeben.
Finish and reset: Die Griffe langsam zum Boden senken und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt in Verlängerung des Rückens; Nur mit direkter Fachsicherung und freier Bodenhöhe üben und bei Bankkontakt der Kabel stoppen
Quality criteria: Der Kopf bleibt in Verlängerung des Rückens. Nur mit direkter Fachsicherung und freier Bodenhöhe üben und bei Bankkontakt der Kabel stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt in Verlängerung des Rückens. Einen kleineren Bogen nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung und freier Bodenhöhe üben und bei Bankkontakt der Kabel stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung und freier Bodenhöhe üben und bei Bankkontakt der Kabel stoppen.
Fallback: Einen kleineren Bogen nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone flat bench reverse cable fly
Summary: Load the rear shoulders with the torso supported
Purpose: Load the rear shoulders with the torso supported
Setup: Lie face down on a secured flat bench between low pulleys receiving both handles beneath the shoulders.
Starting position: Lie face down on a secured flat bench between low pulleys receiving both handles beneath the shoulders.
Ordered execution: 1. Lie face down on a secured flat bench between low pulleys receiving both handles beneath the shoulders.
2. Maintain chest contact and raise both softly bent arms sideways just below bench level.
3. Lower the grips slowly toward the floor and hand them back securely.
Finish and reset: Lower the grips slowly toward the floor and hand them back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the back; Require direct expert spotting with clear floor space and stop for cables touching the bench
Quality criteria: Keep the head in line with the back. Require direct expert spotting with clear floor space and stop for cables touching the bench.
Common mistakes and corrections: Control is lost. → Keep the head in line with the back. Use a smaller arc.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with clear floor space and stop for cables touching the bench.
Prerequisites: Understand the stop signal. Require direct expert spotting with clear floor space and stop for cables touching the bench.
Fallback: Use a smaller arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face down on a flat bench, handles connected to low cables, arms down then open sideways then lower.'),
  ('named/aspen/in-v1.png','1e875dee036c32ffd57e9c53a99266ff47e2cd41f0ef5d927bc895ebfd525dd7',2172,724,'cable seated shoulder internal rotation','0216','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f66d23e7-59ec-4a32-9170-e9b3a7d8e3f8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Schulterinnenrotation im Sitz am Kabel
Summary: Den Unterarm bei festem Ellenbogen nach innen drehen
Purpose: Den Unterarm bei festem Ellenbogen nach innen drehen
Setup: Seitlich auf der gesicherten Flachbank sitzen und den Griff der ellenbogenhohen Rolle mit der näheren Hand bei rechtwinkligem Ellenbogen halten.
Starting position: Seitlich auf der gesicherten Flachbank sitzen und den Griff der ellenbogenhohen Rolle mit der näheren Hand bei rechtwinkligem Ellenbogen halten.
Ordered execution: 1. Seitlich auf der gesicherten Flachbank sitzen und den Griff der ellenbogenhohen Rolle mit der näheren Hand bei rechtwinkligem Ellenbogen halten.
2. Den Unterarm zur Bauchmitte drehen und den Oberarm seitlich am Rumpf lassen.
3. Die Hand langsam bis vor den Ellenbogen zurückbringen und vor dem Wechsel entlasten.
Finish and reset: Die Hand langsam bis vor den Ellenbogen zurückbringen und vor dem Wechsel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt gerade; Nur unter direkter Aufsicht mit sehr leichtem Zug und freier Drehung üben und bei Schmerz sofort stoppen
Quality criteria: Das Handgelenk bleibt gerade. Nur unter direkter Aufsicht mit sehr leichtem Zug und freier Drehung üben und bei Schmerz sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt gerade. Den Drehbogen verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sehr leichtem Zug und freier Drehung üben und bei Schmerz sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sehr leichtem Zug und freier Drehung üben und bei Schmerz sofort stoppen.
Fallback: Den Drehbogen verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated cable shoulder internal rotation
Summary: Turn the forearm inward with a steady elbow
Purpose: Turn the forearm inward with a steady elbow
Setup: Sit sideways on a secured flat bench taking the elbow-height grip in the nearer hand with elbow bent at a right angle.
Starting position: Sit sideways on a secured flat bench taking the elbow-height grip in the nearer hand with elbow bent at a right angle.
Ordered execution: 1. Sit sideways on a secured flat bench taking the elbow-height grip in the nearer hand with elbow bent at a right angle.
2. Turn the forearm toward the abdomen keeping the upper arm beside the trunk.
3. Return the hand slowly to just ahead of the elbow and unload before switching sides.
Finish and reset: Return the hand slowly to just ahead of the elbow and unload before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Require direct supervision with very light tension and free rotation and stop immediately for pain
Quality criteria: Keep the wrist straight. Require direct supervision with very light tension and free rotation and stop immediately for pain.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Shorten the rotation.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with very light tension and free rotation and stop immediately for pain.
Prerequisites: Understand the stop signal. Require direct supervision with very light tension and free rotation and stop immediately for pain.
Fallback: Shorten the rotation
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on flat bench, pulley on viewer left. Right elbow tucked at side bent 90 degrees. Right hand rotates toward belly then forward. Left hand on thigh throughout.'),
  ('named/aspen/out-v2.png','fae514910da23eab41f756fee8769b29b1612a737ad72534398c1d5e7f527122',2172,724,'cable standing shoulder external rotation','0235','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6f7cdd92-ccaf-4486-a2af-ecce17244bb1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Schulteraußenrotation im Stand am Kabel
Summary: Den Unterarm kontrolliert nach außen drehen
Purpose: Den Unterarm kontrolliert nach außen drehen
Setup: Seitlich zur ellenbogenhohen Rolle stehen und den Griff mit der entfernteren Hand vor dem Bauch bei gebeugtem Ellenbogen halten.
Starting position: Seitlich zur ellenbogenhohen Rolle stehen und den Griff mit der entfernteren Hand vor dem Bauch bei gebeugtem Ellenbogen halten.
Ordered execution: 1. Seitlich zur ellenbogenhohen Rolle stehen und den Griff mit der entfernteren Hand vor dem Bauch bei gebeugtem Ellenbogen halten.
2. Die Hand in kleinem Bogen nach außen führen und den Ellenbogen bei etwa neunzig Grad am Rumpf halten.
3. Die Hand langsam vor den Bauch bringen und vor dem Wechsel das Kabel entlasten.
Finish and reset: Die Hand langsam vor den Bauch bringen und vor dem Wechsel das Kabel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Brustbein zeigt weiter nach vorne; Nur unter direkter Aufsicht mit sehr leichtem Widerstand üben und bei Ausweichen oder Schmerz stoppen
Quality criteria: Das Brustbein zeigt weiter nach vorne. Nur unter direkter Aufsicht mit sehr leichtem Widerstand üben und bei Ausweichen oder Schmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Brustbein zeigt weiter nach vorne. Nur bis zur neutralen Stellung drehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sehr leichtem Widerstand üben und bei Ausweichen oder Schmerz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sehr leichtem Widerstand üben und bei Ausweichen oder Schmerz stoppen.
Fallback: Nur bis zur neutralen Stellung drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing cable shoulder external rotation
Summary: Rotate the forearm outward under control
Purpose: Rotate the forearm outward under control
Setup: Stand sideways to the elbow-high pulley holding the grip in front of the abdomen with the farther hand and elbow bent.
Starting position: Stand sideways to the elbow-high pulley holding the grip in front of the abdomen with the farther hand and elbow bent.
Ordered execution: 1. Stand sideways to the elbow-high pulley holding the grip in front of the abdomen with the farther hand and elbow bent.
2. Move the hand outward in a small arc keeping the elbow at about ninety degrees against the side.
3. Return slowly to the abdomen and unload the cable before switching sides.
Finish and reset: Return slowly to the abdomen and unload the cable before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the breastbone facing forward; Use direct supervision with very light resistance and stop for compensation or pain
Quality criteria: Keep the breastbone facing forward. Use direct supervision with very light resistance and stop for compensation or pain.
Common mistakes and corrections: Control is lost. → Keep the breastbone facing forward. Rotate only to neutral.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with very light resistance and stop for compensation or pain.
Prerequisites: Understand the stop signal. Use direct supervision with very light resistance and stop for compensation or pain.
Fallback: Rotate only to neutral
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing viewer. Pulley on viewer right. Right elbow remains tucked bent 90 degrees, forearm sweeps from belly toward viewer left then returns. Left hand on hip throughout. CRITICAL: show BOTH hands in every frame. Keep athlete''s LEFT arm hanging straight down at the seam of shorts on viewer''s RIGHT in every step, NOT holding anything. Athlete''s RIGHT elbow is on viewer LEFT glued to ribs and forearm bent 90 degrees, holding handle near navel, opens to viewer left, back to navel. Cable extends across body to viewer right. Never change hands.'),
  ('named/aspen/shrug-v1.png','2c4dcbcd500e53cd752581a22bf1d5a55a81d635f658ee9dac9f20e5b39e5ed8',2172,724,'cable shrug','0220','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 54d33028-60a7-4d8a-af11-65a24cdf8115

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben im Stand am tiefen Doppelkabel
Summary: Die oberen Trapezmuskeln mit langen Armen belasten
Purpose: Die oberen Trapezmuskeln mit langen Armen belasten
Setup: Zwischen den tiefen Rollen aufrecht stehen und die Griffe seitlich neben den Oberschenkeln halten.
Starting position: Zwischen den tiefen Rollen aufrecht stehen und die Griffe seitlich neben den Oberschenkeln halten.
Ordered execution: 1. Zwischen den tiefen Rollen aufrecht stehen und die Griffe seitlich neben den Oberschenkeln halten.
2. Beide Schultern gerade ein Stück anheben und dabei die Arme lang lassen.
3. Die Schultern langsam absenken und die Gewichte ruhig zurückführen.
Finish and reset: Die Schultern langsam absenken und die Gewichte ruhig zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt mittig ohne Schulterkreisen; Unter direkter Aufsicht nur bei sicherem Griff üben und bei Nackendruck stoppen
Quality criteria: Der Kopf bleibt mittig ohne Schulterkreisen. Unter direkter Aufsicht nur bei sicherem Griff üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt mittig ohne Schulterkreisen. Die Schultern weniger hoch ziehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei sicherem Griff üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei sicherem Griff üben und bei Nackendruck stoppen.
Fallback: Die Schultern weniger hoch ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing low twin-cable shrug
Summary: Load the upper trapezius with long arms
Purpose: Load the upper trapezius with long arms
Setup: Stand tall between low pulleys holding the grips beside the thighs.
Starting position: Stand tall between low pulleys holding the grips beside the thighs.
Ordered execution: 1. Stand tall between low pulleys holding the grips beside the thighs.
2. Raise both shoulders straight up a short distance keeping the arms long.
3. Lower the shoulders slowly bringing the weights back quietly.
Finish and reset: Lower the shoulders slowly bringing the weights back quietly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head centered without shoulder rolls; Use direct supervision with a firm grip and stop for neck pressure
Quality criteria: Keep the head centered without shoulder rolls. Use direct supervision with a firm grip and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the head centered without shoulder rolls. Lift the shoulders less.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a firm grip and stop for neck pressure.
Prerequisites: Understand the stop signal. Use direct supervision with a firm grip and stop for neck pressure.
Fallback: Lift the shoulders less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing arms long beside thighs holding low pulleys. Shrug shoulders up then down.'),
  ('named/aspen/drive-v1.png','c43238f2bc8c49c48abfbc0cc998f3c460cd02e89ba04f7d65b1ab02b88d34fa',2172,724,'cable rear drive','0204','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 204a4fb0-de65-4ab3-b585-e64ae0a065c9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Vorwärtsstrecken gegen den hinteren Kabelzug
Summary: Den Trizeps bei ruhigem Oberarm einsetzen
Purpose: Den Trizeps bei ruhigem Oberarm einsetzen
Setup: Im Schrittstand mit dem Rücken zur Rolle einen Einzelgriff bei gebeugtem Ellenbogen neben der Brust übernehmen.
Starting position: Im Schrittstand mit dem Rücken zur Rolle einen Einzelgriff bei gebeugtem Ellenbogen neben der Brust übernehmen.
Ordered execution: 1. Im Schrittstand mit dem Rücken zur Rolle einen Einzelgriff bei gebeugtem Ellenbogen neben der Brust übernehmen.
2. Den Unterarm bei ruhigem Oberarm nach vorne strecken und das Handgelenk gerade lassen.
3. Den Griff langsam wieder zur Brust bringen und vor dem Seitenwechsel gesichert abgeben.
Finish and reset: Den Griff langsam wieder zur Brust bringen und vor dem Seitenwechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt an der Hüfte; Nur unter direkter Aufsicht mit Kabel außerhalb der Schulter üben und bei Ellenbogendruck stoppen
Quality criteria: Die freie Hand bleibt an der Hüfte. Nur unter direkter Aufsicht mit Kabel außerhalb der Schulter üben und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt an der Hüfte. Nur den mittleren Teil der Streckung nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit Kabel außerhalb der Schulter üben und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit Kabel außerhalb der Schulter üben und bei Ellenbogendruck stoppen.
Fallback: Nur den mittleren Teil der Streckung nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm forward elbow extension against a rear cable
Summary: Use the triceps with the upper arm steady
Purpose: Use the triceps with the upper arm steady
Setup: Stand staggered facing away from the pulley taking a single grip beside the chest with elbow bent.
Starting position: Stand staggered facing away from the pulley taking a single grip beside the chest with elbow bent.
Ordered execution: 1. Stand staggered facing away from the pulley taking a single grip beside the chest with elbow bent.
2. Extend the forearm forward with a steady upper arm and straight wrist.
3. Return the grip slowly toward the chest and hand it off securely before switching sides.
Finish and reset: Return the grip slowly toward the chest and hand it off securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the hip; Require direct supervision with the cable outside the shoulder and stop for elbow pressure
Quality criteria: Rest the free hand on the hip. Require direct supervision with the cable outside the shoulder and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Rest the free hand on the hip. Use the middle part of extension.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with the cable outside the shoulder and stop for elbow pressure.
Prerequisites: Understand the stop signal. Require direct supervision with the cable outside the shoulder and stop for elbow pressure.
Fallback: Use the middle part of extension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front three quarter angle. Left hand on hip in all panels, only right hand extends from bent elbow to forward straight arm then back to chest against cable from behind.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (136,'gym_cable_press');

COMMIT;
