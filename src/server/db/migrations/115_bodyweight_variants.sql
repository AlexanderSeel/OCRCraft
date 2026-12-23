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
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs j WHERE j.exercise_id=e.id)
  AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Bewegungsumfang oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');
-- Keep historical rows and source URLs. Do not merge a locally used or edited copy.
CREATE TEMP TABLE matching_imports AS
SELECT e.id,e.canonical_name,sha256(string_agg(t.locale||t.name||coalesce(t.instructions,''),'' ORDER BY t.locale)) AS fingerprint
FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id
WHERE NOT e.archived GROUP BY 1,2;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('bodyweight standing close-grip one arm row','ddb808546d209885b768b0edfdd8677bd67026800a4053822c46aaeea4973d6e',NULL,'','bodyweight standing one arm row','4657bd8f7a45f9e7356542ed6a8036fa11069cd7b1cb2c81b3ee1e8ef4a1e344','Neutralgriff, freie Kurzhantel, Ellenbogen am Körper'),
  ('standing calf raise (on a staircase)','520edfd0391a8a923acd10bcc4e3f1ce185fef2c0d1eccf6d0eac28230753749',NULL,'','donkey calf raise','4ceed5379960646dca36ba6ff869075b6d033aeaa7392579b14db9a6a4541259','Beidbeiniges Wadenheben an einer Stufenkante mit Handstütze'),
  ('incline push-up','a28c407fdfdb9bfd3c8afb54d97f9f1bab1e62abbb25e24092d8513479f1838e',8,'','incline push-up (on box)','36d8e02b2843250218319a7a53bac9af508832deff2c836d3e8d86753630afac','Liegestütz an fester Box, geringe Griffweitenänderung'),
  ('Push-up','a2ec6c1ae927ff16c9697c481e1b96ddbd0da0cfd66d1dcee54cf7540423d542',10,'pushup','kneeling push-up (male)','c51ea9ebde2ef06adb3d228bbf20df821ee58beb3c36173473adf84d0306d5c2','Nach dem Kniestand tragen nur noch die Zehen'),
  ('Push-up','a2ec6c1ae927ff16c9697c481e1b96ddbd0da0cfd66d1dcee54cf7540423d542',10,'pushup','push and pull bodyweight','386966182742c4a79dc419c4cb837d5766a71c5d2bde00757299931d1a4a5d01','Zweimal dieselbe Druckbewegung, kein Zug'),
  ('air bike','a07fb38607f8c8e50eedf25977d0e59f3bcdabdcf99bb72f1065c9df8a1616aa',12,'','lying elbow to knee','624f9fa3c9bbe5213d0a5098a6b732c18b0bda59c749da6ef63438bd6fb9f0a0','Diagonales Aufrollen mit Streckung des Gegenbeins'),
  ('cross body crunch','be5e89c2146d61128e54abce2f5bd680820a1856610f4bf0099a35f355cb66e4',12,'','oblique crunch v. 2','26fc8f6712d7daf901885fead163e830b4d1a69156ae476d8e7866ff3081d294','Wechselnde Rumpfdrehung mit aufgestellten Füßen'),
  ('side bridge hip abduction','2590ed61ced527a6229af0cdd0f84301d89991b733a633ad3333252242428cfd',14,'','side plank hip adduction','c5b08b3cc41be920bb6e4d5eed8e90ea8c46a181509106f61f0c7d4c1e95823b','Oberes Bein wird abgespreizt, trotz gegenteiliger Quellbezeichnung'),
  ('quick feet v. 2','66ef0bd80572c1b41fd7576e27dcfcb5ffc9c4d2e048a33865de4d381a32dd12',6,'','quick feet v. 2 with bent','57ee95c2e67c3e31c6c1631461c2542998114eec73e618e1b89340eb8aa2e018','Leichte schnelle Schritte am Platz mit weichen Knien'),
  ('star jump (male)','a4b080d7bc87393c8cb86c1f7597c319dd25df94ea9da2ec316e31e5d4984a51',10,'','astride jumps (male)','1f805c9185aa2a64df982a56ef364567308051408d22f1b13ee4deada3653d98','Beine in der Luft grätschen und geschlossen zurückführen'),
  ('Jumping Jacks','04e15a6604802e1865bfaf7bc0635aa236d361c51b890b8e2e309350e5d625b0',6,'jumping-jacks','jack jump (male)','547d3c4fe1cd7153c9f9cceecc918437846de064af1a32eed9385b1f4d8da4bf','Hampelmann mit Armheben und Öffnung bei der Landung'),
  ('Double-Leg Calf Raise','5c0a8f2b2ecff64a7ed3ce1be16aa3b0f0baf200ddfe7959b5ced7bf559bc22d',6,'double-leg-calf-raise','standing calves','7109ebb94e2a9023b38f5be2fa745840fd58ed1fcc0622c9ee997ed40a8cadb4','Beidbeiniges Wadenheben auf ebenem Boden'),
  ('basic toe touch (male)','f6ae1de531f2fde2f7e595a3167e84117b3538a51b97f314a5252c89885c4bcd',8,'','two toe touch (male)','b48d83853ff392f56deb6442842c004b3b107fd87868e939a6144e36f30d56d2','Vorbeuge mit beiden Händen Richtung Füße'),
  ('peroneals stretch','e2d1458d2201139344efe890cad5f7243962841ae6689a16a55e0ef0c7f7a814',NULL,'','posterior tibialis stretch','13fccb4d9864ca7307e83b20004edf6ac1b97ff7476a2e695060e94b9ed07127','Zug am Vorfuß mit einem Seil im Langsitz'),
  ('side-to-side toe touch (male)','cce2342e3826b98452bbd03b82b8074beff0000adbae56c07bea7f91a58fba99',6,'','45° side bend','f84c78fdfe76ffd66ad5e6ecbc557168f3067ff55e176a49d65a2f15c5d944ec','Seitneigung mit Griff zum gleichseitigen Knie'),
  ('Plank Shoulder Tap','bb293bc8e1f59bffe7afedc752c9e7fd6ee4a85a287c3b5c3e0d3f9db09fea02',10,'plank-shoulder-tap','shoulder tap','7a9ba6baa59e604c2230d9d64dd4c1f20d50ba92756bd2bb25c0cfb3e572cbfc','Schulter im hohen Stütz über Kreuz antippen'),
  ('Bodyweight Squat','d81cf16192899158c0ab51dad43e80f315a197b7b90b930f2425473b87f2a61a',8,'air-squat','quads','168f0a7374778e5635711bb7a428a26fb2e0c5405ac769b77018341f15294f80','Beidbeinige Kniebeuge ohne Last')
) v(keeper,keeper_hash,keeper_age,keeper_seed,copy_name,copy_hash,reason)
JOIN matching_imports l ON l.canonical_name=v.keeper AND l.fingerprint=v.keeper_hash
JOIN matching_imports r ON r.canonical_name=v.copy_name AND r.fingerprint=v.copy_hash
JOIN raw_imports i ON i.id=r.id
JOIN exercises k ON l.id=k.id AND coalesce(k.seed_key,'')=v.keeper_seed AND k.min_age IS NOT DISTINCT FROM v.keeper_age
JOIN exercise_environment_reviews env ON r.id=env.exercise_id AND env.review_status='catalog' AND env.reviewed_by IS NULL
WHERE NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id=l.id
    AND (v.reviewed_by IS NOT NULL OR v.review_status NOT IN ('catalog','pending')))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=l.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment q ON m.equipment_id=q.id
    WHERE m.exercise_id=r.id AND coalesce(q.seed_key,'unknown') NOT IN ('external-body-weight',
      CASE v.copy_name WHEN 'bodyweight standing one arm row' THEN 'external-dumbbell' WHEN 'posterior tibialis stretch' THEN 'rope' WHEN 'incline push-up (on box)' THEN 'box' ELSE '' END))
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m JOIN equipment q ON m.equipment_id=q.id
    WHERE m.exercise_id=r.id AND q.seed_key IS DISTINCT FROM 'external-body-weight'
      AND NOT (v.copy_name='posterior tibialis stretch' AND q.seed_key IS NOT DISTINCT FROM 'rope'))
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

-- Existing club cards retain their own equipment, regions, age limits and media.
INSERT OR IGNORE INTO exercise_aliases
SELECT c.winner,t.locale,t.name FROM consolidation c JOIN exercise_translations t ON t.exercise_id=c.loser WHERE t.name<>'Dehnung des hinteren Schambeins'
UNION SELECT c.winner,a.locale,a.alias FROM consolidation c JOIN exercise_aliases a ON a.exercise_id=c.loser WHERE a.alias NOT IN
  ('Dehnung des hinteren Schambeins','Kneeling push-up','Liegestütz im Kniestand','Knieende Liegestütze (männlich)',
   'kneeling push-up (male)','side plank hip adduction','Seitenplanke Hüftadduktion');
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
DROP TABLE matching_imports;

-- The club may have no suitable low parallel bars. Record the requirement without
-- assuming any availability or substituting a hanging bar for support rails.
INSERT INTO equipment (seed_key,name_de,name_en,quantity_available)
SELECT 'parallel-bars','Niedriger Barren','Low parallel bars',0
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key='parallel-bars')
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name IN ('sissy squat','side hip (on parallel bars)'));

-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk<>'low','direct','increased') AS supervision,
  CASE p.risk WHEN 'high' THEN 'advanced' WHEN 'medium' THEN 'intermediate' ELSE 'beginner' END AS difficulty,
  IF(p.laterality='locomotion' OR p.risk<>'low','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('airrow','3166','bodyweight standing row','1472a9bb25cdbad91390b3596817328af05288fa09f396a8847a4b796227bdf8',6,'warmup','skill','balance-agility','coordination,balance','pull,brace','upper-back,shoulders,biceps,core','bilateral','transverse',4,'','low','low','low'),
  ('backstep','1473','backward jump','6db58f36b3f6ca371b813d4125cfaa11544f92bb15fd649968f6553fb561744d',6,'warmup','skill','balance-agility','coordination,balance','walk,balance','quadriceps,glutes,calves,ankles-feet','alternating','sagittal',4,'','low','low','low'),
  ('squatknees','1418','hug keens to chest','124c0c7ceeb67c2ca24f7679a01923d57d82f797a5ca4ff2fec8ea0f0c9be1ca',6,'warmup','skill','balance-agility','coordination,balance','squat,balance','quadriceps,glutes,core,hips','bilateral','sagittal',4,'','low','low','low'),
  ('crossstep','3219','scissor jumps (male)','f23e059ed39b5c6bc1079585ada9e2e27bb02515aac2e357d40a8807b73ecb82',6,'warmup','skill','balance-agility','coordination,balance','walk,agility','adductors,hips,quadriceps,calves,core','alternating','frontal',4,'','low','low','low'),
  ('squatrise','3222','semi squat jump (male)','55a47f43cbc0b590ecbf4df6cf2f5ae964b860a74ea5d8a6ed45e125257f1fec',6,'warmup','skill','balance-agility','coordination,balance','squat,balance','quadriceps,glutes,calves,ankles-feet','bilateral','sagittal',4,'','low','low','low'),
  ('sweep','3215','hands reversed clasped circular toe touch (male)','db9429847cbd33ee644d31e8c2b429fb9ff1e5af9cb84134f4e298ff161224e5',6,'cooldown','mobility','cooldown','mobility,recovery','hinge,mobility','hamstrings,glutes,shoulders,upper-back','bilateral','sagittal',4,'','low','low','low'),
  ('toelift','1378','calf stretch with rope','19af3a11876c2ac4fd112fdc1540c7eeef8ae6d16e6ee9c8a68af4820c59a4f9',6,'cooldown','mobility','cooldown','mobility,recovery','mobility','calves,tibialis,ankles-feet','alternating','sagittal',1,'mat','low','low','low'),
  ('heelback','1564','intermediate hip flexor and quad stretch','c883689bfea5a76653fed4eb08e4cd87ac25850a212871b5a115b8b6566d7521',8,'cooldown','mobility','cooldown','mobility,recovery','mobility,balance','quadriceps,hip-flexors,hamstrings','alternating','sagittal',1,'wall','low','low','low'),
  ('heelhinge','1599','standing hamstring and calf stretch with strap','38be1bfa0b14ec18067153a0ff13f27b5e08e5632fd7fc24a5d9e87b6aa57c04',8,'cooldown','mobility','cooldown','mobility,recovery','stretch,hinge','hamstrings,calves,hips','alternating','sagittal',4,'','low','low','low'),
  ('ropefoot','1388','peroneals stretch','e2d1458d2201139344efe890cad5f7243962841ae6689a16a55e0ef0c7f7a814',10,'cooldown','mobility','cooldown','mobility,recovery','stretch','calves,ankles-feet,forearms-grip','unilateral','sagittal',1,'rope','low','low','low'),
  ('stepcalf','1490','standing calf raise (on a staircase)','520edfd0391a8a923acd10bcc4e3f1ce185fef2c0d1eccf6d0eac28230753749',12,'main','strength','strength','strength,coordination','balance','calves,ankles-feet,core','bilateral','sagittal',1,'box,wall','low','medium','low'),
  ('boxhip','0130','bench hip extension','f504bf6ed1c4a6b8274423ca7cda5e4a06d522fa4f6f276d1710ab5c52d374a3',14,'main','strength','strength','strength,coordination','hinge,brace','glutes,hamstrings,core,quadriceps','bilateral','sagittal',1,'box,mat','low','medium','low'),
  ('ringrise','3168','bodyweight squatting row','4fd578018121dff6333ee06e8e76987856c3475141d98dbac0c2d4c9e9266d97',14,'main','strength','strength','strength,coordination','squat,pull','upper-back,lats,biceps,forearms-grip,quadriceps,glutes,core','bilateral','sagittal',1,'rings','low','medium','low'),
  ('bellrow','3156','bodyweight standing close-grip one arm row','ddb808546d209885b768b0edfdd8677bd67026800a4053822c46aaeea4973d6e',16,'main','strength','strength','strength,coordination','hinge,pull,brace','upper-back,lats,biceps,forearms-grip,core,shoulders','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('closeband','3158','bodyweight standing close-grip row','4e1e0e829625b33d4244e019bf2dfa54e6dde76f9bb23f4c5462eff8e9929040',14,'main','strength','strength','strength,coordination','pull,hinge','upper-back,lats,biceps,core,forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('halfsit','3203','prisoner half sit-up (male)','502a281afb5a830ef67535528e68834ccce7bd000d8eb8a4238255947749b29d',14,'main','strength','core','strength,coordination','brace','abs,hip-flexors,core','bilateral','sagittal',1,'mat','low','medium','low'),
  ('longsit','3204','arms overhead full sit-up (male)','c4a9b74d919b13a7d91ab85c675f557df1d5070167d5dcc9f5576d74652b7345',16,'main','strength','core','strength,coordination','brace','abs,hip-flexors,core,shoulders','bilateral','sagittal',1,'mat','low','medium','low'),
  ('archer','3294','archer push up','809d7bbe8567985e2e4b8a535e4f87b82e391fdd015f78378efa0ac172b89b06',16,'main','strength','strength','strength,coordination','push,brace','chest,triceps,shoulders,core','alternating','frontal',1,'wall','low','high','high'),
  ('onewall','0666','raise single arm push-up','62dd912b62a2e24c376be92e3048ae2c9d23938b862b9840887ab6fc446c8e29',16,'main','strength','strength','strength,coordination','push,brace','chest,triceps,shoulders,core,obliques','unilateral','sagittal',1,'wall','low','high','high'),
  ('clock','0258','clock push-up','1afc3c235c9236e00828c3719e550effc81022f18b16a51e62671b8828897391',16,'main','strength','strength','strength,coordination','push,brace,balance','chest,shoulders,triceps,obliques,core','alternating','multiplanar',1,'wall','low','high','high'),
  ('spider','0778','spider crawl push up','5192c123bdf11425a3e410ea57422bc49fd6c9c412a650fbb9f1811173bbb436',16,'main','strength','strength','strength,coordination','push,brace','chest,shoulders,triceps,core,obliques,hip-flexors','alternating','multiplanar',1,'box','low','high','high'),
  ('sidefoot','0661','push-up inside leg kick','fb65edd69f41e025f1ba8a1cf1da93e064325a57a4c689222175754e5e8f898e',16,'main','strength','strength','strength,coordination','push,brace,balance','chest,shoulders,triceps,glutes,hips,obliques,core','alternating','multiplanar',1,'box','low','high','high'),
  ('handplank','0717','side push-up','7cd40571190fa68b4d19452c9d17cda7ee5290ca9e85519915dff6244969f4f9',16,'main','strength','core','strength,coordination','brace,balance','obliques,shoulders,triceps,glutes,core','unilateral','frontal',1,'mat','low','high','high'),
  ('lowerarms','1421','modified push up to lower arms','b42a126b253621d2f3006fa6840dd3faad02383776624e86f57def078210f096',16,'main','strength','strength','strength,coordination','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'mat','low','high','high'),
  ('armpress','1467','push-up on lower arms','3ea1656625db41674707437a810afb73c97aa35ec1cdfb96531b577859a1b54f',16,'main','strength','core','strength,coordination','push,brace','shoulders,upper-back,core,triceps','bilateral','sagittal',1,'mat','low','high','high'),
  ('rockpress','3217','modified hindu push-up (male)','f933e5eb3058934d66a8b9d954fa3deb190291244e5f023efd2816c41fc930d6',16,'main','strength','strength','strength,coordination','push,hinge,brace','chest,shoulders,triceps,core','bilateral','sagittal',1,'mat','low','high','high'),
  ('pikecobra','3662','pike-to-cobra push-up','10eac783317ab77ae5a4b8f97fb6cdc32973e16293b8caf1e85d4b84deb81de5',18,'main','strength','strength','strength,coordination','push,hinge,mobility','shoulders,chest,triceps,core,glutes','bilateral','sagittal',1,'mat','low','high','high'),
  ('vfold','0457','flexion leg sit up (straight arm)','574525d281cfef63ffc207cedebb492a9da7f76d5ebcd0427d6644f1421d1a51',18,'main','strength','core','strength,coordination','brace','abs,hip-flexors,core,quadriceps','bilateral','sagittal',1,'mat','low','high','high'),
  ('legarc','1419','iron cross stretch','285e707b388774625ba3f6b362a5cf72949d3402d04c9b2708c1df0fcca67d69',18,'main','strength','core','strength,coordination','rotate,brace','obliques,abs,core,hip-flexors,adductors','alternating','transverse',1,'mat','low','high','high'),
  ('lean','1489','sissy squat','8b1ec52819f52a5f0b7969ff34d6227b6d67922705ebf4b2ede73c68511b755a',18,'main','strength','strength','strength,coordination','squat,balance','quadriceps,calves,core,glutes','bilateral','sagittal',1,'parallel-bars','low','high','high'),
  ('barside','0709','side hip (on parallel bars)','2e3eb9ee1bb752b39cdf12c88a57922a65888cb12d1f975e10e59ceedd89d903',18,'main','strength','core','strength,coordination','brace,balance','obliques,abs,hip-flexors,shoulders,triceps,forearms-grip','alternating','frontal',1,'parallel-bars','low','high','high'),
  ('wheelhold','3637','wheel run','d3097a435a885457a15b6facafc7fb8e2928b8d2ea8d94c3f4c92a58be17b15a',18,'main','strength','core','strength,coordination','brace','abs,core,lats,shoulders,forearms-grip','bilateral','sagittal',1,'external-wheel-roller,wall','low','high','high')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND env.review_status='catalog' AND env.reviewed_by IS NULL
JOIN exercises prior ON e.id=prior.id AND prior.risk_level=p.original_risk
  AND prior.difficulty=IF(p.original_risk='high','advanced','beginner')
  AND prior.supervision=IF(p.original_risk='high','direct','normal')
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url=IF(length(p.source_id)=7,'https://oss.exercisedb.dev/docs#','https://github.com/hasaneyldrm/exercises-dataset#')||p.source_id)
  AND NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key IS DISTINCT FROM 'external-body-weight'
      AND NOT coalesce(list_contains(string_split(p.material,','),q.seed_key),false)
      AND NOT (p.code IN ('toelift','heelback','heelhinge') AND q.seed_key IS NOT DISTINCT FROM 'rope'))
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key IS DISTINCT FROM 'external-body-weight'
      AND NOT coalesce(list_contains(string_split(p.material,','),q.seed_key),false)
      AND NOT (p.code IN ('toelift','heelback','heelhinge') AND q.seed_key IS NOT DISTINCT FROM 'rope'))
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
  ('airrow','de','Rudern im Stand mit breiten Ellenbogen','Schulterblätter ohne Last führen','Aufrecht stehen und beide leeren Hände mit den Handflächen nach unten nach vorn strecken.','Beide Ellenbogen seitlich knapp unter Schulterhöhe zurückziehen, bis die Hände vor der Brust sind.','Die Hände wieder nach vorn schieben und die Schultern entspannen.','Schultern tief lassen','Den Oberkörper aufrecht halten','Ellenbogen tiefer führen','Hinten kurz innehalten'),
  ('airrow','en','Standing high-elbow air row','Move the shoulder blades without a load','Stand tall with both empty hands reaching forward, palms down.','Draw both elbows out and back just below shoulder height until hands are in front of the chest.','Reach forward again and relax the shoulders.','Keep shoulders low','Keep the torso upright','Keep the elbows lower','Pause briefly at the back'),
  ('backstep','de','Ein Schritt zurück und wieder vor','Den Raum hinter dem Körper einschätzen','Vor dem Start die freie Bahn hinter dir prüfen, dann mit beiden Füßen nebeneinander stehen.','Mit dem rechten Fuß einen kleinen Schritt zurück machen, die linke Sohle bleibt am Boden.','Den rechten Fuß wieder neben den linken stellen und vor dem Seitenwechsel neu prüfen.','Nur kurz zurücktreten','Nur bei freier Bahn starten und nicht springen','Nur die Zehen hinten auftippen','Im Schrittstand kurz ruhig stehen'),
  ('backstep','en','Backward step and return','Judge the space behind you','Check the lane behind you before starting, then stand with feet side by side.','Take a short step back with the right foot, keeping the left sole planted.','Bring the right foot beside the left and check again before switching sides.','Take a short step','Only start with a clear lane and do not jump','Just tap the toes behind you','Pause briefly in split stance'),
  ('squatknees','de','Knie antippen in der kleinen Kniebeuge','Die Beugung mit einer Berührung abstimmen','Schulterbreit stehen und beide Hände locker seitlich halten.','Das Gesäß etwas zurückschieben, die Knie beugen und beide Knie mit den Fingerspitzen antippen.','Beide Beine strecken und die Hände wieder locker hängen lassen.','Die Knie zeigen zu den Fußspitzen','Die Fersen unten lassen und die Knie nicht ziehen','Nur die Oberschenkel berühren','Beim Antippen kurz stillhalten'),
  ('squatknees','en','Shallow squat with knee taps','Coordinate bending with a touch cue','Stand shoulder-width apart with hands loose at the sides.','Sit the hips slightly back, bend the knees and tap both kneecaps with the fingertips.','Straighten the legs and let the hands hang at the sides again.','Point knees in line with toes','Keep heels down and never pull on the knees','Touch only the thighs','Pause briefly at the tap'),
  ('crossstep','de','Über Kreuz auftippen ohne Sprung','Die Füße vor dem Körper kreuzen','Auf einer freien ebenen Fläche hüftbreit stehen, Arme zur Balance öffnen.','Die rechte Fußspitze dicht vor dem linken Schuh leicht über Kreuz auftippen, das Gewicht bleibt links.','Den rechten Fuß zurückstellen und nach sicherem Stand die Seite wechseln.','Den Oberkörper aufrecht lassen','Die Füße nicht verhaken und nicht springen','Direkt vor dem eigenen Fuß auftippen','Den Kontakt einen Moment halten'),
  ('crossstep','en','Front crossover toe tap without a jump','Coordinate crossing the midline','Stand hip-width on a clear level patch with arms open for balance.','Tap the right toes just across and in front of the left shoe, keeping weight on the left.','Step the right foot back to its starting place and steady yourself before changing sides.','Keep the torso tall','Keep shoes clear of each other and do not jump','Tap straight ahead','Hold the touch briefly'),
  ('squatrise','de','Aus der kleinen Kniebeuge auf die Ballen','Beine strecken und ohne Sprung abfangen','Schulterbreit stehen und die Hüften leicht nach hinten in eine flache Kniebeuge schieben.','Langsam aufrichten und am Ende beide Fersen ein kleines Stück anheben, die Ballen bleiben unten.','Beide Fersen leise absetzen und im Stand zur Ruhe kommen.','Die Knie über den Füßen führen','Die Ballen bleiben am Boden','Mit flachen Füßen aufrichten','Die Fersen besonders langsam senken'),
  ('squatrise','en','Shallow squat to heel rise','Extend the legs and settle without jumping','Stand shoulder-width apart and sit the hips back into a shallow squat.','Slowly stand tall and finish by lifting both heels a little, keeping forefeet down.','Set both heels down quietly and stand still.','Track knees over the feet','Keep both forefeet on the ground','Stand with the heels down','Lower the heels extra slowly'),
  ('sweep','de','Hüftknick mit Armschwung nach hinten','Hüftbeugung und Armführung verbinden','Mit weichen Knien hüftbreit stehen und beide Arme nach vorne strecken.','Den Oberkörper aus der Hüfte leicht nach vorn neigen und die getrennten Hände langsam neben die Hüften führen.','Wieder aufrichten und beide Arme bis auf Schulterhöhe nach vorn führen.','Den Rücken lang halten','Die Hände bleiben getrennt und frei','Die Arme weniger weit bewegen','In der Vorneigung kurz pausieren'),
  ('sweep','en','Hip hinge with a backward arm sweep','Coordinate a hip hinge and arm movement','Stand hip-width with soft knees and reach both arms forward.','Tip the torso slightly from the hips and slowly sweep the separate hands back beside the hips.','Stand tall again and reach both arms forward to shoulder height.','Keep the back long','Keep hands separate and free','Reduce the arm swing','Pause briefly in the hinge'),
  ('toelift','de','Fußspitze im Langsitz auf der Matte heranziehen','Das Sprunggelenk aktiv bewegen','Auf der Matte mit langen lockeren Beinen sitzen, die Hände hinter den Hüften abstützen.','Die rechte Fußspitze zum Schienbein ziehen, die Ferse bleibt auf der Matte.','Den Fuß entspannen und die Bewegung links wiederholen.','Das Knie locker lassen','Ohne Zug mit den Händen arbeiten','Ein Knie leicht beugen','Die Fußspitze langsam zurückführen'),
  ('toelift','en','Seated active toe pull','Move the ankle under its own power','Sit on a mat with legs relaxed in front and hands supporting you behind the hips.','Draw the right toes towards the shin with the heel resting on the mat.','Relax the foot and repeat on the left.','Keep the knee relaxed','Do not pull with the hands','Bend one knee slightly','Release the foot more slowly'),
  ('heelback','de','Ferse mit Wandhalt nach hinten führen','Den vorderen Oberschenkel ohne Zug bewegen','Die linke Hand an eine feste Wand legen und aufrecht stehen.','Das rechte Knie beugen und die Ferse ohne Handhilfe in Richtung Gesäß führen, die Knie bleiben nebeneinander.','Den Fuß langsam abstellen, umdrehen und die Seite wechseln.','Das Standbein locker lassen','Nicht ins Hohlkreuz ausweichen','Die Ferse nur wenig anheben','Am Umkehrpunkt kurz halten'),
  ('heelback','en','Supported heel curl beside a wall','Move the front of the thigh without pulling','Rest the left hand on a solid wall and stand tall.','Bend the right knee and guide the heel towards the buttocks without grabbing the foot, keeping knees side by side.','Lower the foot slowly, turn around and switch sides.','Keep the standing knee soft','Avoid arching the back','Lift the heel just a little','Pause briefly at the turning point'),
  ('heelhinge','de','Mit vorgestellter Ferse zur Hüfte beugen','Wade und Oberschenkelrückseite im Schrittstand dehnen','Die rechte Ferse etwas vor dem linken Fuß aufstellen, rechte Zehen oben und beide Hände auf dem linken Oberschenkel.','Das linke Knie leicht beugen und den langen Oberkörper aus der Hüfte etwas nach vorn neigen.','Aufrichten, die Füße zusammenstellen und die Seite wechseln.','Das vordere Knie locker lassen','Nur bis zu einem leichten Zug gehen','Aufrecht bleiben','Einen ruhigen Atemzug länger halten'),
  ('heelhinge','en','Front heel stretch with a hip hinge','Stretch the calf and hamstrings in a staggered stance','Set the right heel slightly forward with toes up and both hands on the left thigh.','Soften the left knee and hinge slightly forward from the hips with a long back.','Stand tall, step together and change sides.','Keep the front knee relaxed','Stop at a mild stretch','Stay upright','Hold for one more quiet breath'),
  ('ropefoot','de','Wade im Langsitz mit einem Seil dehnen','Den Fuß mit wenig Zug anwinkeln','Auf trockenem Boden sitzen, ein weiches Seil mittig um den rechten Vorfuß legen und je ein loses Ende halten.','Die Fußspitze mit leichtem Zug zum Schienbein führen, die Ferse bleibt liegen.','Das Seil ganz lockern und abnehmen, dann die Seite wechseln.','Das Knie leicht gebeugt lassen','Seil nie um Hände oder Fuß festbinden','Ohne Seil die Zehen anheben','Einen ruhigen Atemzug halten'),
  ('ropefoot','en','Seated calf stretch with a rope','Flex the ankle with gentle assistance','Sit on dry ground, pass the middle of a soft rope around the right forefoot and hold one loose end in each hand.','Gently guide the toes towards the shin with the heel still grounded.','Release all tension and remove the rope before switching sides.','Keep the knee slightly bent','Never tie the rope around hands or foot','Lift the toes without the rope','Hold for one calm breath'),
  ('stepcalf','de','Wadenheben auf niedriger Stufe mit Wandhalt','Das Absenken bis zur Stufenhöhe steuern','Auf der niedrigen kippsicheren Box mit beiden Händen an der Wand stehen, die Ballen voll auf der Fläche und die Fersen frei auf Kantenhöhe.','Mit beiden Händen an der Wand langsam beide Fersen anheben.','Nur bis zur Kantenhöhe absenken, die Füße ganz aufstellen und kontrolliert absteigen.','Beide Hände an der Wand lassen','Nur nach Prüfung der Box und mit sicherem Halt starten','Auf ebenem Boden üben','Die Fersen langsamer senken'),
  ('stepcalf','en','Calf raise on a low step with wall support','Control the descent to step height','Stand on a checked low stable box with both hands on the wall, forefeet fully supported and heels just clear of the edge at surface height.','Slowly lift both heels with both hands remaining on the wall.','Lower only to edge height, place both feet fully on the box and step down carefully.','Keep both hands on the wall','Only start after checking the box and securing hand support','Practise on level ground','Slow the lowering phase'),
  ('boxhip','de','Beckenheben mit Schulterauflage an der Box','Die Hüfte mit festem Schulterkontakt strecken','Auf einer Matte vor einer niedrigen fixierten Box sitzen, Schulterblätter an der gepolsterten Oberkante, beide Füße aufgestellt.','Beide Füße in den Boden drücken und das Becken bis zur Linie zwischen Schultern und Knien anheben.','Das Gesäß langsam wieder auf die Matte setzen.','Den Blick schräg nach vorn richten','Nur mit rutschfester Schulterauflage und freiem Nacken starten','Die Schultern auf die Matte legen','Oben kurz ruhig bleiben'),
  ('boxhip','en','Hip thrust with shoulders on a low box','Extend the hips with steady upper back support','Sit on a mat in front of a fixed low box, shoulder blades on the padded top edge and feet flat.','Press through both feet and raise the hips until shoulders, hips and knees align.','Lower the hips slowly back to the mat.','Look slightly forward','Require secure support at the shoulder blades with the neck clear','Rest shoulders on the mat','Pause briefly at the top'),
  ('ringrise','de','Kleine Kniebeuge mit Zug an den Ringen','Beinstreckung und beidarmigen Zug verbinden','Geprüfte Ringe auf Brusthöhe mit beiden Händen greifen und bei langen Armen leicht zurücklehnen, beide Füße fest am Boden.','Mit langen Armen in eine flache Kniebeuge gehen und beide Sohlen unten lassen.','Aus den Beinen aufrichten und dabei beide Ringe zu den Rippen ziehen, vor dem Loslassen aufrecht stehen.','Die Knie in Fußrichtung führen','Nur an geprüfter Verankerung mit sicherem Stand arbeiten','Aufrechter stehen und kaum ziehen','Beim Aufrichten langsamer ziehen'),
  ('ringrise','en','Shallow squat to ring row','Combine leg extension with a two-arm pull','Grip two checked chest-height rings with long arms and lean back slightly, both feet planted.','Sit into a shallow squat with arms long and both soles grounded.','Stand up using the legs while drawing both rings to the ribs and stand upright before releasing.','Track knees in line with feet','Only use a checked anchor with secure footing','Stay more upright and pull less','Slow the pull as you rise'),
  ('bellrow','de','Einarmiges Rudern mit leichter Kurzhantel im Neutralgriff','Die Hantel nah am Rumpf führen','Nach einer Probe ohne Last hüftbreit stehen, die Hüfte beugen und eine leichte Kurzhantel rechts unter der Schulter halten, Handfläche nach innen.','Den rechten Ellenbogen eng nach hinten ziehen, bis die Hantel die unteren Rippen erreicht.','Die Hantel langsam senken und vor dem Seitenwechsel mit gebeugten Knien absetzen.','Den Rumpf nicht aufdrehen','Erst nach stabiler Vorbeuge ohne Last und unter direkter Aufsicht belasten','Ohne Hantel rudern','Am oberen Punkt kurz pausieren'),
  ('bellrow','en','Light single-arm neutral-grip dumbbell row','Keep the load close to the trunk','After rehearsal without load, stand hip-width, hinge at the hips and hold a light dumbbell below the right shoulder with palm facing in.','Draw the right elbow close to the body and back until the weight reaches the lower ribs.','Lower slowly and bend the knees to set the weight down before switching sides.','Keep the trunk from twisting','Only load after a stable unloaded hinge under direct supervision','Rehearse empty-handed','Pause briefly at the top'),
  ('closeband','de','Enges Rudern mit Band unter beiden Füßen','Mit eng geführten Ellenbogen ziehen','Ein geprüftes leichtes Widerstandsband unter beiden ganzen Sohlen sichern, je ein Ende eng vor dem Körper halten und die Hüfte leicht beugen.','Die Ellenbogen dicht am Körper nach hinten führen und beide Hände zum Bauch ziehen.','Die Arme langsam strecken und das Band vor dem Absteigen ganz entspannen.','Die Schultern tief lassen','Nur mit unbeschädigtem Band unter beiden festen Schuhen üben','Ohne Band rudern','Das Band langsamer nachgeben lassen'),
  ('closeband','en','Narrow row with a band under both feet','Pull with the elbows close in','Secure a checked light resistance band beneath both full soles, hold one end in each hand close together and hinge slightly forward.','Draw both elbows straight back beside the body and pull hands towards the abdomen.','Extend the arms slowly and release tension fully before stepping off.','Keep shoulders low','Use an intact band under both securely planted shoes','Rehearse without a band','Slow the return'),
  ('halfsit','de','Halbes Aufrollen mit offenen Ellenbogen','Die Bewegung vor dem aufrechten Sitz bremsen','Auf der Matte in Rückenlage beide Füße aufstellen und die Fingerspitzen an die Schläfen legen.','Den Oberkörper langsam bis höchstens zur Hälfte aufrollen und die Füße stehen lassen.','Den Rücken kontrolliert abrollen und den Kopf ablegen.','Beim Aufrollen ausatmen','Ohne Zug am Kopf und erst nach sicherem kurzem Aufrollen starten','Nur die Schulterblätter anheben','Langsamer zurückrollen'),
  ('halfsit','en','Half sit-up with open elbows','Brake the curl before reaching a seated position','Lie on a mat with knees bent, feet flat and fingertips at the temples.','Curl up slowly to at most halfway to sitting with feet planted.','Roll back down with control and rest the head.','Exhale on the way up','Require a controlled short curl and never pull the head','Lift only the shoulder blades','Slow the return'),
  ('longsit','de','Aufrollen zum Sitz mit langen Armen','Mit langem Hebel kontrolliert aufrichten','In Rückenlage auf der Matte beide Füße aufstellen und die Arme nahe den Ohren nach hinten strecken.','Ohne Schwung zum Sitz aufrollen, die Oberarme bleiben neben den Ohren und die Füße unten.','Langsam abrollen und erst dann die Arme entspannen.','Beim Aufrollen ausatmen','Nur nach sicherem Aufrollen mit kurzen Armen und ohne Rückenbeschwerden','Arme vor der Brust kreuzen','Beim Abrollen kurz innehalten'),
  ('longsit','en','Long-arm sit-up to upright','Control a long lever through the full curl','Lie on a mat with knees bent, feet planted and arms extended overhead near the ears.','Curl up to sitting without momentum, keeping upper arms beside the ears and feet down.','Roll back slowly before relaxing the arms.','Exhale on the way up','Require a steady short-arm sit-up with no back discomfort','Cross arms over chest','Pause briefly during the descent'),
  ('archer','de','Seitlich versetzter Wandliegestütz mit zwei Händen','Die Belastung bei zwei Handkontakten verlagern','Beide Hände etwas mehr als schulterbreit auf Brusthöhe an eine feste Wand setzen und leicht vorlehnen.','Die Brust zur rechten Hand führen, den rechten Ellenbogen beugen und den linken Arm lang lassen, beide Hände bleiben an der Wand.','Zur Mitte zurückdrücken und nach sicherem Stand links beginnen.','Die Schultern auf einer Höhe lassen','Erst nach sicherem Wandliegestütz und immer mit beiden Händen an der Wand','Weniger weit zur Seite gehen','In der Mitte kurz stabilisieren'),
  ('archer','en','Two-hand archer wall push-up','Shift load with both palms supported','Place both palms a little wider than shoulders on a solid wall at chest height and lean in slightly.','Guide the chest towards the right hand, bending the right elbow and keeping the left arm long with both palms on the wall.','Press back to centre and steady yourself before switching sides.','Keep shoulders level','Require a stable wall push-up and keep both palms on the wall','Reduce the sideways shift','Pause at centre'),
  ('onewall','de','Einarmiger Wandliegestütz mit freiem Arm zur Seite','Den Rumpf im einarmigen Druck ruhig halten','Nah an einer festen Wand breit stehen, rechte Hand auf Brusthöhe anlegen und linken Arm seitlich ausstrecken.','Den rechten Ellenbogen leicht beugen und die Brust ein kleines Stück zur Wand führen, die linke Hand bleibt frei.','Mit der rechten Hand zurückdrücken und aufrecht stehen, dann die Seite wechseln.','Das Becken gerade halten','Erst nach sicherem einarmigem Wandhalt und mit festem Stand starten','Mit beiden Händen drücken','Die Rückkehr verlangsamen'),
  ('onewall','en','One-arm wall push-up with free arm out to the side','Keep the trunk still during a one-arm press','Stand close to a solid wall with feet apart, right palm at chest height on the wall and left arm extended sideways.','Bend the right elbow a little to move the chest slightly towards the wall, left hand still free.','Press back through the right palm and stand upright before changing sides.','Keep the hips square','Require a steady one-arm wall hold and secure footing','Press with both hands','Slow the return'),
  ('clock','de','Wandliegestütz mit seitlichem Antippen nach dem Hochdrücken','Druck und Handwechsel zeitlich trennen','Beide Hände auf Brusthöhe an eine feste Wand setzen und die Füße nahe der Wand breit aufstellen.','Mit beiden Händen an der Wand einen kleinen Wandliegestütz machen und vollständig zurückdrücken.','Erst im stabilen Stand mit der rechten Hand etwas weiter rechts an die Wand tippen und zurücksetzen.','Die linke Hand bleibt fest an der Wand','Beim Beugen und Drücken nie eine Hand lösen','Beide Hände am Ausgangsort lassen','Erst nach einer Pause die Tippseite wechseln'),
  ('clock','en','Wall push-up with a lateral clock tap after pressing','Separate the press from the hand movement','Place both palms at chest height on a solid wall with feet apart close to the wall.','Perform a small wall push-up with both hands planted and press all the way back.','Only once steady, tap the wall a little farther right with the right hand and return it.','Keep the left hand firmly on the wall','Never release a hand while bending or pressing','Keep both hands in place','Pause before alternating the tapping side'),
  ('spider','de','Boxliegestütz mit einem seitlichen Kniezug','Stütz und gleichseitigen Kniezug verbinden','Beide Hände auf eine feste hohe Box setzen und im schrägen Stütz stabil stehen.','Das rechte Knie außen zum rechten Ellenbogen ziehen, die Arme bleiben lang.','Den rechten Fuß zurücksetzen und erst dann einen kleinen beidarmigen Boxliegestütz ausführen.','Die Hüften ruhig lassen','Erst nach sicherem Boxliegestütz und nur an rutschfester Box starten','Nur den Kniezug üben','Nach dem Zurücksetzen kurz innehalten'),
  ('spider','en','Box push-up with a same-side knee drive','Combine support with an outside knee drive','Plant both hands on a fixed high box and establish a steady incline plank.','Draw the right knee outside towards the right elbow with both arms long.','Put the right foot back before completing a shallow two-hand box push-up.','Keep hips steady','Require a controlled box push-up and a stable non-slip box','Practise the knee drive alone','Pause after stepping back'),
  ('sidefoot','de','Boxliegestütz mit seitlichem Fußtippen','Nach dem Drücken das Gewicht verlagern','An einer hohen festen Box mit beiden Händen im schrägen Stütz beginnen, seitlich Platz lassen.','Mit beiden Füßen am Boden einen kleinen Boxliegestütz machen und ganz zurückdrücken.','Mit langen Armen den rechten Fuß zur Seite tippen und wieder zurückstellen.','Becken parallel zur Box halten','Erst nach stabilem Boxliegestütz und ohne Beinschwung starten','Mit beiden Füßen stehen bleiben','Vor dem Tippen eine Pause machen'),
  ('sidefoot','en','Box push-up followed by a side toe tap','Shift weight after the press','Set an incline plank with both hands on a fixed high box and clear space to each side.','Perform a small box push-up with both feet grounded and press fully back.','With arms long, tap the right foot out to the side and bring it back.','Keep hips square to the box','Require a steady box push-up and avoid swinging the leg','Keep both feet in place','Pause before the tap'),
  ('handplank','de','Hoher Seitstütz mit freiem Arm nach oben','Die Schulter im seitlichen Handstütz stabilisieren','Seitlich auf der Matte sitzen, rechte Hand unter der Schulter, Beine lang und Füße versetzt.','Über rechte Hand und Fußkanten die Hüfte in eine gerade Linie anheben, linken Arm senkrecht nach oben strecken.','Linke Hand zur Hüfte führen und das Becken langsam auf der Matte absetzen.','Die Stützschulter aktiv halten','Nur nach sicherem Seitstütz auf den Knien und mit beschwerdefreiem Handgelenk','Das untere Knie auflegen','Oben einen Atemzug halten'),
  ('handplank','en','High side plank with vertical reach','Stabilise the shoulder in side support','Sit sideways on a mat, right hand beneath the shoulder, legs long and feet staggered.','Press through the right palm and edges of both feet, lift hips into line and point the left arm straight up.','Return the left hand to the hip and slowly lower hips to the mat.','Keep the support shoulder active','Require a stable knee side plank and a comfortable supporting wrist','Rest the lower knee down','Hold for one breath at the top'),
  ('lowerarms','de','Aus dem Kniestütz auf beide Unterarme absenken','Das Körpergewicht mit beiden Armen gleichzeitig bremsen','Beide Knie auf die Matte setzen, Hände etwas vor den Schultern abstützen und Hüften strecken.','Beide Ellenbogen gleichzeitig eng beugen und die Unterarme sanft auf die Matte legen, die Hände bleiben liegen.','Über beide Handflächen gleichzeitig in den langen Kniestütz zurückdrücken.','Schultern und Hüften zusammen bewegen','Erst nach sicherem Kniestütz und ohne Aufprall auf die Ellenbogen','Die Knie näher zu den Händen setzen','Besonders langsam absenken'),
  ('lowerarms','en','Kneeling push-up to both forearms','Brake body weight evenly with both arms','Rest both knees on a mat, hands a little ahead of shoulders and hips extended.','Bend both elbows together close to the sides and softly lay both forearms on the mat with palms still planted.','Press both palms down together to return to long arms on the knees.','Move hips and shoulders together','Require steady kneeling support and no impact at the elbows','Bring knees closer to hands','Lower more slowly'),
  ('armpress','de','Schulterblätter im knienden Unterarmstütz bewegen','Den Brustkorb über die Unterarme anheben','Auf der Matte beide Knie und Unterarme ablegen, Ellenbogen unter den Schultern, Handflächen flach und Hüfte gestreckt.','Beide Unterarme in die Matte drücken und den oberen Rücken leicht anheben, die Ellenbogen bleiben gebeugt.','Den Brustkorb langsam in die neutrale Ausgangslage zurückführen.','Den Nacken lang lassen','Erst nach stabilem Unterarmstütz und ohne Bewegung im unteren Rücken','Die Knie näher zu den Ellenbogen setzen','Oben kurz halten'),
  ('armpress','en','Kneeling forearm plank shoulder blade press','Lift the chest through pressure on the forearms','Rest both knees and forearms on a mat with elbows below shoulders, palms flat and hips extended.','Press both forearms into the mat and raise the upper back slightly with elbows still bent.','Let the chest return slowly to neutral.','Keep the neck long','Require a steady forearm plank and keep the lower back still','Move knees closer to elbows','Pause briefly at the top'),
  ('rockpress','de','Kleiner Knieliegestütz mit Rückverlagerung','Den Druck über die Arme dosieren','Im Vierfüßler auf der Matte beginnen, Hände etwas vor den Schultern und Knie unter den Hüften.','Beide Ellenbogen leicht beugen und gleichzeitig das Gesäß in Richtung Fersen bewegen, die Hände bleiben am Platz.','Über die Hände zurück in den Vierfüßler mit langen Armen drücken.','Den Kopf zwischen den Armen lassen','Nur bei sicherem Vierfüßler und schmerzfreier Schulterbewegung','Die Arme durchgehend lang lassen','Die Rückkehr verlangsamen'),
  ('rockpress','en','Shallow kneeling push-up with a rock back','Control the load through both arms','Start on all fours on a mat with hands a little ahead of shoulders and knees beneath hips.','Bend both elbows slightly while guiding the hips back towards heels with hands planted.','Press through the palms to return to all fours with long arms.','Keep head between the arms','Require steady four-point support and comfortable shoulder movement','Keep arms long throughout','Slow down the return'),
  ('pikecobra','de','Vom umgekehrten V zur kleinen Kobra mit Knieablage','Den Übergang mit entlasteten Knien steuern','Auf der Matte mit Händen und Füßen am Boden ein umgekehrtes V bilden, Knie weich lassen.','Beide Knie absetzen, Ellenbogen eng beugen und über die Bauchlage den Brustkorb nur wenig zur kleinen Kobra anheben.','Den Brustkorb ablegen und über den Vierfüßler langsam in das umgekehrte V zurückkehren.','Die Schultern tief halten','Nur bei sicherem Stütz und ohne Druck im unteren Rücken','Im Vierfüßler bleiben','Zwischen den Positionen bewusst pausieren'),
  ('pikecobra','en','Pike to low cobra through kneeling support','Control the transition with knees supported','Form an inverted V on a mat with hands and feet planted and knees soft.','Set both knees down, bend elbows close to the sides, lower to prone and lift the chest only slightly into a low cobra.','Lower the chest and return slowly through all fours to the inverted V.','Keep shoulders low','Require stable support and no pressure in the lower back','Stay on all fours','Pause between positions'),
  ('vfold','de','Kleines Klappmesser mit langen Beinen','Beine und Schultern gleichzeitig anheben','Auf der Matte in Rückenlage die Beine lang ablegen und beide Arme über den Kopf führen.','Die langen Beine und den oberen Rücken gemeinsam ein Stück anheben, beide Hände zu den Schienbeinen führen.','Beine und Oberkörper langsam zusammen ablegen und die Arme zurückführen.','Beim Anheben ausatmen','Nur nach sicherer Rumpfspannung und ohne Schwung oder Hohlkreuz','Mit gebeugten Knien üben','Das Absenken verlangsamen'),
  ('vfold','en','Short-range straight-leg V-up','Lift shoulders and legs together','Lie on a mat with legs long and arms overhead.','Raise both long legs and the upper back partway together while reaching hands towards the shins.','Lower legs and torso slowly together and return the arms overhead.','Exhale as you lift','Require steady trunk control without swinging or arching','Practise with knees bent','Slow the lowering phase'),
  ('legarc','de','Kleiner Seitenbogen mit langen Beinen in Rückenlage','Eine kleine Rumpfdrehung abbremsen','Auf der Matte in Rückenlage die Arme zur Seite legen und beide Beine nacheinander senkrecht aufrichten.','Beide langen Beine zusammen nur wenige Zentimeter nach rechts neigen, beide Schultern bleiben liegen.','Die Beine wieder senkrecht stellen und vor dem Absetzen einzeln beugen.','Den Kopf ablegen','Nur nach sicherem Kniependel und ohne Zug im Rücken','Die Knie beugen','Die Rückkehr zur Mitte verlangsamen'),
  ('legarc','en','Small supine arc with straight legs','Brake a small trunk rotation','Lie on a mat with arms out and raise the legs one at a time until vertical.','Tilt both long legs together just a few centimetres to the right while keeping both shoulders grounded.','Return legs to vertical and bend one knee at a time before putting the feet down.','Rest the head down','Require a controlled bent-knee sway and no back discomfort','Bend both knees','Slow the return to centre'),
  ('lean','de','Kleine Kniebeuge mit Rücklage am niedrigen Barren','Die Kniebeugung mit festem Halt dosieren','Zwischen geprüften niedrigen Barrenholmen aufrecht stehen, beide Holme greifen und Füße hüftbreit aufsetzen.','Beide Knie leicht nach vorn beugen, die Fersen wenig anheben und den Körper von den Knien bis zu den Schultern als Einheit leicht zurückneigen.','Mit beiden Händen am Barren langsam aufrichten und die Fersen absetzen.','Die Knie zeigen zu den Fußspitzen','Nur bei sicherem Halt und schmerzfreier Kniebeugung, keine tiefe Rücklage','Aufrecht mit flachen Füßen beugen','Den Rückweg verlangsamen'),
  ('lean','en','Shallow backward-lean squat at low parallel bars','Control knee bend with secure hand support','Stand between checked low parallel bars with both rails held and feet hip-width apart.','Bend both knees slightly forward, let heels rise a little and lean back slightly as one line from knees to shoulders.','Keep both hands on the rails while slowly returning upright and lowering the heels.','Keep knees aligned with toes','Require secure support and pain-free knees and avoid a deep lean','Stay upright with feet flat','Slow the return'),
  ('barside','de','Seitlicher Kniehub am niedrigen Barren','Den Barrenstütz bei kleinem seitlichem Kniehub halten','Zwischen zwei festen niedrigen Barrenholmen stehen und beide Holme greifen, die Füße erreichen den Boden jederzeit.','Mit langen Armen in den Stütz drücken und beide gebeugten Knie zusammen etwas nach rechts anheben.','Die Knie zur Mitte führen und beide Füße ruhig aufsetzen, erst dann loslassen.','Die Schultern aktiv tief halten','Nur nach sicherem Barrenstütz und Abstieg unter direkter Aufsicht','Beide Fußspitzen am Boden lassen','Vor dem Absetzen kurz in der Mitte stoppen'),
  ('barside','en','Small side knee lift on low parallel bars','Maintain support during a small sideways knee lift','Stand between fixed low parallel bars and grip both rails with the ground within easy reach of the feet.','Press through long arms into support and lift both bent knees together slightly to the right.','Bring knees to centre and set both feet down quietly before releasing the rails.','Keep shoulders actively down','Require controlled support and dismount under direct supervision','Keep both toes down','Pause at centre before touching down'),
  ('wheelhold','de','Kurzes Ausrollen aus dem Stütz mit Wandanschlag','Die Rumpfspannung auf einem kurzen Rollweg halten','Nach sicherer Knievariante den Bauchroller auf griffigem ebenem Boden dicht vor eine feste Wand stellen und im hohen Stütz beide Griffe fassen.','Den Roller nur wenige Zentimeter bis zur Wand schieben, der Körper bleibt gerade.','Den Roller unter die Schultern zurückziehen, dann beide Knie absetzen und die Griffe lösen.','Die Hüften ruhig halten','Nur nach geprüftem Wandanschlag mit direkter Aufsicht und ohne Hohlkreuz','Im Kniestand mit kurzem Weg üben','Langsamer zurückrollen'),
  ('wheelhold','en','Short ab wheel rollout from plank to a wall stop','Hold trunk tension over a short rolling distance','After mastering the kneeling version set the ab wheel close to a solid wall on level grippy ground and hold both handles in high plank.','Roll forward just a few centimetres to touch the wall while maintaining a straight body.','Draw the wheel back beneath the shoulders, then set both knees down before releasing the handles.','Keep hips steady','Require a tested wall stop and direct supervision with no back arch','Use a short kneeling rollout','Slow the return')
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
INSERT OR IGNORE INTO exercise_ocr_skills SELECT id,
  CASE WHEN code IN ('crossstep','backstep') THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Drop the bodyweight placeholder and ropes replaced by active movements.
-- Only allowlisted source equipment can reach this point.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND (equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight')
    OR (exercise_id IN (SELECT id FROM import_proposals WHERE code IN ('toelift','heelback','heelhinge'))
        AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='rope')));
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND (equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight')
    OR (exercise_id IN (SELECT id FROM import_proposals WHERE code IN ('toelift','heelback','heelhinge'))
        AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='rope')));
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON list_contains(string_split(p.material,','),q.seed_key);
UPDATE exercise_environment_reviews v SET review_status='pending',replacement_equipment=p.material,
  reason='Outdoor-Aufbau, Altersgrenze, Material und Kapazität vor Ort prüfen.'
FROM import_proposals p WHERE v.review_status='catalog' AND v.exercise_id=p.id;
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';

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
  ('named/park/airrow-v1.png','f011f4ab5577e78e40f859dcd670f13bd88788854b0ed4ff7c3c1fa89939eda9',2038,771,'bodyweight standing row','3166','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d76434a9-7f41-45ce-9d1f-c7805a275cc6

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern im Stand mit breiten Ellenbogen
Summary: Schulterblätter ohne Last führen
Purpose: Schulterblätter ohne Last führen
Setup: Aufrecht stehen und beide leeren Hände mit den Handflächen nach unten nach vorn strecken.
Starting position: Aufrecht stehen und beide leeren Hände mit den Handflächen nach unten nach vorn strecken.
Ordered execution: 1. Aufrecht stehen und beide leeren Hände mit den Handflächen nach unten nach vorn strecken.
2. Beide Ellenbogen seitlich knapp unter Schulterhöhe zurückziehen, bis die Hände vor der Brust sind.
3. Die Hände wieder nach vorn schieben und die Schultern entspannen.
Finish and reset: Die Hände wieder nach vorn schieben und die Schultern entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Den Oberkörper aufrecht halten
Quality criteria: Schultern tief lassen. Den Oberkörper aufrecht halten.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Ellenbogen tiefer führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Oberkörper aufrecht halten.
Prerequisites: Stoppsignal verstehen. Den Oberkörper aufrecht halten.
Fallback: Ellenbogen tiefer führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing high-elbow air row
Summary: Move the shoulder blades without a load
Purpose: Move the shoulder blades without a load
Setup: Stand tall with both empty hands reaching forward, palms down.
Starting position: Stand tall with both empty hands reaching forward, palms down.
Ordered execution: 1. Stand tall with both empty hands reaching forward, palms down.
2. Draw both elbows out and back just below shoulder height until hands are in front of the chest.
3. Reach forward again and relax the shoulders.
Finish and reset: Reach forward again and relax the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Keep the torso upright
Quality criteria: Keep shoulders low. Keep the torso upright.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Keep the elbows lower.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the torso upright.
Prerequisites: Understand the stop signal. Keep the torso upright.
Fallback: Keep the elbows lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Three-quarter view. Show empty hands, both arms forward, elbows pulled wide, then both forward again.'),
  ('named/park/backstep-v1.png','55f19ef9b593bcca1747b77f17ad10ab9c372af3da838b415c4edd9e588a5e96',2172,724,'backward jump','1473','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2aec3abb-7d2f-4d05-a4ff-777c074ca506

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Ein Schritt zurück und wieder vor
Summary: Den Raum hinter dem Körper einschätzen
Purpose: Den Raum hinter dem Körper einschätzen
Setup: Vor dem Start die freie Bahn hinter dir prüfen, dann mit beiden Füßen nebeneinander stehen.
Starting position: Vor dem Start die freie Bahn hinter dir prüfen, dann mit beiden Füßen nebeneinander stehen.
Ordered execution: 1. Vor dem Start die freie Bahn hinter dir prüfen, dann mit beiden Füßen nebeneinander stehen.
2. Mit dem rechten Fuß einen kleinen Schritt zurück machen, die linke Sohle bleibt am Boden.
3. Den rechten Fuß wieder neben den linken stellen und vor dem Seitenwechsel neu prüfen.
Finish and reset: Den rechten Fuß wieder neben den linken stellen und vor dem Seitenwechsel neu prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nur kurz zurücktreten; Nur bei freier Bahn starten und nicht springen
Quality criteria: Nur kurz zurücktreten. Nur bei freier Bahn starten und nicht springen.
Common mistakes and corrections: Kontrolle geht verloren. → Nur kurz zurücktreten. Nur die Zehen hinten auftippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei freier Bahn starten und nicht springen.
Prerequisites: Stoppsignal verstehen. Nur bei freier Bahn starten und nicht springen.
Fallback: Nur die Zehen hinten auftippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Backward step and return
Summary: Judge the space behind you
Purpose: Judge the space behind you
Setup: Check the lane behind you before starting, then stand with feet side by side.
Starting position: Check the lane behind you before starting, then stand with feet side by side.
Ordered execution: 1. Check the lane behind you before starting, then stand with feet side by side.
2. Take a short step back with the right foot, keeping the left sole planted.
3. Bring the right foot beside the left and check again before switching sides.
Finish and reset: Bring the right foot beside the left and check again before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Take a short step; Only start with a clear lane and do not jump
Quality criteria: Take a short step. Only start with a clear lane and do not jump.
Common mistakes and corrections: Control is lost. → Take a short step. Just tap the toes behind you.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only start with a clear lane and do not jump.
Prerequisites: Understand the stop signal. Only start with a clear lane and do not jump.
Fallback: Just tap the toes behind you
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Same left shoe stays planted, right shoe goes behind in the middle frame only. No jump.'),
  ('named/park/squatknees-v1.png','806822c5a0711dc75f6e62c33df06e6907ac16ae0f28828e23611798c3aac53f',2172,724,'hug keens to chest','1418','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21ca7367-327b-4e39-83d5-d1fdc5071279

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Knie antippen in der kleinen Kniebeuge
Summary: Die Beugung mit einer Berührung abstimmen
Purpose: Die Beugung mit einer Berührung abstimmen
Setup: Schulterbreit stehen und beide Hände locker seitlich halten.
Starting position: Schulterbreit stehen und beide Hände locker seitlich halten.
Ordered execution: 1. Schulterbreit stehen und beide Hände locker seitlich halten.
2. Das Gesäß etwas zurückschieben, die Knie beugen und beide Knie mit den Fingerspitzen antippen.
3. Beide Beine strecken und die Hände wieder locker hängen lassen.
Finish and reset: Beide Beine strecken und die Hände wieder locker hängen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen zu den Fußspitzen; Die Fersen unten lassen und die Knie nicht ziehen
Quality criteria: Die Knie zeigen zu den Fußspitzen. Die Fersen unten lassen und die Knie nicht ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen zu den Fußspitzen. Nur die Oberschenkel berühren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Fersen unten lassen und die Knie nicht ziehen.
Prerequisites: Stoppsignal verstehen. Die Fersen unten lassen und die Knie nicht ziehen.
Fallback: Nur die Oberschenkel berühren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with knee taps
Summary: Coordinate bending with a touch cue
Purpose: Coordinate bending with a touch cue
Setup: Stand shoulder-width apart with hands loose at the sides.
Starting position: Stand shoulder-width apart with hands loose at the sides.
Ordered execution: 1. Stand shoulder-width apart with hands loose at the sides.
2. Sit the hips slightly back, bend the knees and tap both kneecaps with the fingertips.
3. Straighten the legs and let the hands hang at the sides again.
Finish and reset: Straighten the legs and let the hands hang at the sides again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point knees in line with toes; Keep heels down and never pull on the knees
Quality criteria: Point knees in line with toes. Keep heels down and never pull on the knees.
Common mistakes and corrections: Control is lost. → Point knees in line with toes. Touch only the thighs.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep heels down and never pull on the knees.
Prerequisites: Understand the stop signal. Keep heels down and never pull on the knees.
Fallback: Touch only the thighs
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Show both fingertips touching the respective kneecaps in frame 2 only.'),
  ('named/park/crossstep-v1.png','c9598c974223479068287734184e8aaebc1af24fbccf7e4fa74c2c75d75b5fec',2172,724,'scissor jumps (male)','3219','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 302d682b-d9b7-469d-9e5f-a6bd4de6916e

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Waden / Calves, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Agilität / Richtungswechsel / Agility, Gehen / Walk

German exercise reference
Name: Über Kreuz auftippen ohne Sprung
Summary: Die Füße vor dem Körper kreuzen
Purpose: Die Füße vor dem Körper kreuzen
Setup: Auf einer freien ebenen Fläche hüftbreit stehen, Arme zur Balance öffnen.
Starting position: Auf einer freien ebenen Fläche hüftbreit stehen, Arme zur Balance öffnen.
Ordered execution: 1. Auf einer freien ebenen Fläche hüftbreit stehen, Arme zur Balance öffnen.
2. Die rechte Fußspitze dicht vor dem linken Schuh leicht über Kreuz auftippen, das Gewicht bleibt links.
3. Den rechten Fuß zurückstellen und nach sicherem Stand die Seite wechseln.
Finish and reset: Den rechten Fuß zurückstellen und nach sicherem Stand die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht lassen; Die Füße nicht verhaken und nicht springen
Quality criteria: Den Oberkörper aufrecht lassen. Die Füße nicht verhaken und nicht springen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht lassen. Direkt vor dem eigenen Fuß auftippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Füße nicht verhaken und nicht springen.
Prerequisites: Stoppsignal verstehen. Die Füße nicht verhaken und nicht springen.
Fallback: Direkt vor dem eigenen Fuß auftippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front crossover toe tap without a jump
Summary: Coordinate crossing the midline
Purpose: Coordinate crossing the midline
Setup: Stand hip-width on a clear level patch with arms open for balance.
Starting position: Stand hip-width on a clear level patch with arms open for balance.
Ordered execution: 1. Stand hip-width on a clear level patch with arms open for balance.
2. Tap the right toes just across and in front of the left shoe, keeping weight on the left.
3. Step the right foot back to its starting place and steady yourself before changing sides.
Finish and reset: Step the right foot back to its starting place and steady yourself before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the torso tall; Keep shoes clear of each other and do not jump
Quality criteria: Keep the torso tall. Keep shoes clear of each other and do not jump.
Common mistakes and corrections: Control is lost. → Keep the torso tall. Tap straight ahead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep shoes clear of each other and do not jump.
Prerequisites: Understand the stop signal. Keep shoes clear of each other and do not jump.
Fallback: Tap straight ahead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Front view. Right toes cross just in front of left shoe in frame 2 only. One supporting foot stays flat.'),
  ('named/park/squatrise-v1.png','332514ec52a8884dacf85fc8b9e3353630644a834b5d7e255d8a3209870ad4b7',2172,724,'semi squat jump (male)','3222','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: afbb39de-ed92-4896-a434-7945f864df0f

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Aus der kleinen Kniebeuge auf die Ballen
Summary: Beine strecken und ohne Sprung abfangen
Purpose: Beine strecken und ohne Sprung abfangen
Setup: Schulterbreit stehen und die Hüften leicht nach hinten in eine flache Kniebeuge schieben.
Starting position: Schulterbreit stehen und die Hüften leicht nach hinten in eine flache Kniebeuge schieben.
Ordered execution: 1. Schulterbreit stehen und die Hüften leicht nach hinten in eine flache Kniebeuge schieben.
2. Langsam aufrichten und am Ende beide Fersen ein kleines Stück anheben, die Ballen bleiben unten.
3. Beide Fersen leise absetzen und im Stand zur Ruhe kommen.
Finish and reset: Beide Fersen leise absetzen und im Stand zur Ruhe kommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie über den Füßen führen; Die Ballen bleiben am Boden
Quality criteria: Die Knie über den Füßen führen. Die Ballen bleiben am Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie über den Füßen führen. Mit flachen Füßen aufrichten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Ballen bleiben am Boden.
Prerequisites: Stoppsignal verstehen. Die Ballen bleiben am Boden.
Fallback: Mit flachen Füßen aufrichten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat to heel rise
Summary: Extend the legs and settle without jumping
Purpose: Extend the legs and settle without jumping
Setup: Stand shoulder-width apart and sit the hips back into a shallow squat.
Starting position: Stand shoulder-width apart and sit the hips back into a shallow squat.
Ordered execution: 1. Stand shoulder-width apart and sit the hips back into a shallow squat.
2. Slowly stand tall and finish by lifting both heels a little, keeping forefeet down.
3. Set both heels down quietly and stand still.
Finish and reset: Set both heels down quietly and stand still.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over the feet; Keep both forefeet on the ground
Quality criteria: Track knees over the feet. Keep both forefeet on the ground.
Common mistakes and corrections: Control is lost. → Track knees over the feet. Stand with the heels down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both forefeet on the ground.
Prerequisites: Understand the stop signal. Keep both forefeet on the ground.
Fallback: Stand with the heels down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Frame 1 shallow squat, 2 upright with heels lifted just slightly, 3 flat-footed. No airborne pose.'),
  ('named/park/sweep-v1.png','7febf7bca1574d7b7e31fc15f6d6f63a2e8923e490603fb5fe0c3e02b09aec28',2172,724,'hands reversed clasped circular toe touch (male)','3215','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 985bf575-94f1-4de4-a7fd-c80ea8298e28

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Mobilisieren / Mobility

German exercise reference
Name: Hüftknick mit Armschwung nach hinten
Summary: Hüftbeugung und Armführung verbinden
Purpose: Hüftbeugung und Armführung verbinden
Setup: Mit weichen Knien hüftbreit stehen und beide Arme nach vorne strecken.
Starting position: Mit weichen Knien hüftbreit stehen und beide Arme nach vorne strecken.
Ordered execution: 1. Mit weichen Knien hüftbreit stehen und beide Arme nach vorne strecken.
2. Den Oberkörper aus der Hüfte leicht nach vorn neigen und die getrennten Hände langsam neben die Hüften führen.
3. Wieder aufrichten und beide Arme bis auf Schulterhöhe nach vorn führen.
Finish and reset: Wieder aufrichten und beide Arme bis auf Schulterhöhe nach vorn führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten; Die Hände bleiben getrennt und frei
Quality criteria: Den Rücken lang halten. Die Hände bleiben getrennt und frei.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten. Die Arme weniger weit bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Hände bleiben getrennt und frei.
Prerequisites: Stoppsignal verstehen. Die Hände bleiben getrennt und frei.
Fallback: Die Arme weniger weit bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip hinge with a backward arm sweep
Summary: Coordinate a hip hinge and arm movement
Purpose: Coordinate a hip hinge and arm movement
Setup: Stand hip-width with soft knees and reach both arms forward.
Starting position: Stand hip-width with soft knees and reach both arms forward.
Ordered execution: 1. Stand hip-width with soft knees and reach both arms forward.
2. Tip the torso slightly from the hips and slowly sweep the separate hands back beside the hips.
3. Stand tall again and reach both arms forward to shoulder height.
Finish and reset: Stand tall again and reach both arms forward to shoulder height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long; Keep hands separate and free
Quality criteria: Keep the back long. Keep hands separate and free.
Common mistakes and corrections: Control is lost. → Keep the back long. Reduce the arm swing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep hands separate and free.
Prerequisites: Understand the stop signal. Keep hands separate and free.
Fallback: Reduce the arm swing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Forward arms, backsweep beside hips with a small hinge, then forward arms.'),
  ('named/park/toelift-v2.png','1a0c6fe79e884bc1b910180691c2ce99fd0db3f2b7b2f1d9b951f4700d04b068',2172,724,'calf stretch with rope','1378','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 42b44114-fd3f-4fcf-b592-69ab0963ca26

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Schienbein / Tibialis / Tibialis Anterior

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Fußspitze im Langsitz auf der Matte heranziehen
Summary: Das Sprunggelenk aktiv bewegen
Purpose: Das Sprunggelenk aktiv bewegen
Setup: Auf der Matte mit langen lockeren Beinen sitzen, die Hände hinter den Hüften abstützen.
Starting position: Auf der Matte mit langen lockeren Beinen sitzen, die Hände hinter den Hüften abstützen.
Ordered execution: 1. Auf der Matte mit langen lockeren Beinen sitzen, die Hände hinter den Hüften abstützen.
2. Die rechte Fußspitze zum Schienbein ziehen, die Ferse bleibt auf der Matte.
3. Den Fuß entspannen und die Bewegung links wiederholen.
Finish and reset: Den Fuß entspannen und die Bewegung links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Knie locker lassen; Ohne Zug mit den Händen arbeiten
Quality criteria: Das Knie locker lassen. Ohne Zug mit den Händen arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Knie locker lassen. Ein Knie leicht beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Zug mit den Händen arbeiten.
Prerequisites: Stoppsignal verstehen. Ohne Zug mit den Händen arbeiten.
Fallback: Ein Knie leicht beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated active toe pull
Summary: Move the ankle under its own power
Purpose: Move the ankle under its own power
Setup: Sit on a mat with legs relaxed in front and hands supporting you behind the hips.
Starting position: Sit on a mat with legs relaxed in front and hands supporting you behind the hips.
Ordered execution: 1. Sit on a mat with legs relaxed in front and hands supporting you behind the hips.
2. Draw the right toes towards the shin with the heel resting on the mat.
3. Relax the foot and repeat on the left.
Finish and reset: Relax the foot and repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee relaxed; Do not pull with the hands
Quality criteria: Keep the knee relaxed. Do not pull with the hands.
Common mistakes and corrections: Control is lost. → Keep the knee relaxed. Bend one knee slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull with the hands.
Prerequisites: Understand the stop signal. Do not pull with the hands.
Fallback: Bend one knee slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Three-quarter side view. Both heels remain on the mat, one ankle actively flexes, legs straight. Small curved arrow by toes. Show the other foot taking its turn in the final frame.'),
  ('named/park/heelback-v1.png','de6a29854e3a449a948037cca94c0f0a9053384c9cb2ec8ff43dd212cfd9154d',1920,819,'intermediate hip flexor and quad stretch','1564','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 866814a0-6d80-4edd-ae47-3212bdedc8cb

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Balancieren / Balance, Mobilisieren / Mobility

German exercise reference
Name: Ferse mit Wandhalt nach hinten führen
Summary: Den vorderen Oberschenkel ohne Zug bewegen
Purpose: Den vorderen Oberschenkel ohne Zug bewegen
Setup: Die linke Hand an eine feste Wand legen und aufrecht stehen.
Starting position: Die linke Hand an eine feste Wand legen und aufrecht stehen.
Ordered execution: 1. Die linke Hand an eine feste Wand legen und aufrecht stehen.
2. Das rechte Knie beugen und die Ferse ohne Handhilfe in Richtung Gesäß führen, die Knie bleiben nebeneinander.
3. Den Fuß langsam abstellen, umdrehen und die Seite wechseln.
Finish and reset: Den Fuß langsam abstellen, umdrehen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Standbein locker lassen; Nicht ins Hohlkreuz ausweichen
Quality criteria: Das Standbein locker lassen. Nicht ins Hohlkreuz ausweichen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Standbein locker lassen. Die Ferse nur wenig anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht ins Hohlkreuz ausweichen.
Prerequisites: Stoppsignal verstehen. Nicht ins Hohlkreuz ausweichen.
Fallback: Die Ferse nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported heel curl beside a wall
Summary: Move the front of the thigh without pulling
Purpose: Move the front of the thigh without pulling
Setup: Rest the left hand on a solid wall and stand tall.
Starting position: Rest the left hand on a solid wall and stand tall.
Ordered execution: 1. Rest the left hand on a solid wall and stand tall.
2. Bend the right knee and guide the heel towards the buttocks without grabbing the foot, keeping knees side by side.
3. Lower the foot slowly, turn around and switch sides.
Finish and reset: Lower the foot slowly, turn around and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the standing knee soft; Avoid arching the back
Quality criteria: Keep the standing knee soft. Avoid arching the back.
Common mistakes and corrections: Control is lost. → Keep the standing knee soft. Lift the heel just a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid arching the back.
Prerequisites: Understand the stop signal. Avoid arching the back.
Fallback: Lift the heel just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side angle with near leg bending, far palm on the solid vertical wall throughout. No grabbing the foot.'),
  ('named/park/heelhinge-v2.png','208b7b07faa0bb8149acaa6cc9bd722091269aac3faaee6c405db65b9ddcf83f',2172,724,'standing hamstring and calf stretch with strap','1599','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 79463f3c-1e5e-4f9c-8dde-d8a5ea9c752b

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Mit vorgestellter Ferse zur Hüfte beugen
Summary: Wade und Oberschenkelrückseite im Schrittstand dehnen
Purpose: Wade und Oberschenkelrückseite im Schrittstand dehnen
Setup: Die rechte Ferse etwas vor dem linken Fuß aufstellen, rechte Zehen oben und beide Hände auf dem linken Oberschenkel.
Starting position: Die rechte Ferse etwas vor dem linken Fuß aufstellen, rechte Zehen oben und beide Hände auf dem linken Oberschenkel.
Ordered execution: 1. Die rechte Ferse etwas vor dem linken Fuß aufstellen, rechte Zehen oben und beide Hände auf dem linken Oberschenkel.
2. Das linke Knie leicht beugen und den langen Oberkörper aus der Hüfte etwas nach vorn neigen.
3. Aufrichten, die Füße zusammenstellen und die Seite wechseln.
Finish and reset: Aufrichten, die Füße zusammenstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie locker lassen; Nur bis zu einem leichten Zug gehen
Quality criteria: Das vordere Knie locker lassen. Nur bis zu einem leichten Zug gehen.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie locker lassen. Aufrecht bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bis zu einem leichten Zug gehen.
Prerequisites: Stoppsignal verstehen. Nur bis zu einem leichten Zug gehen.
Fallback: Aufrecht bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front heel stretch with a hip hinge
Summary: Stretch the calf and hamstrings in a staggered stance
Purpose: Stretch the calf and hamstrings in a staggered stance
Setup: Set the right heel slightly forward with toes up and both hands on the left thigh.
Starting position: Set the right heel slightly forward with toes up and both hands on the left thigh.
Ordered execution: 1. Set the right heel slightly forward with toes up and both hands on the left thigh.
2. Soften the left knee and hinge slightly forward from the hips with a long back.
3. Stand tall, step together and change sides.
Finish and reset: Stand tall, step together and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the front knee relaxed; Stop at a mild stretch
Quality criteria: Keep the front knee relaxed. Stop at a mild stretch.
Common mistakes and corrections: Control is lost. → Keep the front knee relaxed. Stay upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop at a mild stretch.
Prerequisites: Understand the stop signal. Stop at a mild stretch.
Fallback: Stay upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Use a side view with the front knee straight and toes raised. The BACK leg is bent with its foot FLAT and bears the weight. Hands must both rest on that BACK thigh, very close to the hip in steps 1 and 2, leaving the forward leg completely free. Avoid any pressure on the front knee.'),
  ('named/park/ropefoot-v1.png','cca9d86331116151360e72fbe9cd59c8bd97fca0c4024ceb42214aeb120c8edb',2172,724,'peroneals stretch','1388','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aa616a08-c356-4310-a041-ca1a4f8167a8

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Wade im Langsitz mit einem Seil dehnen
Summary: Den Fuß mit wenig Zug anwinkeln
Purpose: Den Fuß mit wenig Zug anwinkeln
Setup: Auf trockenem Boden sitzen, ein weiches Seil mittig um den rechten Vorfuß legen und je ein loses Ende halten.
Starting position: Auf trockenem Boden sitzen, ein weiches Seil mittig um den rechten Vorfuß legen und je ein loses Ende halten.
Ordered execution: 1. Auf trockenem Boden sitzen, ein weiches Seil mittig um den rechten Vorfuß legen und je ein loses Ende halten.
2. Die Fußspitze mit leichtem Zug zum Schienbein führen, die Ferse bleibt liegen.
3. Das Seil ganz lockern und abnehmen, dann die Seite wechseln.
Finish and reset: Das Seil ganz lockern und abnehmen, dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Knie leicht gebeugt lassen; Seil nie um Hände oder Fuß festbinden
Quality criteria: Das Knie leicht gebeugt lassen. Seil nie um Hände oder Fuß festbinden.
Common mistakes and corrections: Kontrolle geht verloren. → Das Knie leicht gebeugt lassen. Ohne Seil die Zehen anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Seil nie um Hände oder Fuß festbinden.
Prerequisites: Stoppsignal verstehen. Seil nie um Hände oder Fuß festbinden.
Fallback: Ohne Seil die Zehen anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated calf stretch with a rope
Summary: Flex the ankle with gentle assistance
Purpose: Flex the ankle with gentle assistance
Setup: Sit on dry ground, pass the middle of a soft rope around the right forefoot and hold one loose end in each hand.
Starting position: Sit on dry ground, pass the middle of a soft rope around the right forefoot and hold one loose end in each hand.
Ordered execution: 1. Sit on dry ground, pass the middle of a soft rope around the right forefoot and hold one loose end in each hand.
2. Gently guide the toes towards the shin with the heel still grounded.
3. Release all tension and remove the rope before switching sides.
Finish and reset: Release all tension and remove the rope before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee slightly bent; Never tie the rope around hands or foot
Quality criteria: Keep the knee slightly bent. Never tie the rope around hands or foot.
Common mistakes and corrections: Control is lost. → Keep the knee slightly bent. Lift the toes without the rope.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never tie the rope around hands or foot.
Prerequisites: Understand the stop signal. Never tie the rope around hands or foot.
Fallback: Lift the toes without the rope
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Show the soft rope visibly passing beneath the ball of one foot only, one loose end in each hand. No knots.'),
  ('named/park/stepcalf-v1.png','6a532e7184c3a441d2c813eece7c3e0ba774ce69eaca0469e0905272adb75b06',2172,724,'standing calf raise (on a staircase)','1490','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7436f240-dfdf-43e7-b66e-36bdad3a6263

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance

German exercise reference
Name: Wadenheben auf niedriger Stufe mit Wandhalt
Summary: Das Absenken bis zur Stufenhöhe steuern
Purpose: Das Absenken bis zur Stufenhöhe steuern
Setup: Auf der niedrigen kippsicheren Box mit beiden Händen an der Wand stehen, die Ballen voll auf der Fläche und die Fersen frei auf Kantenhöhe.
Starting position: Auf der niedrigen kippsicheren Box mit beiden Händen an der Wand stehen, die Ballen voll auf der Fläche und die Fersen frei auf Kantenhöhe.
Ordered execution: 1. Auf der niedrigen kippsicheren Box mit beiden Händen an der Wand stehen, die Ballen voll auf der Fläche und die Fersen frei auf Kantenhöhe.
2. Mit beiden Händen an der Wand langsam beide Fersen anheben.
3. Nur bis zur Kantenhöhe absenken, die Füße ganz aufstellen und kontrolliert absteigen.
Finish and reset: Nur bis zur Kantenhöhe absenken, die Füße ganz aufstellen und kontrolliert absteigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hände an der Wand lassen; Nur nach Prüfung der Box und mit sicherem Halt starten
Quality criteria: Beide Hände an der Wand lassen. Nur nach Prüfung der Box und mit sicherem Halt starten.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hände an der Wand lassen. Auf ebenem Boden üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach Prüfung der Box und mit sicherem Halt starten.
Prerequisites: Stoppsignal verstehen. Nur nach Prüfung der Box und mit sicherem Halt starten.
Fallback: Auf ebenem Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf raise on a low step with wall support
Summary: Control the descent to step height
Purpose: Control the descent to step height
Setup: Stand on a checked low stable box with both hands on the wall, forefeet fully supported and heels just clear of the edge at surface height.
Starting position: Stand on a checked low stable box with both hands on the wall, forefeet fully supported and heels just clear of the edge at surface height.
Ordered execution: 1. Stand on a checked low stable box with both hands on the wall, forefeet fully supported and heels just clear of the edge at surface height.
2. Slowly lift both heels with both hands remaining on the wall.
3. Lower only to edge height, place both feet fully on the box and step down carefully.
Finish and reset: Lower only to edge height, place both feet fully on the box and step down carefully.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hands on the wall; Only start after checking the box and securing hand support
Quality criteria: Keep both hands on the wall. Only start after checking the box and securing hand support.
Common mistakes and corrections: Control is lost. → Keep both hands on the wall. Practise on level ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only start after checking the box and securing hand support.
Prerequisites: Understand the stop signal. Only start after checking the box and securing hand support.
Fallback: Practise on level ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Low broad platform beside vertical wall. Both palms on wall and heels at edge in frames 1 and 2, both forefeet supported. Show both full shoes on the box for frame 3.'),
  ('named/park/boxhip-v1.png','e1149b01a793b231f4608e4fd4b7a40a191955461350c3f4112013a6f45db8ea',2172,724,'bench hip extension','0130','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fed59395-7140-477a-b3b7-26012933d16c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenheben mit Schulterauflage an der Box
Summary: Die Hüfte mit festem Schulterkontakt strecken
Purpose: Die Hüfte mit festem Schulterkontakt strecken
Setup: Auf einer Matte vor einer niedrigen fixierten Box sitzen, Schulterblätter an der gepolsterten Oberkante, beide Füße aufgestellt.
Starting position: Auf einer Matte vor einer niedrigen fixierten Box sitzen, Schulterblätter an der gepolsterten Oberkante, beide Füße aufgestellt.
Ordered execution: 1. Auf einer Matte vor einer niedrigen fixierten Box sitzen, Schulterblätter an der gepolsterten Oberkante, beide Füße aufgestellt.
2. Beide Füße in den Boden drücken und das Becken bis zur Linie zwischen Schultern und Knien anheben.
3. Das Gesäß langsam wieder auf die Matte setzen.
Finish and reset: Das Gesäß langsam wieder auf die Matte setzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick schräg nach vorn richten; Nur mit rutschfester Schulterauflage und freiem Nacken starten
Quality criteria: Den Blick schräg nach vorn richten. Nur mit rutschfester Schulterauflage und freiem Nacken starten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick schräg nach vorn richten. Die Schultern auf die Matte legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit rutschfester Schulterauflage und freiem Nacken starten.
Prerequisites: Stoppsignal verstehen. Nur mit rutschfester Schulterauflage und freiem Nacken starten.
Fallback: Die Schultern auf die Matte legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip thrust with shoulders on a low box
Summary: Extend the hips with steady upper back support
Purpose: Extend the hips with steady upper back support
Setup: Sit on a mat in front of a fixed low box, shoulder blades on the padded top edge and feet flat.
Starting position: Sit on a mat in front of a fixed low box, shoulder blades on the padded top edge and feet flat.
Ordered execution: 1. Sit on a mat in front of a fixed low box, shoulder blades on the padded top edge and feet flat.
2. Press through both feet and raise the hips until shoulders, hips and knees align.
3. Lower the hips slowly back to the mat.
Finish and reset: Lower the hips slowly back to the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look slightly forward; Require secure support at the shoulder blades with the neck clear
Quality criteria: Look slightly forward. Require secure support at the shoulder blades with the neck clear.
Common mistakes and corrections: Control is lost. → Look slightly forward. Rest shoulders on the mat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require secure support at the shoulder blades with the neck clear.
Prerequisites: Understand the stop signal. Require secure support at the shoulder blades with the neck clear.
Fallback: Rest shoulders on the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Upper back against the top edge of the low box throughout. Feet on ground, hips rise in frame 2 only.'),
  ('named/park/ringrise-v1.png','fb6dcc05aaf9c3e0d0b22ca65ba210b2b8109ccab75d416f1cd9f747b96f0f49',2172,724,'bodyweight squatting row','3168','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0738cb46-0cf6-4cde-8aed-a36108605554

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Latissimus / Lats, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit Zug an den Ringen
Summary: Beinstreckung und beidarmigen Zug verbinden
Purpose: Beinstreckung und beidarmigen Zug verbinden
Setup: Geprüfte Ringe auf Brusthöhe mit beiden Händen greifen und bei langen Armen leicht zurücklehnen, beide Füße fest am Boden.
Starting position: Geprüfte Ringe auf Brusthöhe mit beiden Händen greifen und bei langen Armen leicht zurücklehnen, beide Füße fest am Boden.
Ordered execution: 1. Geprüfte Ringe auf Brusthöhe mit beiden Händen greifen und bei langen Armen leicht zurücklehnen, beide Füße fest am Boden.
2. Mit langen Armen in eine flache Kniebeuge gehen und beide Sohlen unten lassen.
3. Aus den Beinen aufrichten und dabei beide Ringe zu den Rippen ziehen, vor dem Loslassen aufrecht stehen.
Finish and reset: Aus den Beinen aufrichten und dabei beide Ringe zu den Rippen ziehen, vor dem Loslassen aufrecht stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie in Fußrichtung führen; Nur an geprüfter Verankerung mit sicherem Stand arbeiten
Quality criteria: Die Knie in Fußrichtung führen. Nur an geprüfter Verankerung mit sicherem Stand arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie in Fußrichtung führen. Aufrechter stehen und kaum ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur an geprüfter Verankerung mit sicherem Stand arbeiten.
Prerequisites: Stoppsignal verstehen. Nur an geprüfter Verankerung mit sicherem Stand arbeiten.
Fallback: Aufrechter stehen und kaum ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat to ring row
Summary: Combine leg extension with a two-arm pull
Purpose: Combine leg extension with a two-arm pull
Setup: Grip two checked chest-height rings with long arms and lean back slightly, both feet planted.
Starting position: Grip two checked chest-height rings with long arms and lean back slightly, both feet planted.
Ordered execution: 1. Grip two checked chest-height rings with long arms and lean back slightly, both feet planted.
2. Sit into a shallow squat with arms long and both soles grounded.
3. Stand up using the legs while drawing both rings to the ribs and stand upright before releasing.
Finish and reset: Stand up using the legs while drawing both rings to the ribs and stand upright before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees in line with feet; Only use a checked anchor with secure footing
Quality criteria: Track knees in line with feet. Only use a checked anchor with secure footing.
Common mistakes and corrections: Control is lost. → Track knees in line with feet. Stay more upright and pull less.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only use a checked anchor with secure footing.
Prerequisites: Understand the stop signal. Only use a checked anchor with secure footing.
Fallback: Stay more upright and pull less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Show two real rings suspended by vertical straps from above, one in each hand. Frame 2 shallow squat with arms long. Frame 3 standing with elbows back.'),
  ('named/park/bellrow-v1.png','9f2dabf049d91a4219b6d357df8097b0302e6fced33208249494ae727da40b2c',2172,724,'bodyweight standing close-grip one arm row','3156','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2946c780-b7f2-4f94-8617-d705201bf63f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern mit leichter Kurzhantel im Neutralgriff
Summary: Die Hantel nah am Rumpf führen
Purpose: Die Hantel nah am Rumpf führen
Setup: Nach einer Probe ohne Last hüftbreit stehen, die Hüfte beugen und eine leichte Kurzhantel rechts unter der Schulter halten, Handfläche nach innen.
Starting position: Nach einer Probe ohne Last hüftbreit stehen, die Hüfte beugen und eine leichte Kurzhantel rechts unter der Schulter halten, Handfläche nach innen.
Ordered execution: 1. Nach einer Probe ohne Last hüftbreit stehen, die Hüfte beugen und eine leichte Kurzhantel rechts unter der Schulter halten, Handfläche nach innen.
2. Den rechten Ellenbogen eng nach hinten ziehen, bis die Hantel die unteren Rippen erreicht.
3. Die Hantel langsam senken und vor dem Seitenwechsel mit gebeugten Knien absetzen.
Finish and reset: Die Hantel langsam senken und vor dem Seitenwechsel mit gebeugten Knien absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rumpf nicht aufdrehen; Erst nach stabiler Vorbeuge ohne Last und unter direkter Aufsicht belasten
Quality criteria: Den Rumpf nicht aufdrehen. Erst nach stabiler Vorbeuge ohne Last und unter direkter Aufsicht belasten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rumpf nicht aufdrehen. Ohne Hantel rudern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Vorbeuge ohne Last und unter direkter Aufsicht belasten.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Vorbeuge ohne Last und unter direkter Aufsicht belasten.
Fallback: Ohne Hantel rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light single-arm neutral-grip dumbbell row
Summary: Keep the load close to the trunk
Purpose: Keep the load close to the trunk
Setup: After rehearsal without load, stand hip-width, hinge at the hips and hold a light dumbbell below the right shoulder with palm facing in.
Starting position: After rehearsal without load, stand hip-width, hinge at the hips and hold a light dumbbell below the right shoulder with palm facing in.
Ordered execution: 1. After rehearsal without load, stand hip-width, hinge at the hips and hold a light dumbbell below the right shoulder with palm facing in.
2. Draw the right elbow close to the body and back until the weight reaches the lower ribs.
3. Lower slowly and bend the knees to set the weight down before switching sides.
Finish and reset: Lower slowly and bend the knees to set the weight down before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk from twisting; Only load after a stable unloaded hinge under direct supervision
Quality criteria: Keep the trunk from twisting. Only load after a stable unloaded hinge under direct supervision.
Common mistakes and corrections: Control is lost. → Keep the trunk from twisting. Rehearse empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only load after a stable unloaded hinge under direct supervision.
Prerequisites: Understand the stop signal. Only load after a stable unloaded hinge under direct supervision.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side three-quarter view. One small dumbbell, right hand only. Show weight down, then beside ribs, then lowered.'),
  ('named/park/closeband-v1.png','aa4e7540664c98ae9fa1461eec868d00dbb5fbef6ec886ce387331c2f43dd488',2149,732,'bodyweight standing close-grip row','3158','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d279ec56-2a10-4fe7-a5e1-340fe4b34c89

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Enges Rudern mit Band unter beiden Füßen
Summary: Mit eng geführten Ellenbogen ziehen
Purpose: Mit eng geführten Ellenbogen ziehen
Setup: Ein geprüftes leichtes Widerstandsband unter beiden ganzen Sohlen sichern, je ein Ende eng vor dem Körper halten und die Hüfte leicht beugen.
Starting position: Ein geprüftes leichtes Widerstandsband unter beiden ganzen Sohlen sichern, je ein Ende eng vor dem Körper halten und die Hüfte leicht beugen.
Ordered execution: 1. Ein geprüftes leichtes Widerstandsband unter beiden ganzen Sohlen sichern, je ein Ende eng vor dem Körper halten und die Hüfte leicht beugen.
2. Die Ellenbogen dicht am Körper nach hinten führen und beide Hände zum Bauch ziehen.
3. Die Arme langsam strecken und das Band vor dem Absteigen ganz entspannen.
Finish and reset: Die Arme langsam strecken und das Band vor dem Absteigen ganz entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief lassen; Nur mit unbeschädigtem Band unter beiden festen Schuhen üben
Quality criteria: Die Schultern tief lassen. Nur mit unbeschädigtem Band unter beiden festen Schuhen üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief lassen. Ohne Band rudern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit unbeschädigtem Band unter beiden festen Schuhen üben.
Prerequisites: Stoppsignal verstehen. Nur mit unbeschädigtem Band unter beiden festen Schuhen üben.
Fallback: Ohne Band rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow row with a band under both feet
Summary: Pull with the elbows close in
Purpose: Pull with the elbows close in
Setup: Secure a checked light resistance band beneath both full soles, hold one end in each hand close together and hinge slightly forward.
Starting position: Secure a checked light resistance band beneath both full soles, hold one end in each hand close together and hinge slightly forward.
Ordered execution: 1. Secure a checked light resistance band beneath both full soles, hold one end in each hand close together and hinge slightly forward.
2. Draw both elbows straight back beside the body and pull hands towards the abdomen.
3. Extend the arms slowly and release tension fully before stepping off.
Finish and reset: Extend the arms slowly and release tension fully before stepping off.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Use an intact band under both securely planted shoes
Quality criteria: Keep shoulders low. Use an intact band under both securely planted shoes.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Rehearse without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use an intact band under both securely planted shoes.
Prerequisites: Understand the stop signal. Use an intact band under both securely planted shoes.
Fallback: Rehearse without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Keep a continuous band visibly running under both feet and up to both hands. No external anchor.'),
  ('named/park/halfsit-v1.png','8c5a3bbe75a17d4c636dd75d6f5d0f7afb4be1b0f8e2e6dcf43e49f33e235c11',2172,724,'prisoner half sit-up (male)','3203','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4125cea1-1d38-4927-a6ff-cb1d36b2bf5c

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Halbes Aufrollen mit offenen Ellenbogen
Summary: Die Bewegung vor dem aufrechten Sitz bremsen
Purpose: Die Bewegung vor dem aufrechten Sitz bremsen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und die Fingerspitzen an die Schläfen legen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und die Fingerspitzen an die Schläfen legen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und die Fingerspitzen an die Schläfen legen.
2. Den Oberkörper langsam bis höchstens zur Hälfte aufrollen und die Füße stehen lassen.
3. Den Rücken kontrolliert abrollen und den Kopf ablegen.
Finish and reset: Den Rücken kontrolliert abrollen und den Kopf ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beim Aufrollen ausatmen; Ohne Zug am Kopf und erst nach sicherem kurzem Aufrollen starten
Quality criteria: Beim Aufrollen ausatmen. Ohne Zug am Kopf und erst nach sicherem kurzem Aufrollen starten.
Common mistakes and corrections: Kontrolle geht verloren. → Beim Aufrollen ausatmen. Nur die Schulterblätter anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Zug am Kopf und erst nach sicherem kurzem Aufrollen starten.
Prerequisites: Stoppsignal verstehen. Ohne Zug am Kopf und erst nach sicherem kurzem Aufrollen starten.
Fallback: Nur die Schulterblätter anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Half sit-up with open elbows
Summary: Brake the curl before reaching a seated position
Purpose: Brake the curl before reaching a seated position
Setup: Lie on a mat with knees bent, feet flat and fingertips at the temples.
Starting position: Lie on a mat with knees bent, feet flat and fingertips at the temples.
Ordered execution: 1. Lie on a mat with knees bent, feet flat and fingertips at the temples.
2. Curl up slowly to at most halfway to sitting with feet planted.
3. Roll back down with control and rest the head.
Finish and reset: Roll back down with control and rest the head.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Exhale on the way up; Require a controlled short curl and never pull the head
Quality criteria: Exhale on the way up. Require a controlled short curl and never pull the head.
Common mistakes and corrections: Control is lost. → Exhale on the way up. Lift only the shoulder blades.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a controlled short curl and never pull the head.
Prerequisites: Understand the stop signal. Require a controlled short curl and never pull the head.
Fallback: Lift only the shoulder blades
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Profile view with fingertips by temples. Frame 2 only halfway up, both soles stay down.'),
  ('named/park/longsit-v1.png','9ba6f2e9ac31a855a1064ca23cc99ad4340fcfcf878c357b781352529f65b0f7',2172,724,'arms overhead full sit-up (male)','3204','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 863bcad8-6922-476f-9179-2dcce4c59993

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Aufrollen zum Sitz mit langen Armen
Summary: Mit langem Hebel kontrolliert aufrichten
Purpose: Mit langem Hebel kontrolliert aufrichten
Setup: In Rückenlage auf der Matte beide Füße aufstellen und die Arme nahe den Ohren nach hinten strecken.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen und die Arme nahe den Ohren nach hinten strecken.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen und die Arme nahe den Ohren nach hinten strecken.
2. Ohne Schwung zum Sitz aufrollen, die Oberarme bleiben neben den Ohren und die Füße unten.
3. Langsam abrollen und erst dann die Arme entspannen.
Finish and reset: Langsam abrollen und erst dann die Arme entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beim Aufrollen ausatmen; Nur nach sicherem Aufrollen mit kurzen Armen und ohne Rückenbeschwerden
Quality criteria: Beim Aufrollen ausatmen. Nur nach sicherem Aufrollen mit kurzen Armen und ohne Rückenbeschwerden.
Common mistakes and corrections: Kontrolle geht verloren. → Beim Aufrollen ausatmen. Arme vor der Brust kreuzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Aufrollen mit kurzen Armen und ohne Rückenbeschwerden.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Aufrollen mit kurzen Armen und ohne Rückenbeschwerden.
Fallback: Arme vor der Brust kreuzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-arm sit-up to upright
Summary: Control a long lever through the full curl
Purpose: Control a long lever through the full curl
Setup: Lie on a mat with knees bent, feet planted and arms extended overhead near the ears.
Starting position: Lie on a mat with knees bent, feet planted and arms extended overhead near the ears.
Ordered execution: 1. Lie on a mat with knees bent, feet planted and arms extended overhead near the ears.
2. Curl up to sitting without momentum, keeping upper arms beside the ears and feet down.
3. Roll back slowly before relaxing the arms.
Finish and reset: Roll back slowly before relaxing the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Exhale on the way up; Require a steady short-arm sit-up with no back discomfort
Quality criteria: Exhale on the way up. Require a steady short-arm sit-up with no back discomfort.
Common mistakes and corrections: Control is lost. → Exhale on the way up. Cross arms over chest.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady short-arm sit-up with no back discomfort.
Prerequisites: Understand the stop signal. Require a steady short-arm sit-up with no back discomfort.
Fallback: Cross arms over chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Profile. In frame 2 upright sitting, arms long straight overhead beside ears and soles down. '),
  ('named/park/archer-v2.png','22c3e223b9cdb2708d160704aa8e4ca82e39ae54b92ae106acc621050ae2d410',1920,819,'archer push up','3294','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9b7a5fc6-168b-48fa-83bc-d10a88117ce1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Seitlich versetzter Wandliegestütz mit zwei Händen
Summary: Die Belastung bei zwei Handkontakten verlagern
Purpose: Die Belastung bei zwei Handkontakten verlagern
Setup: Beide Hände etwas mehr als schulterbreit auf Brusthöhe an eine feste Wand setzen und leicht vorlehnen.
Starting position: Beide Hände etwas mehr als schulterbreit auf Brusthöhe an eine feste Wand setzen und leicht vorlehnen.
Ordered execution: 1. Beide Hände etwas mehr als schulterbreit auf Brusthöhe an eine feste Wand setzen und leicht vorlehnen.
2. Die Brust zur rechten Hand führen, den rechten Ellenbogen beugen und den linken Arm lang lassen, beide Hände bleiben an der Wand.
3. Zur Mitte zurückdrücken und nach sicherem Stand links beginnen.
Finish and reset: Zur Mitte zurückdrücken und nach sicherem Stand links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern auf einer Höhe lassen; Erst nach sicherem Wandliegestütz und immer mit beiden Händen an der Wand
Quality criteria: Die Schultern auf einer Höhe lassen. Erst nach sicherem Wandliegestütz und immer mit beiden Händen an der Wand.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern auf einer Höhe lassen. Weniger weit zur Seite gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Wandliegestütz und immer mit beiden Händen an der Wand.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Wandliegestütz und immer mit beiden Händen an der Wand.
Fallback: Weniger weit zur Seite gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand archer wall push-up
Summary: Shift load with both palms supported
Purpose: Shift load with both palms supported
Setup: Place both palms a little wider than shoulders on a solid wall at chest height and lean in slightly.
Starting position: Place both palms a little wider than shoulders on a solid wall at chest height and lean in slightly.
Ordered execution: 1. Place both palms a little wider than shoulders on a solid wall at chest height and lean in slightly.
2. Guide the chest towards the right hand, bending the right elbow and keeping the left arm long with both palms on the wall.
3. Press back to centre and steady yourself before switching sides.
Finish and reset: Press back to centre and steady yourself before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders level; Require a stable wall push-up and keep both palms on the wall
Quality criteria: Keep shoulders level. Require a stable wall push-up and keep both palms on the wall.
Common mistakes and corrections: Control is lost. → Keep shoulders level. Reduce the sideways shift.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable wall push-up and keep both palms on the wall.
Prerequisites: Understand the stop signal. Require a stable wall push-up and keep both palms on the wall.
Fallback: Reduce the sideways shift
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide format, three consecutive views from directly behind showing the upper back of a clothed adult practicing a physiotherapy movement at a wall. Both palms on the wall at all times. Begin and end with both elbows extended, bend the right elbow in the middle panel only. Both feet flat on floor.'),
  ('named/park/onewall-v1.png','4c1335246ee1db729b98a4b4c9d53bd8c77962856afb47f33bfaee64f61a542c',2172,724,'raise single arm push-up','0666','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d0c2111-c221-490c-b555-ba974c930634

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiger Wandliegestütz mit freiem Arm zur Seite
Summary: Den Rumpf im einarmigen Druck ruhig halten
Purpose: Den Rumpf im einarmigen Druck ruhig halten
Setup: Nah an einer festen Wand breit stehen, rechte Hand auf Brusthöhe anlegen und linken Arm seitlich ausstrecken.
Starting position: Nah an einer festen Wand breit stehen, rechte Hand auf Brusthöhe anlegen und linken Arm seitlich ausstrecken.
Ordered execution: 1. Nah an einer festen Wand breit stehen, rechte Hand auf Brusthöhe anlegen und linken Arm seitlich ausstrecken.
2. Den rechten Ellenbogen leicht beugen und die Brust ein kleines Stück zur Wand führen, die linke Hand bleibt frei.
3. Mit der rechten Hand zurückdrücken und aufrecht stehen, dann die Seite wechseln.
Finish and reset: Mit der rechten Hand zurückdrücken und aufrecht stehen, dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken gerade halten; Erst nach sicherem einarmigem Wandhalt und mit festem Stand starten
Quality criteria: Das Becken gerade halten. Erst nach sicherem einarmigem Wandhalt und mit festem Stand starten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken gerade halten. Mit beiden Händen drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem einarmigem Wandhalt und mit festem Stand starten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem einarmigem Wandhalt und mit festem Stand starten.
Fallback: Mit beiden Händen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: One-arm wall push-up with free arm out to the side
Summary: Keep the trunk still during a one-arm press
Purpose: Keep the trunk still during a one-arm press
Setup: Stand close to a solid wall with feet apart, right palm at chest height on the wall and left arm extended sideways.
Starting position: Stand close to a solid wall with feet apart, right palm at chest height on the wall and left arm extended sideways.
Ordered execution: 1. Stand close to a solid wall with feet apart, right palm at chest height on the wall and left arm extended sideways.
2. Bend the right elbow a little to move the chest slightly towards the wall, left hand still free.
3. Press back through the right palm and stand upright before changing sides.
Finish and reset: Press back through the right palm and stand upright before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips square; Require a steady one-arm wall hold and secure footing
Quality criteria: Keep the hips square. Require a steady one-arm wall hold and secure footing.
Common mistakes and corrections: Control is lost. → Keep the hips square. Press with both hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady one-arm wall hold and secure footing.
Prerequisites: Understand the stop signal. Require a steady one-arm wall hold and secure footing.
Fallback: Press with both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Three-quarter rear angle, right palm alone on wall and left arm free out to the side in every frame. '),
  ('named/park/clock-v2.png','fbf85bb53f2ee3e53fccb250960f4141bf8124a221a42a87096e1599efef5801',2172,724,'clock push-up','0258','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b032d09d-7261-461d-bb3e-e74125c1a3a4

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wandliegestütz mit seitlichem Antippen nach dem Hochdrücken
Summary: Druck und Handwechsel zeitlich trennen
Purpose: Druck und Handwechsel zeitlich trennen
Setup: Beide Hände auf Brusthöhe an eine feste Wand setzen und die Füße nahe der Wand breit aufstellen.
Starting position: Beide Hände auf Brusthöhe an eine feste Wand setzen und die Füße nahe der Wand breit aufstellen.
Ordered execution: 1. Beide Hände auf Brusthöhe an eine feste Wand setzen und die Füße nahe der Wand breit aufstellen.
2. Mit beiden Händen an der Wand einen kleinen Wandliegestütz machen und vollständig zurückdrücken.
3. Erst im stabilen Stand mit der rechten Hand etwas weiter rechts an die Wand tippen und zurücksetzen.
Finish and reset: Erst im stabilen Stand mit der rechten Hand etwas weiter rechts an die Wand tippen und zurücksetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die linke Hand bleibt fest an der Wand; Beim Beugen und Drücken nie eine Hand lösen
Quality criteria: Die linke Hand bleibt fest an der Wand. Beim Beugen und Drücken nie eine Hand lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Die linke Hand bleibt fest an der Wand. Beide Hände am Ausgangsort lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beim Beugen und Drücken nie eine Hand lösen.
Prerequisites: Stoppsignal verstehen. Beim Beugen und Drücken nie eine Hand lösen.
Fallback: Beide Hände am Ausgangsort lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall push-up with a lateral clock tap after pressing
Summary: Separate the press from the hand movement
Purpose: Separate the press from the hand movement
Setup: Place both palms at chest height on a solid wall with feet apart close to the wall.
Starting position: Place both palms at chest height on a solid wall with feet apart close to the wall.
Ordered execution: 1. Place both palms at chest height on a solid wall with feet apart close to the wall.
2. Perform a small wall push-up with both hands planted and press all the way back.
3. Only once steady, tap the wall a little farther right with the right hand and return it.
Finish and reset: Only once steady, tap the wall a little farther right with the right hand and return it.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the left hand firmly on the wall; Never release a hand while bending or pressing
Quality criteria: Keep the left hand firmly on the wall. Never release a hand while bending or pressing.
Common mistakes and corrections: Control is lost. → Keep the left hand firmly on the wall. Keep both hands in place.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never release a hand while bending or pressing.
Prerequisites: Understand the stop signal. Never release a hand while bending or pressing.
Fallback: Keep both hands in place
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Direct rear view from behind athlete facing a single flat wall, both shoes flat on the floor, feet wide apart and parallel and fixed in all frames. Body upright with slight lean. In frame 2 the chest is closer to the wall with elbows flexed symmetrically, feet do not move. In frame 3 arms are extended, right hand further to the right, with a small horizontal right-pointing arrow.'),
  ('named/park/spider-v1.png','c378c39da6825374d39c92483e92f4254a1c9d65783224e5de6cdfdf312802a4',2172,724,'spider crawl push up','0778','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8fed7dde-114d-4afc-a041-0ef86673299c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Boxliegestütz mit einem seitlichen Kniezug
Summary: Stütz und gleichseitigen Kniezug verbinden
Purpose: Stütz und gleichseitigen Kniezug verbinden
Setup: Beide Hände auf eine feste hohe Box setzen und im schrägen Stütz stabil stehen.
Starting position: Beide Hände auf eine feste hohe Box setzen und im schrägen Stütz stabil stehen.
Ordered execution: 1. Beide Hände auf eine feste hohe Box setzen und im schrägen Stütz stabil stehen.
2. Das rechte Knie außen zum rechten Ellenbogen ziehen, die Arme bleiben lang.
3. Den rechten Fuß zurücksetzen und erst dann einen kleinen beidarmigen Boxliegestütz ausführen.
Finish and reset: Den rechten Fuß zurücksetzen und erst dann einen kleinen beidarmigen Boxliegestütz ausführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften ruhig lassen; Erst nach sicherem Boxliegestütz und nur an rutschfester Box starten
Quality criteria: Die Hüften ruhig lassen. Erst nach sicherem Boxliegestütz und nur an rutschfester Box starten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften ruhig lassen. Nur den Kniezug üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Boxliegestütz und nur an rutschfester Box starten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Boxliegestütz und nur an rutschfester Box starten.
Fallback: Nur den Kniezug üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Box push-up with a same-side knee drive
Summary: Combine support with an outside knee drive
Purpose: Combine support with an outside knee drive
Setup: Plant both hands on a fixed high box and establish a steady incline plank.
Starting position: Plant both hands on a fixed high box and establish a steady incline plank.
Ordered execution: 1. Plant both hands on a fixed high box and establish a steady incline plank.
2. Draw the right knee outside towards the right elbow with both arms long.
3. Put the right foot back before completing a shallow two-hand box push-up.
Finish and reset: Put the right foot back before completing a shallow two-hand box push-up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips steady; Require a controlled box push-up and a stable non-slip box
Quality criteria: Keep hips steady. Require a controlled box push-up and a stable non-slip box.
Common mistakes and corrections: Control is lost. → Keep hips steady. Practise the knee drive alone.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a controlled box push-up and a stable non-slip box.
Prerequisites: Understand the stop signal. Require a controlled box push-up and a stable non-slip box.
Fallback: Practise the knee drive alone
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Use a high fixed box, straight arms with near knee outside near elbow in frame 2, two straight legs with both feet grounded for the shallow push-up in 3.'),
  ('named/park/sidefoot-v2.png','e3b8bcf645e1810a7380c5e5e2de683d74f4d6bd87461fc73e3cd480140ea786',2172,724,'push-up inside leg kick','0661','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e09c6a71-96df-49b6-91b2-bb808943ed77

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Boxliegestütz mit seitlichem Fußtippen
Summary: Nach dem Drücken das Gewicht verlagern
Purpose: Nach dem Drücken das Gewicht verlagern
Setup: An einer hohen festen Box mit beiden Händen im schrägen Stütz beginnen, seitlich Platz lassen.
Starting position: An einer hohen festen Box mit beiden Händen im schrägen Stütz beginnen, seitlich Platz lassen.
Ordered execution: 1. An einer hohen festen Box mit beiden Händen im schrägen Stütz beginnen, seitlich Platz lassen.
2. Mit beiden Füßen am Boden einen kleinen Boxliegestütz machen und ganz zurückdrücken.
3. Mit langen Armen den rechten Fuß zur Seite tippen und wieder zurückstellen.
Finish and reset: Mit langen Armen den rechten Fuß zur Seite tippen und wieder zurückstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken parallel zur Box halten; Erst nach stabilem Boxliegestütz und ohne Beinschwung starten
Quality criteria: Becken parallel zur Box halten. Erst nach stabilem Boxliegestütz und ohne Beinschwung starten.
Common mistakes and corrections: Kontrolle geht verloren. → Becken parallel zur Box halten. Mit beiden Füßen stehen bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Boxliegestütz und ohne Beinschwung starten.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Boxliegestütz und ohne Beinschwung starten.
Fallback: Mit beiden Füßen stehen bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Box push-up followed by a side toe tap
Summary: Shift weight after the press
Purpose: Shift weight after the press
Setup: Set an incline plank with both hands on a fixed high box and clear space to each side.
Starting position: Set an incline plank with both hands on a fixed high box and clear space to each side.
Ordered execution: 1. Set an incline plank with both hands on a fixed high box and clear space to each side.
2. Perform a small box push-up with both feet grounded and press fully back.
3. With arms long, tap the right foot out to the side and bring it back.
Finish and reset: With arms long, tap the right foot out to the side and bring it back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips square to the box; Require a steady box push-up and avoid swinging the leg
Quality criteria: Keep hips square to the box. Require a steady box push-up and avoid swinging the leg.
Common mistakes and corrections: Control is lost. → Keep hips square to the box. Keep both feet in place.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady box push-up and avoid swinging the leg.
Prerequisites: Understand the stop signal. Require a steady box push-up and avoid swinging the leg.
Fallback: Keep both feet in place
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. View from three quarters BEHIND the athlete, so that feet are clearly separated. Both hands resting on top of a high stable box in ALL frames. Frame 1 and 2 shoes next to each other on ground, elbows bend in frame 2 only. Frame 3 both arms straight, RIGHT leg extended out to the RIGHT side, BOTH SHOES TOUCH THE GROUND with SPACE BETWEEN SHOES. Lateral tap is NOT a knee drive or leg lift.'),
  ('named/park/handplank-v1.png','bcd893c6215b4bec9c4278bff8d195fb7df743aa14c57ae5a89e2e471f236bbc',2172,724,'side push-up','0717','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 68794747-9346-4f52-b46c-055d19d04b48

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Hoher Seitstütz mit freiem Arm nach oben
Summary: Die Schulter im seitlichen Handstütz stabilisieren
Purpose: Die Schulter im seitlichen Handstütz stabilisieren
Setup: Seitlich auf der Matte sitzen, rechte Hand unter der Schulter, Beine lang und Füße versetzt.
Starting position: Seitlich auf der Matte sitzen, rechte Hand unter der Schulter, Beine lang und Füße versetzt.
Ordered execution: 1. Seitlich auf der Matte sitzen, rechte Hand unter der Schulter, Beine lang und Füße versetzt.
2. Über rechte Hand und Fußkanten die Hüfte in eine gerade Linie anheben, linken Arm senkrecht nach oben strecken.
3. Linke Hand zur Hüfte führen und das Becken langsam auf der Matte absetzen.
Finish and reset: Linke Hand zur Hüfte führen und das Becken langsam auf der Matte absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stützschulter aktiv halten; Nur nach sicherem Seitstütz auf den Knien und mit beschwerdefreiem Handgelenk
Quality criteria: Die Stützschulter aktiv halten. Nur nach sicherem Seitstütz auf den Knien und mit beschwerdefreiem Handgelenk.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stützschulter aktiv halten. Das untere Knie auflegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Seitstütz auf den Knien und mit beschwerdefreiem Handgelenk.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Seitstütz auf den Knien und mit beschwerdefreiem Handgelenk.
Fallback: Das untere Knie auflegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High side plank with vertical reach
Summary: Stabilise the shoulder in side support
Purpose: Stabilise the shoulder in side support
Setup: Sit sideways on a mat, right hand beneath the shoulder, legs long and feet staggered.
Starting position: Sit sideways on a mat, right hand beneath the shoulder, legs long and feet staggered.
Ordered execution: 1. Sit sideways on a mat, right hand beneath the shoulder, legs long and feet staggered.
2. Press through the right palm and edges of both feet, lift hips into line and point the left arm straight up.
3. Return the left hand to the hip and slowly lower hips to the mat.
Finish and reset: Return the left hand to the hip and slowly lower hips to the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the support shoulder active; Require a stable knee side plank and a comfortable supporting wrist
Quality criteria: Keep the support shoulder active. Require a stable knee side plank and a comfortable supporting wrist.
Common mistakes and corrections: Control is lost. → Keep the support shoulder active. Rest the lower knee down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable knee side plank and a comfortable supporting wrist.
Prerequisites: Understand the stop signal. Require a stable knee side plank and a comfortable supporting wrist.
Fallback: Rest the lower knee down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Staggered shoes. Show vertical free arm and straight supporting arm with hand below shoulder in middle frame. Hips down in first and last.'),
  ('named/park/lowerarms-v1.png','8b8ddaec4559168b67d8bb4d8fb6a64c291b1c07c2e38cf7447ba17674ad92a6',2172,724,'modified push up to lower arms','1421','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3642dbe1-634e-4b10-8f8c-bdebf3fdbbe9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Aus dem Kniestütz auf beide Unterarme absenken
Summary: Das Körpergewicht mit beiden Armen gleichzeitig bremsen
Purpose: Das Körpergewicht mit beiden Armen gleichzeitig bremsen
Setup: Beide Knie auf die Matte setzen, Hände etwas vor den Schultern abstützen und Hüften strecken.
Starting position: Beide Knie auf die Matte setzen, Hände etwas vor den Schultern abstützen und Hüften strecken.
Ordered execution: 1. Beide Knie auf die Matte setzen, Hände etwas vor den Schultern abstützen und Hüften strecken.
2. Beide Ellenbogen gleichzeitig eng beugen und die Unterarme sanft auf die Matte legen, die Hände bleiben liegen.
3. Über beide Handflächen gleichzeitig in den langen Kniestütz zurückdrücken.
Finish and reset: Über beide Handflächen gleichzeitig in den langen Kniestütz zurückdrücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern und Hüften zusammen bewegen; Erst nach sicherem Kniestütz und ohne Aufprall auf die Ellenbogen
Quality criteria: Schultern und Hüften zusammen bewegen. Erst nach sicherem Kniestütz und ohne Aufprall auf die Ellenbogen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern und Hüften zusammen bewegen. Die Knie näher zu den Händen setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Kniestütz und ohne Aufprall auf die Ellenbogen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Kniestütz und ohne Aufprall auf die Ellenbogen.
Fallback: Die Knie näher zu den Händen setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling push-up to both forearms
Summary: Brake body weight evenly with both arms
Purpose: Brake body weight evenly with both arms
Setup: Rest both knees on a mat, hands a little ahead of shoulders and hips extended.
Starting position: Rest both knees on a mat, hands a little ahead of shoulders and hips extended.
Ordered execution: 1. Rest both knees on a mat, hands a little ahead of shoulders and hips extended.
2. Bend both elbows together close to the sides and softly lay both forearms on the mat with palms still planted.
3. Press both palms down together to return to long arms on the knees.
Finish and reset: Press both palms down together to return to long arms on the knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move hips and shoulders together; Require steady kneeling support and no impact at the elbows
Quality criteria: Move hips and shoulders together. Require steady kneeling support and no impact at the elbows.
Common mistakes and corrections: Control is lost. → Move hips and shoulders together. Bring knees closer to hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady kneeling support and no impact at the elbows.
Prerequisites: Understand the stop signal. Require steady kneeling support and no impact at the elbows.
Fallback: Bring knees closer to hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Profile. Knees remain on the mat, both hands stay in one place. Both forearms fully on mat only in frame 2.'),
  ('named/park/armpress-v1.png','7c443ed40ed7c314050f82f7f84a216ba5a550eeab539ac9d4551ca637ffa33b',2149,732,'push-up on lower arms','1467','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cdc02c1f-ffb6-4ee0-af03-048a2356e818

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterblätter im knienden Unterarmstütz bewegen
Summary: Den Brustkorb über die Unterarme anheben
Purpose: Den Brustkorb über die Unterarme anheben
Setup: Auf der Matte beide Knie und Unterarme ablegen, Ellenbogen unter den Schultern, Handflächen flach und Hüfte gestreckt.
Starting position: Auf der Matte beide Knie und Unterarme ablegen, Ellenbogen unter den Schultern, Handflächen flach und Hüfte gestreckt.
Ordered execution: 1. Auf der Matte beide Knie und Unterarme ablegen, Ellenbogen unter den Schultern, Handflächen flach und Hüfte gestreckt.
2. Beide Unterarme in die Matte drücken und den oberen Rücken leicht anheben, die Ellenbogen bleiben gebeugt.
3. Den Brustkorb langsam in die neutrale Ausgangslage zurückführen.
Finish and reset: Den Brustkorb langsam in die neutrale Ausgangslage zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Erst nach stabilem Unterarmstütz und ohne Bewegung im unteren Rücken
Quality criteria: Den Nacken lang lassen. Erst nach stabilem Unterarmstütz und ohne Bewegung im unteren Rücken.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Die Knie näher zu den Ellenbogen setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Unterarmstütz und ohne Bewegung im unteren Rücken.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Unterarmstütz und ohne Bewegung im unteren Rücken.
Fallback: Die Knie näher zu den Ellenbogen setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling forearm plank shoulder blade press
Summary: Lift the chest through pressure on the forearms
Purpose: Lift the chest through pressure on the forearms
Setup: Rest both knees and forearms on a mat with elbows below shoulders, palms flat and hips extended.
Starting position: Rest both knees and forearms on a mat with elbows below shoulders, palms flat and hips extended.
Ordered execution: 1. Rest both knees and forearms on a mat with elbows below shoulders, palms flat and hips extended.
2. Press both forearms into the mat and raise the upper back slightly with elbows still bent.
3. Let the chest return slowly to neutral.
Finish and reset: Let the chest return slowly to neutral.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Require a steady forearm plank and keep the lower back still
Quality criteria: Keep the neck long. Require a steady forearm plank and keep the lower back still.
Common mistakes and corrections: Control is lost. → Keep the neck long. Move knees closer to elbows.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady forearm plank and keep the lower back still.
Prerequisites: Understand the stop signal. Require a steady forearm plank and keep the lower back still.
Fallback: Move knees closer to elbows
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Profile. Both forearms and knees in firm mat contact in all frames. Subtle movement of shoulder blades in middle frame.'),
  ('named/park/rockpress-v1.png','e48d8348e633628ed851db64ee477a99ba129534774e875ea05304c86e17ef08',2172,724,'modified hindu push-up (male)','3217','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: be5f6e67-c597-45fc-9e0b-1d4f050a88e8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Kleiner Knieliegestütz mit Rückverlagerung
Summary: Den Druck über die Arme dosieren
Purpose: Den Druck über die Arme dosieren
Setup: Im Vierfüßler auf der Matte beginnen, Hände etwas vor den Schultern und Knie unter den Hüften.
Starting position: Im Vierfüßler auf der Matte beginnen, Hände etwas vor den Schultern und Knie unter den Hüften.
Ordered execution: 1. Im Vierfüßler auf der Matte beginnen, Hände etwas vor den Schultern und Knie unter den Hüften.
2. Beide Ellenbogen leicht beugen und gleichzeitig das Gesäß in Richtung Fersen bewegen, die Hände bleiben am Platz.
3. Über die Hände zurück in den Vierfüßler mit langen Armen drücken.
Finish and reset: Über die Hände zurück in den Vierfüßler mit langen Armen drücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf zwischen den Armen lassen; Nur bei sicherem Vierfüßler und schmerzfreier Schulterbewegung
Quality criteria: Den Kopf zwischen den Armen lassen. Nur bei sicherem Vierfüßler und schmerzfreier Schulterbewegung.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf zwischen den Armen lassen. Die Arme durchgehend lang lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Vierfüßler und schmerzfreier Schulterbewegung.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Vierfüßler und schmerzfreier Schulterbewegung.
Fallback: Die Arme durchgehend lang lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow kneeling push-up with a rock back
Summary: Control the load through both arms
Purpose: Control the load through both arms
Setup: Start on all fours on a mat with hands a little ahead of shoulders and knees beneath hips.
Starting position: Start on all fours on a mat with hands a little ahead of shoulders and knees beneath hips.
Ordered execution: 1. Start on all fours on a mat with hands a little ahead of shoulders and knees beneath hips.
2. Bend both elbows slightly while guiding the hips back towards heels with hands planted.
3. Press through the palms to return to all fours with long arms.
Finish and reset: Press through the palms to return to all fours with long arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head between the arms; Require steady four-point support and comfortable shoulder movement
Quality criteria: Keep head between the arms. Require steady four-point support and comfortable shoulder movement.
Common mistakes and corrections: Control is lost. → Keep head between the arms. Keep arms long throughout.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady four-point support and comfortable shoulder movement.
Prerequisites: Understand the stop signal. Require steady four-point support and comfortable shoulder movement.
Fallback: Keep arms long throughout
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Rest knees on mat throughout, hands stay in place, hips shift toward heels with elbows bending a little in frame 2.'),
  ('named/park/pikecobra-v1.png','55232923093d5af1863430ae98101495ab3fa68cc9c4b9f7c48d5b7360486563',2149,732,'pike-to-cobra push-up','3662','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 04f8d444-93a9-486e-b27f-02a8c7ee36cd

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Trizeps / Triceps

Movement patterns: Hüftbeuge / Hinge, Mobilisieren / Mobility, Drücken / Push

German exercise reference
Name: Vom umgekehrten V zur kleinen Kobra mit Knieablage
Summary: Den Übergang mit entlasteten Knien steuern
Purpose: Den Übergang mit entlasteten Knien steuern
Setup: Auf der Matte mit Händen und Füßen am Boden ein umgekehrtes V bilden, Knie weich lassen.
Starting position: Auf der Matte mit Händen und Füßen am Boden ein umgekehrtes V bilden, Knie weich lassen.
Ordered execution: 1. Auf der Matte mit Händen und Füßen am Boden ein umgekehrtes V bilden, Knie weich lassen.
2. Beide Knie absetzen, Ellenbogen eng beugen und über die Bauchlage den Brustkorb nur wenig zur kleinen Kobra anheben.
3. Den Brustkorb ablegen und über den Vierfüßler langsam in das umgekehrte V zurückkehren.
Finish and reset: Den Brustkorb ablegen und über den Vierfüßler langsam in das umgekehrte V zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief halten; Nur bei sicherem Stütz und ohne Druck im unteren Rücken
Quality criteria: Die Schultern tief halten. Nur bei sicherem Stütz und ohne Druck im unteren Rücken.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief halten. Im Vierfüßler bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Stütz und ohne Druck im unteren Rücken.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Stütz und ohne Druck im unteren Rücken.
Fallback: Im Vierfüßler bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Pike to low cobra through kneeling support
Summary: Control the transition with knees supported
Purpose: Control the transition with knees supported
Setup: Form an inverted V on a mat with hands and feet planted and knees soft.
Starting position: Form an inverted V on a mat with hands and feet planted and knees soft.
Ordered execution: 1. Form an inverted V on a mat with hands and feet planted and knees soft.
2. Set both knees down, bend elbows close to the sides, lower to prone and lift the chest only slightly into a low cobra.
3. Lower the chest and return slowly through all fours to the inverted V.
Finish and reset: Lower the chest and return slowly through all fours to the inverted V.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Require stable support and no pressure in the lower back
Quality criteria: Keep shoulders low. Require stable support and no pressure in the lower back.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Stay on all fours.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable support and no pressure in the lower back.
Prerequisites: Understand the stop signal. Require stable support and no pressure in the lower back.
Fallback: Stay on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Inverted V, then very low prone cobra with bent elbows and knees down, then inverted V.'),
  ('named/park/vfold-v1.png','a6d71f5355988995c865c7bf27afea04f825e3512c495bd5ea47e76cab71e965',2172,724,'flexion leg sit up (straight arm)','0457','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fa715149-f817-40fd-a456-b14af04c6ec8

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleines Klappmesser mit langen Beinen
Summary: Beine und Schultern gleichzeitig anheben
Purpose: Beine und Schultern gleichzeitig anheben
Setup: Auf der Matte in Rückenlage die Beine lang ablegen und beide Arme über den Kopf führen.
Starting position: Auf der Matte in Rückenlage die Beine lang ablegen und beide Arme über den Kopf führen.
Ordered execution: 1. Auf der Matte in Rückenlage die Beine lang ablegen und beide Arme über den Kopf führen.
2. Die langen Beine und den oberen Rücken gemeinsam ein Stück anheben, beide Hände zu den Schienbeinen führen.
3. Beine und Oberkörper langsam zusammen ablegen und die Arme zurückführen.
Finish and reset: Beine und Oberkörper langsam zusammen ablegen und die Arme zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beim Anheben ausatmen; Nur nach sicherer Rumpfspannung und ohne Schwung oder Hohlkreuz
Quality criteria: Beim Anheben ausatmen. Nur nach sicherer Rumpfspannung und ohne Schwung oder Hohlkreuz.
Common mistakes and corrections: Kontrolle geht verloren. → Beim Anheben ausatmen. Mit gebeugten Knien üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Rumpfspannung und ohne Schwung oder Hohlkreuz.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Rumpfspannung und ohne Schwung oder Hohlkreuz.
Fallback: Mit gebeugten Knien üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range straight-leg V-up
Summary: Lift shoulders and legs together
Purpose: Lift shoulders and legs together
Setup: Lie on a mat with legs long and arms overhead.
Starting position: Lie on a mat with legs long and arms overhead.
Ordered execution: 1. Lie on a mat with legs long and arms overhead.
2. Raise both long legs and the upper back partway together while reaching hands towards the shins.
3. Lower legs and torso slowly together and return the arms overhead.
Finish and reset: Lower legs and torso slowly together and return the arms overhead.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Exhale as you lift; Require steady trunk control without swinging or arching
Quality criteria: Exhale as you lift. Require steady trunk control without swinging or arching.
Common mistakes and corrections: Control is lost. → Exhale as you lift. Practise with knees bent.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady trunk control without swinging or arching.
Prerequisites: Understand the stop signal. Require steady trunk control without swinging or arching.
Fallback: Practise with knees bent
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Long and low moderate V in frame 2, legs together, resting flat with arms overhead in 1 and 3.'),
  ('named/park/legarc-v1.png','7e485e0bca4d92b5e12d1e9bd824d80afb9c453ba2821b63a9f0c1d726ef0ace',2172,724,'iron cross stretch','1419','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2640e74d-4c6e-45c3-b855-a685e5b4faad

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kleiner Seitenbogen mit langen Beinen in Rückenlage
Summary: Eine kleine Rumpfdrehung abbremsen
Purpose: Eine kleine Rumpfdrehung abbremsen
Setup: Auf der Matte in Rückenlage die Arme zur Seite legen und beide Beine nacheinander senkrecht aufrichten.
Starting position: Auf der Matte in Rückenlage die Arme zur Seite legen und beide Beine nacheinander senkrecht aufrichten.
Ordered execution: 1. Auf der Matte in Rückenlage die Arme zur Seite legen und beide Beine nacheinander senkrecht aufrichten.
2. Beide langen Beine zusammen nur wenige Zentimeter nach rechts neigen, beide Schultern bleiben liegen.
3. Die Beine wieder senkrecht stellen und vor dem Absetzen einzeln beugen.
Finish and reset: Die Beine wieder senkrecht stellen und vor dem Absetzen einzeln beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf ablegen; Nur nach sicherem Kniependel und ohne Zug im Rücken
Quality criteria: Den Kopf ablegen. Nur nach sicherem Kniependel und ohne Zug im Rücken.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf ablegen. Die Knie beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Kniependel und ohne Zug im Rücken.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Kniependel und ohne Zug im Rücken.
Fallback: Die Knie beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small supine arc with straight legs
Summary: Brake a small trunk rotation
Purpose: Brake a small trunk rotation
Setup: Lie on a mat with arms out and raise the legs one at a time until vertical.
Starting position: Lie on a mat with arms out and raise the legs one at a time until vertical.
Ordered execution: 1. Lie on a mat with arms out and raise the legs one at a time until vertical.
2. Tilt both long legs together just a few centimetres to the right while keeping both shoulders grounded.
3. Return legs to vertical and bend one knee at a time before putting the feet down.
Finish and reset: Return legs to vertical and bend one knee at a time before putting the feet down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head down; Require a controlled bent-knee sway and no back discomfort
Quality criteria: Rest the head down. Require a controlled bent-knee sway and no back discomfort.
Common mistakes and corrections: Control is lost. → Rest the head down. Bend both knees.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a controlled bent-knee sway and no back discomfort.
Prerequisites: Understand the stop signal. Require a controlled bent-knee sway and no back discomfort.
Fallback: Bend both knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Oblique view from above feet. Both straight legs together vertical, slightly tilted to one side, then vertical. Shoulders and arms rest on mat at all times.'),
  ('named/park/lean-v1.png','792615508e4daea273a4aab7e31db07a29d9f24e75a70c0cb048f1511b3a157e',2172,724,'sissy squat','1489','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ef22fbc-a301-4e83-b169-589c1e8eaa08

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit Rücklage am niedrigen Barren
Summary: Die Kniebeugung mit festem Halt dosieren
Purpose: Die Kniebeugung mit festem Halt dosieren
Setup: Zwischen geprüften niedrigen Barrenholmen aufrecht stehen, beide Holme greifen und Füße hüftbreit aufsetzen.
Starting position: Zwischen geprüften niedrigen Barrenholmen aufrecht stehen, beide Holme greifen und Füße hüftbreit aufsetzen.
Ordered execution: 1. Zwischen geprüften niedrigen Barrenholmen aufrecht stehen, beide Holme greifen und Füße hüftbreit aufsetzen.
2. Beide Knie leicht nach vorn beugen, die Fersen wenig anheben und den Körper von den Knien bis zu den Schultern als Einheit leicht zurückneigen.
3. Mit beiden Händen am Barren langsam aufrichten und die Fersen absetzen.
Finish and reset: Mit beiden Händen am Barren langsam aufrichten und die Fersen absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen zu den Fußspitzen; Nur bei sicherem Halt und schmerzfreier Kniebeugung, keine tiefe Rücklage
Quality criteria: Die Knie zeigen zu den Fußspitzen. Nur bei sicherem Halt und schmerzfreier Kniebeugung, keine tiefe Rücklage.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen zu den Fußspitzen. Aufrecht mit flachen Füßen beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Halt und schmerzfreier Kniebeugung, keine tiefe Rücklage.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Halt und schmerzfreier Kniebeugung, keine tiefe Rücklage.
Fallback: Aufrecht mit flachen Füßen beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow backward-lean squat at low parallel bars
Summary: Control knee bend with secure hand support
Purpose: Control knee bend with secure hand support
Setup: Stand between checked low parallel bars with both rails held and feet hip-width apart.
Starting position: Stand between checked low parallel bars with both rails held and feet hip-width apart.
Ordered execution: 1. Stand between checked low parallel bars with both rails held and feet hip-width apart.
2. Bend both knees slightly forward, let heels rise a little and lean back slightly as one line from knees to shoulders.
3. Keep both hands on the rails while slowly returning upright and lowering the heels.
Finish and reset: Keep both hands on the rails while slowly returning upright and lowering the heels.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees aligned with toes; Require secure support and pain-free knees and avoid a deep lean
Quality criteria: Keep knees aligned with toes. Require secure support and pain-free knees and avoid a deep lean.
Common mistakes and corrections: Control is lost. → Keep knees aligned with toes. Stay upright with feet flat.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require secure support and pain-free knees and avoid a deep lean.
Prerequisites: Understand the stop signal. Require secure support and pain-free knees and avoid a deep lean.
Fallback: Stay upright with feet flat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. One low parallel rail each side, both hands stay on the rails. Middle frame tiny backward lean from knees and heels just clear of floor.'),
  ('named/park/barside-v1.png','7789dfc83cc0aca4be247552a1a8d3381b2f582578aa7038480a1755f4e60e77',1920,819,'side hip (on parallel bars)','0709','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e7a62a3-a0c2-46e2-a2eb-9170efe935f0

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitlicher Kniehub am niedrigen Barren
Summary: Den Barrenstütz bei kleinem seitlichem Kniehub halten
Purpose: Den Barrenstütz bei kleinem seitlichem Kniehub halten
Setup: Zwischen zwei festen niedrigen Barrenholmen stehen und beide Holme greifen, die Füße erreichen den Boden jederzeit.
Starting position: Zwischen zwei festen niedrigen Barrenholmen stehen und beide Holme greifen, die Füße erreichen den Boden jederzeit.
Ordered execution: 1. Zwischen zwei festen niedrigen Barrenholmen stehen und beide Holme greifen, die Füße erreichen den Boden jederzeit.
2. Mit langen Armen in den Stütz drücken und beide gebeugten Knie zusammen etwas nach rechts anheben.
3. Die Knie zur Mitte führen und beide Füße ruhig aufsetzen, erst dann loslassen.
Finish and reset: Die Knie zur Mitte führen und beide Füße ruhig aufsetzen, erst dann loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern aktiv tief halten; Nur nach sicherem Barrenstütz und Abstieg unter direkter Aufsicht
Quality criteria: Die Schultern aktiv tief halten. Nur nach sicherem Barrenstütz und Abstieg unter direkter Aufsicht.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern aktiv tief halten. Beide Fußspitzen am Boden lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Barrenstütz und Abstieg unter direkter Aufsicht.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Barrenstütz und Abstieg unter direkter Aufsicht.
Fallback: Beide Fußspitzen am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small side knee lift on low parallel bars
Summary: Maintain support during a small sideways knee lift
Purpose: Maintain support during a small sideways knee lift
Setup: Stand between fixed low parallel bars and grip both rails with the ground within easy reach of the feet.
Starting position: Stand between fixed low parallel bars and grip both rails with the ground within easy reach of the feet.
Ordered execution: 1. Stand between fixed low parallel bars and grip both rails with the ground within easy reach of the feet.
2. Press through long arms into support and lift both bent knees together slightly to the right.
3. Bring knees to centre and set both feet down quietly before releasing the rails.
Finish and reset: Bring knees to centre and set both feet down quietly before releasing the rails.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders actively down; Require controlled support and dismount under direct supervision
Quality criteria: Keep shoulders actively down. Require controlled support and dismount under direct supervision.
Common mistakes and corrections: Control is lost. → Keep shoulders actively down. Keep both toes down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require controlled support and dismount under direct supervision.
Prerequisites: Understand the stop signal. Require controlled support and dismount under direct supervision.
Fallback: Keep both toes down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Three-quarter front view. One low parallel rail on each side. Knees together, both feet barely clear of ground in frame 2 only. '),
  ('named/park/wheelhold-v1.png','ca5c14560eac6cabad75547529189b8fd0e157eca95862711d3745a7db054e2d',2148,732,'wheel run','3637','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2547f705-d046-4d1e-bb9a-6bcfdba2e8a3

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Bauchroller / Ab wheel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzes Ausrollen aus dem Stütz mit Wandanschlag
Summary: Die Rumpfspannung auf einem kurzen Rollweg halten
Purpose: Die Rumpfspannung auf einem kurzen Rollweg halten
Setup: Nach sicherer Knievariante den Bauchroller auf griffigem ebenem Boden dicht vor eine feste Wand stellen und im hohen Stütz beide Griffe fassen.
Starting position: Nach sicherer Knievariante den Bauchroller auf griffigem ebenem Boden dicht vor eine feste Wand stellen und im hohen Stütz beide Griffe fassen.
Ordered execution: 1. Nach sicherer Knievariante den Bauchroller auf griffigem ebenem Boden dicht vor eine feste Wand stellen und im hohen Stütz beide Griffe fassen.
2. Den Roller nur wenige Zentimeter bis zur Wand schieben, der Körper bleibt gerade.
3. Den Roller unter die Schultern zurückziehen, dann beide Knie absetzen und die Griffe lösen.
Finish and reset: Den Roller unter die Schultern zurückziehen, dann beide Knie absetzen und die Griffe lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften ruhig halten; Nur nach geprüftem Wandanschlag mit direkter Aufsicht und ohne Hohlkreuz
Quality criteria: Die Hüften ruhig halten. Nur nach geprüftem Wandanschlag mit direkter Aufsicht und ohne Hohlkreuz.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften ruhig halten. Im Kniestand mit kurzem Weg üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach geprüftem Wandanschlag mit direkter Aufsicht und ohne Hohlkreuz.
Prerequisites: Stoppsignal verstehen. Nur nach geprüftem Wandanschlag mit direkter Aufsicht und ohne Hohlkreuz.
Fallback: Im Kniestand mit kurzem Weg üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short ab wheel rollout from plank to a wall stop
Summary: Hold trunk tension over a short rolling distance
Purpose: Hold trunk tension over a short rolling distance
Setup: After mastering the kneeling version set the ab wheel close to a solid wall on level grippy ground and hold both handles in high plank.
Starting position: After mastering the kneeling version set the ab wheel close to a solid wall on level grippy ground and hold both handles in high plank.
Ordered execution: 1. After mastering the kneeling version set the ab wheel close to a solid wall on level grippy ground and hold both handles in high plank.
2. Roll forward just a few centimetres to touch the wall while maintaining a straight body.
3. Draw the wheel back beneath the shoulders, then set both knees down before releasing the handles.
Finish and reset: Draw the wheel back beneath the shoulders, then set both knees down before releasing the handles.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips steady; Require a tested wall stop and direct supervision with no back arch
Quality criteria: Keep hips steady. Require a tested wall stop and direct supervision with no back arch.
Common mistakes and corrections: Control is lost. → Keep hips steady. Use a short kneeling rollout.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a tested wall stop and direct supervision with no back arch.
Prerequisites: Understand the stop signal. Require a tested wall stop and direct supervision with no back arch.
Fallback: Use a short kneeling rollout
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide horizontal composition, three equally sized full-body views in one row. Side view. Single small ab wheel held with both hands. Very short roll toward a vertical wall at the right, wheel touches wall in frame 2. Show knees grounded for reset in 3.')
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
INSERT INTO schema_migrations(version,name) VALUES (115,'bodyweight_variants');
