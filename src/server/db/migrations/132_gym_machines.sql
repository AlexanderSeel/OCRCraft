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
  ('cycle cross trainer','d512c59f18938d4f172ca9c1e3f7d75ed11eac445fd85ac6fb2778a16116b8b0','2331','external-elliptical-machine',NULL,'catalog','resistance-band','low'),
  ('dumbbell incline alternate press','67bd5e1c6d089bb1c8fd5858c9bd13d6a082d5767c38d38616e32f6f4073208a','3545','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline biceps curl','247f8036063d98c763d3688405cedda2cb908348946f799a2f19252c4f83bec4','0294','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline breeding','5474010e36cd199324ed055ef0ea037bb86611d5487b3f0764153101b6a21b17','0316','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline fly','122ef800d5066a11625c1af03cc133248646ff1000cf58afcaaeeb27f3a19d70','0319','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline fly on exercise ball','718d38ff1504419998a31c1aa5b0cd16ddcccf7aa1438a25a6539d50c4323e39','1277','external-dumbbell,external-incline-bench,external-stability-ball',NULL,'approved','kettlebell','high'),
  ('dumbbell incline hammer curl','bce70ee2f89efbc2e91b0373a4fc3e5d8221585eca5bb557b926d41679b41e1e','0317','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline hammer press','b4d4dc137f441e3233e93566a86351ee53d1d194c9f3fe240cff815d49128a20','0321','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline one arm fly','3f378f79a33f48b059ae0e81d17b7215799a0b1cf670787c27d9ea331b05b99b','1279','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline one arm hammer press','6abc741f9b16b9a7350f87c42623b9804cfe8c85158229b0163cdc100a166cd1','1619','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline palm-in press','0a3597e5426d6fd93fc4f4754ac6bf2639ff97e6d0625cc225cad05b8b28c262','0324','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline raise','5e0da6bdac23d628f8c2939832453ad2bf9abe10b4ffda11f92c94f40f2300ea','0325','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline rear lateral raise','3f09d26222680a7a2c706e131fe827da64795b619881dd74bd1d92bd3148937b','0326','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline row','b328842ee6384bfb3ed9dc3ee5bc8a6fbc5069540afd761612255818424cbb99','0327','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline shoulder raise','72df5a8d021c1ee415a4e021f0da7ab4c1460c379a249d2b8a296ecede91ea9b','0328','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline shrug','448ed0f6d4111d722893ac268ea14bd50944e14d4e93804599a2be27f52d9db4','0329','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline triceps extension','6091056d7e15e2a169028908bf27f2e2ff1dec6b2ee6be6e4c7e0bc5bdf5d874','0330','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline twisted flyes','e3181ae215cd7ee1003fd7875a2b7a46b0381a6bc2536e4065b89d76acbdb744','0331','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell incline two arm extension','dbd6563ebee063a2df6347f7da7245ba667defc1e0bda3e1d8d195f2f29aa46c','1733','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm incline chest press','96d01218437c872b8c915991771a7c7974ede9c099c406fd25073819e007e835','1281','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell palms in incline bench press','ac1beb11971807c48cb9ebacd805d05b141d8c5da5d65aebc56ee783bbd69ae5','1623','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse grip incline bench one arm row','9b28cae2f4b22af97665981ecdebc1e05524025686be0bb9cfb60a1cb9805af8','1330','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse grip incline bench two arm row','c1b572d21dc7e12120239722276eb058cc55eb8c3976e581994d1039b77ed61d','1331','external-dumbbell,external-incline-bench',NULL,'approved','kettlebell','low'),
  ('glute-ham raise','505ea11958715d0e7c990076f3133e6827d601e66d4b16fa162322f9c4d156ad','3193','external-ghd',NULL,'catalog','external-body-weight','low'),
  ('hack calf raise','0d59743fac998bed5e7aa50565b927f49b4cc54afed254f7fe2a6a6a212ddd68','1383','external-sled-machine',NULL,'catalog','sled','low'),
  ('hack one leg calf raise','1c7d87344d1713e4778ab8d7c1010827d80964a25814b428080edc56b98ed096','1384','external-sled-machine',NULL,'catalog','sled','low'),
  ('hyperextension','79caa05d3c647089c43888a0e5a8f5cc38c05e931e4c01745fe9c5136e4dd302','0489','external-back-extension',NULL,'catalog','external-body-weight','low'),
  ('hyperextension (on bench)','a63a3c140070aec7f1c153c42416a9a58cc660ee125c2d396a30cbcbaf49cda0','0488','external-back-extension',NULL,'catalog','external-body-weight','low'),
  ('sled 45 degrees one leg press','17f391e57d95348e220c7907cfd1802c80a4908b545884174bb1b99dfd2abc03','1425','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled 45° leg press (side pov)','ffa3d3ddb060b08ff68d0dacad0a754384efe368af764fc1c2829bc9799cecd3','1463','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled 45в° calf press','51bb2d7e293293478305e1282eda78cbb433869f68cceb7148d5c2cc1371aa1c','0738','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled 45в° leg press (back pov)','bceab15982cb20bf162532cab4c2d27743393cff9e148bd21a37db50c2aa0f97','1464','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled 45в° leg wide press','56fafd77dba012dbf17e42cdce1c0a3013b5c70a8cab511ecf24ac7749543721','0739','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled calf press on leg press','ee0296d3297db21f97a493c86da98b30ddebb65e7c760d073ced5514793e2a06','1391','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled forward angled calf raise','7e2a0568758543c63fd9a37859a2da3e2bee1dc11e2d425c0e0ef802f60d08a4','0742','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled hack squat','73aed5e4a7bfbc063d08d7627d33cd4e120f6256f51603a6e0c52fa8c5ca9949','0741','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled lying calf press','53752bec09fdc349547be7e60307e2aa94312b0b87ce2258b085332c801a6ce3','2334','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled lying squat','5a93744ee03df06d85641bcbd354826ce2d68f20e26ffd79369bc5cd1dc3d15d','0744','external-sled-machine',NULL,'catalog','sled','low'),
  ('sled one leg calf press on leg press','0a9b0f77a106b9437a5a87b168c35473748c6df01d61abe5f2f1f4fe42505d04','1392','external-sled-machine',NULL,'catalog','sled','low'),
  ('stationary bike walk','eedf82285246348256f87e6880836b3b0df1df3e00af69b763c326513d1b223d','0798','external-stationary-bike',NULL,'catalog','resistance-band','low'),
  ('triple style sled one leg calf press on leg press','383f56788cc87ab7db4ebfafb478cb1b877271404917d618df5b629dc20a1d8f','Dx2RIva','external-sled-machine',NULL,'catalog','sled','low'),
  ('walking on incline treadmill','e94d7e030fd870e062277e28a2557e74160dab78729f2d7156efe9e9dddf1426','3666','external-treadmill',NULL,'catalog','resistance-band','low')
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
  ('dumbbell incline hammer press','dumbbell incline palm-in press','Hammergriff und neutraler Griff bezeichnen hier denselben Druckweg mit zwei parallelen Kurzhanteln bei gleicher Neigung.'),
  ('dumbbell incline hammer press','dumbbell palms in incline bench press','Beide Fassungen zeigen parallele Kurzhanteln und dieselbe Druckbahn ab Schulterhöhe.'),
  ('dumbbell incline raise','dumbbell incline shoulder raise','Beide Anleitungen drücken zwei Kurzhanteln von der Schulterlinie über Kopf. Ein separates Schulterzucken findet sich nur in der eigenen Shrug-Karte.'),
  ('hyperextension','hyperextension (on bench)','Beide Varianten nutzen die Hyperextensionsbank mit Fußsicherung und strecken aus der Hüfte bis zur Körperlinie.'),
  ('sled 45° leg press (side pov)','sled 45в° leg press (back pov)','Seiten- und Rückansicht zeigen die gleiche beidbeinige Schlittenpresse mit schulterbreitem Stand. Die widersprüchlichen Startwinkel werden durch eine individuelle Sitzeinstellung ersetzt.'),
  ('sled one leg calf press on leg press','triple style sled one leg calf press on leg press','Die Intensitätsbezeichnung fügt der Wadenpresse keinen weiteren Bewegungsablauf hinzu.')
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
  ('cross','2331','cycle cross trainer','d512c59f18938d4f172ca9c1e3f7d75ed11eac445fd85ac6fb2778a16116b8b0',16,'main','endurance','general','endurance','push,pull','quadriceps,glutes,calves,hamstrings','alternating','sagittal',1,'external-elliptical-machine','low','medium','low'),
  ('bike','0798','stationary bike walk','eedf82285246348256f87e6880836b3b0df1df3e00af69b763c326513d1b223d',16,'main','endurance','general','endurance','push','quadriceps,glutes,hamstrings,calves','alternating','sagittal',1,'external-stationary-bike','low','medium','low'),
  ('walk','3666','walking on incline treadmill','e94d7e030fd870e062277e28a2557e74160dab78729f2d7156efe9e9dddf1426',16,'main','endurance','general','endurance','walk','calves,glutes,quadriceps,hamstrings','locomotion','sagittal',1,'external-treadmill','low','medium','low'),
  ('curl','0294','dumbbell incline biceps curl','247f8036063d98c763d3688405cedda2cb908348946f799a2f19252c4f83bec4',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','medium','low'),
  ('hammer','0317','dumbbell incline hammer curl','bce70ee2f89efbc2e91b0373a4fc3e5d8221585eca5bb557b926d41679b41e1e',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','medium','low'),
  ('shrug','0329','dumbbell incline shrug','448ed0f6d4111d722893ac268ea14bd50944e14d4e93804599a2be27f52d9db4',16,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','medium','low'),
  ('row','0327','dumbbell incline row','b328842ee6384bfb3ed9dc3ee5bc8a6fbc5069540afd761612255818424cbb99',16,'main','strength','strength','strength','pull','upper-back,lats,biceps','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','medium','low'),
  ('under','1331','dumbbell reverse grip incline bench two arm row','c1b572d21dc7e12120239722276eb058cc55eb8c3976e581994d1039b77ed61d',18,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('one','1330','dumbbell reverse grip incline bench one arm row','9b28cae2f4b22af97665981ecdebc1e05524025686be0bb9cfb60a1cb9805af8',18,'main','strength','strength','strength','pull,brace','upper-back,lats,biceps,core','unilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('rear','0326','dumbbell incline rear lateral raise','3f09d26222680a7a2c706e131fe827da64795b619881dd74bd1d92bd3148937b',18,'main','strength','strength','strength','pull','rear-delts,upper-back,shoulders','bilateral','transverse',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('incline','0316','dumbbell incline breeding','5474010e36cd199324ed055ef0ea037bb86611d5487b3f0764153101b6a21b17',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('neutral','0321','dumbbell incline hammer press','b4d4dc137f441e3233e93566a86351ee53d1d194c9f3fe240cff815d49128a20',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('alternate','3545','dumbbell incline alternate press','67bd5e1c6d089bb1c8fd5858c9bd13d6a082d5767c38d38616e32f6f4073208a',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','alternating','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('sided','1619','dumbbell incline one arm hammer press','6abc741f9b16b9a7350f87c42623b9804cfe8c85158229b0163cdc100a166cd1',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('palm','1281','dumbbell one arm incline chest press','96d01218437c872b8c915991771a7c7974ede9c099c406fd25073819e007e835',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('high','0325','dumbbell incline raise','5e0da6bdac23d628f8c2939832453ad2bf9abe10b4ffda11f92c94f40f2300ea',18,'main','strength','strength','strength','push','shoulders,triceps,upper-back','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('extend','0330','dumbbell incline triceps extension','6091056d7e15e2a169028908bf27f2e2ff1dec6b2ee6be6e4c7e0bc5bdf5d874',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('short','1733','dumbbell incline two arm extension','dbd6563ebee063a2df6347f7da7245ba667defc1e0bda3e1d8d195f2f29aa46c',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('fly','0319','dumbbell incline fly','122ef800d5066a11625c1af03cc133248646ff1000cf58afcaaeeb27f3a19d70',18,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('flyone','1279','dumbbell incline one arm fly','3f378f79a33f48b059ae0e81d17b7215799a0b1cf670787c27d9ea331b05b99b',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','unilateral','transverse',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('turn','0331','dumbbell incline twisted flyes','e3181ae215cd7ee1003fd7875a2b7a46b0381a6bc2536e4065b89d76acbdb744',18,'main','strength','strength','strength','push,rotate','chest,shoulders,forearms-grip','bilateral','multiplanar',1,'external-dumbbell,external-incline-bench','low','high','low'),
  ('hold','1277','dumbbell incline fly on exercise ball','718d38ff1504419998a31c1aa5b0cd16ddcccf7aa1438a25a6539d50c4323e39',18,'main','strength','strength','strength','push,brace','chest,shoulders,core','bilateral','transverse',1,'external-incline-bench,external-stability-ball','low','high','high'),
  ('ghd','3193','glute-ham raise','505ea11958715d0e7c990076f3133e6827d601e66d4b16fa162322f9c4d156ad',18,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,core,lower-back','bilateral','sagittal',1,'external-ghd','low','high','low'),
  ('extension','0489','hyperextension','79caa05d3c647089c43888a0e5a8f5cc38c05e931e4c01745fe9c5136e4dd302',18,'main','strength','strength','strength','hinge','lower-back,glutes,hamstrings','bilateral','sagittal',1,'external-back-extension','low','high','low'),
  ('hack','0741','sled hack squat','73aed5e4a7bfbc063d08d7627d33cd4e120f6256f51603a6e0c52fa8c5ca9949',18,'main','strength','strength','strength','squat','quadriceps,glutes,hamstrings','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('press','1463','sled 45° leg press (side pov)','ffa3d3ddb060b08ff68d0dacad0a754384efe368af764fc1c2829bc9799cecd3',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('single','1425','sled 45 degrees one leg press','17f391e57d95348e220c7907cfd1802c80a4908b545884174bb1b99dfd2abc03',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','unilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('wide','0739','sled 45в° leg wide press','56fafd77dba012dbf17e42cdce1c0a3013b5c70a8cab511ecf24ac7749543721',18,'main','strength','strength','strength','push,squat','glutes,quadriceps,adductors','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('lying','0744','sled lying squat','5a93744ee03df06d85641bcbd354826ce2d68f20e26ffd79369bc5cd1dc3d15d',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('calves','1383','hack calf raise','0d59743fac998bed5e7aa50565b927f49b4cc54afed254f7fe2a6a6a212ddd68',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('calfone','1384','hack one leg calf raise','1c7d87344d1713e4778ab8d7c1010827d80964a25814b428080edc56b98ed096',18,'main','strength','strength','strength','push','calves,ankles-feet','unilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('lean','0742','sled forward angled calf raise','7e2a0568758543c63fd9a37859a2da3e2bee1dc11e2d425c0e0ef802f60d08a4',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('ankle','0738','sled 45в° calf press','51bb2d7e293293478305e1282eda78cbb433869f68cceb7148d5c2cc1371aa1c',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('combo','1391','sled calf press on leg press','ee0296d3297db21f97a493c86da98b30ddebb65e7c760d073ced5514793e2a06',18,'main','strength','strength','strength','push','calves,quadriceps,glutes','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('horizontal','2334','sled lying calf press','53752bec09fdc349547be7e60307e2aa94312b0b87ce2258b085332c801a6ce3',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-sled-machine','low','high','low'),
  ('unilateral','1392','sled one leg calf press on leg press','0a9b0f77a106b9437a5a87b168c35473748c6df01d61abe5f2f1f4fe42505d04',18,'main','strength','strength','strength','push','calves,ankles-feet','unilateral','sagittal',1,'external-sled-machine','low','high','low')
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
  ('cross','de','Gleichmäßiges Treten am Sitz-Crosstrainer','Die Ausdauer mit ruhigem Wechsel der Beine aufbauen','Am stillstehenden Sitz-Crosstrainer den Sitz passend einstellen und die Füße mittig auf die Pedale stellen und die Griffe fassen.','Die Pedale abwechselnd in gleichmäßigem Rhythmus bei geringem Widerstand bewegen.','Langsamer werden und die Pedale vollständig anhalten bevor die Füße abgesetzt werden.','Das Becken bleibt ruhig auf dem Sitz','Nur unter direkter Aufsicht nach Einweisung in den Gerätestopp üben und bei rutschenden Füßen anhalten','Sehr kurz und langsam treten','Die ruhige Tretzeit leicht verlängern'),
  ('cross','en','Steady pedalling on a seated cross trainer','Build endurance with smooth alternating leg action','Adjust the seat on the stopped recumbent cross trainer and centre the feet on the pedals and take the handles.','Alternate pedals at a steady rhythm against low resistance.','Gradually slow down and bring the pedals to a complete stop before stepping off.','Keep the pelvis steady on the seat','Require direct supervision and instruction on stopping the machine first and stop if feet slip','Pedal slowly for a short interval','Extend the steady interval slightly'),
  ('bike','de','Ruhiges Radfahren am Fahrradergometer','Die Grundlagenausdauer bei gleichmäßigem Tritt fördern','Am stillstehenden Fahrradergometer die Sattelhöhe mit leichter Kniebeugung am unteren Pedal einstellen und beide Hände an den Lenker legen.','Mit leichtem Widerstand rund treten und dabei ruhig weiteratmen.','Das Tempo allmählich senken und erst bei stillstehenden Pedalen absteigen.','Die Knie folgen der Fußrichtung','Unter direkter Aufsicht erst nach sicherem Aufstieg und Stopp üben und bei Schwindel anhalten','Den Widerstand verringern','Die lockere Fahrt leicht verlängern'),
  ('bike','en','Easy stationary cycling','Build aerobic endurance at a steady cadence','On a stopped stationary bike adjust the saddle for a slight knee bend at the bottom of the pedal stroke and place both hands on the bars.','Pedal smoothly against light resistance while breathing freely.','Slow down gradually and dismount only after the pedals stop.','Track the knees in line with the feet','Require direct supervision and a secure mount and stop first and stop for dizziness','Reduce resistance','Extend the easy ride slightly'),
  ('walk','de','Gehen mit geringer Steigung am Laufband','Die Gehausdauer bei geringer Steigung verbessern','Am stehenden Laufband den Sicherheitsclip anlegen und von den Seitenflächen aus den langsamen Start nach Geräteeinweisung auslösen.','Vorsichtig auf das langsam laufende Band treten und bei geringer Steigung mit kurzen Schritten mittig gehen.','Steigung und Tempo senken und das Band ganz anhalten bevor der Clip gelöst wird.','Der Blick bleibt nach vorne gerichtet','Nur unter direkter Aufsicht nach geübtem Notstopp gehen und bei unsicherem Schritt sofort anhalten','Ohne Steigung gehen','Die Gehzeit leicht verlängern'),
  ('walk','en','Low-incline treadmill walking','Improve walking endurance on a gentle slope','Attach the safety clip on the stopped treadmill and start at low speed from the side rails as instructed for the machine.','Step carefully onto the slow belt and walk centrally with short steps on a gentle incline.','Reduce incline and speed and stop the belt completely before removing the clip.','Look straight ahead','Require direct supervision and a rehearsed emergency stop first and stop immediately for unsteady steps','Walk without incline','Extend walking time slightly'),
  ('curl','de','Beidarmiger Untergriffcurl im Schrägsitz','Die Ellenbogen mit angelehntem Rücken beugen','Auf der verriegelten Schrägbank mit festen Füßen zurücklehnen und zwei leichte Kurzhanteln seitlich mit Handflächen nach vorn halten.','Die Oberarme ruhig hängen lassen und beide Hanteln zu den Schultern beugen.','Die Unterarme kontrolliert bis kurz vor die volle Streckung senken.','Die Schultern bleiben an der Lehne','Unter direkter Aufsicht nach sicherem Untergriff im Sitzen üben und bei Schulterzug stoppen','Weniger weit zurücklehnen','Die Rückkehr verlangsamen'),
  ('curl','en','Two-arm underhand incline curl','Flex the elbows with the back supported','Recline on a locked incline bench with feet planted and hold two light dumbbells at the sides with palms forward.','Let the upper arms hang still and curl both weights toward the shoulders.','Lower the forearms with control to just short of full extension.','Keep shoulders against the pad','Require direct supervision and a secure seated underhand grip first and stop for shoulder strain','Recline less','Slow the return'),
  ('hammer','de','Beidarmiger Hammercurl im Schrägsitz','Die Unterarme mit neutralem Griff anheben','An die verriegelte Schrägbank lehnen und mit festen Füßen je eine leichte Kurzhantel neben dem Körper mit Handfläche nach innen halten.','Beide Ellenbogen gleichzeitig beugen und die Daumen zu den Schultern führen.','Die Hanteln parallel und ohne Schwung zurück neben den Körper senken.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht erst nach sicherem Neutralgriff üben und bei Schwingen stoppen','Ohne Hanteln beugen','Oben kurz halten'),
  ('hammer','en','Two-arm incline hammer curl','Raise the forearms with a neutral grip','Recline on a locked incline bench with feet planted and hold one light dumbbell at each side with palms inward.','Bend both elbows together and bring thumbs toward the shoulders.','Lower the weights in parallel without swinging until beside the body.','Keep wrists straight','Require direct supervision and a secure neutral grip first and stop for swinging','Curl without weights','Pause briefly at the top'),
  ('shrug','de','Schulterheben mit langen Armen im Schrägsitz','Die Schultern bei gestütztem Rücken anheben','An der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln neben dem Sitz halten.','Beide Schultern bei langen Armen leicht zu den Ohren ziehen.','Langsam absenken und die Hanteln ruhig neben dem Sitz halten.','Der Kopf bleibt auf der Lehne','Nur unter direkter Aufsicht nach sicherem Halten üben und bei Nackendruck stoppen','Ohne Hanteln heben','Die Schultern oben kurz halten'),
  ('shrug','en','Long-arm incline seated shrug','Elevate the shoulders with the back supported','Recline on a locked incline bench with feet planted and hold two light dumbbells beside the seat.','Raise both shoulders slightly toward the ears with arms long.','Lower slowly and hold the weights still beside the seat.','Rest the head on the pad','Require direct supervision and a secure hold first and stop for neck pressure','Shrug without weights','Pause briefly at the top'),
  ('row','de','Kurzhantelrudern mit Bruststütz im Neutralgriff','Die Schulterblätter beim Rudern zusammenführen','Zur Lehne der verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln unter den Schultern im Neutralgriff halten.','Mit Handflächen zueinander beide Ellenbogen zurückziehen und die Hanteln zu den Rippen führen.','Langsam zu langen Armen unter den Schultern zurückkehren.','Die Brust bleibt am Polster','Unter direkter Aufsicht nach Prüfung der Bodenfreiheit üben und bei Schulterhochzug stoppen','Ohne Hanteln rudern','Den Zug oben kurz halten'),
  ('row','en','Chest-supported neutral dumbbell row','Draw the shoulder blades together during a row','Sit facing the locked incline bench backrest with chest supported and feet planted and hold two light dumbbells below the shoulders in a neutral grip.','With palms facing each other draw both elbows back to bring the weights to the ribs.','Slowly return to long arms below the shoulders.','Keep the chest against the pad','Check floor clearance under direct supervision first and stop if shoulders shrug','Row without weights','Pause briefly at the top'),
  ('under','de','Beidarmiges Rudern im Untergriff an der Schrägbank','Den Rücken mit eng geführten Ellenbogen kräftigen','Zur verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln im Untergriff unter den Schultern halten.','Mit nach vorn gerichteten Handflächen beide Hanteln dicht an den Seiten zu den unteren Rippen ziehen.','Langsam absenken und den Brustkontakt zur Lehne halten.','Die Handgelenke bleiben gerade','Nur einzeln unter direkter Aufsicht nach stabilem Neutralgriff üben und bei Zug im Ellenbogen stoppen','Den Neutralgriff wählen','Die Ellenbogen hinten kurz halten'),
  ('under','en','Two-arm underhand incline bench row','Strengthen the back with elbows close','Sit facing a locked incline bench with chest supported and feet planted and hold two light dumbbells below the shoulders in an underhand grip.','With palms forward draw both weights close along the sides toward the lower ribs.','Lower slowly while keeping the chest against the pad.','Keep wrists straight','Practice individually under direct supervision after a stable neutral grip and stop for elbow strain','Use a neutral grip','Pause briefly with elbows back'),
  ('one','de','Einarmiges Rudern mit Handstütz an der Schrägbank','Den Rücken beim einseitigen Zug stabil halten','Neben der verriegelten Schrägbank mit beiden Füßen fest stehen und eine Hand auf der Lehne abstützen und die andere mit einer leichten Kurzhantel im Obergriff hängen lassen.','Die Hantel mit körpernahem Ellenbogen zu den Rippen ziehen und die Hüften gerade halten.','Die Hantel ruhig absenken und nach sicherer Ablage wechseln.','Die Stützhand rutscht nicht','Nur einzeln unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei Drehung stoppen','Ohne Hantel rudern','Die Rückkehr verlangsamen'),
  ('one','en','Single-arm overhand row with incline bench support','Stabilize the back during a one-sided pull','Stand next to a locked incline bench with feet planted and one hand braced on the backrest and let a light dumbbell hang in the other hand with an overhand grip.','Draw the weight to the ribs with elbow close and hips square.','Lower smoothly and change sides after setting down securely.','Keep the support hand from slipping','Practice individually under direct supervision after a secure hinge and stop for rotation','Row without a weight','Slow the return'),
  ('rear','de','Seitheben nach hinten mit Bruststütz auf der Schrägbank','Die hinteren Schultern beim seitlichen Öffnen kräftigen','Mit festen Füßen die Brust auf die Lehne der verriegelten Schrägbank legen und zwei leichte Kurzhanteln mit Handflächen zueinander unter den Schultern halten.','Die leicht gebeugten Arme seitlich öffnen und unterhalb der Schulterlinie stoppen.','Im Bogen langsam nach unten zurückführen.','Der Nacken bleibt lang','Nur einzeln unter direkter Aufsicht nach freier Armöffnung üben und bei Schulterdruck stoppen','Ohne Hanteln öffnen','Die Rückkehr verlangsamen'),
  ('rear','en','Chest-supported incline rear delt raise','Strengthen the rear shoulders through a lateral opening','Plant the feet and rest the chest on a locked incline bench backrest with two light dumbbells hanging below the shoulders and palms facing each other.','Open the slightly bent arms sideways and stop below the shoulder line.','Slowly reverse the arc downward.','Keep the neck long','Practice individually under direct supervision after free arm opening and stop for shoulder pressure','Open without weights','Slow the return'),
  ('incline','de','Beidarmiges Kurzhanteldrücken im Obergriff auf der Schrägbank','Die Brust mit gleichzeitiger Armstreckung kräftigen','Mit festen Füßen auf der verriegelten Schrägbank anlehnen und zwei leichte Kurzhanteln im Obergriff über der Brust übernehmen.','Mit Handflächen zu den Füßen die Hanteln seitlich bis knapp über die obere Brust senken.','Gleichzeitig hochdrücken und gesichert übergeben.','Die Unterarme bleiben unten senkrecht','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Drücken in flacher Lage üben und bei Kippen stoppen','Ohne Hanteln drücken','Das Absenken verlangsamen'),
  ('incline','en','Overhand two-dumbbell incline press','Strengthen the chest with a simultaneous press','Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest in an overhand grip.','With palms toward the feet lower just above either side of the upper chest.','Press up together and hand off securely.','Keep forearms vertical at the bottom','Practice individually with direct spotting and handoff after secure flat pressing and stop for tipping','Press without weights','Slow the descent'),
  ('neutral','de','Schrägbankdrücken mit zwei Kurzhanteln im Neutralgriff','Die Druckbewegung mit parallelen Griffen stabilisieren','Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen zwei leichte Kurzhanteln neben der oberen Brust mit Handflächen zueinander übernehmen.','Beide Hanteln gleichmäßig hochdrücken und über der Brust ruhig halten.','Mit körpernahen Ellenbogen senken und gesichert übergeben.','Die Griffe bleiben parallel','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Schulterdruck abbrechen','Ein kürzeres Stück drücken','Oben kurz stabilisieren'),
  ('neutral','en','Neutral-grip two-dumbbell incline press','Stabilize the press with parallel grips','Recline on a locked incline bench with feet planted and accept two light dumbbells beside the upper chest with palms facing each other.','Press evenly up and steady both weights above the chest.','Lower with elbows near the sides and hand off securely.','Keep handles parallel','Practice individually with direct spotting and handoff after a secure neutral grip and stop for shoulder pressure','Shorten the press','Steady briefly at the top'),
  ('alternate','de','Wechselndes Kurzhanteldrücken auf der Schrägbank','Den Rumpf bei wechselnder Armstreckung stabilisieren','Auf der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Obergriff neben der oberen Brust übernehmen.','Eine Hantel gerade hochdrücken und die andere ruhig seitlich an der Brust halten.','Kontrolliert zurückkehren und erst dann die andere Seite drücken und anschließend gesichert übergeben.','Beide Schultern bleiben an der Lehne','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem beidarmigem Drücken üben und bei Rumpfdrehung stoppen','Die Bewegung ohne Hanteln üben','Zwischen den Seiten kurz halten'),
  ('alternate','en','Alternating incline dumbbell press','Stabilize the trunk as arms alternate','Recline on a locked incline bench with feet planted and accept two light dumbbells in an overhand grip beside the upper chest.','Press one weight straight up while holding the other beside the chest.','Return under control before pressing the other side and finish with a secure handoff.','Keep both shoulders against the pad','Practice individually with direct spotting and handoff after a stable two-arm press and stop for trunk rotation','Rehearse without weights','Pause between sides'),
  ('sided','de','Einarmiges Schrägbankdrücken mit neutralem Griff','Einseitigen Druck mit nah geführtem Ellenbogen steuern','Auf der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche nach innen neben der Brust übernehmen.','Die Hantel mit körpernahem Ellenbogen über die Brust drücken und die freie Hand am Polster halten.','Langsam absenken und nach gesicherter Übergabe wechseln.','Der Kopf bleibt auf der Lehne','Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Neutralgriff üben und bei Kippen stoppen','Ohne Hantel drücken','Das Absenken verlangsamen'),
  ('sided','en','Single-arm neutral incline press','Control one-sided pressure with the elbow tucked','Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm facing inward.','Press above the chest with the elbow close and keep the empty hand on the pad.','Lower slowly and change sides after a secure handoff.','Keep the head against the pad','Practice individually with direct spotting and handoff after a stable two-arm neutral press and stop for tipping','Press without a weight','Slow the descent'),
  ('palm','de','Einarmiges Schrägbankdrücken im Obergriff','Die Brust bei stabiler Gegenposition kräftigen','Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche zu den Füßen seitlich an der Brust übernehmen.','Mit leicht geöffnetem Ellenbogen nach oben drücken und beide Schultern aufliegen lassen.','Die Hantel zur Brustseite senken und nach gesicherter Übergabe wechseln.','Die Hand bleibt über dem Ellenbogen','Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Obergriff üben und bei Drehung abbrechen','Den Weg ohne Hantel proben','Am oberen Punkt kurz halten'),
  ('palm','en','Single-arm overhand incline chest press','Strengthen the chest with a stable opposite side','Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm toward the feet.','Press upward with the elbow slightly open and both shoulders supported.','Lower beside the chest and change sides after a secure handoff.','Keep the hand above the elbow','Practice individually with direct spotting and handoff after a stable two-arm overhand press and stop for rotation','Rehearse without a weight','Pause briefly at the top'),
  ('high','de','Schulterdrücken mit Kurzhanteln im Schrägsitz','Die Arme bei gestütztem Rücken über Kopf strecken','Auf einer steil eingestellten verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln auf Schulterhöhe mit Handflächen nach vorn übernehmen.','Beide Arme gleichmäßig über Kopf strecken und dabei ausatmen.','Langsam auf Schulterhöhe zurückkehren und gesichert übergeben.','Die Rippen bleiben über dem Becken','Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfbewegung üben und bei Rücklage abbrechen','Ohne Hanteln strecken','Oben kurz stabilisieren'),
  ('high','en','Incline seated dumbbell overhead press','Extend the arms overhead with back support','Recline on a steep locked incline bench with feet planted and accept two light dumbbells at shoulder level with palms forward.','Extend both arms overhead evenly while exhaling.','Return slowly to shoulder height and hand off securely.','Keep ribs over the pelvis','Practice individually with direct spotting and handoff after free overhead motion and stop for backward arching','Reach up without weights','Steady briefly at the top'),
  ('extend','de','Trizepsstrecken über Kopf im Schrägsitz mit zwei Kurzhanteln','Die Ellenbogen bei langen Oberarmen strecken','An einer steilen verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Parallelgriff über Kopf übernehmen.','Die Oberarme aufrecht lassen und die Ellenbogen leicht beugen und die Hanteln mit deutlichem Kopfabstand führen.','Zur Streckung zurückkehren und gesichert übergeben.','Die Ellenbogen behalten ihren Abstand','Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Armhebung üben und bei geringem Kopfabstand sofort stoppen','Ohne Hanteln strecken','Die Beugung verlangsamen'),
  ('extend','en','Seated incline overhead two-dumbbell extension','Extend the elbows with upper arms upright','Recline against a steep locked incline bench with feet planted and accept two light dumbbells overhead in a neutral grip.','Keep upper arms upright and bend the elbows slightly with the weights well clear of the head.','Return to extension and hand off securely.','Maintain elbow spacing','Practice individually with direct spotting and handoff after a stable overhead reach and stop immediately for reduced head clearance','Extend without weights','Slow the bending phase'),
  ('short','de','Enges Kurzhanteldrücken vor der Brust im Schrägsitz','Die Arme mit eng geführten Ellenbogen ausstrecken','An einer verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln dicht nebeneinander vor der Brust übernehmen.','Mit nahen Ellenbogen beide Hanteln zusammen über die Brust drücken und die Ellenbogen weich lassen.','Ruhig zur Brustmitte zurückkehren und gesichert übergeben.','Die Hanteln bleiben nahe beieinander','Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Kippen stoppen','Nur den Weg ohne Hanteln üben','Am Umkehrpunkt kurz halten'),
  ('short','en','Close dumbbell incline press from the chest','Extend both arms with elbows near the sides','Recline on a locked incline bench with feet planted and accept two light dumbbells close together in front of the chest.','With elbows tucked press both weights together over the chest leaving elbows soft.','Return smoothly to the centre of the chest and hand off securely.','Keep the weights close together','Practice individually with direct spotting and handoff after a stable neutral grip and stop for tipping','Trace the path without weights','Pause at the reversal'),
  ('fly','de','Fliegende mit zwei Kurzhanteln im Schrägsitz','Die Brust beim Schließen der Arme kräftigen','Auf einer verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.','Die leicht gebeugten Arme seitlich ein kurzes Stück öffnen und deutlich oberhalb der Schulterlinie stoppen.','Im Bogen zur Mitte zurückkehren und gesichert übergeben.','Der Ellenbogenwinkel bleibt gleich','Nur einzeln mit direkter Sicherung und Übergabe nach freier Öffnung ohne Last üben und bei Schulterdruck abbrechen','Den Bogen ohne Hanteln üben','Langsamer öffnen'),
  ('fly','en','Two-dumbbell incline fly','Strengthen the chest while closing the arms','Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.','Open the slightly bent arms a short way sideways stopping well above shoulder level.','Return in an arc to the centre and hand off securely.','Keep the elbow angle steady','Practice individually with direct spotting and handoff after free unloaded opening and stop for shoulder pressure','Rehearse the arc without weights','Open more slowly'),
  ('flyone','de','Einarmige Fliegende im Schrägsitz','Den Rumpf gegen die einseitige Öffnung stabilisieren','Auf der verriegelten Schrägbank mit festen Füßen anlehnen und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.','Den leicht gebeugten Arm ein kleines Stück seitlich öffnen und beide Schultern an der Lehne lassen.','Die Hantel im Bogen über die Brust zurückführen und nach gesicherter Übergabe wechseln.','Das Becken bleibt mittig','Nur einzeln mit direkter Sicherung und Übergabe nach sicherer beidarmiger Öffnung üben und bei Rumpfdrehung stoppen','Ohne Hantel öffnen','Das Schließen verlangsamen'),
  ('flyone','en','Single-arm incline fly','Stabilize the trunk against a one-sided opening','Recline on a locked incline bench with feet planted and accept one light dumbbell over one side of the chest with the empty hand on the pad.','Open the slightly bent arm a small way sideways keeping both shoulders against the pad.','Arc the weight back over the chest and change sides after a secure handoff.','Keep the pelvis centred','Practice individually with direct spotting and handoff after a secure two-arm fly and stop for trunk rotation','Open without the weight','Slow the closing arc'),
  ('turn','de','Fliegende mit kleiner Griffdrehung im Schrägsitz','Das seitliche Öffnen mit einer Unterarmdrehung verbinden','An die verriegelte Schrägbank lehnen und bei festen Füßen zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.','Beide Arme leicht gebeugt ein wenig seitlich öffnen und die Handflächen etwas zu den Füßen drehen.','Beim Schließen wieder zueinander drehen und gesichert übergeben.','Die Handgelenke bleiben gerade','Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schulterdruck stoppen','Die Drehung weglassen','Die Rückdrehung verlangsamen'),
  ('turn','en','Incline dumbbell fly with a small grip turn','Combine lateral opening with forearm rotation','Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.','Open both slightly bent arms a little sideways and turn palms slightly toward the feet.','Turn palms toward each other again while closing and hand off securely.','Keep wrists straight','Practice individually with direct spotting and handoff after stable opening without rotation and stop for shoulder pressure','Omit the turn','Slow the return rotation'),
  ('hold','de','Ball zusammendrücken im gestützten Schrägsitz','Spannung der Brustmuskulatur ohne instabile Sitzfläche aufbauen','Mit Rücken und Becken auf der verriegelten Schrägbank und festen Füßen einen großen leichten Gymnastikball vor der Brust zwischen beiden Händen halten.','Mit leicht gebeugten Ellenbogen von beiden Seiten sanft gegen den Ball drücken und weiteratmen.','Den Druck lösen und den Ball vor der Brust sichern.','Der Ball bleibt in den Händen','Nur einzeln unter direkter Aufsicht nach stabilem Sitz üben und bei Abrutschen des Balls stoppen','Mit weniger Druck beginnen','Einen ruhigen Atemzug halten'),
  ('hold','en','Supported incline stability ball chest squeeze','Build chest tension on a stable seat','Rest the back and pelvis on a locked incline bench with feet planted and hold a large light stability ball between both hands in front of the chest.','With elbows slightly bent press gently inward on both sides of the ball while breathing freely.','Release the pressure and steady the ball in front of the chest.','Keep the ball in the hands','Practice individually under direct supervision after a secure seated position and stop if the ball slips','Start with less pressure','Hold for one easy breath'),
  ('ghd','de','Kurzes Beinbeugen am Glute-Ham-Gerät','Die hinteren Oberschenkel bei stabiler Hüfte kräftigen','Am eingestellten Glute-Ham-Gerät die Füße sichern und die Knie am Rundpolster mit leicht angehobenem Rumpf und gekreuzten Armen abstützen.','Mit gestreckter Hüfte die Knie ein wenig öffnen und den Körper als Einheit in Richtung Waagerechte senken.','Die Knie wieder beugen und zur stabilen Ausgangslage zurückkehren.','Die Hüfte bleibt zwischen Knien und Schultern in einer Linie','Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei Durchhängen sofort abbrechen','Nur die Ausgangslage halten','Das Absenken verlangsamen'),
  ('ghd','en','Short glute-ham developer knee curl','Strengthen the hamstrings with hips stable','Secure the feet in an adjusted glute-ham developer with knees supported at the rounded pad and torso slightly raised and arms crossed.','Keep the hips extended and open the knees slightly to lower the body as a unit toward horizontal.','Bend the knees again to return to the stable starting position.','Keep hips in line with knees and shoulders','Practice individually under direct specialist supervision after a secure hold and stop immediately for sagging','Hold only the starting position','Slow the lowering phase'),
  ('extension','de','Hüftstrecken an der Rückenstreckbank','Den Rücken beim Aufrichten aus der Hüfte stabilisieren','Die Oberschenkel an der eingestellten Rückenstreckbank unterhalb der Hüftfalte auflegen und die Füße sichern und Arme vor der Brust kreuzen.','Den Oberkörper bei langem Rücken langsam aus der Hüfte ein Stück absenken.','Aus Hüfte und Gesäß nur bis zur geraden Körperlinie aufrichten.','Den Kopf in Verlängerung des Rückens halten','Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Druck im Rücken stoppen','Weniger weit absenken','Die gerade Linie kurz halten'),
  ('extension','en','Hip extension on a back extension bench','Steady the spine while rising from a hip hinge','Support the thighs below the hip crease on an adjusted back extension bench with feet secured and arms crossed at the chest.','Hinge at the hips to lower the torso a short way with a long spine.','Extend the hips using the glutes only until the body forms a straight line.','Align the head with the spine','Practice individually under direct supervision after a stable hinge and stop for back pressure','Reduce the lowering range','Hold the straight position briefly'),
  ('hack','de','Geführte Hackenschmidt-Kniebeuge am Schlitten','Hüfte und Knie bei gestütztem Rücken strecken','Am leicht eingestellten Hackenschmidt-Schlitten mit geprüften Anschlägen Rücken und Schultern anlegen und beide Füße schulterbreit aufsetzen und die Griffe fassen.','Hüften und Knie gemeinsam beugen und nur so tief gehen wie Becken und Fersen aufliegen.','Über beide Füße hochdrücken und die Knie weich lassen und den Schlitten sichern.','Die Knie folgen der Fußrichtung','Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens stoppen','Die Tiefe verringern','Die Abwärtsbewegung verlangsamen'),
  ('hack','en','Guided hack squat on a sled','Extend hips and knees with back support','Set light resistance and check stops on the hack squat sled then support back and shoulders and place feet shoulder-width apart on the platform and take the handles.','Bend hips and knees together only as far as the pelvis and heels stay supported.','Push up through both feet with knees soft and secure the sled.','Track knees toward the toes','Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts','Reduce depth','Slow the descent'),
  ('press','de','Beidbeinige Beinpresse am 45°-Schlitten','Beide Beine gegen den geführten Schlitten strecken','Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen Rücken und Becken anlegen und beide Füße schulterbreit auf der Platte platzieren und die Griffe fassen.','Die Platte gleichmäßig mit beiden Füßen wegdrücken und vor der vollen Kniestreckung umkehren.','Die Knie bis zur individuell sicheren Tiefe beugen und den Schlitten verriegeln.','Die Fersen bleiben auf der Platte','Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens abbrechen','Den Weg verkürzen','Die Rückkehr verlangsamen'),
  ('press','en','Two-leg 45-degree sled press','Extend both legs against a guided sled','Set light resistance and check stops on the 45-degree sled then brace back and pelvis and place both feet shoulder-width apart on the plate and grasp the handles.','Press the plate away evenly with both feet and reverse before full knee extension.','Bend knees to a secure individual depth and lock the sled.','Keep heels on the plate','Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts','Reduce the range','Slow the return'),
  ('single','de','Einbeinige Beinpresse am 45°-Schlitten','Den Schlitten einseitig bei stabilem Becken bewegen','Am für Einzelbeine geeigneten 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen eine Fußsohle auf die Platte setzen und den anderen Fuß auf der festen Ablage sichern.','Mit aufliegendem Becken die Platte ein Stück wegdrücken und das Knie weich lassen.','Ruhig zurückkehren und den Schlitten vor dem Seitenwechsel verriegeln.','Das Knie bleibt in Fußrichtung','Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Drücken üben und bei Beckendrehung abbrechen','Mit beiden Beinen drücken','Den Rückweg verlangsamen'),
  ('single','en','Single-leg 45-degree sled press','Drive the sled on one side with the pelvis steady','On a 45-degree sled rated for single-leg work set light resistance and check stops then plant one sole on the plate and secure the other foot on the fixed rest.','Keep the pelvis supported and press the plate a short way leaving the knee soft.','Return smoothly and lock the sled before changing sides.','Align the knee with the foot','Practice individually under direct specialist supervision after secure two-leg pressing and stop for pelvic rotation','Use both legs','Slow the return'),
  ('wide','de','Breite Beinpresse am 45°-Schlitten','Die Hüfte aus einer etwas breiteren Fußstellung strecken','Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen den Rücken anlegen und die Füße etwas breiter als schulterbreit aufsetzen und die Griffe fassen.','Mit beiden ganzen Füßen die Platte wegdrücken und die Knie vor der vollen Streckung weich halten.','Kontrolliert bis zur stabilen Tiefe zurückkehren und den Schlitten sichern.','Die Knie folgen den leicht geöffneten Fußspitzen','Nur einzeln unter direkter Fachaufsicht nach sicherem Standardstand üben und bei Einknicken der Knie abbrechen','Die Füße schulterbreit setzen','Die Rückkehr verlangsamen'),
  ('wide','en','Wide-stance 45-degree sled press','Extend the hips from a slightly wider stance','Set light resistance and check stops on the 45-degree sled then support the back and take the handles with feet just wider than shoulder width on the plate.','Press through both whole feet and keep knees soft short of full extension.','Return under control to a stable depth and secure the sled.','Track knees toward slightly turned-out toes','Practice individually under direct specialist supervision after a stable standard stance and stop if knees collapse inward','Move feet to shoulder width','Slow the return'),
  ('lying','de','Beinpresse am horizontalen Schlitten in Rückenlage','Die Beine bei aufliegendem Rücken gemeinsam strecken','Am leicht eingestellten waagerechten Schlitten mit geprüften Anschlägen in Rückenlage beide Füße schulterbreit aufsetzen und die Seitengriffe fassen.','Die Platte gleichmäßig wegdrücken und beide Knie leicht gebeugt lassen.','Bei stabilem Becken langsam zur Startposition zurückkehren und den Schlitten sichern.','Die Fersen behalten Kontakt','Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rundung im unteren Rücken abbrechen','Den Weg verkürzen','Den Rückweg verlangsamen'),
  ('lying','en','Supine horizontal sled press','Extend the legs together with the back supported','Lie back on a horizontal sled with light resistance and checked stops then place feet shoulder-width apart on the plate and hold the side handles.','Press evenly away leaving both knees slightly bent.','Keep the pelvis steady while returning slowly to the start and secure the sled.','Maintain heel contact','Practice individually under direct specialist supervision after a secure stop rehearsal and stop for lower back rounding','Reduce the range','Slow the return'),
  ('calves','de','Beidbeiniges Wadenheben am Hackenschmidt-Schlitten','Beide Fersen aus den Sprunggelenken anheben','Am für Wadenheben zugelassenen Hackenschmidt-Schlitten mit leichtem Widerstand die Anschläge prüfen und beide Füße sicher auf die Plattform stellen und die Griffe fassen.','Mit weichen Knien über die Fußballen drücken und beide Fersen leicht heben.','Die Fersen gleichmäßig zur Plattform senken und den Schlitten sichern.','Die Knöchel bleiben über den Füßen','Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rutschen abbrechen','Die Fersen weniger weit heben','Die obere Position kurz halten'),
  ('calves','en','Two-leg hack sled calf raise','Raise both heels through the ankles','Use a hack sled rated for calf raises with light resistance and checked stops and plant both feet securely on the platform and take the handles.','Keep knees soft and press through the balls of the feet to lift both heels slightly.','Lower heels evenly to the platform and secure the sled.','Keep ankles aligned over the feet','Practice individually under direct specialist supervision after a secure stop rehearsal and stop for slipping','Raise the heels less','Pause briefly at the top'),
  ('calfone','de','Einbeiniges Wadenheben am Hackenschmidt-Schlitten','Die Ferse einseitig bei stabiler Hüfte heben','Am für einbeiniges Wadenheben zugelassenen Hackenschmidt-Schlitten mit geringem Widerstand eine Fußsohle aufsetzen und den freien Fuß auf der festen Ablage sichern und die Griffe fassen.','Bei weichem Standknie die belastete Ferse ein kleines Stück anheben.','Die Ferse langsam senken und vor dem Seitenwechsel den Schlitten verriegeln.','Das Becken bleibt waagerecht','Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Heben üben und bei seitlichem Kippen stoppen','Beide Füße belasten','Die Ferse langsamer senken'),
  ('calfone','en','Single-leg hack sled calf raise','Lift one heel with a steady pelvis','Use a hack sled rated for single-leg calf raises with light resistance and plant one foot on the platform and the free foot on the fixed rest and hold the handles.','Keep the working knee soft and lift the working heel a small distance.','Lower slowly and lock the sled before switching sides.','Keep the pelvis level','Practice individually under direct specialist supervision after a secure two-leg raise and stop for sideways tilt','Use both feet','Slow the heel descent'),
  ('lean','de','Wadenheben mit Vorneigung am Schlitten','Die Fersen bei gestützter Vorlage anheben','Am leicht eingestellten Schlitten für vorgebeugtes Wadenheben beide Füße sicher aufstellen und die Brust am Schrägpolster abstützen und die Griffe fassen.','Die Fersen gleichmäßig ein kleines Stück anheben und dabei die Knie weich halten.','Langsam zurück auf beide Sohlen kommen und den Schlitten sichern.','Die Brust bleibt am Polster','Nur einzeln unter direkter Fachaufsicht nach Prüfung der Anschläge üben und bei Kontaktverlust stoppen','Die Hubhöhe verkleinern','Oben kurz halten'),
  ('lean','en','Forward-leaning sled calf raise','Raise both heels with the torso supported in a lean','On a light forward-leaning calf sled plant both feet securely and support the chest on the angled pad and grasp the handles.','Lift both heels evenly a short distance with knees soft.','Slowly return to both soles and secure the sled.','Keep the chest on the pad','Practice individually under direct specialist supervision after checking stops and stop for loss of contact','Reduce the height','Pause briefly at the top'),
  ('ankle','de','Wadenpresse am 45°-Schlitten mit ruhigen Knien','Die Fußgelenke gegen die geneigte Platte strecken','Am für Wadenarbeit zugelassenen 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen Rücken und Becken anlegen und beide Vorfüße sicher auf die Wadenauflage setzen.','Bei leicht gebeugten ruhigen Knien die Platte mit den Fußballen ein kleines Stück wegdrücken.','In die neutrale Fußstellung zurückkehren und den Schlitten sichern.','Die Fersen bleiben auf gleicher Höhe','Nur einzeln unter direkter Fachaufsicht nach sicherer Druckprobe üben und bei Rutschen stoppen','Den Weg verkürzen','Die Rückkehr verlangsamen'),
  ('ankle','en','45-degree sled calf press with steady knees','Extend the ankles against the inclined plate','On a 45-degree sled rated for calf work use light resistance and checked stops and support back and pelvis with both forefeet securely on the calf platform.','Keep softly bent knees still and press the plate a short way away through the balls of the feet.','Return to neutral ankles and secure the sled.','Keep heels level with each other','Practice individually under direct specialist supervision after a secure press rehearsal and stop for slipping','Shorten the travel','Slow the return'),
  ('combo','de','Beinpresse mit anschließendem Wadendruck am Schlitten','Beinstreckung und Fußarbeit nacheinander ausführen','Am für beide Bewegungen zugelassenen leichten Beinpressenschlitten mit geprüften Anschlägen den Rücken anlegen und beide Sohlen auf die Platte setzen und die Griffe fassen.','Mit beiden Beinen bis zu weichen Knien drücken und erst dann beide Fersen leicht anheben.','Zuerst die Fersen aufsetzen und dann die Knie langsam beugen und den Schlitten sichern.','Die Fußballen behalten vollen Kontakt','Nur einzeln unter direkter Fachaufsicht nach sicherer Einzelprobe beider Bewegungen üben und bei Rutschen abbrechen','Nur die Beinpresse ausführen','Den Übergang kurz anhalten'),
  ('combo','en','Sled leg press followed by calf drive','Sequence leg extension and ankle action','Use a light leg press sled rated for both movements with checked stops and support the back with both soles on the plate and take the handles.','Press with both legs to soft knees before slightly lifting both heels.','Replace the heels first then bend the knees slowly and secure the sled.','Keep the balls of both feet fully supported','Practice individually under direct specialist supervision after rehearsing both actions separately and stop for slipping','Perform just the leg press','Pause briefly between actions'),
  ('horizontal','de','Wadenpresse in Rückenlage am horizontalen Schlitten','Die Sprunggelenke bei aufliegendem Rumpf strecken','Am waagerechten Wadenschlitten mit geringem Widerstand und geprüften Anschlägen in Rückenlage beide Vorfüße sicher auf die Auflage stellen und die Griffe fassen.','Mit leicht gebeugten ruhigen Knien die Auflage über beide Fußballen ein kleines Stück wegschieben.','Kontrolliert bis zur neutralen Fußstellung zurückkehren und den Schlitten sichern.','Beide Füße drücken gleichmäßig','Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei nachlassendem Fußkontakt stoppen','Den Weg verkleinern','Die Streckung kurz halten'),
  ('horizontal','en','Supine horizontal sled calf press','Extend the ankles with the trunk supported','Lie back on a horizontal calf sled with light resistance and checked stops and secure both forefeet on the platform and take the handles.','Keep knees slightly bent and still while pressing the platform a short way away through both forefeet.','Return under control to neutral ankles and secure the sled.','Press evenly through both feet','Practice individually under direct specialist supervision after a secure hold and stop if foot contact weakens','Reduce the travel','Pause briefly in extension'),
  ('unilateral','de','Einbeinige Wadenpresse am Schlitten im Sitz','Den Druck eines Vorfußes kontrollieren','An einem für einbeinigen Wadendruck zugelassenen Schlitten mit geringem Widerstand sitzen und einen Vorfuß sicher auf die Druckfläche und den anderen Fuß auf die feste Ablage stellen.','Bei gestütztem Rücken und weichem Knie den Schlitten nur aus dem arbeitenden Sprunggelenk etwas wegdrücken.','Den Fuß kontrolliert zur neutralen Stellung zurückführen und vor dem Wechsel verriegeln.','Das Knie bleibt in Fußrichtung','Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Wadendruck üben und bei Rutschen stoppen','Mit beiden Füßen drücken','Die Rückkehr verlangsamen'),
  ('unilateral','en','Seated single-leg sled calf press','Control pressure through one forefoot','Sit on a light sled rated for single-leg calf work with one forefoot securely on the press surface and the other foot on the fixed rest.','Keep the back supported and the knee soft while pressing the sled a short way using only the working ankle.','Return the foot to neutral under control and lock the sled before switching.','Keep the knee aligned with the foot','Practice individually under direct specialist supervision after a stable two-leg calf press and stop for slipping','Press with both feet','Slow the return')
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
  ('named/cypress/cross-v1.png','0909c8d8336d2f02ce54573457855c8671e7a16efaa998b7b4ff7d39dda1c3e5',2172,724,'cycle cross trainer','2331','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f36f3652-ff95-4930-883f-6e07c31f75a2

Category and type: general; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Crosstrainer / Elliptical trainer (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Ziehen / Pull, Drücken / Push

German exercise reference
Name: Gleichmäßiges Treten am Sitz-Crosstrainer
Summary: Die Ausdauer mit ruhigem Wechsel der Beine aufbauen
Purpose: Die Ausdauer mit ruhigem Wechsel der Beine aufbauen
Setup: Am stillstehenden Sitz-Crosstrainer den Sitz passend einstellen und die Füße mittig auf die Pedale stellen und die Griffe fassen.
Starting position: Am stillstehenden Sitz-Crosstrainer den Sitz passend einstellen und die Füße mittig auf die Pedale stellen und die Griffe fassen.
Ordered execution: 1. Am stillstehenden Sitz-Crosstrainer den Sitz passend einstellen und die Füße mittig auf die Pedale stellen und die Griffe fassen.
2. Die Pedale abwechselnd in gleichmäßigem Rhythmus bei geringem Widerstand bewegen.
3. Langsamer werden und die Pedale vollständig anhalten bevor die Füße abgesetzt werden.
Finish and reset: Langsamer werden und die Pedale vollständig anhalten bevor die Füße abgesetzt werden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt ruhig auf dem Sitz; Nur unter direkter Aufsicht nach Einweisung in den Gerätestopp üben und bei rutschenden Füßen anhalten
Quality criteria: Das Becken bleibt ruhig auf dem Sitz. Nur unter direkter Aufsicht nach Einweisung in den Gerätestopp üben und bei rutschenden Füßen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt ruhig auf dem Sitz. Sehr kurz und langsam treten.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Einweisung in den Gerätestopp üben und bei rutschenden Füßen anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Einweisung in den Gerätestopp üben und bei rutschenden Füßen anhalten.
Fallback: Sehr kurz und langsam treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Steady pedalling on a seated cross trainer
Summary: Build endurance with smooth alternating leg action
Purpose: Build endurance with smooth alternating leg action
Setup: Adjust the seat on the stopped recumbent cross trainer and centre the feet on the pedals and take the handles.
Starting position: Adjust the seat on the stopped recumbent cross trainer and centre the feet on the pedals and take the handles.
Ordered execution: 1. Adjust the seat on the stopped recumbent cross trainer and centre the feet on the pedals and take the handles.
2. Alternate pedals at a steady rhythm against low resistance.
3. Gradually slow down and bring the pedals to a complete stop before stepping off.
Finish and reset: Gradually slow down and bring the pedals to a complete stop before stepping off.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis steady on the seat; Require direct supervision and instruction on stopping the machine first and stop if feet slip
Quality criteria: Keep the pelvis steady on the seat. Require direct supervision and instruction on stopping the machine first and stop if feet slip.
Common mistakes and corrections: Control is lost. → Keep the pelvis steady on the seat. Pedal slowly for a short interval.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and instruction on stopping the machine first and stop if feet slip.
Prerequisites: Understand the stop signal. Require direct supervision and instruction on stopping the machine first and stop if feet slip.
Fallback: Pedal slowly for a short interval
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated recumbent elliptical machine. Both feet on long sliding pedals, hands on handles. Left leg bent, then extended with opposite knee bent, slow and stop.'),
  ('named/cypress/bike-v1.png','a8d4ab9423379290d64f4e6911de80a19a015810a4e249bea0f182a2aaf80f6c',2149,732,'stationary bike walk','0798','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b63efffb-b86b-4f19-914d-cf531008da20

Category and type: general; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Fahrradergometer / Stationary bike (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push

German exercise reference
Name: Ruhiges Radfahren am Fahrradergometer
Summary: Die Grundlagenausdauer bei gleichmäßigem Tritt fördern
Purpose: Die Grundlagenausdauer bei gleichmäßigem Tritt fördern
Setup: Am stillstehenden Fahrradergometer die Sattelhöhe mit leichter Kniebeugung am unteren Pedal einstellen und beide Hände an den Lenker legen.
Starting position: Am stillstehenden Fahrradergometer die Sattelhöhe mit leichter Kniebeugung am unteren Pedal einstellen und beide Hände an den Lenker legen.
Ordered execution: 1. Am stillstehenden Fahrradergometer die Sattelhöhe mit leichter Kniebeugung am unteren Pedal einstellen und beide Hände an den Lenker legen.
2. Mit leichtem Widerstand rund treten und dabei ruhig weiteratmen.
3. Das Tempo allmählich senken und erst bei stillstehenden Pedalen absteigen.
Finish and reset: Das Tempo allmählich senken und erst bei stillstehenden Pedalen absteigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen der Fußrichtung; Unter direkter Aufsicht erst nach sicherem Aufstieg und Stopp üben und bei Schwindel anhalten
Quality criteria: Die Knie folgen der Fußrichtung. Unter direkter Aufsicht erst nach sicherem Aufstieg und Stopp üben und bei Schwindel anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen der Fußrichtung. Den Widerstand verringern.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Aufstieg und Stopp üben und bei Schwindel anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Aufstieg und Stopp üben und bei Schwindel anhalten.
Fallback: Den Widerstand verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Easy stationary cycling
Summary: Build aerobic endurance at a steady cadence
Purpose: Build aerobic endurance at a steady cadence
Setup: On a stopped stationary bike adjust the saddle for a slight knee bend at the bottom of the pedal stroke and place both hands on the bars.
Starting position: On a stopped stationary bike adjust the saddle for a slight knee bend at the bottom of the pedal stroke and place both hands on the bars.
Ordered execution: 1. On a stopped stationary bike adjust the saddle for a slight knee bend at the bottom of the pedal stroke and place both hands on the bars.
2. Pedal smoothly against light resistance while breathing freely.
3. Slow down gradually and dismount only after the pedals stop.
Finish and reset: Slow down gradually and dismount only after the pedals stop.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the knees in line with the feet; Require direct supervision and a secure mount and stop first and stop for dizziness
Quality criteria: Track the knees in line with the feet. Require direct supervision and a secure mount and stop first and stop for dizziness.
Common mistakes and corrections: Control is lost. → Track the knees in line with the feet. Reduce resistance.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure mount and stop first and stop for dizziness.
Prerequisites: Understand the stop signal. Require direct supervision and a secure mount and stop first and stop for dizziness.
Fallback: Reduce resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated stationary exercise bike, hands on fixed bars, both feet on pedals, different pedal positions as athlete cycles then stops.'),
  ('named/cypress/walk-v1.png','3a9aa8f3900b76524de821e8b26516a55ba2154eb15659320edcce5d21a7d47b',2172,724,'walking on incline treadmill','3666','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bbaa90c0-46bc-4e96-8f34-4889e9155a72

Category and type: general; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Laufband / Treadmill (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Gehen / Walk

German exercise reference
Name: Gehen mit geringer Steigung am Laufband
Summary: Die Gehausdauer bei geringer Steigung verbessern
Purpose: Die Gehausdauer bei geringer Steigung verbessern
Setup: Am stehenden Laufband den Sicherheitsclip anlegen und von den Seitenflächen aus den langsamen Start nach Geräteeinweisung auslösen.
Starting position: Am stehenden Laufband den Sicherheitsclip anlegen und von den Seitenflächen aus den langsamen Start nach Geräteeinweisung auslösen.
Ordered execution: 1. Am stehenden Laufband den Sicherheitsclip anlegen und von den Seitenflächen aus den langsamen Start nach Geräteeinweisung auslösen.
2. Vorsichtig auf das langsam laufende Band treten und bei geringer Steigung mit kurzen Schritten mittig gehen.
3. Steigung und Tempo senken und das Band ganz anhalten bevor der Clip gelöst wird.
Finish and reset: Steigung und Tempo senken und das Band ganz anhalten bevor der Clip gelöst wird.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Blick bleibt nach vorne gerichtet; Nur unter direkter Aufsicht nach geübtem Notstopp gehen und bei unsicherem Schritt sofort anhalten
Quality criteria: Der Blick bleibt nach vorne gerichtet. Nur unter direkter Aufsicht nach geübtem Notstopp gehen und bei unsicherem Schritt sofort anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Der Blick bleibt nach vorne gerichtet. Ohne Steigung gehen.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach geübtem Notstopp gehen und bei unsicherem Schritt sofort anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach geübtem Notstopp gehen und bei unsicherem Schritt sofort anhalten.
Fallback: Ohne Steigung gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low-incline treadmill walking
Summary: Improve walking endurance on a gentle slope
Purpose: Improve walking endurance on a gentle slope
Setup: Attach the safety clip on the stopped treadmill and start at low speed from the side rails as instructed for the machine.
Starting position: Attach the safety clip on the stopped treadmill and start at low speed from the side rails as instructed for the machine.
Ordered execution: 1. Attach the safety clip on the stopped treadmill and start at low speed from the side rails as instructed for the machine.
2. Step carefully onto the slow belt and walk centrally with short steps on a gentle incline.
3. Reduce incline and speed and stop the belt completely before removing the clip.
Finish and reset: Reduce incline and speed and stop the belt completely before removing the clip.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look straight ahead; Require direct supervision and a rehearsed emergency stop first and stop immediately for unsteady steps
Quality criteria: Look straight ahead. Require direct supervision and a rehearsed emergency stop first and stop immediately for unsteady steps.
Common mistakes and corrections: Control is lost. → Look straight ahead. Walk without incline.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a rehearsed emergency stop first and stop immediately for unsteady steps.
Prerequisites: Understand the stop signal. Require direct supervision and a rehearsed emergency stop first and stop immediately for unsteady steps.
Fallback: Walk without incline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Treadmill safety clip at waist. Stand on side rails holding handles, walk on slight slope, stand on stopped flat belt.'),
  ('named/cypress/curl-v1.png','f4814336f1772454acc51b75d94092dc2264d52cd334790239fe70300ef251e1',2172,724,'dumbbell incline biceps curl','0294','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 183bc80a-6938-4986-9f7f-95fa2f018871

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Untergriffcurl im Schrägsitz
Summary: Die Ellenbogen mit angelehntem Rücken beugen
Purpose: Die Ellenbogen mit angelehntem Rücken beugen
Setup: Auf der verriegelten Schrägbank mit festen Füßen zurücklehnen und zwei leichte Kurzhanteln seitlich mit Handflächen nach vorn halten.
Starting position: Auf der verriegelten Schrägbank mit festen Füßen zurücklehnen und zwei leichte Kurzhanteln seitlich mit Handflächen nach vorn halten.
Ordered execution: 1. Auf der verriegelten Schrägbank mit festen Füßen zurücklehnen und zwei leichte Kurzhanteln seitlich mit Handflächen nach vorn halten.
2. Die Oberarme ruhig hängen lassen und beide Hanteln zu den Schultern beugen.
3. Die Unterarme kontrolliert bis kurz vor die volle Streckung senken.
Finish and reset: Die Unterarme kontrolliert bis kurz vor die volle Streckung senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben an der Lehne; Unter direkter Aufsicht nach sicherem Untergriff im Sitzen üben und bei Schulterzug stoppen
Quality criteria: Die Schultern bleiben an der Lehne. Unter direkter Aufsicht nach sicherem Untergriff im Sitzen üben und bei Schulterzug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben an der Lehne. Weniger weit zurücklehnen.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach sicherem Untergriff im Sitzen üben und bei Schulterzug stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach sicherem Untergriff im Sitzen üben und bei Schulterzug stoppen.
Fallback: Weniger weit zurücklehnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm underhand incline curl
Summary: Flex the elbows with the back supported
Purpose: Flex the elbows with the back supported
Setup: Recline on a locked incline bench with feet planted and hold two light dumbbells at the sides with palms forward.
Starting position: Recline on a locked incline bench with feet planted and hold two light dumbbells at the sides with palms forward.
Ordered execution: 1. Recline on a locked incline bench with feet planted and hold two light dumbbells at the sides with palms forward.
2. Let the upper arms hang still and curl both weights toward the shoulders.
3. Lower the forearms with control to just short of full extension.
Finish and reset: Lower the forearms with control to just short of full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders against the pad; Require direct supervision and a secure seated underhand grip first and stop for shoulder strain
Quality criteria: Keep shoulders against the pad. Require direct supervision and a secure seated underhand grip first and stop for shoulder strain.
Common mistakes and corrections: Control is lost. → Keep shoulders against the pad. Recline less.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure seated underhand grip first and stop for shoulder strain.
Prerequisites: Understand the stop signal. Require direct supervision and a secure seated underhand grip first and stop for shoulder strain.
Fallback: Recline less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined on incline bench. Two dumbbells arms hanging palms forward. Curl both to shoulders then lower.'),
  ('named/cypress/hammer-v1.png','da4d026fa24b48985d85095ccea678648e22610ceb8298e2fe4accf7c3d451e8',2172,724,'dumbbell incline hammer curl','0317','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bf817ec-9aba-4728-9930-c645d13a6353

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Hammercurl im Schrägsitz
Summary: Die Unterarme mit neutralem Griff anheben
Purpose: Die Unterarme mit neutralem Griff anheben
Setup: An die verriegelte Schrägbank lehnen und mit festen Füßen je eine leichte Kurzhantel neben dem Körper mit Handfläche nach innen halten.
Starting position: An die verriegelte Schrägbank lehnen und mit festen Füßen je eine leichte Kurzhantel neben dem Körper mit Handfläche nach innen halten.
Ordered execution: 1. An die verriegelte Schrägbank lehnen und mit festen Füßen je eine leichte Kurzhantel neben dem Körper mit Handfläche nach innen halten.
2. Beide Ellenbogen gleichzeitig beugen und die Daumen zu den Schultern führen.
3. Die Hanteln parallel und ohne Schwung zurück neben den Körper senken.
Finish and reset: Die Hanteln parallel und ohne Schwung zurück neben den Körper senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht erst nach sicherem Neutralgriff üben und bei Schwingen stoppen
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht erst nach sicherem Neutralgriff üben und bei Schwingen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Ohne Hanteln beugen.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Neutralgriff üben und bei Schwingen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Neutralgriff üben und bei Schwingen stoppen.
Fallback: Ohne Hanteln beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm incline hammer curl
Summary: Raise the forearms with a neutral grip
Purpose: Raise the forearms with a neutral grip
Setup: Recline on a locked incline bench with feet planted and hold one light dumbbell at each side with palms inward.
Starting position: Recline on a locked incline bench with feet planted and hold one light dumbbell at each side with palms inward.
Ordered execution: 1. Recline on a locked incline bench with feet planted and hold one light dumbbell at each side with palms inward.
2. Bend both elbows together and bring thumbs toward the shoulders.
3. Lower the weights in parallel without swinging until beside the body.
Finish and reset: Lower the weights in parallel without swinging until beside the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a secure neutral grip first and stop for swinging
Quality criteria: Keep wrists straight. Require direct supervision and a secure neutral grip first and stop for swinging.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Curl without weights.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure neutral grip first and stop for swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a secure neutral grip first and stop for swinging.
Fallback: Curl without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined incline bench. Two dumbbells hanging thumbs forward, curl both up vertically thumbs up, lower.'),
  ('named/cypress/shrug-v1.png','b082dbd92ee46d4e2862ff8fd56bba7f8567cf3e5caab9d9eecfe6857e4a1d72',2172,724,'dumbbell incline shrug','0329','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2c28c308-d58b-44a8-8186-201a16422615

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben mit langen Armen im Schrägsitz
Summary: Die Schultern bei gestütztem Rücken anheben
Purpose: Die Schultern bei gestütztem Rücken anheben
Setup: An der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln neben dem Sitz halten.
Starting position: An der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln neben dem Sitz halten.
Ordered execution: 1. An der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln neben dem Sitz halten.
2. Beide Schultern bei langen Armen leicht zu den Ohren ziehen.
3. Langsam absenken und die Hanteln ruhig neben dem Sitz halten.
Finish and reset: Langsam absenken und die Hanteln ruhig neben dem Sitz halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt auf der Lehne; Nur unter direkter Aufsicht nach sicherem Halten üben und bei Nackendruck stoppen
Quality criteria: Der Kopf bleibt auf der Lehne. Nur unter direkter Aufsicht nach sicherem Halten üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt auf der Lehne. Ohne Hanteln heben.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Halten üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Halten üben und bei Nackendruck stoppen.
Fallback: Ohne Hanteln heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-arm incline seated shrug
Summary: Elevate the shoulders with the back supported
Purpose: Elevate the shoulders with the back supported
Setup: Recline on a locked incline bench with feet planted and hold two light dumbbells beside the seat.
Starting position: Recline on a locked incline bench with feet planted and hold two light dumbbells beside the seat.
Ordered execution: 1. Recline on a locked incline bench with feet planted and hold two light dumbbells beside the seat.
2. Raise both shoulders slightly toward the ears with arms long.
3. Lower slowly and hold the weights still beside the seat.
Finish and reset: Lower slowly and hold the weights still beside the seat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head on the pad; Require direct supervision and a secure hold first and stop for neck pressure
Quality criteria: Rest the head on the pad. Require direct supervision and a secure hold first and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Rest the head on the pad. Shrug without weights.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure hold first and stop for neck pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a secure hold first and stop for neck pressure.
Fallback: Shrug without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Recline on incline bench, two dumbbells hanging, arms straight throughout. Shrug shoulders, return.'),
  ('named/cypress/row-v1.png','eb2ce8f68082423ab1a1bfe84b664d84886e6812b3f66667012c77c7c5622fa0',2172,724,'dumbbell incline row','0327','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aad3a06a-ef28-437c-931f-368bc78db6da

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzhantelrudern mit Bruststütz im Neutralgriff
Summary: Die Schulterblätter beim Rudern zusammenführen
Purpose: Die Schulterblätter beim Rudern zusammenführen
Setup: Zur Lehne der verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln unter den Schultern im Neutralgriff halten.
Starting position: Zur Lehne der verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln unter den Schultern im Neutralgriff halten.
Ordered execution: 1. Zur Lehne der verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln unter den Schultern im Neutralgriff halten.
2. Mit Handflächen zueinander beide Ellenbogen zurückziehen und die Hanteln zu den Rippen führen.
3. Langsam zu langen Armen unter den Schultern zurückkehren.
Finish and reset: Langsam zu langen Armen unter den Schultern zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt am Polster; Unter direkter Aufsicht nach Prüfung der Bodenfreiheit üben und bei Schulterhochzug stoppen
Quality criteria: Die Brust bleibt am Polster. Unter direkter Aufsicht nach Prüfung der Bodenfreiheit üben und bei Schulterhochzug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt am Polster. Ohne Hanteln rudern.
Safety notes: Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach Prüfung der Bodenfreiheit üben und bei Schulterhochzug stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach Prüfung der Bodenfreiheit üben und bei Schulterhochzug stoppen.
Fallback: Ohne Hanteln rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-supported neutral dumbbell row
Summary: Draw the shoulder blades together during a row
Purpose: Draw the shoulder blades together during a row
Setup: Sit facing the locked incline bench backrest with chest supported and feet planted and hold two light dumbbells below the shoulders in a neutral grip.
Starting position: Sit facing the locked incline bench backrest with chest supported and feet planted and hold two light dumbbells below the shoulders in a neutral grip.
Ordered execution: 1. Sit facing the locked incline bench backrest with chest supported and feet planted and hold two light dumbbells below the shoulders in a neutral grip.
2. With palms facing each other draw both elbows back to bring the weights to the ribs.
3. Slowly return to long arms below the shoulders.
Finish and reset: Slowly return to long arms below the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest against the pad; Check floor clearance under direct supervision first and stop if shoulders shrug
Quality criteria: Keep the chest against the pad. Check floor clearance under direct supervision first and stop if shoulders shrug.
Common mistakes and corrections: Control is lost. → Keep the chest against the pad. Row without weights.
Safety notes: Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Check floor clearance under direct supervision first and stop if shoulders shrug.
Prerequisites: Understand the stop signal. Check floor clearance under direct supervision first and stop if shoulders shrug.
Fallback: Row without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest leaning into incline bench. Two dumbbells hanging palms inward, elbows pull back to ribs, lower.'),
  ('named/cypress/under-v1.png','889951af729b0d95023ba417c9e70150833be3c8c042e246addd40a5ee511e31',2172,724,'dumbbell reverse grip incline bench two arm row','1331','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0f349fc3-819b-413e-b83b-cbdd0df58c6c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiges Rudern im Untergriff an der Schrägbank
Summary: Den Rücken mit eng geführten Ellenbogen kräftigen
Purpose: Den Rücken mit eng geführten Ellenbogen kräftigen
Setup: Zur verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln im Untergriff unter den Schultern halten.
Starting position: Zur verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln im Untergriff unter den Schultern halten.
Ordered execution: 1. Zur verriegelten Schrägbank sitzen und mit gestützter Brust und festen Füßen zwei leichte Kurzhanteln im Untergriff unter den Schultern halten.
2. Mit nach vorn gerichteten Handflächen beide Hanteln dicht an den Seiten zu den unteren Rippen ziehen.
3. Langsam absenken und den Brustkontakt zur Lehne halten.
Finish and reset: Langsam absenken und den Brustkontakt zur Lehne halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln unter direkter Aufsicht nach stabilem Neutralgriff üben und bei Zug im Ellenbogen stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln unter direkter Aufsicht nach stabilem Neutralgriff üben und bei Zug im Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Neutralgriff wählen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Neutralgriff üben und bei Zug im Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Neutralgriff üben und bei Zug im Ellenbogen stoppen.
Fallback: Den Neutralgriff wählen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm underhand incline bench row
Summary: Strengthen the back with elbows close
Purpose: Strengthen the back with elbows close
Setup: Sit facing a locked incline bench with chest supported and feet planted and hold two light dumbbells below the shoulders in an underhand grip.
Starting position: Sit facing a locked incline bench with chest supported and feet planted and hold two light dumbbells below the shoulders in an underhand grip.
Ordered execution: 1. Sit facing a locked incline bench with chest supported and feet planted and hold two light dumbbells below the shoulders in an underhand grip.
2. With palms forward draw both weights close along the sides toward the lower ribs.
3. Lower slowly while keeping the chest against the pad.
Finish and reset: Lower slowly while keeping the chest against the pad.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually under direct supervision after a stable neutral grip and stop for elbow strain
Quality criteria: Keep wrists straight. Practice individually under direct supervision after a stable neutral grip and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Use a neutral grip.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable neutral grip and stop for elbow strain.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable neutral grip and stop for elbow strain.
Fallback: Use a neutral grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit facing incline bench with chest braced. Both dumbbells palms forward hanging, pull elbows close back, lower.'),
  ('named/cypress/one-v1.png','63c4f0fa7ab3e3a687fda68a95710f1a6d12c7f74e6ab8b685fe315cbe04c50e',2172,724,'dumbbell reverse grip incline bench one arm row','1330','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: daa9c524-ecba-48da-bc8d-665670165253

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern mit Handstütz an der Schrägbank
Summary: Den Rücken beim einseitigen Zug stabil halten
Purpose: Den Rücken beim einseitigen Zug stabil halten
Setup: Neben der verriegelten Schrägbank mit beiden Füßen fest stehen und eine Hand auf der Lehne abstützen und die andere mit einer leichten Kurzhantel im Obergriff hängen lassen.
Starting position: Neben der verriegelten Schrägbank mit beiden Füßen fest stehen und eine Hand auf der Lehne abstützen und die andere mit einer leichten Kurzhantel im Obergriff hängen lassen.
Ordered execution: 1. Neben der verriegelten Schrägbank mit beiden Füßen fest stehen und eine Hand auf der Lehne abstützen und die andere mit einer leichten Kurzhantel im Obergriff hängen lassen.
2. Die Hantel mit körpernahem Ellenbogen zu den Rippen ziehen und die Hüften gerade halten.
3. Die Hantel ruhig absenken und nach sicherer Ablage wechseln.
Finish and reset: Die Hantel ruhig absenken und nach sicherer Ablage wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stützhand rutscht nicht; Nur einzeln unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei Drehung stoppen
Quality criteria: Die Stützhand rutscht nicht. Nur einzeln unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stützhand rutscht nicht. Ohne Hantel rudern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach sicherer Hüftbeuge üben und bei Drehung stoppen.
Fallback: Ohne Hantel rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm overhand row with incline bench support
Summary: Stabilize the back during a one-sided pull
Purpose: Stabilize the back during a one-sided pull
Setup: Stand next to a locked incline bench with feet planted and one hand braced on the backrest and let a light dumbbell hang in the other hand with an overhand grip.
Starting position: Stand next to a locked incline bench with feet planted and one hand braced on the backrest and let a light dumbbell hang in the other hand with an overhand grip.
Ordered execution: 1. Stand next to a locked incline bench with feet planted and one hand braced on the backrest and let a light dumbbell hang in the other hand with an overhand grip.
2. Draw the weight to the ribs with elbow close and hips square.
3. Lower smoothly and change sides after setting down securely.
Finish and reset: Lower smoothly and change sides after setting down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the support hand from slipping; Practice individually under direct supervision after a secure hinge and stop for rotation
Quality criteria: Keep the support hand from slipping. Practice individually under direct supervision after a secure hinge and stop for rotation.
Common mistakes and corrections: Control is lost. → Keep the support hand from slipping. Row without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure hinge and stop for rotation.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure hinge and stop for rotation.
Fallback: Row without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent over, one hand braced on inclined backrest. Other hand holds dumbbell overhand, row to ribs and lower.'),
  ('named/cypress/rear-v1.png','988d99445d2f333f8c998053691c60ad0a73c4a45bc6b0a5ee029cdc1771acb4',2172,724,'dumbbell incline rear lateral raise','0326','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cb1ff912-f277-4933-a46f-5cce4670f5f5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seitheben nach hinten mit Bruststütz auf der Schrägbank
Summary: Die hinteren Schultern beim seitlichen Öffnen kräftigen
Purpose: Die hinteren Schultern beim seitlichen Öffnen kräftigen
Setup: Mit festen Füßen die Brust auf die Lehne der verriegelten Schrägbank legen und zwei leichte Kurzhanteln mit Handflächen zueinander unter den Schultern halten.
Starting position: Mit festen Füßen die Brust auf die Lehne der verriegelten Schrägbank legen und zwei leichte Kurzhanteln mit Handflächen zueinander unter den Schultern halten.
Ordered execution: 1. Mit festen Füßen die Brust auf die Lehne der verriegelten Schrägbank legen und zwei leichte Kurzhanteln mit Handflächen zueinander unter den Schultern halten.
2. Die leicht gebeugten Arme seitlich öffnen und unterhalb der Schulterlinie stoppen.
3. Im Bogen langsam nach unten zurückführen.
Finish and reset: Im Bogen langsam nach unten zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang; Nur einzeln unter direkter Aufsicht nach freier Armöffnung üben und bei Schulterdruck stoppen
Quality criteria: Der Nacken bleibt lang. Nur einzeln unter direkter Aufsicht nach freier Armöffnung üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang. Ohne Hanteln öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach freier Armöffnung üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach freier Armöffnung üben und bei Schulterdruck stoppen.
Fallback: Ohne Hanteln öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-supported incline rear delt raise
Summary: Strengthen the rear shoulders through a lateral opening
Purpose: Strengthen the rear shoulders through a lateral opening
Setup: Plant the feet and rest the chest on a locked incline bench backrest with two light dumbbells hanging below the shoulders and palms facing each other.
Starting position: Plant the feet and rest the chest on a locked incline bench backrest with two light dumbbells hanging below the shoulders and palms facing each other.
Ordered execution: 1. Plant the feet and rest the chest on a locked incline bench backrest with two light dumbbells hanging below the shoulders and palms facing each other.
2. Open the slightly bent arms sideways and stop below the shoulder line.
3. Slowly reverse the arc downward.
Finish and reset: Slowly reverse the arc downward.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Practice individually under direct supervision after free arm opening and stop for shoulder pressure
Quality criteria: Keep the neck long. Practice individually under direct supervision after free arm opening and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the neck long. Open without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after free arm opening and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after free arm opening and stop for shoulder pressure.
Fallback: Open without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest against inclined pad, two dumbbells hanging, long arms raise sideways to a low V then lower.'),
  ('named/cypress/incline-v1.png','abc1356e77fd4879c8298fc254faa55d52811ae7240126e041d71bb455b22f00',2172,724,'dumbbell incline breeding','0316','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a9de9f67-3edc-43ad-b044-3f898bf60f2d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Kurzhanteldrücken im Obergriff auf der Schrägbank
Summary: Die Brust mit gleichzeitiger Armstreckung kräftigen
Purpose: Die Brust mit gleichzeitiger Armstreckung kräftigen
Setup: Mit festen Füßen auf der verriegelten Schrägbank anlehnen und zwei leichte Kurzhanteln im Obergriff über der Brust übernehmen.
Starting position: Mit festen Füßen auf der verriegelten Schrägbank anlehnen und zwei leichte Kurzhanteln im Obergriff über der Brust übernehmen.
Ordered execution: 1. Mit festen Füßen auf der verriegelten Schrägbank anlehnen und zwei leichte Kurzhanteln im Obergriff über der Brust übernehmen.
2. Mit Handflächen zu den Füßen die Hanteln seitlich bis knapp über die obere Brust senken.
3. Gleichzeitig hochdrücken und gesichert übergeben.
Finish and reset: Gleichzeitig hochdrücken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unten senkrecht; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Drücken in flacher Lage üben und bei Kippen stoppen
Quality criteria: Die Unterarme bleiben unten senkrecht. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Drücken in flacher Lage üben und bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unten senkrecht. Ohne Hanteln drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Drücken in flacher Lage üben und bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Drücken in flacher Lage üben und bei Kippen stoppen.
Fallback: Ohne Hanteln drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand two-dumbbell incline press
Summary: Strengthen the chest with a simultaneous press
Purpose: Strengthen the chest with a simultaneous press
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest in an overhand grip.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest in an overhand grip.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest in an overhand grip.
2. With palms toward the feet lower just above either side of the upper chest.
3. Press up together and hand off securely.
Finish and reset: Press up together and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical at the bottom; Practice individually with direct spotting and handoff after secure flat pressing and stop for tipping
Quality criteria: Keep forearms vertical at the bottom. Practice individually with direct spotting and handoff after secure flat pressing and stop for tipping.
Common mistakes and corrections: Control is lost. → Keep forearms vertical at the bottom. Press without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after secure flat pressing and stop for tipping.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after secure flat pressing and stop for tipping.
Fallback: Press without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On incline bench with head high. Two dumbbells arms extended above chest palms toward feet, lower to sides of chest and press up.'),
  ('named/cypress/neutral-v1.png','228fe835f91f8ef7df25292ef5106e93b6df71e79251e9e7945d89c11d76c7e0',2172,724,'dumbbell incline hammer press','0321','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c0820be4-48e2-4b59-ac5b-e59ef9d94aa9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schrägbankdrücken mit zwei Kurzhanteln im Neutralgriff
Summary: Die Druckbewegung mit parallelen Griffen stabilisieren
Purpose: Die Druckbewegung mit parallelen Griffen stabilisieren
Setup: Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen zwei leichte Kurzhanteln neben der oberen Brust mit Handflächen zueinander übernehmen.
Starting position: Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen zwei leichte Kurzhanteln neben der oberen Brust mit Handflächen zueinander übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen zwei leichte Kurzhanteln neben der oberen Brust mit Handflächen zueinander übernehmen.
2. Beide Hanteln gleichmäßig hochdrücken und über der Brust ruhig halten.
3. Mit körpernahen Ellenbogen senken und gesichert übergeben.
Finish and reset: Mit körpernahen Ellenbogen senken und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Griffe bleiben parallel; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Schulterdruck abbrechen
Quality criteria: Die Griffe bleiben parallel. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Griffe bleiben parallel. Ein kürzeres Stück drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Schulterdruck abbrechen.
Fallback: Ein kürzeres Stück drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Neutral-grip two-dumbbell incline press
Summary: Stabilize the press with parallel grips
Purpose: Stabilize the press with parallel grips
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells beside the upper chest with palms facing each other.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells beside the upper chest with palms facing each other.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells beside the upper chest with palms facing each other.
2. Press evenly up and steady both weights above the chest.
3. Lower with elbows near the sides and hand off securely.
Finish and reset: Lower with elbows near the sides and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep handles parallel; Practice individually with direct spotting and handoff after a secure neutral grip and stop for shoulder pressure
Quality criteria: Keep handles parallel. Practice individually with direct spotting and handoff after a secure neutral grip and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep handles parallel. Shorten the press.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure neutral grip and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure neutral grip and stop for shoulder pressure.
Fallback: Shorten the press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined incline bench. Two dumbbells neutral grip palms inward by chest, press above chest then lower.'),
  ('named/cypress/alternate-v1.png','36598904bc194aabfb65da3990431db438665aa0728176531b8356d0cdbe06fa',2146,732,'dumbbell incline alternate press','3545','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 023bf1a4-f5b7-4b4b-bb64-5425304def84

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wechselndes Kurzhanteldrücken auf der Schrägbank
Summary: Den Rumpf bei wechselnder Armstreckung stabilisieren
Purpose: Den Rumpf bei wechselnder Armstreckung stabilisieren
Setup: Auf der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Obergriff neben der oberen Brust übernehmen.
Starting position: Auf der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Obergriff neben der oberen Brust übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Obergriff neben der oberen Brust übernehmen.
2. Eine Hantel gerade hochdrücken und die andere ruhig seitlich an der Brust halten.
3. Kontrolliert zurückkehren und erst dann die andere Seite drücken und anschließend gesichert übergeben.
Finish and reset: Kontrolliert zurückkehren und erst dann die andere Seite drücken und anschließend gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern bleiben an der Lehne; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem beidarmigem Drücken üben und bei Rumpfdrehung stoppen
Quality criteria: Beide Schultern bleiben an der Lehne. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem beidarmigem Drücken üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern bleiben an der Lehne. Die Bewegung ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem beidarmigem Drücken üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem beidarmigem Drücken üben und bei Rumpfdrehung stoppen.
Fallback: Die Bewegung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating incline dumbbell press
Summary: Stabilize the trunk as arms alternate
Purpose: Stabilize the trunk as arms alternate
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells in an overhand grip beside the upper chest.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells in an overhand grip beside the upper chest.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells in an overhand grip beside the upper chest.
2. Press one weight straight up while holding the other beside the chest.
3. Return under control before pressing the other side and finish with a secure handoff.
Finish and reset: Return under control before pressing the other side and finish with a secure handoff.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders against the pad; Practice individually with direct spotting and handoff after a stable two-arm press and stop for trunk rotation
Quality criteria: Keep both shoulders against the pad. Practice individually with direct spotting and handoff after a stable two-arm press and stop for trunk rotation.
Common mistakes and corrections: Control is lost. → Keep both shoulders against the pad. Rehearse without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable two-arm press and stop for trunk rotation.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable two-arm press and stop for trunk rotation.
Fallback: Rehearse without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined incline bench with two dumbbells at chest. Only left arm presses up, return and only right arm presses up.'),
  ('named/cypress/sided-v1.png','138dc6d11a9e68e4579dd42b9618099c3c006494fbd7876ca3931e7fae3d17b0',2172,724,'dumbbell incline one arm hammer press','1619','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 32f426e3-71b8-46fe-97cb-ea069ee26fcb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schrägbankdrücken mit neutralem Griff
Summary: Einseitigen Druck mit nah geführtem Ellenbogen steuern
Purpose: Einseitigen Druck mit nah geführtem Ellenbogen steuern
Setup: Auf der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche nach innen neben der Brust übernehmen.
Starting position: Auf der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche nach innen neben der Brust übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank anlehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche nach innen neben der Brust übernehmen.
2. Die Hantel mit körpernahem Ellenbogen über die Brust drücken und die freie Hand am Polster halten.
3. Langsam absenken und nach gesicherter Übergabe wechseln.
Finish and reset: Langsam absenken und nach gesicherter Übergabe wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt auf der Lehne; Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Neutralgriff üben und bei Kippen stoppen
Quality criteria: Der Kopf bleibt auf der Lehne. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Neutralgriff üben und bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt auf der Lehne. Ohne Hantel drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Neutralgriff üben und bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Neutralgriff üben und bei Kippen stoppen.
Fallback: Ohne Hantel drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm neutral incline press
Summary: Control one-sided pressure with the elbow tucked
Purpose: Control one-sided pressure with the elbow tucked
Setup: Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm facing inward.
Starting position: Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm facing inward.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm facing inward.
2. Press above the chest with the elbow close and keep the empty hand on the pad.
3. Lower slowly and change sides after a secure handoff.
Finish and reset: Lower slowly and change sides after a secure handoff.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head against the pad; Practice individually with direct spotting and handoff after a stable two-arm neutral press and stop for tipping
Quality criteria: Keep the head against the pad. Practice individually with direct spotting and handoff after a stable two-arm neutral press and stop for tipping.
Common mistakes and corrections: Control is lost. → Keep the head against the pad. Press without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable two-arm neutral press and stop for tipping.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable two-arm neutral press and stop for tipping.
Fallback: Press without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined incline bench, free hand holds bench. Single dumbbell at chest palm inward, press up then lower.'),
  ('named/cypress/palm-v1.png','c1e7627888d42463e8f7703c3d1a35fbf257ae6970d416ff6115817a418c2d0d',2172,724,'dumbbell one arm incline chest press','1281','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 030be57f-cce7-4433-b3dc-f3bd19523ea5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schrägbankdrücken im Obergriff
Summary: Die Brust bei stabiler Gegenposition kräftigen
Purpose: Die Brust bei stabiler Gegenposition kräftigen
Setup: Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche zu den Füßen seitlich an der Brust übernehmen.
Starting position: Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche zu den Füßen seitlich an der Brust übernehmen.
Ordered execution: 1. Auf der verriegelten Schrägbank zurücklehnen und mit festen Füßen eine leichte Kurzhantel mit Handfläche zu den Füßen seitlich an der Brust übernehmen.
2. Mit leicht geöffnetem Ellenbogen nach oben drücken und beide Schultern aufliegen lassen.
3. Die Hantel zur Brustseite senken und nach gesicherter Übergabe wechseln.
Finish and reset: Die Hantel zur Brustseite senken und nach gesicherter Übergabe wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hand bleibt über dem Ellenbogen; Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Obergriff üben und bei Drehung abbrechen
Quality criteria: Die Hand bleibt über dem Ellenbogen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Obergriff üben und bei Drehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hand bleibt über dem Ellenbogen. Den Weg ohne Hantel proben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Obergriff üben und bei Drehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabilem beidarmigem Obergriff üben und bei Drehung abbrechen.
Fallback: Den Weg ohne Hantel proben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm overhand incline chest press
Summary: Strengthen the chest with a stable opposite side
Purpose: Strengthen the chest with a stable opposite side
Setup: Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm toward the feet.
Starting position: Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm toward the feet.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept one light dumbbell beside the chest with palm toward the feet.
2. Press upward with the elbow slightly open and both shoulders supported.
3. Lower beside the chest and change sides after a secure handoff.
Finish and reset: Lower beside the chest and change sides after a secure handoff.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hand above the elbow; Practice individually with direct spotting and handoff after a stable two-arm overhand press and stop for rotation
Quality criteria: Keep the hand above the elbow. Practice individually with direct spotting and handoff after a stable two-arm overhand press and stop for rotation.
Common mistakes and corrections: Control is lost. → Keep the hand above the elbow. Rehearse without a weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable two-arm overhand press and stop for rotation.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable two-arm overhand press and stop for rotation.
Fallback: Rehearse without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Recline on incline bench. One dumbbell with palm toward feet beside upper chest, press up then lower. Other hand empty.'),
  ('named/cypress/high-v1.png','603ce25147b1b2a019b376cf19a3d2b9b7809fac6056cdb6ad67be9600aa51ef',2149,732,'dumbbell incline raise','0325','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3cb9cde6-250f-4b9b-a566-e345ab1f837a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterdrücken mit Kurzhanteln im Schrägsitz
Summary: Die Arme bei gestütztem Rücken über Kopf strecken
Purpose: Die Arme bei gestütztem Rücken über Kopf strecken
Setup: Auf einer steil eingestellten verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln auf Schulterhöhe mit Handflächen nach vorn übernehmen.
Starting position: Auf einer steil eingestellten verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln auf Schulterhöhe mit Handflächen nach vorn übernehmen.
Ordered execution: 1. Auf einer steil eingestellten verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln auf Schulterhöhe mit Handflächen nach vorn übernehmen.
2. Beide Arme gleichmäßig über Kopf strecken und dabei ausatmen.
3. Langsam auf Schulterhöhe zurückkehren und gesichert übergeben.
Finish and reset: Langsam auf Schulterhöhe zurückkehren und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfbewegung üben und bei Rücklage abbrechen
Quality criteria: Die Rippen bleiben über dem Becken. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfbewegung üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Ohne Hanteln strecken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfbewegung üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Überkopfbewegung üben und bei Rücklage abbrechen.
Fallback: Ohne Hanteln strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline seated dumbbell overhead press
Summary: Extend the arms overhead with back support
Purpose: Extend the arms overhead with back support
Setup: Recline on a steep locked incline bench with feet planted and accept two light dumbbells at shoulder level with palms forward.
Starting position: Recline on a steep locked incline bench with feet planted and accept two light dumbbells at shoulder level with palms forward.
Ordered execution: 1. Recline on a steep locked incline bench with feet planted and accept two light dumbbells at shoulder level with palms forward.
2. Extend both arms overhead evenly while exhaling.
3. Return slowly to shoulder height and hand off securely.
Finish and reset: Return slowly to shoulder height and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Practice individually with direct spotting and handoff after free overhead motion and stop for backward arching
Quality criteria: Keep ribs over the pelvis. Practice individually with direct spotting and handoff after free overhead motion and stop for backward arching.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Reach up without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after free overhead motion and stop for backward arching.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after free overhead motion and stop for backward arching.
Fallback: Reach up without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On steep incline bench, two dumbbells at shoulders, palms forward press both overhead then lower to shoulders.'),
  ('named/cypress/extend-v1.png','cb0bac9bafbacd0643d2a5d3fd8567d2e808de4d36605095b6547c752669bfe2',2172,724,'dumbbell incline triceps extension','0330','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b6eafa67-0e19-473f-8194-e4b4b98df6a3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken über Kopf im Schrägsitz mit zwei Kurzhanteln
Summary: Die Ellenbogen bei langen Oberarmen strecken
Purpose: Die Ellenbogen bei langen Oberarmen strecken
Setup: An einer steilen verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Parallelgriff über Kopf übernehmen.
Starting position: An einer steilen verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Parallelgriff über Kopf übernehmen.
Ordered execution: 1. An einer steilen verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln im Parallelgriff über Kopf übernehmen.
2. Die Oberarme aufrecht lassen und die Ellenbogen leicht beugen und die Hanteln mit deutlichem Kopfabstand führen.
3. Zur Streckung zurückkehren und gesichert übergeben.
Finish and reset: Zur Streckung zurückkehren und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen behalten ihren Abstand; Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Armhebung üben und bei geringem Kopfabstand sofort stoppen
Quality criteria: Die Ellenbogen behalten ihren Abstand. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Armhebung üben und bei geringem Kopfabstand sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen behalten ihren Abstand. Ohne Hanteln strecken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Armhebung üben und bei geringem Kopfabstand sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach stabiler Armhebung üben und bei geringem Kopfabstand sofort stoppen.
Fallback: Ohne Hanteln strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated incline overhead two-dumbbell extension
Summary: Extend the elbows with upper arms upright
Purpose: Extend the elbows with upper arms upright
Setup: Recline against a steep locked incline bench with feet planted and accept two light dumbbells overhead in a neutral grip.
Starting position: Recline against a steep locked incline bench with feet planted and accept two light dumbbells overhead in a neutral grip.
Ordered execution: 1. Recline against a steep locked incline bench with feet planted and accept two light dumbbells overhead in a neutral grip.
2. Keep upper arms upright and bend the elbows slightly with the weights well clear of the head.
3. Return to extension and hand off securely.
Finish and reset: Return to extension and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain elbow spacing; Practice individually with direct spotting and handoff after a stable overhead reach and stop immediately for reduced head clearance
Quality criteria: Maintain elbow spacing. Practice individually with direct spotting and handoff after a stable overhead reach and stop immediately for reduced head clearance.
Common mistakes and corrections: Control is lost. → Maintain elbow spacing. Extend without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable overhead reach and stop immediately for reduced head clearance.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable overhead reach and stop immediately for reduced head clearance.
Fallback: Extend without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined on steep incline bench, two dumbbells overhead, only slight elbow bend keeping weights high above head, straighten elbows.'),
  ('named/cypress/short-v1.png','8aa0ea88479db79e10336ba7e3d911e271481b210165e3a2bddd0daf19ca2b14',2149,732,'dumbbell incline two arm extension','1733','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 78b99e35-bc14-4c54-86bb-768e3b139ed6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Kurzhanteldrücken vor der Brust im Schrägsitz
Summary: Die Arme mit eng geführten Ellenbogen ausstrecken
Purpose: Die Arme mit eng geführten Ellenbogen ausstrecken
Setup: An einer verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln dicht nebeneinander vor der Brust übernehmen.
Starting position: An einer verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln dicht nebeneinander vor der Brust übernehmen.
Ordered execution: 1. An einer verriegelten Schrägbank anlehnen und mit festen Füßen zwei leichte Kurzhanteln dicht nebeneinander vor der Brust übernehmen.
2. Mit nahen Ellenbogen beide Hanteln zusammen über die Brust drücken und die Ellenbogen weich lassen.
3. Ruhig zur Brustmitte zurückkehren und gesichert übergeben.
Finish and reset: Ruhig zur Brustmitte zurückkehren und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hanteln bleiben nahe beieinander; Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Kippen stoppen
Quality criteria: Die Hanteln bleiben nahe beieinander. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hanteln bleiben nahe beieinander. Nur den Weg ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherem Neutralgriff üben und bei Kippen stoppen.
Fallback: Nur den Weg ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close dumbbell incline press from the chest
Summary: Extend both arms with elbows near the sides
Purpose: Extend both arms with elbows near the sides
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells close together in front of the chest.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells close together in front of the chest.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells close together in front of the chest.
2. With elbows tucked press both weights together over the chest leaving elbows soft.
3. Return smoothly to the centre of the chest and hand off securely.
Finish and reset: Return smoothly to the centre of the chest and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weights close together; Practice individually with direct spotting and handoff after a stable neutral grip and stop for tipping
Quality criteria: Keep the weights close together. Practice individually with direct spotting and handoff after a stable neutral grip and stop for tipping.
Common mistakes and corrections: Control is lost. → Keep the weights close together. Trace the path without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a stable neutral grip and stop for tipping.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a stable neutral grip and stop for tipping.
Fallback: Trace the path without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Recline on incline bench. Two dumbbells very close together centred over chest, press up together, lower.'),
  ('named/cypress/fly-v1.png','e2ffd1c837cfef11fdeb19442070ac3603eed77aaa3ddfbd8573b80434eb5b06',2172,724,'dumbbell incline fly','0319','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b655a488-6e1e-4f35-ba31-5a7afb9dbbc6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Fliegende mit zwei Kurzhanteln im Schrägsitz
Summary: Die Brust beim Schließen der Arme kräftigen
Purpose: Die Brust beim Schließen der Arme kräftigen
Setup: Auf einer verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
Starting position: Auf einer verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
Ordered execution: 1. Auf einer verriegelten Schrägbank mit festen Füßen anlehnen und zwei leichte Kurzhanteln mit Handflächen zueinander über der Brust übernehmen.
2. Die leicht gebeugten Arme seitlich ein kurzes Stück öffnen und deutlich oberhalb der Schulterlinie stoppen.
3. Im Bogen zur Mitte zurückkehren und gesichert übergeben.
Finish and reset: Im Bogen zur Mitte zurückkehren und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt gleich; Nur einzeln mit direkter Sicherung und Übergabe nach freier Öffnung ohne Last üben und bei Schulterdruck abbrechen
Quality criteria: Der Ellenbogenwinkel bleibt gleich. Nur einzeln mit direkter Sicherung und Übergabe nach freier Öffnung ohne Last üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt gleich. Den Bogen ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Öffnung ohne Last üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach freier Öffnung ohne Last üben und bei Schulterdruck abbrechen.
Fallback: Den Bogen ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell incline fly
Summary: Strengthen the chest while closing the arms
Purpose: Strengthen the chest while closing the arms
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
2. Open the slightly bent arms a short way sideways stopping well above shoulder level.
3. Return in an arc to the centre and hand off securely.
Finish and reset: Return in an arc to the centre and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle steady; Practice individually with direct spotting and handoff after free unloaded opening and stop for shoulder pressure
Quality criteria: Keep the elbow angle steady. Practice individually with direct spotting and handoff after free unloaded opening and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the elbow angle steady. Rehearse the arc without weights.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after free unloaded opening and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after free unloaded opening and stop for shoulder pressure.
Fallback: Rehearse the arc without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Recline on incline bench. Two dumbbells above chest, open both nearly straight arms into high V, close.'),
  ('named/cypress/flyone-v1.png','80e31e92f9db0183a0dc8dd151422cb93a8ec96f50304277c9619b5a93463183',2172,724,'dumbbell incline one arm fly','1279','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8223f334-1526-4dc8-aff3-662ddc081bcc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmige Fliegende im Schrägsitz
Summary: Den Rumpf gegen die einseitige Öffnung stabilisieren
Purpose: Den Rumpf gegen die einseitige Öffnung stabilisieren
Setup: Auf der verriegelten Schrägbank mit festen Füßen anlehnen und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
Starting position: Auf der verriegelten Schrägbank mit festen Füßen anlehnen und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
Ordered execution: 1. Auf der verriegelten Schrägbank mit festen Füßen anlehnen und eine leichte Kurzhantel über einer Brustseite übernehmen und die freie Hand am Polster halten.
2. Den leicht gebeugten Arm ein kleines Stück seitlich öffnen und beide Schultern an der Lehne lassen.
3. Die Hantel im Bogen über die Brust zurückführen und nach gesicherter Übergabe wechseln.
Finish and reset: Die Hantel im Bogen über die Brust zurückführen und nach gesicherter Übergabe wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt mittig; Nur einzeln mit direkter Sicherung und Übergabe nach sicherer beidarmiger Öffnung üben und bei Rumpfdrehung stoppen
Quality criteria: Das Becken bleibt mittig. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer beidarmiger Öffnung üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt mittig. Ohne Hantel öffnen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer beidarmiger Öffnung üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer beidarmiger Öffnung üben und bei Rumpfdrehung stoppen.
Fallback: Ohne Hantel öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm incline fly
Summary: Stabilize the trunk against a one-sided opening
Purpose: Stabilize the trunk against a one-sided opening
Setup: Recline on a locked incline bench with feet planted and accept one light dumbbell over one side of the chest with the empty hand on the pad.
Starting position: Recline on a locked incline bench with feet planted and accept one light dumbbell over one side of the chest with the empty hand on the pad.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept one light dumbbell over one side of the chest with the empty hand on the pad.
2. Open the slightly bent arm a small way sideways keeping both shoulders against the pad.
3. Arc the weight back over the chest and change sides after a secure handoff.
Finish and reset: Arc the weight back over the chest and change sides after a secure handoff.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis centred; Practice individually with direct spotting and handoff after a secure two-arm fly and stop for trunk rotation
Quality criteria: Keep the pelvis centred. Practice individually with direct spotting and handoff after a secure two-arm fly and stop for trunk rotation.
Common mistakes and corrections: Control is lost. → Keep the pelvis centred. Open without the weight.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after a secure two-arm fly and stop for trunk rotation.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after a secure two-arm fly and stop for trunk rotation.
Fallback: Open without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Recline on incline bench. Empty hand holding bench. One dumbbell high above chest, open that arm outward just a little, close.'),
  ('named/cypress/turn-v1.png','4c01509987ea44a134d1b169fa8ad4fc9f9fab952126341f4c1a827b037a0752',2172,724,'dumbbell incline twisted flyes','0331','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e9e767c1-1fc6-420d-b7ae-933dafa10fa7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kurzhantel / Dumbbell (quantity 2), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Fliegende mit kleiner Griffdrehung im Schrägsitz
Summary: Das seitliche Öffnen mit einer Unterarmdrehung verbinden
Purpose: Das seitliche Öffnen mit einer Unterarmdrehung verbinden
Setup: An die verriegelte Schrägbank lehnen und bei festen Füßen zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Starting position: An die verriegelte Schrägbank lehnen und bei festen Füßen zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
Ordered execution: 1. An die verriegelte Schrägbank lehnen und bei festen Füßen zwei leichte Kurzhanteln über der Brust mit Handflächen zueinander übernehmen.
2. Beide Arme leicht gebeugt ein wenig seitlich öffnen und die Handflächen etwas zu den Füßen drehen.
3. Beim Schließen wieder zueinander drehen und gesichert übergeben.
Finish and reset: Beim Schließen wieder zueinander drehen und gesichert übergeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schulterdruck stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Drehung weglassen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Sicherung und Übergabe nach sicherer Öffnung ohne Drehung üben und bei Schulterdruck stoppen.
Fallback: Die Drehung weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline dumbbell fly with a small grip turn
Summary: Combine lateral opening with forearm rotation
Purpose: Combine lateral opening with forearm rotation
Setup: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
Starting position: Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
Ordered execution: 1. Recline on a locked incline bench with feet planted and accept two light dumbbells above the chest with palms facing each other.
2. Open both slightly bent arms a little sideways and turn palms slightly toward the feet.
3. Turn palms toward each other again while closing and hand off securely.
Finish and reset: Turn palms toward each other again while closing and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Practice individually with direct spotting and handoff after stable opening without rotation and stop for shoulder pressure
Quality criteria: Keep wrists straight. Practice individually with direct spotting and handoff after stable opening without rotation and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Omit the turn.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually with direct spotting and handoff after stable opening without rotation and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Practice individually with direct spotting and handoff after stable opening without rotation and stop for shoulder pressure.
Fallback: Omit the turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Incline bench. Two dumbbells above chest, high open V with small forearm rotation arrows then close.'),
  ('named/cypress/hold-v1.png','89a8e85134de15a379f1c214148ab5e4eb23f9d33dd74db376bd1f1feb9739b9',2172,724,'dumbbell incline fly on exercise ball','1277','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0a10c152-0e96-4e44-bcfb-a77a155a9e56

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Schrägbank / Incline bench (quantity 1), Gymnastikball / Stability ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ball zusammendrücken im gestützten Schrägsitz
Summary: Spannung der Brustmuskulatur ohne instabile Sitzfläche aufbauen
Purpose: Spannung der Brustmuskulatur ohne instabile Sitzfläche aufbauen
Setup: Mit Rücken und Becken auf der verriegelten Schrägbank und festen Füßen einen großen leichten Gymnastikball vor der Brust zwischen beiden Händen halten.
Starting position: Mit Rücken und Becken auf der verriegelten Schrägbank und festen Füßen einen großen leichten Gymnastikball vor der Brust zwischen beiden Händen halten.
Ordered execution: 1. Mit Rücken und Becken auf der verriegelten Schrägbank und festen Füßen einen großen leichten Gymnastikball vor der Brust zwischen beiden Händen halten.
2. Mit leicht gebeugten Ellenbogen von beiden Seiten sanft gegen den Ball drücken und weiteratmen.
3. Den Druck lösen und den Ball vor der Brust sichern.
Finish and reset: Den Druck lösen und den Ball vor der Brust sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ball bleibt in den Händen; Nur einzeln unter direkter Aufsicht nach stabilem Sitz üben und bei Abrutschen des Balls stoppen
Quality criteria: Der Ball bleibt in den Händen. Nur einzeln unter direkter Aufsicht nach stabilem Sitz üben und bei Abrutschen des Balls stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ball bleibt in den Händen. Mit weniger Druck beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Sitz üben und bei Abrutschen des Balls stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Sitz üben und bei Abrutschen des Balls stoppen.
Fallback: Mit weniger Druck beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported incline stability ball chest squeeze
Summary: Build chest tension on a stable seat
Purpose: Build chest tension on a stable seat
Setup: Rest the back and pelvis on a locked incline bench with feet planted and hold a large light stability ball between both hands in front of the chest.
Starting position: Rest the back and pelvis on a locked incline bench with feet planted and hold a large light stability ball between both hands in front of the chest.
Ordered execution: 1. Rest the back and pelvis on a locked incline bench with feet planted and hold a large light stability ball between both hands in front of the chest.
2. With elbows slightly bent press gently inward on both sides of the ball while breathing freely.
3. Release the pressure and steady the ball in front of the chest.
Finish and reset: Release the pressure and steady the ball in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ball in the hands; Practice individually under direct supervision after a secure seated position and stop if the ball slips
Quality criteria: Keep the ball in the hands. Practice individually under direct supervision after a secure seated position and stop if the ball slips.
Common mistakes and corrections: Control is lost. → Keep the ball in the hands. Start with less pressure.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a secure seated position and stop if the ball slips.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a secure seated position and stop if the ball slips.
Fallback: Start with less pressure
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated with back supported by inclined bench. Large exercise ball held BETWEEN HANDS at chest throughout, inward pressure arrows, release pressure.'),
  ('named/cypress/ghd-v1.png','f866ed589c4e51f7b730750c2889f393c61ebf084da531aab865619b448d2c42',2149,732,'glute-ham raise','3193','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 30b8d4c7-07e7-403b-a48c-543eb83f5e1d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Glute-Ham-Gerät / Glute-ham developer (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kurzes Beinbeugen am Glute-Ham-Gerät
Summary: Die hinteren Oberschenkel bei stabiler Hüfte kräftigen
Purpose: Die hinteren Oberschenkel bei stabiler Hüfte kräftigen
Setup: Am eingestellten Glute-Ham-Gerät die Füße sichern und die Knie am Rundpolster mit leicht angehobenem Rumpf und gekreuzten Armen abstützen.
Starting position: Am eingestellten Glute-Ham-Gerät die Füße sichern und die Knie am Rundpolster mit leicht angehobenem Rumpf und gekreuzten Armen abstützen.
Ordered execution: 1. Am eingestellten Glute-Ham-Gerät die Füße sichern und die Knie am Rundpolster mit leicht angehobenem Rumpf und gekreuzten Armen abstützen.
2. Mit gestreckter Hüfte die Knie ein wenig öffnen und den Körper als Einheit in Richtung Waagerechte senken.
3. Die Knie wieder beugen und zur stabilen Ausgangslage zurückkehren.
Finish and reset: Die Knie wieder beugen und zur stabilen Ausgangslage zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt zwischen Knien und Schultern in einer Linie; Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei Durchhängen sofort abbrechen
Quality criteria: Die Hüfte bleibt zwischen Knien und Schultern in einer Linie. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei Durchhängen sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt zwischen Knien und Schultern in einer Linie. Nur die Ausgangslage halten.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei Durchhängen sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei Durchhängen sofort abbrechen.
Fallback: Nur die Ausgangslage halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short glute-ham developer knee curl
Summary: Strengthen the hamstrings with hips stable
Purpose: Strengthen the hamstrings with hips stable
Setup: Secure the feet in an adjusted glute-ham developer with knees supported at the rounded pad and torso slightly raised and arms crossed.
Starting position: Secure the feet in an adjusted glute-ham developer with knees supported at the rounded pad and torso slightly raised and arms crossed.
Ordered execution: 1. Secure the feet in an adjusted glute-ham developer with knees supported at the rounded pad and torso slightly raised and arms crossed.
2. Keep the hips extended and open the knees slightly to lower the body as a unit toward horizontal.
3. Bend the knees again to return to the stable starting position.
Finish and reset: Bend the knees again to return to the stable starting position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips in line with knees and shoulders; Practice individually under direct specialist supervision after a secure hold and stop immediately for sagging
Quality criteria: Keep hips in line with knees and shoulders. Practice individually under direct specialist supervision after a secure hold and stop immediately for sagging.
Common mistakes and corrections: Control is lost. → Keep hips in line with knees and shoulders. Hold only the starting position.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure hold and stop immediately for sagging.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure hold and stop immediately for sagging.
Fallback: Hold only the starting position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On glute ham developer with feet fixed behind, knees supported by raised curved pad. Straight knee-to-head line slightly above horizontal, lower toward horizontal from knees then rise.'),
  ('named/cypress/extension-v2.png','9f76f03d03e62d915342ef23b462c4f7eabb6c55f86a18c5085a956041264c16',2172,724,'hyperextension','0489','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 08057439-58e4-4149-863a-c5c5ef79d0e5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hyperextensionsbank / Hyperextension bench (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Hüftbeuge / Hinge

German exercise reference
Name: Hüftstrecken an der Rückenstreckbank
Summary: Den Rücken beim Aufrichten aus der Hüfte stabilisieren
Purpose: Den Rücken beim Aufrichten aus der Hüfte stabilisieren
Setup: Die Oberschenkel an der eingestellten Rückenstreckbank unterhalb der Hüftfalte auflegen und die Füße sichern und Arme vor der Brust kreuzen.
Starting position: Die Oberschenkel an der eingestellten Rückenstreckbank unterhalb der Hüftfalte auflegen und die Füße sichern und Arme vor der Brust kreuzen.
Ordered execution: 1. Die Oberschenkel an der eingestellten Rückenstreckbank unterhalb der Hüftfalte auflegen und die Füße sichern und Arme vor der Brust kreuzen.
2. Den Oberkörper bei langem Rücken langsam aus der Hüfte ein Stück absenken.
3. Aus Hüfte und Gesäß nur bis zur geraden Körperlinie aufrichten.
Finish and reset: Aus Hüfte und Gesäß nur bis zur geraden Körperlinie aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Verlängerung des Rückens halten; Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Druck im Rücken stoppen
Quality criteria: Den Kopf in Verlängerung des Rückens halten. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Druck im Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Verlängerung des Rückens halten. Weniger weit absenken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Druck im Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Aufsicht nach stabilem Hüftknick üben und bei Druck im Rücken stoppen.
Fallback: Weniger weit absenken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip extension on a back extension bench
Summary: Steady the spine while rising from a hip hinge
Purpose: Steady the spine while rising from a hip hinge
Setup: Support the thighs below the hip crease on an adjusted back extension bench with feet secured and arms crossed at the chest.
Starting position: Support the thighs below the hip crease on an adjusted back extension bench with feet secured and arms crossed at the chest.
Ordered execution: 1. Support the thighs below the hip crease on an adjusted back extension bench with feet secured and arms crossed at the chest.
2. Hinge at the hips to lower the torso a short way with a long spine.
3. Extend the hips using the glutes only until the body forms a straight line.
Finish and reset: Extend the hips using the glutes only until the body forms a straight line.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the head with the spine; Practice individually under direct supervision after a stable hinge and stop for back pressure
Quality criteria: Align the head with the spine. Practice individually under direct supervision after a stable hinge and stop for back pressure.
Common mistakes and corrections: Control is lost. → Align the head with the spine. Reduce the lowering range.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct supervision after a stable hinge and stop for back pressure.
Prerequisites: Understand the stop signal. Practice individually under direct supervision after a stable hinge and stop for back pressure.
Fallback: Reduce the lowering range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Feet fixed on angled back extension bench, thighs supported. Arms crossed, body straight, hinge at hips with spine straight, return just to straight line. Precise top posture. Panel 1 and panel 3 have a perfectly straight diagonal line from heel through hip to shoulder and head at 45 degrees. No curvature or lifting beyond this straight line. Panel 2 hips hinge gently so torso is horizontal. Feet fixed.'),
  ('named/cypress/hack-v1.png','f84c1ae410e342eb4a321c9f2dce3a82c150f7dfefea5f3899ac7d4ccf3e1690',2172,724,'sled hack squat','0741','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a722592e-1b49-4cca-aaf1-e14d1bb83448

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Geführte Hackenschmidt-Kniebeuge am Schlitten
Summary: Hüfte und Knie bei gestütztem Rücken strecken
Purpose: Hüfte und Knie bei gestütztem Rücken strecken
Setup: Am leicht eingestellten Hackenschmidt-Schlitten mit geprüften Anschlägen Rücken und Schultern anlegen und beide Füße schulterbreit aufsetzen und die Griffe fassen.
Starting position: Am leicht eingestellten Hackenschmidt-Schlitten mit geprüften Anschlägen Rücken und Schultern anlegen und beide Füße schulterbreit aufsetzen und die Griffe fassen.
Ordered execution: 1. Am leicht eingestellten Hackenschmidt-Schlitten mit geprüften Anschlägen Rücken und Schultern anlegen und beide Füße schulterbreit aufsetzen und die Griffe fassen.
2. Hüften und Knie gemeinsam beugen und nur so tief gehen wie Becken und Fersen aufliegen.
3. Über beide Füße hochdrücken und die Knie weich lassen und den Schlitten sichern.
Finish and reset: Über beide Füße hochdrücken und die Knie weich lassen und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen der Fußrichtung; Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens stoppen
Quality criteria: Die Knie folgen der Fußrichtung. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen der Fußrichtung. Die Tiefe verringern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens stoppen.
Fallback: Die Tiefe verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Guided hack squat on a sled
Summary: Extend hips and knees with back support
Purpose: Extend hips and knees with back support
Setup: Set light resistance and check stops on the hack squat sled then support back and shoulders and place feet shoulder-width apart on the platform and take the handles.
Starting position: Set light resistance and check stops on the hack squat sled then support back and shoulders and place feet shoulder-width apart on the platform and take the handles.
Ordered execution: 1. Set light resistance and check stops on the hack squat sled then support back and shoulders and place feet shoulder-width apart on the platform and take the handles.
2. Bend hips and knees together only as far as the pelvis and heels stay supported.
3. Push up through both feet with knees soft and secure the sled.
Finish and reset: Push up through both feet with knees soft and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees toward the toes; Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts
Quality criteria: Track knees toward the toes. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Common mistakes and corrections: Control is lost. → Track knees toward the toes. Reduce depth.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Fallback: Reduce depth
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing on hack squat machine inclined track, shoulder pads and back support. Bend knees to half squat then push up.'),
  ('named/cypress/press-v1.png','8ebdebd8d8bcb779e03b286289e853b5bd0bce72f626dbabdc2ecdb754a436de',2172,724,'sled 45° leg press (side pov)','1463','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f0226858-2ec0-4a39-85a3-6892c4757256

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beidbeinige Beinpresse am 45°-Schlitten
Summary: Beide Beine gegen den geführten Schlitten strecken
Purpose: Beide Beine gegen den geführten Schlitten strecken
Setup: Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen Rücken und Becken anlegen und beide Füße schulterbreit auf der Platte platzieren und die Griffe fassen.
Starting position: Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen Rücken und Becken anlegen und beide Füße schulterbreit auf der Platte platzieren und die Griffe fassen.
Ordered execution: 1. Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen Rücken und Becken anlegen und beide Füße schulterbreit auf der Platte platzieren und die Griffe fassen.
2. Die Platte gleichmäßig mit beiden Füßen wegdrücken und vor der vollen Kniestreckung umkehren.
3. Die Knie bis zur individuell sicheren Tiefe beugen und den Schlitten verriegeln.
Finish and reset: Die Knie bis zur individuell sicheren Tiefe beugen und den Schlitten verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben auf der Platte; Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens abbrechen
Quality criteria: Die Fersen bleiben auf der Platte. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben auf der Platte. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Verriegelungsprobe üben und bei Abheben des Beckens abbrechen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg 45-degree sled press
Summary: Extend both legs against a guided sled
Purpose: Extend both legs against a guided sled
Setup: Set light resistance and check stops on the 45-degree sled then brace back and pelvis and place both feet shoulder-width apart on the plate and grasp the handles.
Starting position: Set light resistance and check stops on the 45-degree sled then brace back and pelvis and place both feet shoulder-width apart on the plate and grasp the handles.
Ordered execution: 1. Set light resistance and check stops on the 45-degree sled then brace back and pelvis and place both feet shoulder-width apart on the plate and grasp the handles.
2. Press the plate away evenly with both feet and reverse before full knee extension.
3. Bend knees to a secure individual depth and lock the sled.
Finish and reset: Bend knees to a secure individual depth and lock the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels on the plate; Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts
Quality criteria: Keep heels on the plate. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Common mistakes and corrections: Control is lost. → Keep heels on the plate. Reduce the range.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after rehearsing the lock and stop if the pelvis lifts.
Fallback: Reduce the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated angled 45-degree leg press. Both feet on footplate shoulder width, knees flexed, push up rails knees still soft, return.'),
  ('named/cypress/single-v1.png','8584c2cd6af502268f039d5c8cff9e620c50089231fc8f249ffaf01600ee336e',2172,724,'sled 45 degrees one leg press','1425','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 99ac3309-4360-45d6-8fe4-3a84f9bd47b8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Einbeinige Beinpresse am 45°-Schlitten
Summary: Den Schlitten einseitig bei stabilem Becken bewegen
Purpose: Den Schlitten einseitig bei stabilem Becken bewegen
Setup: Am für Einzelbeine geeigneten 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen eine Fußsohle auf die Platte setzen und den anderen Fuß auf der festen Ablage sichern.
Starting position: Am für Einzelbeine geeigneten 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen eine Fußsohle auf die Platte setzen und den anderen Fuß auf der festen Ablage sichern.
Ordered execution: 1. Am für Einzelbeine geeigneten 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen eine Fußsohle auf die Platte setzen und den anderen Fuß auf der festen Ablage sichern.
2. Mit aufliegendem Becken die Platte ein Stück wegdrücken und das Knie weich lassen.
3. Ruhig zurückkehren und den Schlitten vor dem Seitenwechsel verriegeln.
Finish and reset: Ruhig zurückkehren und den Schlitten vor dem Seitenwechsel verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Knie bleibt in Fußrichtung; Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Drücken üben und bei Beckendrehung abbrechen
Quality criteria: Das Knie bleibt in Fußrichtung. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Drücken üben und bei Beckendrehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Knie bleibt in Fußrichtung. Mit beiden Beinen drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Drücken üben und bei Beckendrehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Drücken üben und bei Beckendrehung abbrechen.
Fallback: Mit beiden Beinen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg 45-degree sled press
Summary: Drive the sled on one side with the pelvis steady
Purpose: Drive the sled on one side with the pelvis steady
Setup: On a 45-degree sled rated for single-leg work set light resistance and check stops then plant one sole on the plate and secure the other foot on the fixed rest.
Starting position: On a 45-degree sled rated for single-leg work set light resistance and check stops then plant one sole on the plate and secure the other foot on the fixed rest.
Ordered execution: 1. On a 45-degree sled rated for single-leg work set light resistance and check stops then plant one sole on the plate and secure the other foot on the fixed rest.
2. Keep the pelvis supported and press the plate a short way leaving the knee soft.
3. Return smoothly and lock the sled before changing sides.
Finish and reset: Return smoothly and lock the sled before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the knee with the foot; Practice individually under direct specialist supervision after secure two-leg pressing and stop for pelvic rotation
Quality criteria: Align the knee with the foot. Practice individually under direct specialist supervision after secure two-leg pressing and stop for pelvic rotation.
Common mistakes and corrections: Control is lost. → Align the knee with the foot. Use both legs.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after secure two-leg pressing and stop for pelvic rotation.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after secure two-leg pressing and stop for pelvic rotation.
Fallback: Use both legs
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. 45-degree sled leg press with one foot centred on moving plate, other foot on fixed rest below, one leg presses up track then bends.'),
  ('named/cypress/wide-v1.png','10131b5fbd1008fe6dfdf51442c3515cb8a224b46542a992eb90f3aa8ceb559b',2172,724,'sled 45в° leg wide press','0739','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5320608f-7514-4888-a48d-5c7fd789fa41

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Breite Beinpresse am 45°-Schlitten
Summary: Die Hüfte aus einer etwas breiteren Fußstellung strecken
Purpose: Die Hüfte aus einer etwas breiteren Fußstellung strecken
Setup: Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen den Rücken anlegen und die Füße etwas breiter als schulterbreit aufsetzen und die Griffe fassen.
Starting position: Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen den Rücken anlegen und die Füße etwas breiter als schulterbreit aufsetzen und die Griffe fassen.
Ordered execution: 1. Am leicht eingestellten 45°-Schlitten mit geprüften Anschlägen den Rücken anlegen und die Füße etwas breiter als schulterbreit aufsetzen und die Griffe fassen.
2. Mit beiden ganzen Füßen die Platte wegdrücken und die Knie vor der vollen Streckung weich halten.
3. Kontrolliert bis zur stabilen Tiefe zurückkehren und den Schlitten sichern.
Finish and reset: Kontrolliert bis zur stabilen Tiefe zurückkehren und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen den leicht geöffneten Fußspitzen; Nur einzeln unter direkter Fachaufsicht nach sicherem Standardstand üben und bei Einknicken der Knie abbrechen
Quality criteria: Die Knie folgen den leicht geöffneten Fußspitzen. Nur einzeln unter direkter Fachaufsicht nach sicherem Standardstand üben und bei Einknicken der Knie abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen den leicht geöffneten Fußspitzen. Die Füße schulterbreit setzen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem Standardstand üben und bei Einknicken der Knie abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem Standardstand üben und bei Einknicken der Knie abbrechen.
Fallback: Die Füße schulterbreit setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-stance 45-degree sled press
Summary: Extend the hips from a slightly wider stance
Purpose: Extend the hips from a slightly wider stance
Setup: Set light resistance and check stops on the 45-degree sled then support the back and take the handles with feet just wider than shoulder width on the plate.
Starting position: Set light resistance and check stops on the 45-degree sled then support the back and take the handles with feet just wider than shoulder width on the plate.
Ordered execution: 1. Set light resistance and check stops on the 45-degree sled then support the back and take the handles with feet just wider than shoulder width on the plate.
2. Press through both whole feet and keep knees soft short of full extension.
3. Return under control to a stable depth and secure the sled.
Finish and reset: Return under control to a stable depth and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees toward slightly turned-out toes; Practice individually under direct specialist supervision after a stable standard stance and stop if knees collapse inward
Quality criteria: Track knees toward slightly turned-out toes. Practice individually under direct specialist supervision after a stable standard stance and stop if knees collapse inward.
Common mistakes and corrections: Control is lost. → Track knees toward slightly turned-out toes. Move feet to shoulder width.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a stable standard stance and stop if knees collapse inward.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a stable standard stance and stop if knees collapse inward.
Fallback: Move feet to shoulder width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Oblique front view of 45-degree leg press feet set wide both knees flexed, press up knees still soft then return.'),
  ('named/cypress/lying-v1.png','bd8c7b889d6f8c986c6291e484927aaf41242ef990a0cd0782b447825da94c63',2172,724,'sled lying squat','0744','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e61241aa-4b8b-42bd-97a1-bd0142945e5a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beinpresse am horizontalen Schlitten in Rückenlage
Summary: Die Beine bei aufliegendem Rücken gemeinsam strecken
Purpose: Die Beine bei aufliegendem Rücken gemeinsam strecken
Setup: Am leicht eingestellten waagerechten Schlitten mit geprüften Anschlägen in Rückenlage beide Füße schulterbreit aufsetzen und die Seitengriffe fassen.
Starting position: Am leicht eingestellten waagerechten Schlitten mit geprüften Anschlägen in Rückenlage beide Füße schulterbreit aufsetzen und die Seitengriffe fassen.
Ordered execution: 1. Am leicht eingestellten waagerechten Schlitten mit geprüften Anschlägen in Rückenlage beide Füße schulterbreit aufsetzen und die Seitengriffe fassen.
2. Die Platte gleichmäßig wegdrücken und beide Knie leicht gebeugt lassen.
3. Bei stabilem Becken langsam zur Startposition zurückkehren und den Schlitten sichern.
Finish and reset: Bei stabilem Becken langsam zur Startposition zurückkehren und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen behalten Kontakt; Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rundung im unteren Rücken abbrechen
Quality criteria: Die Fersen behalten Kontakt. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rundung im unteren Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen behalten Kontakt. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rundung im unteren Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rundung im unteren Rücken abbrechen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine horizontal sled press
Summary: Extend the legs together with the back supported
Purpose: Extend the legs together with the back supported
Setup: Lie back on a horizontal sled with light resistance and checked stops then place feet shoulder-width apart on the plate and hold the side handles.
Starting position: Lie back on a horizontal sled with light resistance and checked stops then place feet shoulder-width apart on the plate and hold the side handles.
Ordered execution: 1. Lie back on a horizontal sled with light resistance and checked stops then place feet shoulder-width apart on the plate and hold the side handles.
2. Press evenly away leaving both knees slightly bent.
3. Keep the pelvis steady while returning slowly to the start and secure the sled.
Finish and reset: Keep the pelvis steady while returning slowly to the start and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain heel contact; Practice individually under direct specialist supervision after a secure stop rehearsal and stop for lower back rounding
Quality criteria: Maintain heel contact. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for lower back rounding.
Common mistakes and corrections: Control is lost. → Maintain heel contact. Reduce the range.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for lower back rounding.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for lower back rounding.
Fallback: Reduce the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Reclined almost flat on horizontal sled leg press feet on upright plate with knees bent, extend legs horizontally knees still soft, then return.'),
  ('named/cypress/calves-v1.png','a15001bdce4e7e215d20f6c88e6456c1917c5d5dbac336cd3ab73c622c559c87',2172,724,'hack calf raise','1383','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 77a2f4b7-3a7e-42f9-a4e2-f3cad578dbdf

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Beidbeiniges Wadenheben am Hackenschmidt-Schlitten
Summary: Beide Fersen aus den Sprunggelenken anheben
Purpose: Beide Fersen aus den Sprunggelenken anheben
Setup: Am für Wadenheben zugelassenen Hackenschmidt-Schlitten mit leichtem Widerstand die Anschläge prüfen und beide Füße sicher auf die Plattform stellen und die Griffe fassen.
Starting position: Am für Wadenheben zugelassenen Hackenschmidt-Schlitten mit leichtem Widerstand die Anschläge prüfen und beide Füße sicher auf die Plattform stellen und die Griffe fassen.
Ordered execution: 1. Am für Wadenheben zugelassenen Hackenschmidt-Schlitten mit leichtem Widerstand die Anschläge prüfen und beide Füße sicher auf die Plattform stellen und die Griffe fassen.
2. Mit weichen Knien über die Fußballen drücken und beide Fersen leicht heben.
3. Die Fersen gleichmäßig zur Plattform senken und den Schlitten sichern.
Finish and reset: Die Fersen gleichmäßig zur Plattform senken und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knöchel bleiben über den Füßen; Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rutschen abbrechen
Quality criteria: Die Knöchel bleiben über den Füßen. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knöchel bleiben über den Füßen. Die Fersen weniger weit heben.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Stoppübung üben und bei Rutschen abbrechen.
Fallback: Die Fersen weniger weit heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg hack sled calf raise
Summary: Raise both heels through the ankles
Purpose: Raise both heels through the ankles
Setup: Use a hack sled rated for calf raises with light resistance and checked stops and plant both feet securely on the platform and take the handles.
Starting position: Use a hack sled rated for calf raises with light resistance and checked stops and plant both feet securely on the platform and take the handles.
Ordered execution: 1. Use a hack sled rated for calf raises with light resistance and checked stops and plant both feet securely on the platform and take the handles.
2. Keep knees soft and press through the balls of the feet to lift both heels slightly.
3. Lower heels evenly to the platform and secure the sled.
Finish and reset: Lower heels evenly to the platform and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ankles aligned over the feet; Practice individually under direct specialist supervision after a secure stop rehearsal and stop for slipping
Quality criteria: Keep ankles aligned over the feet. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for slipping.
Common mistakes and corrections: Control is lost. → Keep ankles aligned over the feet. Raise the heels less.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure stop rehearsal and stop for slipping.
Fallback: Raise the heels less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing on hack sled with back supported under shoulder pads holding handles. Both feet flat, both heels rise slightly then lower. Knees remain soft.'),
  ('named/cypress/calfone-v1.png','c010a925bc448b388dbf9fdf3822f4203b5973a7d30909257710a06372a75237',2172,724,'hack one leg calf raise','1384','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6bfa0464-4737-4942-ad94-cad4bbb47939

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Einbeiniges Wadenheben am Hackenschmidt-Schlitten
Summary: Die Ferse einseitig bei stabiler Hüfte heben
Purpose: Die Ferse einseitig bei stabiler Hüfte heben
Setup: Am für einbeiniges Wadenheben zugelassenen Hackenschmidt-Schlitten mit geringem Widerstand eine Fußsohle aufsetzen und den freien Fuß auf der festen Ablage sichern und die Griffe fassen.
Starting position: Am für einbeiniges Wadenheben zugelassenen Hackenschmidt-Schlitten mit geringem Widerstand eine Fußsohle aufsetzen und den freien Fuß auf der festen Ablage sichern und die Griffe fassen.
Ordered execution: 1. Am für einbeiniges Wadenheben zugelassenen Hackenschmidt-Schlitten mit geringem Widerstand eine Fußsohle aufsetzen und den freien Fuß auf der festen Ablage sichern und die Griffe fassen.
2. Bei weichem Standknie die belastete Ferse ein kleines Stück anheben.
3. Die Ferse langsam senken und vor dem Seitenwechsel den Schlitten verriegeln.
Finish and reset: Die Ferse langsam senken und vor dem Seitenwechsel den Schlitten verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt waagerecht; Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Heben üben und bei seitlichem Kippen stoppen
Quality criteria: Das Becken bleibt waagerecht. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Heben üben und bei seitlichem Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt waagerecht. Beide Füße belasten.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Heben üben und bei seitlichem Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Heben üben und bei seitlichem Kippen stoppen.
Fallback: Beide Füße belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg hack sled calf raise
Summary: Lift one heel with a steady pelvis
Purpose: Lift one heel with a steady pelvis
Setup: Use a hack sled rated for single-leg calf raises with light resistance and plant one foot on the platform and the free foot on the fixed rest and hold the handles.
Starting position: Use a hack sled rated for single-leg calf raises with light resistance and plant one foot on the platform and the free foot on the fixed rest and hold the handles.
Ordered execution: 1. Use a hack sled rated for single-leg calf raises with light resistance and plant one foot on the platform and the free foot on the fixed rest and hold the handles.
2. Keep the working knee soft and lift the working heel a small distance.
3. Lower slowly and lock the sled before switching sides.
Finish and reset: Lower slowly and lock the sled before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis level; Practice individually under direct specialist supervision after a secure two-leg raise and stop for sideways tilt
Quality criteria: Keep the pelvis level. Practice individually under direct specialist supervision after a secure two-leg raise and stop for sideways tilt.
Common mistakes and corrections: Control is lost. → Keep the pelvis level. Use both feet.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure two-leg raise and stop for sideways tilt.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure two-leg raise and stop for sideways tilt.
Fallback: Use both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing on hack sled with back support, one foot on platform, other foot on separate rest. Raise working heel slightly then lower holding handles.'),
  ('named/cypress/lean-v1.png','7dfc8114bd50c919c60569267b55dd41c3364e5de5aaf19486b80d3212358a4f',2172,724,'sled forward angled calf raise','0742','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d1ad801d-3ace-45c4-be33-d66cf161f8ea

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben mit Vorneigung am Schlitten
Summary: Die Fersen bei gestützter Vorlage anheben
Purpose: Die Fersen bei gestützter Vorlage anheben
Setup: Am leicht eingestellten Schlitten für vorgebeugtes Wadenheben beide Füße sicher aufstellen und die Brust am Schrägpolster abstützen und die Griffe fassen.
Starting position: Am leicht eingestellten Schlitten für vorgebeugtes Wadenheben beide Füße sicher aufstellen und die Brust am Schrägpolster abstützen und die Griffe fassen.
Ordered execution: 1. Am leicht eingestellten Schlitten für vorgebeugtes Wadenheben beide Füße sicher aufstellen und die Brust am Schrägpolster abstützen und die Griffe fassen.
2. Die Fersen gleichmäßig ein kleines Stück anheben und dabei die Knie weich halten.
3. Langsam zurück auf beide Sohlen kommen und den Schlitten sichern.
Finish and reset: Langsam zurück auf beide Sohlen kommen und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt am Polster; Nur einzeln unter direkter Fachaufsicht nach Prüfung der Anschläge üben und bei Kontaktverlust stoppen
Quality criteria: Die Brust bleibt am Polster. Nur einzeln unter direkter Fachaufsicht nach Prüfung der Anschläge üben und bei Kontaktverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt am Polster. Die Hubhöhe verkleinern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach Prüfung der Anschläge üben und bei Kontaktverlust stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach Prüfung der Anschläge üben und bei Kontaktverlust stoppen.
Fallback: Die Hubhöhe verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward-leaning sled calf raise
Summary: Raise both heels with the torso supported in a lean
Purpose: Raise both heels with the torso supported in a lean
Setup: On a light forward-leaning calf sled plant both feet securely and support the chest on the angled pad and grasp the handles.
Starting position: On a light forward-leaning calf sled plant both feet securely and support the chest on the angled pad and grasp the handles.
Ordered execution: 1. On a light forward-leaning calf sled plant both feet securely and support the chest on the angled pad and grasp the handles.
2. Lift both heels evenly a short distance with knees soft.
3. Slowly return to both soles and secure the sled.
Finish and reset: Slowly return to both soles and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest on the pad; Practice individually under direct specialist supervision after checking stops and stop for loss of contact
Quality criteria: Keep the chest on the pad. Practice individually under direct specialist supervision after checking stops and stop for loss of contact.
Common mistakes and corrections: Control is lost. → Keep the chest on the pad. Reduce the height.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after checking stops and stop for loss of contact.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after checking stops and stop for loss of contact.
Fallback: Reduce the height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lean forward with chest supported at angled calf sled, both feet on platform. Raise heels, lower heels.'),
  ('named/cypress/ankle-v2.png','d18fd21c7b55aa342884daa44cea1917a5ccbf9b2fbd16fe869338b8f71717b3',2172,724,'sled 45в° calf press','0738','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d1b53e0a-9eea-4314-910f-85560d9081d7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenpresse am 45°-Schlitten mit ruhigen Knien
Summary: Die Fußgelenke gegen die geneigte Platte strecken
Purpose: Die Fußgelenke gegen die geneigte Platte strecken
Setup: Am für Wadenarbeit zugelassenen 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen Rücken und Becken anlegen und beide Vorfüße sicher auf die Wadenauflage setzen.
Starting position: Am für Wadenarbeit zugelassenen 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen Rücken und Becken anlegen und beide Vorfüße sicher auf die Wadenauflage setzen.
Ordered execution: 1. Am für Wadenarbeit zugelassenen 45°-Schlitten mit geringem Widerstand und geprüften Anschlägen Rücken und Becken anlegen und beide Vorfüße sicher auf die Wadenauflage setzen.
2. Bei leicht gebeugten ruhigen Knien die Platte mit den Fußballen ein kleines Stück wegdrücken.
3. In die neutrale Fußstellung zurückkehren und den Schlitten sichern.
Finish and reset: In die neutrale Fußstellung zurückkehren und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben auf gleicher Höhe; Nur einzeln unter direkter Fachaufsicht nach sicherer Druckprobe üben und bei Rutschen stoppen
Quality criteria: Die Fersen bleiben auf gleicher Höhe. Nur einzeln unter direkter Fachaufsicht nach sicherer Druckprobe üben und bei Rutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben auf gleicher Höhe. Den Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Druckprobe üben und bei Rutschen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Druckprobe üben und bei Rutschen stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: 45-degree sled calf press with steady knees
Summary: Extend the ankles against the inclined plate
Purpose: Extend the ankles against the inclined plate
Setup: On a 45-degree sled rated for calf work use light resistance and checked stops and support back and pelvis with both forefeet securely on the calf platform.
Starting position: On a 45-degree sled rated for calf work use light resistance and checked stops and support back and pelvis with both forefeet securely on the calf platform.
Ordered execution: 1. On a 45-degree sled rated for calf work use light resistance and checked stops and support back and pelvis with both forefeet securely on the calf platform.
2. Keep softly bent knees still and press the plate a short way away through the balls of the feet.
3. Return to neutral ankles and secure the sled.
Finish and reset: Return to neutral ankles and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels level with each other; Practice individually under direct specialist supervision after a secure press rehearsal and stop for slipping
Quality criteria: Keep heels level with each other. Practice individually under direct specialist supervision after a secure press rehearsal and stop for slipping.
Common mistakes and corrections: Control is lost. → Keep heels level with each other. Shorten the travel.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure press rehearsal and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure press rehearsal and stop for slipping.
Fallback: Shorten the travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. 45-degree sled calf press seated both forefeet on plate. Almost straight knees stay soft, heels move forward then return, arrows at ankles. Important calf-specific correction. Knees remain at the SAME almost-straight angle in every panel. Show the heel lifting a few centimetres AWAY from the footplate with forefeet still planted in panel 2. Add a short curved arrow at the heel only. Do not bend or straighten knees.'),
  ('named/cypress/combo-v1.png','cbd76f1eafbfff7f23a80f0a05e0325520eb449301f8b74c363d69edd606a09b',2172,724,'sled calf press on leg press','1391','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f4549ab6-dff6-40b3-b8d0-964e9d419b68

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Drücken / Push

German exercise reference
Name: Beinpresse mit anschließendem Wadendruck am Schlitten
Summary: Beinstreckung und Fußarbeit nacheinander ausführen
Purpose: Beinstreckung und Fußarbeit nacheinander ausführen
Setup: Am für beide Bewegungen zugelassenen leichten Beinpressenschlitten mit geprüften Anschlägen den Rücken anlegen und beide Sohlen auf die Platte setzen und die Griffe fassen.
Starting position: Am für beide Bewegungen zugelassenen leichten Beinpressenschlitten mit geprüften Anschlägen den Rücken anlegen und beide Sohlen auf die Platte setzen und die Griffe fassen.
Ordered execution: 1. Am für beide Bewegungen zugelassenen leichten Beinpressenschlitten mit geprüften Anschlägen den Rücken anlegen und beide Sohlen auf die Platte setzen und die Griffe fassen.
2. Mit beiden Beinen bis zu weichen Knien drücken und erst dann beide Fersen leicht anheben.
3. Zuerst die Fersen aufsetzen und dann die Knie langsam beugen und den Schlitten sichern.
Finish and reset: Zuerst die Fersen aufsetzen und dann die Knie langsam beugen und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fußballen behalten vollen Kontakt; Nur einzeln unter direkter Fachaufsicht nach sicherer Einzelprobe beider Bewegungen üben und bei Rutschen abbrechen
Quality criteria: Die Fußballen behalten vollen Kontakt. Nur einzeln unter direkter Fachaufsicht nach sicherer Einzelprobe beider Bewegungen üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fußballen behalten vollen Kontakt. Nur die Beinpresse ausführen.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Einzelprobe beider Bewegungen üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Einzelprobe beider Bewegungen üben und bei Rutschen abbrechen.
Fallback: Nur die Beinpresse ausführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sled leg press followed by calf drive
Summary: Sequence leg extension and ankle action
Purpose: Sequence leg extension and ankle action
Setup: Use a light leg press sled rated for both movements with checked stops and support the back with both soles on the plate and take the handles.
Starting position: Use a light leg press sled rated for both movements with checked stops and support the back with both soles on the plate and take the handles.
Ordered execution: 1. Use a light leg press sled rated for both movements with checked stops and support the back with both soles on the plate and take the handles.
2. Press with both legs to soft knees before slightly lifting both heels.
3. Replace the heels first then bend the knees slowly and secure the sled.
Finish and reset: Replace the heels first then bend the knees slowly and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the balls of both feet fully supported; Practice individually under direct specialist supervision after rehearsing both actions separately and stop for slipping
Quality criteria: Keep the balls of both feet fully supported. Practice individually under direct specialist supervision after rehearsing both actions separately and stop for slipping.
Common mistakes and corrections: Control is lost. → Keep the balls of both feet fully supported. Perform just the leg press.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after rehearsing both actions separately and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after rehearsing both actions separately and stop for slipping.
Fallback: Perform just the leg press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated leg press knees bent both feet planted. Extend knees and slightly raise both heels then lower heels and bend knees.'),
  ('named/cypress/horizontal-v2.png','63d05b632af839224024b733d3be87b570007f99bf64a0cda82da3918ef83dfd',2172,724,'sled lying calf press','2334','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 963d749f-4c02-42ac-a767-7d0b1ac4c3bc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenpresse in Rückenlage am horizontalen Schlitten
Summary: Die Sprunggelenke bei aufliegendem Rumpf strecken
Purpose: Die Sprunggelenke bei aufliegendem Rumpf strecken
Setup: Am waagerechten Wadenschlitten mit geringem Widerstand und geprüften Anschlägen in Rückenlage beide Vorfüße sicher auf die Auflage stellen und die Griffe fassen.
Starting position: Am waagerechten Wadenschlitten mit geringem Widerstand und geprüften Anschlägen in Rückenlage beide Vorfüße sicher auf die Auflage stellen und die Griffe fassen.
Ordered execution: 1. Am waagerechten Wadenschlitten mit geringem Widerstand und geprüften Anschlägen in Rückenlage beide Vorfüße sicher auf die Auflage stellen und die Griffe fassen.
2. Mit leicht gebeugten ruhigen Knien die Auflage über beide Fußballen ein kleines Stück wegschieben.
3. Kontrolliert bis zur neutralen Fußstellung zurückkehren und den Schlitten sichern.
Finish and reset: Kontrolliert bis zur neutralen Fußstellung zurückkehren und den Schlitten sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße drücken gleichmäßig; Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei nachlassendem Fußkontakt stoppen
Quality criteria: Beide Füße drücken gleichmäßig. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei nachlassendem Fußkontakt stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße drücken gleichmäßig. Den Weg verkleinern.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei nachlassendem Fußkontakt stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherer Halteprobe üben und bei nachlassendem Fußkontakt stoppen.
Fallback: Den Weg verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine horizontal sled calf press
Summary: Extend the ankles with the trunk supported
Purpose: Extend the ankles with the trunk supported
Setup: Lie back on a horizontal calf sled with light resistance and checked stops and secure both forefeet on the platform and take the handles.
Starting position: Lie back on a horizontal calf sled with light resistance and checked stops and secure both forefeet on the platform and take the handles.
Ordered execution: 1. Lie back on a horizontal calf sled with light resistance and checked stops and secure both forefeet on the platform and take the handles.
2. Keep knees slightly bent and still while pressing the platform a short way away through both forefeet.
3. Return under control to neutral ankles and secure the sled.
Finish and reset: Return under control to neutral ankles and secure the sled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press evenly through both feet; Practice individually under direct specialist supervision after a secure hold and stop if foot contact weakens
Quality criteria: Press evenly through both feet. Practice individually under direct specialist supervision after a secure hold and stop if foot contact weakens.
Common mistakes and corrections: Control is lost. → Press evenly through both feet. Reduce the travel.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a secure hold and stop if foot contact weakens.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a secure hold and stop if foot contact weakens.
Fallback: Reduce the travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Horizontal calf sled lying back, knees slightly bent throughout. Forefeet pressing upright plate away from ankles only, return. Correct the mechanics. Athlete lies on a long flat padded sliding bed. Both legs are long and nearly straight the ENTIRE time, soft knees at a constant 165 degrees. Depict a small calf raise by pointing toes into an upright plate. Heels visibly rise off plate only in middle panel. Curved motion arrow strictly on heel. No squat, no knee thrust.'),
  ('named/cypress/unilateral-v1.png','1f5303acdd06fa42fb5357d7b30cca162243069888625359e05cd0833d85471a',2172,724,'sled one leg calf press on leg press','1392','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9d6c78e0-cbb0-402c-a50f-86a9db38e3e7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinpressenschlitten / Leg press sled (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Einbeinige Wadenpresse am Schlitten im Sitz
Summary: Den Druck eines Vorfußes kontrollieren
Purpose: Den Druck eines Vorfußes kontrollieren
Setup: An einem für einbeinigen Wadendruck zugelassenen Schlitten mit geringem Widerstand sitzen und einen Vorfuß sicher auf die Druckfläche und den anderen Fuß auf die feste Ablage stellen.
Starting position: An einem für einbeinigen Wadendruck zugelassenen Schlitten mit geringem Widerstand sitzen und einen Vorfuß sicher auf die Druckfläche und den anderen Fuß auf die feste Ablage stellen.
Ordered execution: 1. An einem für einbeinigen Wadendruck zugelassenen Schlitten mit geringem Widerstand sitzen und einen Vorfuß sicher auf die Druckfläche und den anderen Fuß auf die feste Ablage stellen.
2. Bei gestütztem Rücken und weichem Knie den Schlitten nur aus dem arbeitenden Sprunggelenk etwas wegdrücken.
3. Den Fuß kontrolliert zur neutralen Stellung zurückführen und vor dem Wechsel verriegeln.
Finish and reset: Den Fuß kontrolliert zur neutralen Stellung zurückführen und vor dem Wechsel verriegeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Knie bleibt in Fußrichtung; Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Wadendruck üben und bei Rutschen stoppen
Quality criteria: Das Knie bleibt in Fußrichtung. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Wadendruck üben und bei Rutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Knie bleibt in Fußrichtung. Mit beiden Füßen drücken.
Safety notes: Nur für Erwachsene. Nur im Studio. Gerät, Einstellung und Freiraum prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Wadendruck üben und bei Rutschen stoppen.
Prerequisites: Stoppsignal verstehen. Nur einzeln unter direkter Fachaufsicht nach sicherem beidbeinigem Wadendruck üben und bei Rutschen stoppen.
Fallback: Mit beiden Füßen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-leg sled calf press
Summary: Control pressure through one forefoot
Purpose: Control pressure through one forefoot
Setup: Sit on a light sled rated for single-leg calf work with one forefoot securely on the press surface and the other foot on the fixed rest.
Starting position: Sit on a light sled rated for single-leg calf work with one forefoot securely on the press surface and the other foot on the fixed rest.
Ordered execution: 1. Sit on a light sled rated for single-leg calf work with one forefoot securely on the press surface and the other foot on the fixed rest.
2. Keep the back supported and the knee soft while pressing the sled a short way using only the working ankle.
3. Return the foot to neutral under control and lock the sled before switching.
Finish and reset: Return the foot to neutral under control and lock the sled before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee aligned with the foot; Practice individually under direct specialist supervision after a stable two-leg calf press and stop for slipping
Quality criteria: Keep the knee aligned with the foot. Practice individually under direct specialist supervision after a stable two-leg calf press and stop for slipping.
Common mistakes and corrections: Control is lost. → Keep the knee aligned with the foot. Press with both feet.
Safety notes: Adults only. Gym only. Check equipment, adjustment and clearance. Stop for pain, uncertainty or loss of control. Practice individually under direct specialist supervision after a stable two-leg calf press and stop for slipping.
Prerequisites: Understand the stop signal. Practice individually under direct specialist supervision after a stable two-leg calf press and stop for slipping.
Fallback: Press with both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated single-leg calf machine, one forefoot on upright moving plate and other foot lower on fixed rest. Working heel rises then lowers without much knee movement.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (132,'gym_machines');

COMMIT;
