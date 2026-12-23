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
  AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Bewegungsumfang oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');
-- Same towel row with an explicit hanging-arm setup and the same paused box push-up.
-- Keep historical rows and source URLs. Do not merge a locally used or edited copy.
CREATE TEMP TABLE matching_imports AS
SELECT e.id,e.canonical_name,sha256(string_agg(t.locale||t.name||t.instructions,'' ORDER BY t.locale)) AS fingerprint
FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id
WHERE e.seed_key IS NULL AND NOT e.archived GROUP BY 1,2;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser
FROM (VALUES
  ('incline push-up (on box)','1c1ef473ce053e203e7a4ab76dbbbbf4b1cb1ad504ad3c8d8e2909e389b67e9a','incline push-up (on box) - active variation','8f20213b7a6b1750a992153699b0b734d8c8546639a61d4cabe99d5eb38a1601'),
  ('one arm towel row','bba47e892bf0f35eaefbdbafff7864213756acc77808ce20e6e224c3b5f764e3','bodyweight standing one arm row (with towel)','9e538069ba7030a615079be42f5ab574b1492a46563312e7f81d1a6720f8f776')
) v(keeper,keeper_hash,copy_name,copy_hash)
JOIN matching_imports l ON l.canonical_name=v.keeper AND l.fingerprint=v.keeper_hash
JOIN matching_imports r ON r.canonical_name=v.copy_name AND r.fingerprint=v.copy_hash
JOIN raw_imports i ON i.id=r.id JOIN raw_imports kept ON kept.id=l.id
WHERE (SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=l.id)=(SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=r.id)
 AND (SELECT string_agg(body_region_id||emphasis,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=l.id)=(SELECT string_agg(body_region_id||emphasis,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=r.id)
 AND EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=l.id AND s.source_type='dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=r.id AND s.source_type<>'dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t WHERE t.status<>'open'
    AND ((t.left_exercise_id=l.id AND t.right_exercise_id=r.id) OR (t.left_exercise_id=r.id AND t.right_exercise_id=l.id)))
  AND NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id=r.id AND (v.reviewed_by IS NOT NULL OR v.review_status='approved'))
  AND NOT EXISTS (SELECT 1 FROM exercise_progression_relations p WHERE r.id IN (p.exercise_id,p.related_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM training_station_cards p WHERE r.id IN (p.exercise_id,p.item_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM ai_exercise_drafts p WHERE r.id=p.approved_exercise_id)
  AND NOT EXISTS (SELECT 1 FROM user_exercise_favorites v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM training_items v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM club_youth_safety_profile_restrictions v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_seed_quality_reviews v WHERE v.exercise_id=r.id);

INSERT OR IGNORE INTO exercise_aliases
SELECT c.winner,t.locale,t.name FROM consolidation c JOIN exercise_translations t ON t.exercise_id=c.loser
UNION SELECT c.winner,a.locale,a.alias FROM consolidation c JOIN exercise_aliases a ON a.exercise_id=c.loser;
UPDATE exercise_source_references SET exercise_id=c.winner FROM consolidation c WHERE exercise_id=c.loser;
UPDATE exercises SET archived=true FROM consolidation c WHERE id=c.loser;
UPDATE exercise_duplicate_tasks SET status='merged',resolution_decision='keep_one',resolved_at=current_timestamp
FROM consolidation c WHERE status='open' AND ((left_exercise_id=c.winner AND right_exercise_id=c.loser)
 OR (left_exercise_id=c.loser AND right_exercise_id=c.winner));
INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons,status,resolution_decision,resolved_at)
SELECT winner,loser,1,'same','Gleiche Bewegung, normalisierte Quellschritte und Ausstattung','merged','keep_one',current_timestamp
FROM consolidation c WHERE NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t
 WHERE (t.left_exercise_id=c.winner AND t.right_exercise_id=c.loser) OR (t.left_exercise_id=c.loser AND t.right_exercise_id=c.winner));
-- Only retire a redundant comparison if the retained entry already has the same open comparison.
UPDATE exercise_duplicate_tasks t SET status='ignored',resolution_decision='duplicate_comparison',resolved_at=current_timestamp
FROM consolidation c WHERE t.status='open' AND c.loser IN (t.left_exercise_id,t.right_exercise_id)
 AND EXISTS (SELECT 1 FROM exercise_duplicate_tasks other WHERE other.status='open'
   AND c.winner IN (other.left_exercise_id,other.right_exercise_id)
   AND IF(t.left_exercise_id=c.loser,t.right_exercise_id,t.left_exercise_id) IN (other.left_exercise_id,other.right_exercise_id));
DELETE FROM raw_imports WHERE id IN (SELECT loser FROM consolidation);
DROP TABLE consolidation;

-- Preserve the hold on the remaining imports. Correct only the reviewed fields.
CREATE TEMP TABLE term_review AS
SELECT i.id,v.* FROM (VALUES
  ('archer push up','809d7bbe8567985e2e4b8a535e4f87b82e391fdd015f78378efa0ac172b89b06','','','','','',true),
  ('arms overhead full sit-up (male)','5133228d54595098e8684df8ba73dfb7302c0faedb847f241d5806d0530b15d1','','','','brace','',false),
  ('balance board','a813402fb0f235cf98bc97013120a43d20fc83d6a3396735037d3f38f51f3698','','','ankles-feet,calves,quadriceps,core','','',false),
  ('bench hip extension','0e72f46cd5b025bba3ac3d07045e52a2c0f3ffb9db957d9ee1dd000662c2e3a0','Hüftheben mit Bankstütz','Bench-supported hip lift','','','',false),
  ('bodyweight standing calf raise','261865fb0ee3c3f8515b8257c20baf2ffb701c115ff579563c08b7cafee209ad','','','','','wall',false),
  ('bodyweight standing close-grip one arm row','2e38bea3cbff44922bdeab726881882f9d1e33d1d10cfe5f8e2b178afa1391ec','Vorgebeugtes Kurzhantelrudern im neutralen Griff','Bent-over dumbbell row with neutral grip','','','external-dumbbell',false),
  ('bodyweight standing one arm row','6649aac8e35363ae1d8670ad91ab34a7a8c0b3eeb7a84259a38322cc76e1c453','Einarmiges Kurzhantelrudern in Vorneigung','Bent-over single-arm dumbbell row','','','external-dumbbell',false),
  ('donkey calf raise','29ae9a9f2f81f97e695f462dc92cb461b6fce9b7ce80db0e8c14bc6eb8a88512','Wadenheben mit Stütze auf einer Erhöhung','Supported calf raise on a platform','','balance','',false),
  ('elbow-to-knee','17a6d6af21944b2b790ccd0902a359879ddca9382a79c01230b672ba4ef7548c','Ellenbogen und Gegenknie zusammenführen','Opposite elbow and knee crunch','obliques,abs,hip-flexors','brace,rotate','',false),
  ('fierce style forward lunge (male)','2d8bc6d87e5eba18a2be4d3247d3ac286edd1f75e362140f8b9322f5f1a5bc91','Ausfallschritt mit Rückkehr zum Stand','Forward lunge returning to standing','','','',false),
  ('flexion leg sit up (bent knee)','deaf180513b3d075c5795f8bd1449c76f952126a936180e663336fd9a2ffe530','','','','brace','',false),
  ('flexion leg sit up (straight arm)','574525d281cfef63ffc207cedebb492a9da7f76d5ebcd0427d6644f1421d1a51','','','','brace','',true),
  ('frog crunch','faf477cbcedfba0d815849cf2be394ce01547b4e5f6d654f1560567132dc5899','Aufrollen mit aufgestellten Füßen','Curl-up with feet flat','','brace','',false),
  ('incline close-grip push-up','635fab33640272e0eee3ff9ff1bd1efe9f0076fd6ad076cf2f56ce891c99c6dc','Erhöhter Liegestütz mit körpernahen Ellenbogen','Incline push-up with tucked elbows','','','',false),
  ('incline push-up (on box)','1c1ef473ce053e203e7a4ab76dbbbbf4b1cb1ad504ad3c8d8e2909e389b67e9a','Schräger Liegestütz mit Händen auf der Box','Incline push-up with hands on a box','','','box',false),
  ('intermediate style kneeling plank tap shoulder (male)','7abb0dabe4d2b704886d4a2d0e4c974b9d0033d60513a90d516e540705267062','Schultertippen im hohen Stütz nach Kniestart','High plank shoulder tap from kneeling setup','','','',false),
  ('iron cross stretch','d1e7871e2bd91a487adfd61fa0745362f493da13b4897b51076093923516b3c2','Gestreckte Beine in Rückenlage zur Seite führen','Supine straight-leg rotation','obliques,hips,lower-back,glutes','rotate,stretch','',true),
  ('jackknife sit-up','cb46b9537179b03b471e0a67bae98cc5d5b69007b7829f07e251cfe613915ba3','','','','brace','',true),
  ('janda sit-up','767fa4d4ddf13ac12b0184eb177e9970a49bac7eeec3787c43b0b16794f0278e','','','','brace','',false),
  ('modified hindu push-up (male)','f933e5eb3058934d66a8b9d954fa3deb190291244e5f023efd2816c41fc930d6','','','','','',true),
  ('modified push up to lower arms','b42a126b253621d2f3006fa6840dd3faad02383776624e86f57def078210f096','','','','','',true),
  ('negative crunch','9e57e3b100d01b09a9673ef190bea83167990a263411ad09fec3029cf9d9e91f','','','','brace','',false),
  ('oblique crunch v. 2','4a07551811f18fb4ee5b72b544ac132b36a5a44d2b7316c1d6fc55d2a5f85c5e','Aufrollen mit Drehung im Wechsel','Alternating curl-up with rotation','obliques,abs,core','brace,rotate','',false),
  ('oblique crunches floor','cdfe77556c91dc34d342bbfe5a3726914dbfdade83965b312be736c5016c1d12','','','','brace,rotate','',false),
  ('one arm towel row','bba47e892bf0f35eaefbdbafff7864213756acc77808ce20e6e224c3b5f764e3','Einarmiger Handtuchzug aus der Vorneigung','Single-arm towel pull from a hip hinge','','','',false),
  ('one leg donkey calf raise','3397b846a5efc29f668edf9a943c5daa2b834a5f20bde9f5ede49592f3daf23f','','','','balance','',false),
  ('outside leg kick push-up','b7a56503ca4635ae1acd75db603cb2b6d4332868544e64f29b2f7c445ef80e26','','','','','',true),
  ('pike-to-cobra push-up','10eac783317ab77ae5a4b8f97fb6cdc32973e16293b8caf1e85d4b84deb81de5','','','','','',true),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','','','','brace','',false),
  ('push and pull bodyweight','f9ee547a43959d57e09828b2061e47dbc157ca417d73053c08f728c037c4ae17','Zwei Liegestütze nacheinander','Two consecutive push-ups','','','',false),
  ('push-up (wall) v. 2','004b4a5fba750c5e63e0919e5a5d28368abb25f63dd960605d1974c15a57bb6e','Liegestütz an der Wand im breiten Griff','Wide-hand wall push-up','','','wall',false),
  ('push-up inside leg kick','32f7cfb4de10bab4c59b8f13d0b9a5447d0e74926c102cd69a780bdc40d978d5','','','','','',true),
  ('quarter sit-up','de2b8544b4f3c5fa8034c531b2a8c06f410e4ac2a602a23b271c36f3b81736ba','Kurzes Aufrollen mit Händen am Hinterkopf','Partial curl with hands behind the head','','brace','',false),
  ('raise single arm push-up','62dd912b62a2e24c376be92e3048ae2c9d23938b862b9840887ab6fc446c8e29','','','','','',true),
  ('rear deltoid stretch','65534282f1fffe9817e05f55351185e85008e6feeee6e1c11d1799b524778f07','Hintere Schulter quer vor der Brust dehnen','Cross-chest rear shoulder stretch','','','',false),
  ('side hip (on parallel bars)','2e3eb9ee1bb752b39cdf12c88a57922a65888cb12d1f975e10e59ceedd89d903','','','','','',true),
  ('side plank hip adduction','c5b08b3cc41be920bb6e4d5eed8e90ea8c46a181509106f61f0c7d4c1e95823b','','','','','',true),
  ('single leg bridge with outstretched leg','f89d856c53f27a47765990c954076d13bbc2c2bbc6ac0389467fb9c00f22b676','Beckenbrücke mit einem langen Bein','Single-leg bridge with free leg extended','','','',false),
  ('sissy squat','3fcb34d958f8bd2fe13efb4d3f098b44f7e0846f35eada415b3f0716e6256ea2','','','','','',true),
  ('sit-up v. 2','c85d2821f5e150be205c61c19955eba096d6e678bdcff3131c9a64fca518d9b3','Oberkörper bis zur Hälfte aufrollen','Half-range sit-up','','brace','',false),
  ('spider crawl push up','5192c123bdf11425a3e410ea57422bc49fd6c9c412a650fbb9f1811173bbb436','','','','','',true),
  ('standing calf raise (on a staircase)','520edfd0391a8a923acd10bcc4e3f1ce185fef2c0d1eccf6d0eac28230753749','','','calves,ankles-feet','balance','',false),
  ('triceps stretch','7bca25de12a6f5443d4b34ff6788c2f015e05f38ba90ea4c9811a1e8dce64dc5','Trizeps im Stand über Kopf dehnen','Standing overhead triceps stretch','','','',false),
  ('wheel run','d3097a435a885457a15b6facafc7fb8e2928b8d2ea8d94c3f4c92a58be17b15a','','','','','external-wheel-roller',true)
) v(original,fingerprint,de_name,en_name,regions,patterns,gear,advanced)
JOIN raw_imports i ON i.canonical_name=v.original
JOIN matching_imports m ON i.id=m.id AND m.fingerprint=v.fingerprint
JOIN exercise_environment_reviews env ON i.id=env.exercise_id AND env.review_status='catalog' AND env.reviewed_by IS NULL
WHERE EXISTS (SELECT 1 FROM exercises e WHERE e.id=i.id AND e.outdoor_suitable IS NULL);

UPDATE exercises SET risk_level='high',difficulty='advanced',supervision='direct',
  progression_required=true,coordination_complexity='complex'
WHERE id IN (SELECT id FROM term_review WHERE advanced)
 AND risk_level='low' AND difficulty='beginner' AND supervision='normal';
UPDATE exercise_details SET difficulty='advanced',supervision='direct'
WHERE exercise_id IN (SELECT e.id FROM exercises e JOIN term_review i ON e.id=i.id
 WHERE i.advanced AND e.difficulty='advanced' AND e.supervision='direct' AND e.risk_level='high')
 AND difficulty='beginner' AND supervision='normal';

INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT t.id,q.id,1 FROM term_review t JOIN equipment q ON NOT q.archived AND q.seed_key=t.gear
WHERE t.gear<>'' AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment eq ON eq.id=m.equipment_id
  WHERE m.exercise_id=t.id AND eq.seed_key<>'external-body-weight');


CREATE TEMP TABLE revised_titles AS
SELECT t.exercise_id,t.locale,t.name,IF(t.locale='de',c.de_name,c.en_name) AS new_name
FROM term_review c JOIN exercise_translations t ON t.exercise_id=c.id
WHERE c.de_name<>'' AND t.locale IN ('de','en')
 AND NOT EXISTS (SELECT 1 FROM exercise_translations alt JOIN exercises e ON alt.exercise_id=e.id
 WHERE alt.locale=t.locale AND alt.exercise_id<>t.exercise_id AND NOT e.archived
 AND lower(alt.name)=lower(IF(t.locale='de',c.de_name,c.en_name)));
INSERT OR IGNORE INTO exercise_aliases SELECT exercise_id,locale,name FROM revised_titles WHERE name<>new_name;
UPDATE exercise_translations t SET name=b.new_name FROM revised_titles b WHERE t.exercise_id=b.exercise_id AND t.locale=b.locale;

DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM term_review WHERE regions<>'');
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
 FROM term_review,unnest(string_split(regions,',')) v(region) WHERE regions<>'';
DELETE FROM exercise_movement_patterns WHERE exercise_id IN (SELECT id FROM term_review WHERE patterns<>'');
INSERT INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM term_review WHERE patterns<>'';

DROP TABLE revised_titles;
DROP TABLE term_review;
DROP TABLE matching_imports;

-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk='medium','direct','increased') AS supervision,
  IF(p.risk='medium','intermediate','beginner') AS difficulty,
  IF(p.laterality='locomotion' OR p.risk='medium','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('stepback','3672','back and forth step','7acce3af157e92d0497823969890e345f2c8418dfe0ecfab1fd69193c8f6c5ed',6,'warmup','skill','balance-agility','balance,coordination','walk,balance','quadriceps,glutes,calves','alternating','sagittal',4,'','low','low'),
  ('kneesway','3639','bent knee lying twist (male)','e55e188d90026b471a8942601744dc674f142eccc299068c583ea4414a922e78',6,'cooldown','mobility','cooldown','mobility,recovery','mobility,rotate','obliques,hips,lower-back','alternating','transverse',1,'mat','low','low'),
  ('straightcalf','1407','calf push stretch with hands against wall','3abdd33ccf8c586eb3d7225604f9e343cf876c46661757587610b06f9b4fb60c',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','calves,ankles-feet','unilateral','sagittal',1,'wall','low','low'),
  ('toerock','0257','circles knee stretch','d1f4f0dcb7519ba1e5b4fac0ec5c704db685ea8540df1e8454a21a70807ca75a',6,'warmup','skill','balance-agility','balance,coordination','balance,mobility','calves,ankles-feet,quadriceps','bilateral','sagittal',1,'wall','low','low'),
  ('sidereach','1358','side lying floor stretch','d7cf4edf672b9dd3d7b004b49a693887dca44bae5a7bb9c2c212b2e1f36f8f60',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','lats,obliques,shoulders','unilateral','frontal',1,'mat','low','low'),
  ('skistep','3671','ski step','0eddfc1c7dff6b8cfd5311b7c87dd2c6c0c398759933e922285c3f714aa48c5b',6,'warmup','skill','balance-agility','balance,coordination','walk,balance','quadriceps,glutes,calves','alternating','frontal',4,'','low','low'),
  ('heelcurl','1512','all fours squad stretch','eaf3117b1e60fa690a030e807b281eb383708f2da72f2d07ac904b929f139253',8,'warmup','skill','balance-agility','coordination,balance','balance,brace','glutes,hamstrings,core','alternating','sagittal',1,'mat','low','low'),
  ('squatrow','3167','bodyweight squatting row (with towel)','fe8db557790e48a430f0900b60f406f801d453cba04e705c259666c312a2746a',6,'warmup','skill','balance-agility','coordination,mobility','squat,pull','quadriceps,glutes,upper-back,shoulders','bilateral','sagittal',4,'','low','low'),
  ('hingerow','3165','bodyweight standing row (with towel)','9cf979ab66c6987ec6b0bd41df636dce5eea923c8c62e804c6c4cdab0b474153',8,'warmup','skill','mobility','coordination,mobility','hinge,pull','upper-back,shoulders,glutes,hamstrings','bilateral','sagittal',4,'','low','low'),
  ('lowpress','1772','elbow lift - reverse push-up','b28df8e2a7110ef0bf90979291c3532176ec790938797e294e3c28d823035f94',10,'warmup','mobility','mobility','mobility,coordination','mobility,push','upper-back,triceps,shoulders,lower-back','bilateral','sagittal',1,'mat','low','low'),
  ('kneefold','0469','groin crunch','dd74c46ede1f5ac3e81d38b5eb34b73d77fb31cd2456da45f8c979a6150a6b74',10,'main','strength','core','strength_endurance,coordination','brace','hip-flexors,abs,core','bilateral','sagittal',1,'mat','low','low'),
  ('turnstep','1688','lunge with twist','f7358f5d3304f81386a52973eba6a03bb90e3f6f2ad0bd58e273e7dc514983dd',12,'main','skill','balance-agility','coordination,balance','lunge,rotate','quadriceps,glutes,obliques,core','alternating','multiplanar',4,'','low','medium'),
  ('wallhold','qBl14UC','push-up (wall) with static','3fc8ec4a7f821c5d5d51cab63e2d91aa638e84c61f74e3ca06cdbd86627d4492',8,'main','strength','strength','strength_endurance,coordination','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'wall','low','low'),
  ('pushplus','3145','push-up plus','a745a1476870e41e96a8c071ad400273e44097f77d1e6e7d1d55b6123523b27e',14,'main','strength','strength','strength_endurance,coordination','push,brace','chest,shoulders,triceps,core','bilateral','sagittal',1,'','low','medium'),
  ('longcrunch','0267','crunch (hands overhead)','084131207f279e0c9a1a12308571e7fdce0725db2622778a4787cc1f5fd6223b',12,'main','strength','core','strength_endurance,coordination','brace','abs,core,shoulders','bilateral','sagittal',1,'mat','low','medium'),
  ('boxpause','0494','incline reverse grip push-up','0a176b631dc72b54f0ee0696762a4601e2d139cb381243e3d734e6374bea7f69',10,'main','strength','strength','strength_endurance,coordination','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'box','low','low'),
  ('pushtap','0699','shoulder tap push-up','c35b63cedc1d22730f384cbbb2fd9c55356cdbbeca2eb671d550a74ccd43ddda',14,'main','strength','strength','strength_endurance,balance','push,brace','chest,triceps,shoulders,obliques','alternating','multiplanar',1,'','low','medium'),
  ('wallsingle','1476','one leg squat','669fd82d955e9fd406ded262f820c168d4a179297d67c6fd29fe0bb97ab60628',10,'main','skill','balance-agility','balance,strength','squat,balance','quadriceps,glutes,ankles-feet,core','unilateral','sagittal',1,'wall','low','medium'),
  ('feetbox','3523','glute bridge two legs on bench (male)','c07ff246b21054d763919a1290721070c79d8d51083e20c2dda7a0bcdd906da2',12,'main','strength','strength','strength_endurance,coordination','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'mat','low','medium'),
  ('crosscurl','0262','cross body crunch','bc25ccaf3e3c50dcbfbd6f5b2783a22183b9c58032af5faf96450390d23d113f',12,'main','strength','core','strength_endurance,coordination','brace,rotate','obliques,abs,core','alternating','multiplanar',1,'mat','low','medium')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND env.review_status='catalog' AND env.reviewed_by IS NULL AND e.id IN (SELECT id FROM exercises WHERE outdoor_suitable IS NULL)
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url=IF(p.code='wallhold','https://oss.exercisedb.dev/docs#','https://github.com/hasaneyldrm/exercises-dataset#')||p.source_id)
  AND (p.code<>'feetbox' OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key='box' AND NOT eq.archived))
  AND (p.material='' OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=p.material AND NOT eq.archived))
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(locale='de','Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.') AS rest
FROM import_proposals p JOIN (VALUES
  ('stepback','de','Vorwärtsschritt mit Rückkehr','Schritt und Rückweg kontrollieren','Aufrecht stehen, Hände an die Hüften, eine Schrittlänge vor sich frei lassen.','Den rechten Fuß kurz nach vorne setzen und das Gewicht mit weichen Knien verlagern.','Den rechten Fuß zum linken zurückstellen und danach links beginnen.','Füße auf zwei Spuren halten','Kleine Schritte ohne tiefes Absenken','Vorne nur mit der Spitze tippen','Vor der Rückkehr kurz anhalten'),
  ('stepback','en','Forward step and return','Control the step out and back','Stand tall with hands on hips and a full stride clear ahead.','Take a short step forward with the right foot and shift weight with soft knees.','Bring the right foot back beside the left, then lead with the left.','Keep feet on two tracks','Take small steps without dipping low','Just tap the toes ahead','Pause briefly before returning'),
  ('kneesway','de','Kleines Kniependel mit Bodenkontakt','Den Rumpf sanft drehen','Auf einer Matte in Rückenlage beide Füße hüftbreit aufstellen, Arme seitlich ablegen.','Beide Knie ein kleines Stück nach rechts neigen, beide Schultern bleiben liegen.','Knie zur Mitte führen und dann nach links neigen.','Füße am Boden lassen','Knie nicht zum Boden drücken','Nur das Gewicht verlagern','Die Rückkehr verlangsamen'),
  ('kneesway','en','Small supine knee sway with feet down','Turn the trunk gently','Lie on a mat with knees bent, feet hip-width on the ground and arms open to the sides.','Tip both knees slightly to the right while keeping both shoulders grounded.','Bring knees to centre, then tilt them left.','Keep feet in contact with the mat','Never force knees to the ground','Just shift the weight','Slow the return'),
  ('straightcalf','de','Wadendehnung an der Wand mit langem Bein','Die Wade des hinteren Beins sanft dehnen','Beide Hände an eine feste Wand legen und den rechten Fuß zurücksetzen.','Das vordere Knie leicht beugen, das hintere Bein lang und die hintere Ferse unten lassen.','Das Gewicht zurücknehmen, den Fuß heranstellen und die Seite wechseln.','Zehen nach vorne richten','Hinteres Knie nicht durchdrücken','Schritt verkürzen','Eine ruhige Ausatmung lang halten'),
  ('straightcalf','en','Long-leg wall calf stretch','Gently stretch the back calf','Place both palms on a solid wall and step the right foot back.','Bend the front knee slightly, keeping the back leg long and rear heel down.','Shift back, bring the feet together and change sides.','Point toes forward','Avoid locking the back knee','Shorten the step','Hold for one easy exhale'),
  ('toerock','de','Auf die Fußballen mit weichen Knien','Das Gleichgewicht mit leicht gebeugten Knien üben','Hüftbreit vor einer festen Wand stehen, Fingerspitzen anlegen und Knie etwas beugen.','Beide Fersen knapp anheben und dabei die Knie leicht gebeugt lassen.','Fersen ruhig absetzen und die Beine lang werden lassen.','Beide Seiten gleich belasten','Knie in Fußrichtung führen','Nur das Gewicht nach vorne verlagern','Oben kurz ruhig stehen'),
  ('toerock','en','Soft-knee forefoot balance','Practise balance with knees slightly bent','Stand hip-width with fingertips on a firm wall and knees slightly bent.','Lift both heels just off the ground while keeping the knees softly bent.','Set the heels down gently and straighten the legs.','Load both sides evenly','Keep knees in line with toes','Just shift weight forward','Balance briefly at the top'),
  ('sidereach','de','In Seitenlage über den Kopf greifen','Die obere Körperseite lang machen','Auf der linken Seite auf einer Matte liegen, Knie leicht beugen, Kopf auf den linken Arm legen.','Den rechten Arm langsam über den Kopf führen und die rechte Seite lang machen.','Den Arm an die rechte Hüfte zurückführen und danach die Seite wechseln.','Becken ruhig halten','Nur so weit greifen wie angenehm','Die rechte Hand zur Decke führen','Beim Greifen langsam ausatmen'),
  ('sidereach','en','Side-lying overhead reach','Lengthen the upper side of the trunk','Lie on the left side on a mat with knees slightly bent and head resting on the left arm.','Sweep the right arm overhead slowly and lengthen the right side.','Return the arm to the right hip and then change sides.','Keep hips still','Reach only as far as comfortable','Point the right hand towards the sky','Exhale slowly during the reach'),
  ('skistep','de','Skischritt ohne Sprung','Das Gewicht seitlich verlagern','Locker stehen, Knie etwas beugen und auf beiden Seiten Platz lassen.','Nach rechts steigen, das Gewicht rechts übernehmen und links hinter dem rechten Fuß leicht auftippen.','Nach links steigen und rechts hinter dem linken Fuß auftippen.','Blick nach vorne richten','Immer einen Fuß am Boden lassen','Neben dem Standfuß tippen','Beim Tippen kurz anhalten'),
  ('skistep','en','No-jump ski step','Shift weight from side to side','Stand with soft knees and a free step on each side.','Step right, shift onto the right foot and tap the left toes just behind the right foot.','Step left and tap the right toes just behind the left foot.','Look ahead','Keep at least one foot grounded','Tap beside the standing foot','Pause briefly on the tap'),
  ('heelcurl','de','Ferse im Vierfüßlerstand anheben','Im Vierfüßlerstand das Becken stabil halten','Auf der Matte im Vierfüßlerstand die Hände unter den Schultern und Knie unter den Hüften aufsetzen.','Das rechte Knie gebeugt etwas nach hinten heben, die Fußsohle zeigt nach oben.','Das Knie unter der Hüfte absetzen, dann links wiederholen.','Das Becken waagerecht halten','Kein Hohlkreuz machen','Ein Knie nur entlasten','Beim Anheben kurz anhalten'),
  ('heelcurl','en','Small bent-knee quadruped lift','Keep the pelvis steady on all fours','On a mat set hands under shoulders and knees under hips on all fours.','Lift the bent right knee slightly back, with the sole pointing upwards.','Set the knee down beneath the hip and repeat on the left.','Keep hips level','Avoid arching the lower back','Just unweight one knee','Pause briefly on the lift'),
  ('squatrow','de','Kleine Kniebeuge mit Ruderbewegung ohne Gerät','Armzug und Kniebeuge verbinden','Schulterbreit stehen und beide leeren Hände nach vorne strecken.','Eine kleine Kniebeuge machen und die Ellenbogen seitlich an die Rippen ziehen.','Aufstehen und beide Arme wieder nach vorne führen.','Fersen am Boden lassen','Knie in Fußrichtung führen','Nur die Arme bewegen','Unten kurz anhalten'),
  ('squatrow','en','Shallow squat with an unloaded rowing motion','Link a squat and arm pull','Stand shoulder-width with empty hands extended in front.','Sit back in a shallow squat and draw both elbows back alongside the ribs.','Stand and reach both arms forward again.','Keep heels down','Track knees over toes','Just move the arms','Pause briefly at the bottom'),
  ('hingerow','de','Ruderbewegung in Vorneigung ohne Gerät','Die Schulterblätter in stabiler Vorneigung bewegen','Mit weichen Knien aus der Hüfte leicht vorbeugen, beide Arme frei hängen lassen.','Beide Ellenbogen dicht am Körper nach hinten führen, bis die Hände neben den Rippen sind.','Die Hände wieder nach unten führen, die Vorneigung beibehalten.','Nacken lang halten','Rücken ruhig und lang lassen','Im Stand die Ellenbogen zurückführen','Die Hände langsamer absenken'),
  ('hingerow','en','Unloaded hip-hinge row drill','Move the shoulder blades in a steady hip hinge','With soft knees hinge slightly forward at the hips and let both empty arms hang down.','Draw both elbows back close to the trunk until hands are beside the ribs.','Lower both hands while keeping the same forward lean.','Keep neck long','Maintain a steady long back','Draw elbows back standing upright','Lower hands more slowly'),
  ('lowpress','de','Kleines Aufrichten in Bauchlage mit Handstütz','Den Brustkorb mit wenig Handdruck aufrichten','Auf der Matte in Bauchlage die Hände neben die Schultern legen, Ellenbogen zeigen nach hinten.','Mit leichtem Handdruck den Brustkorb wenig anheben, die Ellenbogen bleiben deutlich gebeugt.','Den Oberkörper langsam wieder ablegen.','Blick schräg zum Boden richten','Becken am Boden lassen','Nur die Brust etwas entlasten','Langsam über zwei Atemzüge absenken'),
  ('lowpress','en','Low prone press with bent elbows','Lift the chest with light hand support','Lie face down on a mat, palms beside the shoulders and elbows pointing back.','Press lightly into the palms and raise the chest a little with elbows still well bent.','Slowly lower the trunk back down.','Look down and slightly ahead','Keep pelvis grounded','Just take weight off the chest','Lower over two slow breaths'),
  ('kneefold','de','Beide Knie heranführen mit abgelegtem Kopf','Die Beine bei ruhigem Rumpf bewegen','Auf der Matte in Rückenlage beide Füße aufstellen, Arme neben dem Körper ablegen.','Beide Knie gebeugt zur Brust führen, Kopf und Becken bleiben liegen.','Beide Füße langsam wieder aufsetzen.','Ruhig ausatmen','Bei abhebendem Rücken einzeln bewegen','Nur ein Knie heranführen','Die Füße leise aufsetzen'),
  ('kneefold','en','Double knee fold with head down','Move the legs while keeping the trunk steady','Lie on a mat with knees bent, both feet planted and arms at the sides.','Draw both bent knees towards the chest with head and pelvis resting on the mat.','Lower both feet slowly back to the mat.','Exhale gently','Move one leg at a time if the back lifts','Bring one knee in','Touch down quietly'),
  ('turnstep','de','Ausfallschritt mit Drehung und Rückkehr','Schritt und Rumpfdrehung nacheinander kontrollieren','Aufrecht stehen, Hände vor der Brust zusammenlegen, einen Schritt Platz lassen.','Rechts einen kleinen Ausfallschritt machen, stabil stehen und den Brustkorb leicht nach rechts drehen.','Zur Mitte zurückdrehen und in den Stand zurücktreten, dann links beginnen.','Becken nach vorne richten','Vorderes Knie in Fußrichtung halten','Ohne Drehung zurücktreten','Vor dem Drehen kurz stabilisieren'),
  ('turnstep','en','Forward lunge with turn and return','Control the step and turn in sequence','Stand tall with hands together at the chest and one clear stride ahead.','Step into a short right lunge, steady yourself and turn the chest slightly to the right.','Turn back to centre and step back to standing, then lead left.','Keep hips facing forward','Track front knee over toes','Step back without turning','Pause for balance before turning'),
  ('wallhold','de','Wandliegestütz mit kurzer Pause unten','Die Körperspannung beim Anhalten halten','Beide Hände schulterbreit an eine feste Wand legen und auf griffigem Boden einen kleinen Schritt zurücktreten.','Die Ellenbogen beugen und den geraden Körper zur Wand neigen, dort kurz anhalten.','Die Arme langsam wieder strecken, die Füße bleiben stehen.','Den Körper als Einheit bewegen','Gesicht von der Wand fernhalten','Näher an die Wand treten','In der Pause ruhig ausatmen'),
  ('wallhold','en','Wall push-up with a brief bottom pause','Maintain body tension during a pause','Place hands shoulder-width on a firm wall and take a small step back on non-slip ground.','Bend the elbows, lean the straight body towards the wall and pause briefly there.','Press slowly back to straight arms with feet stationary.','Move the body as a unit','Keep face clear of the wall','Step closer to the wall','Breathe out during the pause'),
  ('pushplus','de','Liegestütz mit aktivem Nachschieben','Nach dem Liegestütz die Schulterblätter auseinanderführen','Auf griffigem Boden in den hohen Stütz gehen, die Hände unter den Schultern.','Die Arme beugen und den geraden Körper kontrolliert absenken.','Die Arme strecken und den Boden sanft wegdrücken, sodass sich die Schulterblätter voneinander entfernen.','Den Nacken lang halten','Den Rumpf nicht durchhängen lassen','Im Stand an der Wand üben','Oben kurz stabil bleiben'),
  ('pushplus','en','Push-up with an extra shoulder blade press','Spread the shoulder blades at the top of a push-up','Set a high plank on firm non-slip ground with hands under shoulders.','Bend the arms and lower the straight body under control.','Straighten the arms and gently push the ground away to spread the shoulder blades.','Keep neck long','Avoid sagging at the hips','Practise standing against a wall','Pause at the top'),
  ('longcrunch','de','Kleiner Crunch mit langen Armen','Den oberen Rumpf mit langen Armen leicht aufrollen','In Rückenlage auf der Matte beide Füße aufstellen und die Arme bequem neben den Ohren nach hinten führen.','Beim Ausatmen die Schulterblätter leicht anheben, die Arme bleiben neben den Ohren.','Schultern und Kopf ruhig ablegen.','Eine kleine Lücke unter dem Kinn lassen','Keinen Schwung holen','Arme neben den Körper legen','Langsamer abrollen'),
  ('longcrunch','en','Short curl with arms overhead','Curl the upper trunk slightly with long arms','Lie on a mat with knees bent, feet flat and arms reaching comfortably back beside the ears.','Exhale and raise shoulder blades a little, keeping arms beside the ears.','Lower shoulders and head gently.','Leave a small gap below the chin','Avoid swinging the arms','Rest arms beside the body','Lower more slowly'),
  ('boxpause','de','Liegestütz an der Box mit Pause unten','Die Spannung in der unteren Position halten','Hände schulterbreit auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.','Beide Arme beugen, die Brust zur Box senken und mit Abstand zur Kante kurz anhalten.','Den Körper als Einheit wieder hochdrücken.','Hände ganz aufsetzen','Gesicht von der Kante fernhalten','Eine höhere feste Box wählen','In der Pause ruhig ausatmen'),
  ('boxpause','en','Incline box push-up with a bottom pause','Maintain tension in the low position','Place hands shoulder-width on a fixed non-slip box and step back into an incline plank.','Bend both arms, lower the chest towards the box and pause briefly clear of the edge.','Press the body back up as a unit.','Plant both palms fully','Keep face away from the edge','Use a higher fixed box','Exhale during the pause'),
  ('pushtap','de','Liegestütz mit anschließendem Schultertippen','Nach dem Hochdrücken kurz auf einer Hand stabilisieren','Auf griffigem Boden in den hohen Stütz gehen, Füße etwas breiter als die Hüften.','Die Arme beugen und den geraden Körper zwischen den Händen absenken.','Wieder hochdrücken, mit der rechten Hand die linke Schulter antippen und die Hand zurücksetzen, dann wechseln.','Becken ruhig halten','Erst nach dem Hochdrücken eine Hand lösen','Auf beiden Knien üben','Vor dem Tippen kurz stabilisieren'),
  ('pushtap','en','Push-up followed by a shoulder tap','Balance briefly on one hand after pressing up','Set a high plank on firm non-slip ground with feet slightly wider than hips.','Bend the arms and lower the straight body between the hands.','Press up, tap the left shoulder with the right hand and replace the hand, then alternate.','Keep hips still','Only lift a hand after pressing back up','Practise on both knees','Pause before the tap'),
  ('wallsingle','de','Kleine Einbeinkniebeuge mit Wandhilfe','Im Einbeinstand das Knie kontrollieren','Links an einer festen Wand abstützen, auf dem linken Fuß stehen und den rechten Fuß knapp nach vorne anheben.','Die linke Hüfte leicht nach hinten führen und das linke Knie wenig beugen.','Wieder aufrichten, rechten Fuß absetzen und die Seite wechseln.','Linke Ferse unten lassen','Standknie in Fußrichtung führen','Die freie Ferse vorne aufsetzen','Die Bewegung langsamer ausführen'),
  ('wallsingle','en','Shallow single-leg squat with wall support','Control the knee while balancing on one leg','Support the left hand on a solid wall, stand on the left foot and lift the right foot just forward.','Move the left hip slightly back and bend the left knee a little.','Stand tall, put the right foot down and switch sides.','Keep standing heel down','Track the supporting knee over toes','Rest the free heel ahead','Move more slowly'),
  ('feetbox','de','Beckenbrücke mit Füßen auf niedriger Box','Die Hüfte bei erhöhten Füßen strecken','Auf einer Matte in Rückenlage beide Füße flach auf eine niedrige feste rutschfreie Box stellen, Knie beugen.','Beide Füße in die Box drücken und das Becken etwas anheben, die Schultern bleiben liegen.','Das Becken langsam wieder auf die Matte senken.','Die Box vorab auf festen Stand prüfen','Kopf ruhig liegen lassen','Beide Füße auf der Matte aufstellen','Oben kurz anhalten'),
  ('feetbox','en','Bridge with feet on a low box','Extend the hips with feet elevated','Lie on a mat with knees bent and both feet flat on a low fixed non-slip box.','Press feet into the box and lift hips a little, shoulders stay down.','Lower hips slowly back to the mat.','Check box stability first','Keep head resting still','Place both feet on the mat','Pause briefly at the top'),
  ('crosscurl','de','Diagonales Aufrollen mit festen Füßen','Die Schulter diagonal zum Gegenknie führen','Auf einer Matte in Rückenlage die Füße aufstellen und die Arme vor der Brust kreuzen.','Die rechte Schulter leicht in Richtung linkes Knie anheben, die Füße bleiben stehen.','Beide Schultern ablegen und dann links beginnen.','Die Bewegung klein halten','Becken am Boden lassen','Gerade aufrollen','Langsam zur Mitte zurückkehren'),
  ('crosscurl','en','Diagonal curl with planted feet','Move one shoulder towards the opposite knee','Lie on a mat with feet flat, knees bent and arms crossed over the chest.','Raise the right shoulder slightly towards the left knee with both feet planted.','Rest both shoulders down and then start on the left.','Keep the motion small','Keep pelvis grounded','Curl straight ahead','Return slowly to centre')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk='medium','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=true,supports_seconds=true,supports_minutes=true,supports_rounds=true,
  supports_metres=false,default_duration_seconds=60,
  suitable_for_kids=p.age<=9,suitable_for_youth=true,suitable_for_adults=true,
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
  child_youth_variant=IF(c.locale='de','Erst ab der Altersgrenze unter Aufsicht. ','Only from the age threshold under supervision. ')||c.easy,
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
  CASE WHEN code IN ('stepback','skistep') THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code='feetbox' AND q.seed_key='box');
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code='feetbox' AND q.seed_key='box');
UPDATE exercise_environment_reviews SET review_status='pending',reason='Outdoor-Aufbau und Kapazität vor Ort prüfen.'
  WHERE review_status='catalog' AND exercise_id IN (SELECT id FROM import_proposals);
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
  'image/png',m.w,m.h,m.digest,'exercise_sequence','OCRCraft',IF(e.code='wallhold','exercisedb.dev#','hasaneyldrm/exercises-dataset#')||m.source_id,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,3
FROM (VALUES
  ('named/trail/stepback-v1.png','709bf89a94e44107b990b91b96fda15f0ff2fd0690dce9e8f3c4cdc65fdc1759',2172,724,'back and forth step','3672','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 56525186-e8e5-4074-ac4d-b2da6924ff69

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Vorwärtsschritt mit Rückkehr
Summary: Schritt und Rückweg kontrollieren
Purpose: Schritt und Rückweg kontrollieren
Setup: Aufrecht stehen, Hände an die Hüften, eine Schrittlänge vor sich frei lassen.
Starting position: Aufrecht stehen, Hände an die Hüften, eine Schrittlänge vor sich frei lassen.
Ordered execution: 1. Aufrecht stehen, Hände an die Hüften, eine Schrittlänge vor sich frei lassen.
2. Den rechten Fuß kurz nach vorne setzen und das Gewicht mit weichen Knien verlagern.
3. Den rechten Fuß zum linken zurückstellen und danach links beginnen.
Finish and reset: Den rechten Fuß zum linken zurückstellen und danach links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße auf zwei Spuren halten; Kleine Schritte ohne tiefes Absenken
Quality criteria: Füße auf zwei Spuren halten. Kleine Schritte ohne tiefes Absenken.
Common mistakes and corrections: Kontrolle geht verloren. → Füße auf zwei Spuren halten. Vorne nur mit der Spitze tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kleine Schritte ohne tiefes Absenken.
Prerequisites: Stoppsignal verstehen. Kleine Schritte ohne tiefes Absenken.
Fallback: Vorne nur mit der Spitze tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward step and return
Summary: Control the step out and back
Purpose: Control the step out and back
Setup: Stand tall with hands on hips and a full stride clear ahead.
Starting position: Stand tall with hands on hips and a full stride clear ahead.
Ordered execution: 1. Stand tall with hands on hips and a full stride clear ahead.
2. Take a short step forward with the right foot and shift weight with soft knees.
3. Bring the right foot back beside the left, then lead with the left.
Finish and reset: Bring the right foot back beside the left, then lead with the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet on two tracks; Take small steps without dipping low
Quality criteria: Keep feet on two tracks. Take small steps without dipping low.
Common mistakes and corrections: Control is lost. → Keep feet on two tracks. Just tap the toes ahead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Take small steps without dipping low.
Prerequisites: Understand the stop signal. Take small steps without dipping low.
Fallback: Just tap the toes ahead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Each of the three panels contains precisely ONE body. Strict right side profile looking right. In panel 2 the near right foot steps a little forward, both feet on the ground. Panel 3 is the reset with feet side by side exactly as in panel 1. No fourth pose.'),
  ('named/trail/kneesway-v1.png','e7c4c97e3e5646dd3e896a14b5c6a3a84b2afc18bb991866f1b92b82cde882ce',2172,724,'bent knee lying twist (male)','3639','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4947a91a-640b-4bc4-9cce-24b55dee629c

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Hüfte / Hips, secondary: Unterer Rücken / Lower Back

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: Kleines Kniependel mit Bodenkontakt
Summary: Den Rumpf sanft drehen
Purpose: Den Rumpf sanft drehen
Setup: Auf einer Matte in Rückenlage beide Füße hüftbreit aufstellen, Arme seitlich ablegen.
Starting position: Auf einer Matte in Rückenlage beide Füße hüftbreit aufstellen, Arme seitlich ablegen.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Füße hüftbreit aufstellen, Arme seitlich ablegen.
2. Beide Knie ein kleines Stück nach rechts neigen, beide Schultern bleiben liegen.
3. Knie zur Mitte führen und dann nach links neigen.
Finish and reset: Knie zur Mitte führen und dann nach links neigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße am Boden lassen; Knie nicht zum Boden drücken
Quality criteria: Füße am Boden lassen. Knie nicht zum Boden drücken.
Common mistakes and corrections: Kontrolle geht verloren. → Füße am Boden lassen. Nur das Gewicht verlagern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie nicht zum Boden drücken.
Prerequisites: Stoppsignal verstehen. Knie nicht zum Boden drücken.
Fallback: Nur das Gewicht verlagern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small supine knee sway with feet down
Summary: Turn the trunk gently
Purpose: Turn the trunk gently
Setup: Lie on a mat with knees bent, feet hip-width on the ground and arms open to the sides.
Starting position: Lie on a mat with knees bent, feet hip-width on the ground and arms open to the sides.
Ordered execution: 1. Lie on a mat with knees bent, feet hip-width on the ground and arms open to the sides.
2. Tip both knees slightly to the right while keeping both shoulders grounded.
3. Bring knees to centre, then tilt them left.
Finish and reset: Bring knees to centre, then tilt them left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet in contact with the mat; Never force knees to the ground
Quality criteria: Keep feet in contact with the mat. Never force knees to the ground.
Common mistakes and corrections: Control is lost. → Keep feet in contact with the mat. Just shift the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never force knees to the ground.
Prerequisites: Understand the stop signal. Never force knees to the ground.
Fallback: Just shift the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Centre the camera precisely in front of the feet, looking up the mat towards the head from a slight height. Show both knees pointing upright at centre, then together slightly to image LEFT, then together slightly to image RIGHT. Both feet stay in the exact same two spots. Shoulders and head resting flat in all three panels.'),
  ('named/trail/straightcalf-v1.png','77e9a48f89b1fc7e1b1b4f96f965529527c083309e5522cbafc048e4f2def60d',2172,724,'calf push stretch with hands against wall','1407','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 20a2e558-db75-4e0b-aaa7-84cbc83bfaf4

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Wadendehnung an der Wand mit langem Bein
Summary: Die Wade des hinteren Beins sanft dehnen
Purpose: Die Wade des hinteren Beins sanft dehnen
Setup: Beide Hände an eine feste Wand legen und den rechten Fuß zurücksetzen.
Starting position: Beide Hände an eine feste Wand legen und den rechten Fuß zurücksetzen.
Ordered execution: 1. Beide Hände an eine feste Wand legen und den rechten Fuß zurücksetzen.
2. Das vordere Knie leicht beugen, das hintere Bein lang und die hintere Ferse unten lassen.
3. Das Gewicht zurücknehmen, den Fuß heranstellen und die Seite wechseln.
Finish and reset: Das Gewicht zurücknehmen, den Fuß heranstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Zehen nach vorne richten; Hinteres Knie nicht durchdrücken
Quality criteria: Zehen nach vorne richten. Hinteres Knie nicht durchdrücken.
Common mistakes and corrections: Kontrolle geht verloren. → Zehen nach vorne richten. Schritt verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Hinteres Knie nicht durchdrücken.
Prerequisites: Stoppsignal verstehen. Hinteres Knie nicht durchdrücken.
Fallback: Schritt verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-leg wall calf stretch
Summary: Gently stretch the back calf
Purpose: Gently stretch the back calf
Setup: Place both palms on a solid wall and step the right foot back.
Starting position: Place both palms on a solid wall and step the right foot back.
Ordered execution: 1. Place both palms on a solid wall and step the right foot back.
2. Bend the front knee slightly, keeping the back leg long and rear heel down.
3. Shift back, bring the feet together and change sides.
Finish and reset: Shift back, bring the feet together and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point toes forward; Avoid locking the back knee
Quality criteria: Point toes forward. Avoid locking the back knee.
Common mistakes and corrections: Control is lost. → Point toes forward. Shorten the step.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid locking the back knee.
Prerequisites: Understand the stop signal. Avoid locking the back knee.
Fallback: Shorten the step
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/toerock-v1.png','6ad1fa1e900555cfed0584385bc0bc5f4920387b42b1fcb79d7d3f0fa1e04645',2172,724,'circles knee stretch','0257','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89fdc670-2b12-48cc-89fd-cf36351faa8e

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Mobilisieren / Mobility

German exercise reference
Name: Auf die Fußballen mit weichen Knien
Summary: Das Gleichgewicht mit leicht gebeugten Knien üben
Purpose: Das Gleichgewicht mit leicht gebeugten Knien üben
Setup: Hüftbreit vor einer festen Wand stehen, Fingerspitzen anlegen und Knie etwas beugen.
Starting position: Hüftbreit vor einer festen Wand stehen, Fingerspitzen anlegen und Knie etwas beugen.
Ordered execution: 1. Hüftbreit vor einer festen Wand stehen, Fingerspitzen anlegen und Knie etwas beugen.
2. Beide Fersen knapp anheben und dabei die Knie leicht gebeugt lassen.
3. Fersen ruhig absetzen und die Beine lang werden lassen.
Finish and reset: Fersen ruhig absetzen und die Beine lang werden lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Seiten gleich belasten; Knie in Fußrichtung führen
Quality criteria: Beide Seiten gleich belasten. Knie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Seiten gleich belasten. Nur das Gewicht nach vorne verlagern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Knie in Fußrichtung führen.
Fallback: Nur das Gewicht nach vorne verlagern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft-knee forefoot balance
Summary: Practise balance with knees slightly bent
Purpose: Practise balance with knees slightly bent
Setup: Stand hip-width with fingertips on a firm wall and knees slightly bent.
Starting position: Stand hip-width with fingertips on a firm wall and knees slightly bent.
Ordered execution: 1. Stand hip-width with fingertips on a firm wall and knees slightly bent.
2. Lift both heels just off the ground while keeping the knees softly bent.
3. Set the heels down gently and straighten the legs.
Finish and reset: Set the heels down gently and straighten the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Load both sides evenly; Keep knees in line with toes
Quality criteria: Load both sides evenly. Keep knees in line with toes.
Common mistakes and corrections: Control is lost. → Load both sides evenly. Just shift weight forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep knees in line with toes.
Prerequisites: Understand the stop signal. Keep knees in line with toes.
Fallback: Just shift weight forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/sidereach-v1.png','b83989516aaba1e46c7306e29f4b323970a45000ea2783d9a083f1503a5c6280',2172,724,'side lying floor stretch','1358','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21e0177f-71cf-4c62-89ba-86edaead7d26

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Dehnen / Stretch

German exercise reference
Name: In Seitenlage über den Kopf greifen
Summary: Die obere Körperseite lang machen
Purpose: Die obere Körperseite lang machen
Setup: Auf der linken Seite auf einer Matte liegen, Knie leicht beugen, Kopf auf den linken Arm legen.
Starting position: Auf der linken Seite auf einer Matte liegen, Knie leicht beugen, Kopf auf den linken Arm legen.
Ordered execution: 1. Auf der linken Seite auf einer Matte liegen, Knie leicht beugen, Kopf auf den linken Arm legen.
2. Den rechten Arm langsam über den Kopf führen und die rechte Seite lang machen.
3. Den Arm an die rechte Hüfte zurückführen und danach die Seite wechseln.
Finish and reset: Den Arm an die rechte Hüfte zurückführen und danach die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Nur so weit greifen wie angenehm
Quality criteria: Becken ruhig halten. Nur so weit greifen wie angenehm.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Die rechte Hand zur Decke führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so weit greifen wie angenehm.
Prerequisites: Stoppsignal verstehen. Nur so weit greifen wie angenehm.
Fallback: Die rechte Hand zur Decke führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying overhead reach
Summary: Lengthen the upper side of the trunk
Purpose: Lengthen the upper side of the trunk
Setup: Lie on the left side on a mat with knees slightly bent and head resting on the left arm.
Starting position: Lie on the left side on a mat with knees slightly bent and head resting on the left arm.
Ordered execution: 1. Lie on the left side on a mat with knees slightly bent and head resting on the left arm.
2. Sweep the right arm overhead slowly and lengthen the right side.
3. Return the arm to the right hip and then change sides.
Finish and reset: Return the arm to the right hip and then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips still; Reach only as far as comfortable
Quality criteria: Keep hips still. Reach only as far as comfortable.
Common mistakes and corrections: Control is lost. → Keep hips still. Point the right hand towards the sky.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Reach only as far as comfortable.
Prerequisites: Understand the stop signal. Reach only as far as comfortable.
Fallback: Point the right hand towards the sky
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/skistep-v1.png','c066a1a2c82511fb8372773b62d8543059a59557f6c53c5e150b9c347c6d408e',2172,724,'ski step','3671','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cc82d804-72d7-4070-81a3-b04619deb1e5

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Skischritt ohne Sprung
Summary: Das Gewicht seitlich verlagern
Purpose: Das Gewicht seitlich verlagern
Setup: Locker stehen, Knie etwas beugen und auf beiden Seiten Platz lassen.
Starting position: Locker stehen, Knie etwas beugen und auf beiden Seiten Platz lassen.
Ordered execution: 1. Locker stehen, Knie etwas beugen und auf beiden Seiten Platz lassen.
2. Nach rechts steigen, das Gewicht rechts übernehmen und links hinter dem rechten Fuß leicht auftippen.
3. Nach links steigen und rechts hinter dem linken Fuß auftippen.
Finish and reset: Nach links steigen und rechts hinter dem linken Fuß auftippen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Blick nach vorne richten; Immer einen Fuß am Boden lassen
Quality criteria: Blick nach vorne richten. Immer einen Fuß am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Blick nach vorne richten. Neben dem Standfuß tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Immer einen Fuß am Boden lassen.
Prerequisites: Stoppsignal verstehen. Immer einen Fuß am Boden lassen.
Fallback: Neben dem Standfuß tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: No-jump ski step
Summary: Shift weight from side to side
Purpose: Shift weight from side to side
Setup: Stand with soft knees and a free step on each side.
Starting position: Stand with soft knees and a free step on each side.
Ordered execution: 1. Stand with soft knees and a free step on each side.
2. Step right, shift onto the right foot and tap the left toes just behind the right foot.
3. Step left and tap the right toes just behind the left foot.
Finish and reset: Step left and tap the right toes just behind the left foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look ahead; Keep at least one foot grounded
Quality criteria: Look ahead. Keep at least one foot grounded.
Common mistakes and corrections: Control is lost. → Look ahead. Tap beside the standing foot.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep at least one foot grounded.
Prerequisites: Understand the stop signal. Keep at least one foot grounded.
Fallback: Tap beside the standing foot
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/heelcurl-v1.png','39cd6f7b39b844a94383c238f04acfa329eb1f46450577a3922340c942234a65',2172,724,'all fours squad stretch','1512','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e7b04315-d053-468c-bff8-cf3a566ad62e

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Ferse im Vierfüßlerstand anheben
Summary: Im Vierfüßlerstand das Becken stabil halten
Purpose: Im Vierfüßlerstand das Becken stabil halten
Setup: Auf der Matte im Vierfüßlerstand die Hände unter den Schultern und Knie unter den Hüften aufsetzen.
Starting position: Auf der Matte im Vierfüßlerstand die Hände unter den Schultern und Knie unter den Hüften aufsetzen.
Ordered execution: 1. Auf der Matte im Vierfüßlerstand die Hände unter den Schultern und Knie unter den Hüften aufsetzen.
2. Das rechte Knie gebeugt etwas nach hinten heben, die Fußsohle zeigt nach oben.
3. Das Knie unter der Hüfte absetzen, dann links wiederholen.
Finish and reset: Das Knie unter der Hüfte absetzen, dann links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken waagerecht halten; Kein Hohlkreuz machen
Quality criteria: Das Becken waagerecht halten. Kein Hohlkreuz machen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken waagerecht halten. Ein Knie nur entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kein Hohlkreuz machen.
Prerequisites: Stoppsignal verstehen. Kein Hohlkreuz machen.
Fallback: Ein Knie nur entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small bent-knee quadruped lift
Summary: Keep the pelvis steady on all fours
Purpose: Keep the pelvis steady on all fours
Setup: On a mat set hands under shoulders and knees under hips on all fours.
Starting position: On a mat set hands under shoulders and knees under hips on all fours.
Ordered execution: 1. On a mat set hands under shoulders and knees under hips on all fours.
2. Lift the bent right knee slightly back, with the sole pointing upwards.
3. Set the knee down beneath the hip and repeat on the left.
Finish and reset: Set the knee down beneath the hip and repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Avoid arching the lower back
Quality criteria: Keep hips level. Avoid arching the lower back.
Common mistakes and corrections: Control is lost. → Keep hips level. Just unweight one knee.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid arching the lower back.
Prerequisites: Understand the stop signal. Avoid arching the lower back.
Fallback: Just unweight one knee
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/squatrow-v1.png','b2471ddf597b3a32c293a595adec70fba8218f14de7ce4e8b9f31ea4879aecd3',2172,724,'bodyweight squatting row (with towel)','3167','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 763dc805-caed-42cb-bf4f-1eb97506b2ea

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit Ruderbewegung ohne Gerät
Summary: Armzug und Kniebeuge verbinden
Purpose: Armzug und Kniebeuge verbinden
Setup: Schulterbreit stehen und beide leeren Hände nach vorne strecken.
Starting position: Schulterbreit stehen und beide leeren Hände nach vorne strecken.
Ordered execution: 1. Schulterbreit stehen und beide leeren Hände nach vorne strecken.
2. Eine kleine Kniebeuge machen und die Ellenbogen seitlich an die Rippen ziehen.
3. Aufstehen und beide Arme wieder nach vorne führen.
Finish and reset: Aufstehen und beide Arme wieder nach vorne führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Fersen am Boden lassen; Knie in Fußrichtung führen
Quality criteria: Fersen am Boden lassen. Knie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Fersen am Boden lassen. Nur die Arme bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Knie in Fußrichtung führen.
Fallback: Nur die Arme bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with an unloaded rowing motion
Summary: Link a squat and arm pull
Purpose: Link a squat and arm pull
Setup: Stand shoulder-width with empty hands extended in front.
Starting position: Stand shoulder-width with empty hands extended in front.
Ordered execution: 1. Stand shoulder-width with empty hands extended in front.
2. Sit back in a shallow squat and draw both elbows back alongside the ribs.
3. Stand and reach both arms forward again.
Finish and reset: Stand and reach both arms forward again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels down; Track knees over toes
Quality criteria: Keep heels down. Track knees over toes.
Common mistakes and corrections: Control is lost. → Keep heels down. Just move the arms.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track knees over toes.
Prerequisites: Understand the stop signal. Track knees over toes.
Fallback: Just move the arms
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/hingerow-v1.png','3d1a5416d012ec47165f9c049ff34a172b90fab26d25c4b394cda801da2d6bac',2172,724,'bodyweight standing row (with towel)','3165','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 41607c5b-73c8-4bc5-b234-568262d3292a

Category and type: mobility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Ruderbewegung in Vorneigung ohne Gerät
Summary: Die Schulterblätter in stabiler Vorneigung bewegen
Purpose: Die Schulterblätter in stabiler Vorneigung bewegen
Setup: Mit weichen Knien aus der Hüfte leicht vorbeugen, beide Arme frei hängen lassen.
Starting position: Mit weichen Knien aus der Hüfte leicht vorbeugen, beide Arme frei hängen lassen.
Ordered execution: 1. Mit weichen Knien aus der Hüfte leicht vorbeugen, beide Arme frei hängen lassen.
2. Beide Ellenbogen dicht am Körper nach hinten führen, bis die Hände neben den Rippen sind.
3. Die Hände wieder nach unten führen, die Vorneigung beibehalten.
Finish and reset: Die Hände wieder nach unten führen, die Vorneigung beibehalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nacken lang halten; Rücken ruhig und lang lassen
Quality criteria: Nacken lang halten. Rücken ruhig und lang lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Nacken lang halten. Im Stand die Ellenbogen zurückführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Rücken ruhig und lang lassen.
Prerequisites: Stoppsignal verstehen. Rücken ruhig und lang lassen.
Fallback: Im Stand die Ellenbogen zurückführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded hip-hinge row drill
Summary: Move the shoulder blades in a steady hip hinge
Purpose: Move the shoulder blades in a steady hip hinge
Setup: With soft knees hinge slightly forward at the hips and let both empty arms hang down.
Starting position: With soft knees hinge slightly forward at the hips and let both empty arms hang down.
Ordered execution: 1. With soft knees hinge slightly forward at the hips and let both empty arms hang down.
2. Draw both elbows back close to the trunk until hands are beside the ribs.
3. Lower both hands while keeping the same forward lean.
Finish and reset: Lower both hands while keeping the same forward lean.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep neck long; Maintain a steady long back
Quality criteria: Keep neck long. Maintain a steady long back.
Common mistakes and corrections: Control is lost. → Keep neck long. Draw elbows back standing upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Maintain a steady long back.
Prerequisites: Understand the stop signal. Maintain a steady long back.
Fallback: Draw elbows back standing upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/lowpress-v1.png','1f245f1de8e5d979d20ae227142c33a0aa3f03ee1a87b17c730f0b0047c3793f',2172,724,'elbow lift - reverse push-up','1772','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ed4ad0ab-337d-4fd1-99d4-9cef856b383f

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Unterer Rücken / Lower Back, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Mobilisieren / Mobility, Drücken / Push

German exercise reference
Name: Kleines Aufrichten in Bauchlage mit Handstütz
Summary: Den Brustkorb mit wenig Handdruck aufrichten
Purpose: Den Brustkorb mit wenig Handdruck aufrichten
Setup: Auf der Matte in Bauchlage die Hände neben die Schultern legen, Ellenbogen zeigen nach hinten.
Starting position: Auf der Matte in Bauchlage die Hände neben die Schultern legen, Ellenbogen zeigen nach hinten.
Ordered execution: 1. Auf der Matte in Bauchlage die Hände neben die Schultern legen, Ellenbogen zeigen nach hinten.
2. Mit leichtem Handdruck den Brustkorb wenig anheben, die Ellenbogen bleiben deutlich gebeugt.
3. Den Oberkörper langsam wieder ablegen.
Finish and reset: Den Oberkörper langsam wieder ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Blick schräg zum Boden richten; Becken am Boden lassen
Quality criteria: Blick schräg zum Boden richten. Becken am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Blick schräg zum Boden richten. Nur die Brust etwas entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken am Boden lassen.
Prerequisites: Stoppsignal verstehen. Becken am Boden lassen.
Fallback: Nur die Brust etwas entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low prone press with bent elbows
Summary: Lift the chest with light hand support
Purpose: Lift the chest with light hand support
Setup: Lie face down on a mat, palms beside the shoulders and elbows pointing back.
Starting position: Lie face down on a mat, palms beside the shoulders and elbows pointing back.
Ordered execution: 1. Lie face down on a mat, palms beside the shoulders and elbows pointing back.
2. Press lightly into the palms and raise the chest a little with elbows still well bent.
3. Slowly lower the trunk back down.
Finish and reset: Slowly lower the trunk back down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look down and slightly ahead; Keep pelvis grounded
Quality criteria: Look down and slightly ahead. Keep pelvis grounded.
Common mistakes and corrections: Control is lost. → Look down and slightly ahead. Just take weight off the chest.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep pelvis grounded.
Prerequisites: Understand the stop signal. Keep pelvis grounded.
Fallback: Just take weight off the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/kneefold-v1.png','c610b81ac593ec887b2f71a76e456fd9e4ca2a54e4a258f33471f66dd887802e',2172,724,'groin crunch','0469','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b33c09db-ab6d-40d4-9c29-41cd8e5bcd94

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beide Knie heranführen mit abgelegtem Kopf
Summary: Die Beine bei ruhigem Rumpf bewegen
Purpose: Die Beine bei ruhigem Rumpf bewegen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen, Arme neben dem Körper ablegen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen, Arme neben dem Körper ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen, Arme neben dem Körper ablegen.
2. Beide Knie gebeugt zur Brust führen, Kopf und Becken bleiben liegen.
3. Beide Füße langsam wieder aufsetzen.
Finish and reset: Beide Füße langsam wieder aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ruhig ausatmen; Bei abhebendem Rücken einzeln bewegen
Quality criteria: Ruhig ausatmen. Bei abhebendem Rücken einzeln bewegen.
Common mistakes and corrections: Kontrolle geht verloren. → Ruhig ausatmen. Nur ein Knie heranführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei abhebendem Rücken einzeln bewegen.
Prerequisites: Stoppsignal verstehen. Bei abhebendem Rücken einzeln bewegen.
Fallback: Nur ein Knie heranführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double knee fold with head down
Summary: Move the legs while keeping the trunk steady
Purpose: Move the legs while keeping the trunk steady
Setup: Lie on a mat with knees bent, both feet planted and arms at the sides.
Starting position: Lie on a mat with knees bent, both feet planted and arms at the sides.
Ordered execution: 1. Lie on a mat with knees bent, both feet planted and arms at the sides.
2. Draw both bent knees towards the chest with head and pelvis resting on the mat.
3. Lower both feet slowly back to the mat.
Finish and reset: Lower both feet slowly back to the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Exhale gently; Move one leg at a time if the back lifts
Quality criteria: Exhale gently. Move one leg at a time if the back lifts.
Common mistakes and corrections: Control is lost. → Exhale gently. Bring one knee in.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Move one leg at a time if the back lifts.
Prerequisites: Understand the stop signal. Move one leg at a time if the back lifts.
Fallback: Bring one knee in
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/turnstep-v1.png','6e2eaafab91b3d16856e216912bd04cb6752127ceaae985ebe6e833db389a9c9',2172,724,'lunge with twist','1688','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1059888f-d7f4-4164-bab7-0d5a6f978521

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Seitlicher Core / Obliques

Movement patterns: Ausfallschritt / Lunge, Rotieren / Rotate

German exercise reference
Name: Ausfallschritt mit Drehung und Rückkehr
Summary: Schritt und Rumpfdrehung nacheinander kontrollieren
Purpose: Schritt und Rumpfdrehung nacheinander kontrollieren
Setup: Aufrecht stehen, Hände vor der Brust zusammenlegen, einen Schritt Platz lassen.
Starting position: Aufrecht stehen, Hände vor der Brust zusammenlegen, einen Schritt Platz lassen.
Ordered execution: 1. Aufrecht stehen, Hände vor der Brust zusammenlegen, einen Schritt Platz lassen.
2. Rechts einen kleinen Ausfallschritt machen, stabil stehen und den Brustkorb leicht nach rechts drehen.
3. Zur Mitte zurückdrehen und in den Stand zurücktreten, dann links beginnen.
Finish and reset: Zur Mitte zurückdrehen und in den Stand zurücktreten, dann links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken nach vorne richten; Vorderes Knie in Fußrichtung halten
Quality criteria: Becken nach vorne richten. Vorderes Knie in Fußrichtung halten.
Common mistakes and corrections: Kontrolle geht verloren. → Becken nach vorne richten. Ohne Drehung zurücktreten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorderes Knie in Fußrichtung halten.
Prerequisites: Stoppsignal verstehen. Vorderes Knie in Fußrichtung halten.
Fallback: Ohne Drehung zurücktreten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward lunge with turn and return
Summary: Control the step and turn in sequence
Purpose: Control the step and turn in sequence
Setup: Stand tall with hands together at the chest and one clear stride ahead.
Starting position: Stand tall with hands together at the chest and one clear stride ahead.
Ordered execution: 1. Stand tall with hands together at the chest and one clear stride ahead.
2. Step into a short right lunge, steady yourself and turn the chest slightly to the right.
3. Turn back to centre and step back to standing, then lead left.
Finish and reset: Turn back to centre and step back to standing, then lead left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips facing forward; Track front knee over toes
Quality criteria: Keep hips facing forward. Track front knee over toes.
Common mistakes and corrections: Control is lost. → Keep hips facing forward. Step back without turning.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track front knee over toes.
Prerequisites: Understand the stop signal. Track front knee over toes.
Fallback: Step back without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: In the centre panel the athlete is viewed almost straight from FRONT. Athlete''s right foot (viewer LEFT) forward and firmly flat, left leg behind (viewer RIGHT). Only a very shallow dip. Torso and clasped hands turn towards the forward knee to viewer LEFT. Only one figure in each panel. Final panel is identical to start.'),
  ('named/trail/wallhold-v1.png','ffc4b5dad4ae5f4bfb69d9fcfacd8704720a752350395e4f72325e49c3c03434',2172,724,'push-up (wall) with static','qBl14UC','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 71056cd7-a6f7-465e-87d2-b22aebd14e6a

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wandliegestütz mit kurzer Pause unten
Summary: Die Körperspannung beim Anhalten halten
Purpose: Die Körperspannung beim Anhalten halten
Setup: Beide Hände schulterbreit an eine feste Wand legen und auf griffigem Boden einen kleinen Schritt zurücktreten.
Starting position: Beide Hände schulterbreit an eine feste Wand legen und auf griffigem Boden einen kleinen Schritt zurücktreten.
Ordered execution: 1. Beide Hände schulterbreit an eine feste Wand legen und auf griffigem Boden einen kleinen Schritt zurücktreten.
2. Die Ellenbogen beugen und den geraden Körper zur Wand neigen, dort kurz anhalten.
3. Die Arme langsam wieder strecken, die Füße bleiben stehen.
Finish and reset: Die Arme langsam wieder strecken, die Füße bleiben stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper als Einheit bewegen; Gesicht von der Wand fernhalten
Quality criteria: Den Körper als Einheit bewegen. Gesicht von der Wand fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper als Einheit bewegen. Näher an die Wand treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Gesicht von der Wand fernhalten.
Prerequisites: Stoppsignal verstehen. Gesicht von der Wand fernhalten.
Fallback: Näher an die Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall push-up with a brief bottom pause
Summary: Maintain body tension during a pause
Purpose: Maintain body tension during a pause
Setup: Place hands shoulder-width on a firm wall and take a small step back on non-slip ground.
Starting position: Place hands shoulder-width on a firm wall and take a small step back on non-slip ground.
Ordered execution: 1. Place hands shoulder-width on a firm wall and take a small step back on non-slip ground.
2. Bend the elbows, lean the straight body towards the wall and pause briefly there.
3. Press slowly back to straight arms with feet stationary.
Finish and reset: Press slowly back to straight arms with feet stationary.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move the body as a unit; Keep face clear of the wall
Quality criteria: Move the body as a unit. Keep face clear of the wall.
Common mistakes and corrections: Control is lost. → Move the body as a unit. Step closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep face clear of the wall.
Prerequisites: Understand the stop signal. Keep face clear of the wall.
Fallback: Step closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/pushplus-v1.png','879effb6f914ed0f88fbe8454cbb01e745b402a498c03939d6cea6919a82762b',2172,724,'push-up plus','3145','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 491dfbb7-6ad1-4acd-bb2d-6bf389a499cc

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit aktivem Nachschieben
Summary: Nach dem Liegestütz die Schulterblätter auseinanderführen
Purpose: Nach dem Liegestütz die Schulterblätter auseinanderführen
Setup: Auf griffigem Boden in den hohen Stütz gehen, die Hände unter den Schultern.
Starting position: Auf griffigem Boden in den hohen Stütz gehen, die Hände unter den Schultern.
Ordered execution: 1. Auf griffigem Boden in den hohen Stütz gehen, die Hände unter den Schultern.
2. Die Arme beugen und den geraden Körper kontrolliert absenken.
3. Die Arme strecken und den Boden sanft wegdrücken, sodass sich die Schulterblätter voneinander entfernen.
Finish and reset: Die Arme strecken und den Boden sanft wegdrücken, sodass sich die Schulterblätter voneinander entfernen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Den Rumpf nicht durchhängen lassen
Quality criteria: Den Nacken lang halten. Den Rumpf nicht durchhängen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Im Stand an der Wand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Rumpf nicht durchhängen lassen.
Prerequisites: Stoppsignal verstehen. Den Rumpf nicht durchhängen lassen.
Fallback: Im Stand an der Wand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with an extra shoulder blade press
Summary: Spread the shoulder blades at the top of a push-up
Purpose: Spread the shoulder blades at the top of a push-up
Setup: Set a high plank on firm non-slip ground with hands under shoulders.
Starting position: Set a high plank on firm non-slip ground with hands under shoulders.
Ordered execution: 1. Set a high plank on firm non-slip ground with hands under shoulders.
2. Bend the arms and lower the straight body under control.
3. Straighten the arms and gently push the ground away to spread the shoulder blades.
Finish and reset: Straighten the arms and gently push the ground away to spread the shoulder blades.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep neck long; Avoid sagging at the hips
Quality criteria: Keep neck long. Avoid sagging at the hips.
Common mistakes and corrections: Control is lost. → Keep neck long. Practise standing against a wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid sagging at the hips.
Prerequisites: Understand the stop signal. Avoid sagging at the hips.
Fallback: Practise standing against a wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/longcrunch-v1.png','303a1506adf1294fb4d40590695952fecaff3f4f29a7cd07323a88a3c888f724',2172,724,'crunch (hands overhead)','0267','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a186ce68-f909-488f-a2ca-b932d4caf183

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleiner Crunch mit langen Armen
Summary: Den oberen Rumpf mit langen Armen leicht aufrollen
Purpose: Den oberen Rumpf mit langen Armen leicht aufrollen
Setup: In Rückenlage auf der Matte beide Füße aufstellen und die Arme bequem neben den Ohren nach hinten führen.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen und die Arme bequem neben den Ohren nach hinten führen.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen und die Arme bequem neben den Ohren nach hinten führen.
2. Beim Ausatmen die Schulterblätter leicht anheben, die Arme bleiben neben den Ohren.
3. Schultern und Kopf ruhig ablegen.
Finish and reset: Schultern und Kopf ruhig ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Eine kleine Lücke unter dem Kinn lassen; Keinen Schwung holen
Quality criteria: Eine kleine Lücke unter dem Kinn lassen. Keinen Schwung holen.
Common mistakes and corrections: Kontrolle geht verloren. → Eine kleine Lücke unter dem Kinn lassen. Arme neben den Körper legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keinen Schwung holen.
Prerequisites: Stoppsignal verstehen. Keinen Schwung holen.
Fallback: Arme neben den Körper legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short curl with arms overhead
Summary: Curl the upper trunk slightly with long arms
Purpose: Curl the upper trunk slightly with long arms
Setup: Lie on a mat with knees bent, feet flat and arms reaching comfortably back beside the ears.
Starting position: Lie on a mat with knees bent, feet flat and arms reaching comfortably back beside the ears.
Ordered execution: 1. Lie on a mat with knees bent, feet flat and arms reaching comfortably back beside the ears.
2. Exhale and raise shoulder blades a little, keeping arms beside the ears.
3. Lower shoulders and head gently.
Finish and reset: Lower shoulders and head gently.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Leave a small gap below the chin; Avoid swinging the arms
Quality criteria: Leave a small gap below the chin. Avoid swinging the arms.
Common mistakes and corrections: Control is lost. → Leave a small gap below the chin. Rest arms beside the body.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid swinging the arms.
Prerequisites: Understand the stop signal. Avoid swinging the arms.
Fallback: Rest arms beside the body
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/boxpause-v1.png','6f8302746a4d57b84ebccfc81ebeefdf8f3936fcce912a36442d2d122e446ca9',2172,724,'incline reverse grip push-up','0494','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3d9c4109-9f23-4832-982f-b235a8d113c6

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz an der Box mit Pause unten
Summary: Die Spannung in der unteren Position halten
Purpose: Die Spannung in der unteren Position halten
Setup: Hände schulterbreit auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
Starting position: Hände schulterbreit auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
Ordered execution: 1. Hände schulterbreit auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
2. Beide Arme beugen, die Brust zur Box senken und mit Abstand zur Kante kurz anhalten.
3. Den Körper als Einheit wieder hochdrücken.
Finish and reset: Den Körper als Einheit wieder hochdrücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hände ganz aufsetzen; Gesicht von der Kante fernhalten
Quality criteria: Hände ganz aufsetzen. Gesicht von der Kante fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Hände ganz aufsetzen. Eine höhere feste Box wählen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Gesicht von der Kante fernhalten.
Prerequisites: Stoppsignal verstehen. Gesicht von der Kante fernhalten.
Fallback: Eine höhere feste Box wählen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline box push-up with a bottom pause
Summary: Maintain tension in the low position
Purpose: Maintain tension in the low position
Setup: Place hands shoulder-width on a fixed non-slip box and step back into an incline plank.
Starting position: Place hands shoulder-width on a fixed non-slip box and step back into an incline plank.
Ordered execution: 1. Place hands shoulder-width on a fixed non-slip box and step back into an incline plank.
2. Bend both arms, lower the chest towards the box and pause briefly clear of the edge.
3. Press the body back up as a unit.
Finish and reset: Press the body back up as a unit.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Plant both palms fully; Keep face away from the edge
Quality criteria: Plant both palms fully. Keep face away from the edge.
Common mistakes and corrections: Control is lost. → Plant both palms fully. Use a higher fixed box.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep face away from the edge.
Prerequisites: Understand the stop signal. Keep face away from the edge.
Fallback: Use a higher fixed box
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/trail/pushtap-v1.png','eb46f0679aa86ac99a15160eeef38208d1926fc416d09adcd6ef37939082f3e2',2149,732,'shoulder tap push-up','0699','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 431402f4-d9f8-4a01-ab28-c7cf0bc23572

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit anschließendem Schultertippen
Summary: Nach dem Hochdrücken kurz auf einer Hand stabilisieren
Purpose: Nach dem Hochdrücken kurz auf einer Hand stabilisieren
Setup: Auf griffigem Boden in den hohen Stütz gehen, Füße etwas breiter als die Hüften.
Starting position: Auf griffigem Boden in den hohen Stütz gehen, Füße etwas breiter als die Hüften.
Ordered execution: 1. Auf griffigem Boden in den hohen Stütz gehen, Füße etwas breiter als die Hüften.
2. Die Arme beugen und den geraden Körper zwischen den Händen absenken.
3. Wieder hochdrücken, mit der rechten Hand die linke Schulter antippen und die Hand zurücksetzen, dann wechseln.
Finish and reset: Wieder hochdrücken, mit der rechten Hand die linke Schulter antippen und die Hand zurücksetzen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Erst nach dem Hochdrücken eine Hand lösen
Quality criteria: Becken ruhig halten. Erst nach dem Hochdrücken eine Hand lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Auf beiden Knien üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach dem Hochdrücken eine Hand lösen.
Prerequisites: Stoppsignal verstehen. Erst nach dem Hochdrücken eine Hand lösen.
Fallback: Auf beiden Knien üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up followed by a shoulder tap
Summary: Balance briefly on one hand after pressing up
Purpose: Balance briefly on one hand after pressing up
Setup: Set a high plank on firm non-slip ground with feet slightly wider than hips.
Starting position: Set a high plank on firm non-slip ground with feet slightly wider than hips.
Ordered execution: 1. Set a high plank on firm non-slip ground with feet slightly wider than hips.
2. Bend the arms and lower the straight body between the hands.
3. Press up, tap the left shoulder with the right hand and replace the hand, then alternate.
Finish and reset: Press up, tap the left shoulder with the right hand and replace the hand, then alternate.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips still; Only lift a hand after pressing back up
Quality criteria: Keep hips still. Only lift a hand after pressing back up.
Common mistakes and corrections: Control is lost. → Keep hips still. Practise on both knees.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only lift a hand after pressing back up.
Prerequisites: Understand the stop signal. Only lift a hand after pressing back up.
Fallback: Practise on both knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Centre front view, looking at the athlete from in front of their head. Panel 3 shows ONLY the top plank with the athlete''s own RIGHT HAND lifted from the image LEFT side across to touch the opposite shoulder on image RIGHT. The left arm stays straight and left palm on the ground on viewer RIGHT, both toes grounded.'),
  ('named/trail/wallsingle-v1.png','b79709986c306c404f78f0f04ae56c5694989fcbcfa3d48eda38ae5b27ce3f1f',2172,724,'one leg squat','1476','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f451c924-8b3a-4257-a3d9-52a71197eca0

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Kleine Einbeinkniebeuge mit Wandhilfe
Summary: Im Einbeinstand das Knie kontrollieren
Purpose: Im Einbeinstand das Knie kontrollieren
Setup: Links an einer festen Wand abstützen, auf dem linken Fuß stehen und den rechten Fuß knapp nach vorne anheben.
Starting position: Links an einer festen Wand abstützen, auf dem linken Fuß stehen und den rechten Fuß knapp nach vorne anheben.
Ordered execution: 1. Links an einer festen Wand abstützen, auf dem linken Fuß stehen und den rechten Fuß knapp nach vorne anheben.
2. Die linke Hüfte leicht nach hinten führen und das linke Knie wenig beugen.
3. Wieder aufrichten, rechten Fuß absetzen und die Seite wechseln.
Finish and reset: Wieder aufrichten, rechten Fuß absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Linke Ferse unten lassen; Standknie in Fußrichtung führen
Quality criteria: Linke Ferse unten lassen. Standknie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Linke Ferse unten lassen. Die freie Ferse vorne aufsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Standknie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Standknie in Fußrichtung führen.
Fallback: Die freie Ferse vorne aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow single-leg squat with wall support
Summary: Control the knee while balancing on one leg
Purpose: Control the knee while balancing on one leg
Setup: Support the left hand on a solid wall, stand on the left foot and lift the right foot just forward.
Starting position: Support the left hand on a solid wall, stand on the left foot and lift the right foot just forward.
Ordered execution: 1. Support the left hand on a solid wall, stand on the left foot and lift the right foot just forward.
2. Move the left hip slightly back and bend the left knee a little.
3. Stand tall, put the right foot down and switch sides.
Finish and reset: Stand tall, put the right foot down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep standing heel down; Track the supporting knee over toes
Quality criteria: Keep standing heel down. Track the supporting knee over toes.
Common mistakes and corrections: Control is lost. → Keep standing heel down. Rest the free heel ahead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track the supporting knee over toes.
Prerequisites: Understand the stop signal. Track the supporting knee over toes.
Fallback: Rest the free heel ahead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: FRONTAL VIEW. The wall is at the RIGHT EDGE of every panel, the athlete facing us. Anatomical LEFT hand touches it and LEFT leg next to wall bears all weight. The free RIGHT foot, on viewer LEFT away from the wall, hovers slightly forward in panels 1 and 2. Standing knee bends just a little in panel 2. Both feet grounded in panel 3.'),
  ('named/trail/feetbox-v1.png','0882069e7b61506524c850b1963e50300657584ece8559b1f526a203b12cdeeb',2172,724,'glute bridge two legs on bench (male)','3523','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2c8d1b1c-1fa5-41c9-ad98-bdbf896677f0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke mit Füßen auf niedriger Box
Summary: Die Hüfte bei erhöhten Füßen strecken
Purpose: Die Hüfte bei erhöhten Füßen strecken
Setup: Auf einer Matte in Rückenlage beide Füße flach auf eine niedrige feste rutschfreie Box stellen, Knie beugen.
Starting position: Auf einer Matte in Rückenlage beide Füße flach auf eine niedrige feste rutschfreie Box stellen, Knie beugen.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Füße flach auf eine niedrige feste rutschfreie Box stellen, Knie beugen.
2. Beide Füße in die Box drücken und das Becken etwas anheben, die Schultern bleiben liegen.
3. Das Becken langsam wieder auf die Matte senken.
Finish and reset: Das Becken langsam wieder auf die Matte senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Box vorab auf festen Stand prüfen; Kopf ruhig liegen lassen
Quality criteria: Die Box vorab auf festen Stand prüfen. Kopf ruhig liegen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Box vorab auf festen Stand prüfen. Beide Füße auf der Matte aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kopf ruhig liegen lassen.
Prerequisites: Stoppsignal verstehen. Kopf ruhig liegen lassen.
Fallback: Beide Füße auf der Matte aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bridge with feet on a low box
Summary: Extend the hips with feet elevated
Purpose: Extend the hips with feet elevated
Setup: Lie on a mat with knees bent and both feet flat on a low fixed non-slip box.
Starting position: Lie on a mat with knees bent and both feet flat on a low fixed non-slip box.
Ordered execution: 1. Lie on a mat with knees bent and both feet flat on a low fixed non-slip box.
2. Press feet into the box and lift hips a little, shoulders stay down.
3. Lower hips slowly back to the mat.
Finish and reset: Lower hips slowly back to the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Check box stability first; Keep head resting still
Quality criteria: Check box stability first. Keep head resting still.
Common mistakes and corrections: Control is lost. → Check box stability first. Place both feet on the mat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep head resting still.
Prerequisites: Understand the stop signal. Keep head resting still.
Fallback: Place both feet on the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Important: in every panel the head, shoulders and back of the arms are on a thin mat on the floor. BOTH shoe soles flat on TOP of the same low rectangular solid box. In panel 2 only the hips lift.'),
  ('named/trail/crosscurl-v1.png','c399d4f0a2068f7eeec9b5908ace29c5929abfedc5f447903abb2d683c0b7d4f',2172,724,'cross body crunch','0262','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f17f5bc4-1b8f-40e2-8d38-28e83a1123a1

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Diagonales Aufrollen mit festen Füßen
Summary: Die Schulter diagonal zum Gegenknie führen
Purpose: Die Schulter diagonal zum Gegenknie führen
Setup: Auf einer Matte in Rückenlage die Füße aufstellen und die Arme vor der Brust kreuzen.
Starting position: Auf einer Matte in Rückenlage die Füße aufstellen und die Arme vor der Brust kreuzen.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße aufstellen und die Arme vor der Brust kreuzen.
2. Die rechte Schulter leicht in Richtung linkes Knie anheben, die Füße bleiben stehen.
3. Beide Schultern ablegen und dann links beginnen.
Finish and reset: Beide Schultern ablegen und dann links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Bewegung klein halten; Becken am Boden lassen
Quality criteria: Die Bewegung klein halten. Becken am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Bewegung klein halten. Gerade aufrollen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken am Boden lassen.
Prerequisites: Stoppsignal verstehen. Becken am Boden lassen.
Fallback: Gerade aufrollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal curl with planted feet
Summary: Move one shoulder towards the opposite knee
Purpose: Move one shoulder towards the opposite knee
Setup: Lie on a mat with feet flat, knees bent and arms crossed over the chest.
Starting position: Lie on a mat with feet flat, knees bent and arms crossed over the chest.
Ordered execution: 1. Lie on a mat with feet flat, knees bent and arms crossed over the chest.
2. Raise the right shoulder slightly towards the left knee with both feet planted.
3. Rest both shoulders down and then start on the left.
Finish and reset: Rest both shoulders down and then start on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the motion small; Keep pelvis grounded
Quality criteria: Keep the motion small. Keep pelvis grounded.
Common mistakes and corrections: Control is lost. → Keep the motion small. Curl straight ahead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep pelvis grounded.
Prerequisites: Understand the stop signal. Keep pelvis grounded.
Fallback: Curl straight ahead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.')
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
INSERT INTO schema_migrations(version,name) VALUES (113,'bodyweight_outdoor');
