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
-- Keep historical rows and source URLs. Do not merge a locally used or edited copy.
CREATE TEMP TABLE matching_imports AS
SELECT e.id,e.canonical_name,sha256(string_agg(t.locale||t.name||t.instructions,'' ORDER BY t.locale)) AS fingerprint
FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id
WHERE e.seed_key IS NULL AND NOT e.archived GROUP BY 1,2;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser
FROM (VALUES
  ('side bridge v. 2','805d663a8b1ef6bae284f8d98e1a65bb16c508da18715cc38fe2ae81147e56db','bodyweight incline side plank','829f9e9b047190c93289f99f9f2f6246cfd6d871bd519e34c95663b26333edb1'),
  ('low glute bridge on floor','f9b93d394b386a9bd275ad94ec354bd927f045aa715246fff1774ef6c3fe47df','hip raise (bent knee)','64690c5eba60a02cd60e4f23994cf16115b9ee4ca69be5a410af71f72f7e92e5'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','negative crunch','9e57e3b100d01b09a9673ef190bea83167990a263411ad09fec3029cf9d9e91f'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','quarter sit-up','2c2d0b3244ecfdacf597b2b5fc58ba5f28294aaba02c4bd3e87a1b4395796931'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','sit-up v. 2','e51b6646b382a2f14809a4058e2ce907b45465332e2cdbf35b114c0821a0a154'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','curl-up','bbd1af24129c5a2bce264a1366c97631049d1e7ffb7d4aa6bd6c5b24f70257f1'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','cocoons','d2f3022c3f8d3208eb86ea1359df05f373853529a292073b6187f5164d9e911e'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','cocoons with mega','83e83fc64a8eecd0f0063c014aa9575d3aede8d9810b19a4702707e7e9b2db58'),
  ('oblique crunch v. 2','26fc8f6712d7daf901885fead163e830b4d1a69156ae476d8e7866ff3081d294','oblique crunches floor','cdfe77556c91dc34d342bbfe5a3726914dbfdade83965b312be736c5016c1d12'),
  ('flexion leg sit up (straight arm)','574525d281cfef63ffc207cedebb492a9da7f76d5ebcd0427d6644f1421d1a51','jackknife sit-up','cb46b9537179b03b471e0a67bae98cc5d5b69007b7829f07e251cfe613915ba3'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','janda sit-up','767fa4d4ddf13ac12b0184eb177e9970a49bac7eeec3787c43b0b16794f0278e'),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','frog crunch','5ee29c43e860828a8f24df92b054ff17e6026a7c0dc74a41e08d1e1adaaf30ec'),
  ('push-up inside leg kick','32f7cfb4de10bab4c59b8f13d0b9a5447d0e74926c102cd69a780bdc40d978d5','outside leg kick push-up','b7a56503ca4635ae1acd75db603cb2b6d4332868544e64f29b2f7c445ef80e26')
) v(keeper,keeper_hash,copy_name,copy_hash)
JOIN matching_imports l ON l.canonical_name=v.keeper AND l.fingerprint=v.keeper_hash
JOIN matching_imports r ON r.canonical_name=v.copy_name AND r.fingerprint=v.copy_hash
JOIN raw_imports i ON i.id=r.id JOIN raw_imports kept ON kept.id=l.id
WHERE (SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=l.id)=(SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=r.id)
 AND (SELECT string_agg(body_region_id,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=l.id AND emphasis='primary')=(SELECT string_agg(body_region_id,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=r.id AND emphasis='primary')
 AND NOT EXISTS (SELECT 1 FROM exercises e WHERE e.id IN (l.id,r.id) AND e.outdoor_suitable IS NOT NULL)
 AND NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id IN (l.id,r.id) AND (v.reviewed_by IS NOT NULL OR v.review_status<>'catalog'))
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

-- Only the reviewed source pairs above are eligible. Retain the union of secondary regions.
INSERT OR IGNORE INTO exercise_body_regions
SELECT DISTINCT c.winner,b.body_region_id,b.emphasis FROM consolidation c
JOIN exercise_body_regions b ON b.exercise_id=c.loser AND b.emphasis='secondary';

INSERT OR IGNORE INTO exercise_aliases
SELECT c.winner,t.locale,t.name FROM consolidation c JOIN exercise_translations t ON t.exercise_id=c.loser
UNION SELECT c.winner,a.locale,a.alias FROM consolidation c JOIN exercise_aliases a ON a.exercise_id=c.loser;
UPDATE exercise_source_references SET exercise_id=c.winner FROM consolidation c WHERE exercise_id=c.loser;
UPDATE exercises SET archived=true FROM consolidation c WHERE id=c.loser;
UPDATE exercise_duplicate_tasks SET status='merged',resolution_decision='keep_one',resolved_at=current_timestamp
FROM consolidation c WHERE status='open' AND ((left_exercise_id=c.winner AND right_exercise_id=c.loser)
 OR (left_exercise_id=c.loser AND right_exercise_id=c.winner));
INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons,status,resolution_decision,resolved_at)
SELECT winner,loser,1,'same','Übereinstimmende Ausführung, Hauptbelastung und Ausrüstung in beiden Sprachfassungen','merged','keep_one',current_timestamp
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

-- Preserve the hold on the remaining imports. Correct only the reviewed fields.
CREATE TEMP TABLE term_review AS
SELECT i.id,v.* FROM (VALUES
  ('clock push-up','fb61bdfdb647fa18b5d840e967e62a8618a3f3f2194005f6ac348dd5ddff93af','Liegestütz mit Drehung beim Absenken','Push-up with rotation on descent','chest,obliques,shoulders,triceps,core','push,rotate,brace',true),
  ('side push-up','2f077b09ca4cf8f324263a62c8c481b828d539aaa6aa357e9c49eae2c9b5478f','Seitstütz auf der Hand mit Armheben','Straight-arm side plank with overhead reach','obliques,shoulders,glutes,triceps,core','brace,balance',true),
  ('push-up on lower arms','ba1b8b98f55644e94c0af465d4e9341a02a56e670e7b7812967846c54d060386','Liegestütz aus dem Unterarmstütz','Press-up from forearm support','triceps,shoulders,core,chest','push,brace',false),
  ('sissy squat','3fcb34d958f8bd2fe13efb4d3f098b44f7e0846f35eada415b3f0716e6256ea2','Kniebeuge mit Rücklage','Backward-lean squat','quadriceps,core,calves,glutes','squat,balance',false),
  ('donkey calf raise','da082e4fc324a57612268b5b4a9c737f807a13a10bbe2e06c60cd8d2c7beacbb','Wadenheben auf einer Erhöhung mit festem Halt','Raised calf lift with hand support','calves,ankles-feet','balance',false),
  ('bodyweight standing close-grip row','8161669a3fff8935f5c8734c19188d8e1b598bea5991d5a7cedbf5882722d8aa','Vorgebeugtes Rudern an eng gesetzten Griffen','Bent-over narrow-grip row','upper-back,biceps,forearms-grip,lats,core','pull,hinge',false),
  ('bodyweight standing row','1b649b2a64d86a09506178f25ee456986c2326c900a8086838799f98eedb8aae','Rudern im Stand mit Handrücken nach oben','Standing row with palms down','upper-back,biceps,shoulders,lats,forearms-grip','pull',false),
  ('prisoner half sit-up (male)','49af7b37ad93dfd3d42422e9dc7c86b409123bf8ea49702372cea481cfcaaee9','Langsames Aufrollen bis zur halben Sitzposition','Slow half sit-up with planted feet','abs,hip-flexors,lower-back,core','brace',false),
  ('arms overhead full sit-up (male)','5133228d54595098e8684df8ba73dfb7302c0faedb847f241d5806d0530b15d1','Ganz aufsetzen mit langen Armen über Kopf','Full sit-up with arms held overhead','abs,hip-flexors,core,lower-back','brace',false),
  ('bodyweight squatting row','608a298c008a19883795bc64ab4919a6073a396eb29e39aba87ba90613de92ac','Kniebeuge mit Zug an festem Halt','Squat and row with fixed support','upper-back,biceps,glutes,lats,quadriceps,core','squat,pull,brace',false),
  ('kneeling push-up (male)','da069ebcb6d03ef30fd554f0001590f9062d5648a152380035946a1b8a5f734f','Liegestütz auf den Füßen aus dem Kniestand','Toe push-up from kneeling setup','chest,triceps,shoulders,core','push,brace',false),
  ('lying elbow to knee','d63a610497d5b6480ed349bd1e89ee0aa2da241fdfdcff0d760adc1526518764','Aufrollen mit Drehung und Gegenbeinstreckung','Rotating curl with opposite leg extension','obliques,abs,hip-flexors,quadriceps','brace,rotate',false),
  ('push-up inside leg kick','32f7cfb4de10bab4c59b8f13d0b9a5447d0e74926c102cd69a780bdc40d978d5','Liegestütz mit gestrecktem Bein zur Seite','Push-up with straight-leg side kick','chest,shoulders,triceps,glutes,core,obliques','push,brace',false),
  ('incline push-up (on box)','118ce1a4795ed01e9a475953e64e33b7b3217b8f6a511855678acae6d2b5e319','Liegestütz mit breiterem Griff an der Box','Wider-hand incline box push-up','chest,triceps,shoulders,core','push,brace',false)
) v(original,fingerprint,de_name,en_name,regions,patterns,advanced)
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
  ('linebalance','0020','balance board','a813402fb0f235cf98bc97013120a43d20fc83d6a3396735037d3f38f51f3698',6,'warmup','skill','balance-agility','balance,coordination','balance','ankles-feet,calves,core,quadriceps','alternating','sagittal',4,'','low','low'),
  ('hugopen','iDGtjyi','chest and front of shoulder stretch micro','bf83bcb3b5bef578917f19607a71142dbca815f9c3729c4906e58516a4be73ce',6,'warmup','mobility','mobility','mobility,coordination','mobility','upper-back,shoulders,chest','alternating','transverse',4,'','low','low'),
  ('wallglide','gMyx3Qn','high style scapula push-up','135c5797893f537ff7bf3464f4f2719df608ea493c23e9f1c195f8a18d988641',6,'warmup','mobility','mobility','mobility,coordination','push,mobility','shoulders,upper-back,chest','bilateral','sagittal',1,'wall','low','low'),
  ('onerow','1773','one arm towel row','39eaaace4a1f79276e672deb64289749ab265f231bdfe74625857475947d637e',6,'warmup','skill','mobility','coordination,mobility','hinge,pull','upper-back,shoulders,core,glutes','unilateral','sagittal',4,'','low','low'),
  ('boxstand','3119','potty squat','264d6a43fd691432be191fca7f8a4449edf16c2a7f76752ae48198510403d945',6,'main','skill','balance-agility','coordination,balance','sit-to-stand,squat','quadriceps,glutes,core','bilateral','sagittal',1,'box','low','low'),
  ('shouldersweep','0669','rear deltoid stretch','8cf9db8065e46064eaeadf7d6e983dd637b71004af47d331fa1f3267fa5a890b',6,'cooldown','mobility','cooldown','mobility,recovery','mobility','shoulders,upper-back','alternating','transverse',4,'','low','low'),
  ('elbowfold','0817','triceps stretch','d88d3f355ebf8d048826c5081369510c51ed667699cfa9763ccf536d3e95024a',6,'cooldown','mobility','cooldown','mobility,recovery','mobility','triceps,shoulders,biceps','alternating','sagittal',4,'','low','low'),
  ('staggerraise','1373','bodyweight standing calf raise','261865fb0ee3c3f8515b8257c20baf2ffb701c115ff579563c08b7cafee209ad',8,'warmup','skill','balance-agility','balance,coordination','balance','calves,ankles-feet','unilateral','sagittal',1,'wall','low','low'),
  ('wallwide','0658','push-up (wall) v. 2','b77aebd613bb37c73763527001f8c3535787213135d11128336a8898741272be',8,'main','strength','strength','strength_endurance,coordination','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'wall','low','low'),
  ('boxtap','tuIZFDt','intermediate style kneeling plank tap shoulder (male)','d2b968e7bc59e4c81e514f4a1eaaa04452e738b4629b5d897a8956342b1736b8',10,'main','skill','core','coordination,balance','brace,balance','core,obliques,shoulders,triceps','alternating','multiplanar',1,'box','low','low'),
  ('lungehold','iqH55N8','fierce style forward lunge (male)','37586218ce7b406a42c01abe379e0c68a45351a80bc8fb596f41494954735ed5',10,'main','skill','balance-agility','balance,coordination','lunge,balance','quadriceps,glutes,calves,core','unilateral','sagittal',4,'','low','low'),
  ('elbowbox','0490','incline close-grip push-up','9dfd7e079795b354d709eba7a44b7baa3922754b5a0d464df3543d083b48680c',12,'main','strength','strength','strength,coordination','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'box','low','medium'),
  ('heelbridge','3013','low glute bridge on floor','f9b93d394b386a9bd275ad94ec354bd927f045aa715246fff1774ef6c3fe47df',10,'main','strength','strength','strength_endurance,coordination','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'mat','low','low'),
  ('bridgeopen','1466','twist hip lift','e0db81339fc2e52dac3cc6c1bc380cc93f80ab15af2bc759b91c3b08ee0c45aa',10,'main','skill','core','coordination,balance','hinge,brace','glutes,hips,obliques,core','unilateral','multiplanar',1,'mat','low','low'),
  ('longbridge','3645','single leg bridge with outstretched leg','a928ac026094735024bf6afd9bc3a235b9496ae15d30d98f182f66a611814de1',12,'main','strength','strength','strength_endurance,balance','hinge,brace','glutes,hamstrings,core,quadriceps','unilateral','sagittal',1,'mat','low','medium'),
  ('oneleglift','0865','lying leg-hip raise','7718ceabc1f0ac213f26ff17430b00b53cc325454cb2e0db7e8f5f1cd831732f',10,'main','strength','core','strength_endurance,coordination','brace','hip-flexors,abs,quadriceps,core','unilateral','sagittal',1,'mat','low','low'),
  ('chesttap','3216','chest tap push-up (male)','4e586d97b6535aaa531ee03d81a953a014d0f897c103dd6bf1c812937cd76089',14,'main','strength','strength','strength_endurance,balance','push,brace','chest,triceps,shoulders,obliques','alternating','multiplanar',1,'','low','medium'),
  ('walkout','0501','jack burpee','bc28d5260913bfb052f88480b3fad3c87ee93090fb956c8fac55ea2413907d65',10,'main','skill','balance-agility','coordination,endurance','squat,walk,brace','full-body,quadriceps,glutes,shoulders,core','alternating','sagittal',1,'box','low','low'),
  ('diagonaltouch','0443','elbow-to-knee','a651aa7ef04352feb9502dafb18280545f2180b5a81c2fcb6752ba928f40a567',12,'main','strength','core','strength_endurance,coordination','brace,rotate','obliques,abs,hip-flexors','alternating','multiplanar',1,'mat','low','medium'),
  ('splitplank','0705','side bridge v. 2','805d663a8b1ef6bae284f8d98e1a65bb16c508da18715cc38fe2ae81147e56db',12,'main','strength','core','strength_endurance,balance','brace,balance','obliques,shoulders,glutes,core','unilateral','frontal',1,'mat','low','medium'),
  ('seatfold','fF6GKVh','chair leg extended stretch with modified','395fa4c7a48daeba6d43d6993e29ae88e8daccc481b6911498d8e3a64c40d1a0',6,'cooldown','mobility','cooldown','mobility,recovery','stretch,hinge','hamstrings,hips,calves','bilateral','sagittal',1,'box','low','low'),
  ('lookside','0716','side push neck stretch','40e9480948eca0c99e2fa57799231317253d40424447b1a63d818265e3331f75',6,'cooldown','mobility','cooldown','mobility,recovery','mobility,rotate','neck,upper-back','alternating','transverse',4,'','low','low'),
  ('stepline','Ql4g5s8','forward lunge (male) with bench','27b11f34a793b1cb02d56d4e5889555601c9e949ddf4055bd331305f56d543c4',8,'warmup','skill','balance-agility','balance,coordination','lunge,balance','quadriceps,glutes,calves','alternating','sagittal',4,'','low','low'),
  ('heelshift','1386','one leg donkey calf raise','3397b846a5efc29f668edf9a943c5daa2b834a5f20bde9f5ede49592f3daf23f',10,'main','strength','strength','strength_endurance,balance','balance','calves,ankles-feet','unilateral','sagittal',1,'wall','low','low'),
  ('bridgehold','0668','rear decline bridge','2a822f57be63eeffb41a63c1eede716f19070d3b86d7019a87754f2750fb706f',8,'main','strength','core','strength_endurance,coordination','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'mat','low','low'),
  ('kneepress','0456','flexion leg sit up (bent knee)','deaf180513b3d075c5795f8bd1449c76f952126a936180e663336fd9a2ffe530',9,'main','skill','core','coordination,strength_endurance','brace','abs,hip-flexors,core','bilateral','sagittal',1,'mat','low','low'),
  ('triwall','1771','bodyweight kneeling triceps extension','a570166275b2ec64d4a52040091ab5262531d01fa4e8bbba402de71ac5a146e9',10,'main','strength','strength','strength_endurance,coordination','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'wall','low','low'),
  ('narrowfloor','VsopqcV','macro style close-grip push-up','507314ba95f3f5fb078556662d19fed5c3db3f14e5137c7d1f478166cf113cb7',14,'main','strength','strength','strength,coordination','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'','low','medium')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND env.review_status='catalog' AND env.reviewed_by IS NULL AND e.id IN (SELECT id FROM exercises WHERE outdoor_suitable IS NULL AND risk_level='low' AND difficulty='beginner' AND supervision='normal')
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url=IF(length(p.source_id)=7,'https://oss.exercisedb.dev/docs#','https://github.com/hasaneyldrm/exercises-dataset#')||p.source_id)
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
  ('linebalance','de','Gewicht verlagern auf einer Bodenlinie','Im versetzten Stand das Gleichgewicht finden','Auf ebenem griffigem Boden einen Fuß knapp vor den anderen auf eine gemalte Linie stellen, Arme seitlich öffnen.','Das Gewicht langsam auf den vorderen Fuß verlagern, die hinteren Zehen bleiben auf der Linie.','Das Gewicht zurücknehmen, beide Füße nebeneinander stellen und die Reihenfolge wechseln.','Blick geradeaus richten','Beide Füße in Bodenkontakt lassen','Die Füße etwas breiter setzen','Vorne kurz ruhig bleiben'),
  ('linebalance','en','Weight shift on a painted line','Balance in a staggered stance','On level grippy ground place one foot just ahead of the other on a painted line and open the arms sideways.','Shift weight slowly onto the front foot, keeping the back toes on the line.','Shift back, place feet side by side and switch the lead foot.','Look ahead','Keep both feet in contact with the ground','Widen the stance slightly','Pause briefly over the front foot'),
  ('hugopen','de','Schultern umarmen und Ellenbogen öffnen','Die Schulterblätter bewusst bewegen','Aufrecht mit Platz zu beiden Seiten stehen, Arme locker hängen lassen.','Die Hände locker auf die jeweils andere Schulter legen und die Ellenbogen vor der Brust annähern.','Die Hände lösen und die gebeugten Arme seitlich öffnen, dann beim Umarmen die Armfolge wechseln.','Die Schultern locker lassen','Die Arme ohne Schwung öffnen','Nur die Oberarme berühren','Beim Umarmen ruhig ausatmen'),
  ('hugopen','en','Self-hug and bent-arm opening','Move the shoulder blades deliberately','Stand tall with space on either side and arms resting down.','Rest each hand lightly on the opposite shoulder and bring the elbows closer in front of the chest.','Release the hands and open the bent arms out to the sides, then switch the upper arm on the next hug.','Relax the shoulders','Open the arms without swinging','Just touch the upper arms','Exhale gently during the hug'),
  ('wallglide','de','Schulterblätter an der Wand bewegen','Die Schultern bei langen Armen vor und zurück bewegen','Vor einer festen Wand stehen und beide Handflächen auf Schulterhöhe anlegen, Arme lang lassen.','Den Brustkorb mit langen Armen ein kleines Stück zur Wand gleiten lassen.','Die Wand sanft wegdrücken, bis sich die Schulterblätter etwas voneinander entfernen.','Den Kopf in Verlängerung des Rückens halten','Die Ellenbogen nicht durchdrücken','Näher an die Wand treten','Die Bewegung am Ende kurz anhalten'),
  ('wallglide','en','Standing wall shoulder blade glide','Move the shoulders forward and back with long arms','Stand facing a solid wall with palms against it at shoulder height and arms long.','Let the chest glide slightly towards the wall while keeping the arms long.','Gently push the wall away until the shoulder blades spread a little.','Keep the head in line with the back','Avoid locking the elbows','Stand closer to the wall','Pause briefly at the end'),
  ('onerow','de','Einarmiger Ruderzug ohne Last mit Handstütz','Eine Armbewegung bei ruhigem Rumpf üben','Im kleinen Schrittstand links vorne leicht vorbeugen, linke Hand am linken Oberschenkel abstützen, rechte Hand hängen lassen.','Den rechten Ellenbogen eng am Körper zurückziehen, bis die leere Hand neben den Rippen ist.','Den Arm langsam sinken lassen, aufrichten und die Seite wechseln.','Den Rücken lang halten','Die Brust nicht aufdrehen','Im aufrechten Stand ziehen','Oben kurz ruhig bleiben'),
  ('onerow','en','Supported single-arm row rehearsal without load','Practise one arm moving with a steady trunk','Step the left foot slightly forward, hinge a little, rest the left hand on the left thigh and let the empty right hand hang.','Draw the right elbow back close to the body until the hand is beside the ribs.','Lower the arm slowly, stand tall and change sides.','Keep a long back','Avoid rotating the chest','Rehearse standing upright','Pause briefly at the top'),
  ('boxstand','de','Von der Box aufstehen und leise hinsetzen','Aufstehen und Hinsetzen ohne Schwung verbinden','Auf einer standfesten Box sitzen, beide Füße voll aufsetzen und die Arme vorstrecken.','Den Oberkörper etwas nach vorne neigen und über beide Füße zum Stand aufrichten.','Die Hüfte zurückführen und wieder ruhig auf der Box Platz nehmen.','Knie in Fußrichtung führen','Nur eine rutschfeste Box mit passender Sitzhöhe nutzen','Die Hände an den Oberschenkeln abstützen','Besonders langsam hinsetzen'),
  ('boxstand','en','Stand up from a box and sit softly','Stand and sit without momentum','Sit on a stable box with both feet flat and arms reaching forward.','Lean the trunk slightly forward and stand tall through both feet.','Send hips back and sit gently on the box again.','Track knees over toes','Use a non-slip box at a suitable sitting height','Rest hands on the thighs for support','Sit down extra slowly'),
  ('shouldersweep','de','Arm locker vor der Brust vorbeiführen','Die Schulter aktiv und ohne Zug bewegen','Hüftbreit stehen und den rechten Arm locker nach vorne anheben, die linke Hand bleibt an der Hüfte.','Den rechten Arm ohne Hilfe sanft vor der Brust nach links führen.','Den Arm zurück zur Mitte führen und absenken, dann links wiederholen.','Die Schulter unten lassen','Nicht mit der anderen Hand ziehen','Den Arm tiefer führen','Bei der Rückkehr langsam ausatmen'),
  ('shouldersweep','en','Unassisted arm sweep across the chest','Move the shoulder actively without pulling','Stand hip-width and lift the right arm comfortably forward, with the left hand resting on the hip.','Sweep the right arm gently to the left across the chest without assistance.','Return to centre and lower the arm, then repeat on the left.','Keep the shoulder down','Do not pull with the other hand','Keep the arm lower','Exhale slowly on the return'),
  ('elbowfold','de','Ellenbogen über Kopf ohne Nachdrücken beugen','Den Ellenbogen über Kopf aktiv bewegen','Aufrecht stehen und den rechten Arm bequem nach oben heben, die linke Hand bleibt an der Hüfte.','Den rechten Ellenbogen langsam beugen und die Hand locker hinter den Kopf führen.','Den Arm nach oben strecken und absenken, dann die Seite wechseln.','Den Rücken lang lassen','Nur so hoch heben wie angenehm','Den Ellenbogen vor der Brust beugen','Die Streckung verlangsamen'),
  ('elbowfold','en','Unassisted overhead elbow bend','Move the elbow actively overhead','Stand tall and lift the right arm comfortably overhead, left hand resting on the hip.','Bend the right elbow slowly and let the hand move loosely behind the head.','Straighten the arm upwards and lower it, then change sides.','Keep a long back','Raise the arm only as high as comfortable','Bend the elbow in front of the chest','Slow the extension'),
  ('staggerraise','de','Wadenheben im kleinen Schrittstand','Im versetzten Stand beide Fersen gleichmäßig anheben','Mit beiden Händen eine feste Wand berühren und den rechten Fuß eine halbe Fußlänge vor den linken stellen.','Beide Fersen langsam anheben, die Fußballen bleiben fest am Boden.','Beide Fersen leise absetzen und danach den vorderen Fuß wechseln.','Den Oberkörper aufrecht halten','Die Knöchel nicht nach außen kippen','Die Füße nebeneinander stellen','Oben kurz ruhig stehen'),
  ('staggerraise','en','Staggered wall calf raise','Raise both heels evenly in a staggered stance','Touch a solid wall with both hands and place the right foot half a foot length ahead of the left.','Slowly lift both heels with the balls of both feet firmly grounded.','Lower both heels quietly and then swap the lead foot.','Stay upright','Avoid rolling the ankles outwards','Start with feet side by side','Pause briefly at the top'),
  ('wallwide','de','Wandliegestütz mit etwas breiterer Handstellung','Bei etwas breiterer Handstellung gleichmäßig drücken','Hände auf Schulterhöhe etwas mehr als schulterbreit an eine feste Wand legen und einen kleinen Schritt zurücktreten.','Beide Arme beugen und den geraden Körper zur Wand neigen, Ellenbogen schräg nach unten führen.','Mit beiden Händen gleichmäßig zurückdrücken, die Füße bleiben stehen.','Den Körper als Einheit bewegen','Die Ellenbogen unter Schulterhöhe lassen','Näher an die Wand treten','Auf dem Hinweg bis drei zählen'),
  ('wallwide','en','Slightly wider wall push-up','Press evenly with hands slightly wider apart','Set palms at shoulder height just beyond shoulder width on a solid wall and take a small step back.','Bend both arms to lean the straight body towards the wall, elbows angled down.','Press back evenly through both hands with the feet still.','Move the body as a unit','Keep elbows below shoulder height','Step closer to the wall','Count to three on the way in'),
  ('boxtap','de','Schultertippen im schrägen Stütz an der Box','Den Rumpf beim Wechsel der Stützhand ruhig halten','Beide Hände auf eine feste rutschfreie Box setzen und mit hüftbreiten Füßen in den schrägen Stütz zurücktreten.','Mit der rechten Hand die linke Schulter antippen, die linke Hand bleibt auf der Box.','Die rechte Hand wieder aufsetzen, stabilisieren und danach die Seite wechseln.','Den Körper lang halten','Bei wackelnder Box sofort stoppen','Nur eine Hand kurz entlasten','Beim Antippen kurz anhalten'),
  ('boxtap','en','Incline shoulder tap on a box','Keep the trunk still when changing supporting hands','Plant both palms on a fixed non-slip box and step back into an incline plank with feet hip-width apart.','Tap the left shoulder with the right hand, keeping the left hand on the box.','Replace the right hand, steady yourself and then switch sides.','Keep a long body line','Stop immediately if the box moves','Just unweight one hand','Pause briefly during the tap'),
  ('lungehold','de','Ausfallschritt mit Rückkehr in den Einbeinstand','Den Rückweg aus dem Ausfallschritt abbremsen','Aufrecht stehen und die Arme seitlich öffnen, vor und neben dem Körper Platz lassen.','Mit rechts einen kurzen Ausfallschritt nach vorne machen und beide Knie leicht beugen.','Über den rechten Fuß zurückdrücken und den rechten Fuß neben dem linken kurz schweben lassen, dann absetzen und wechseln.','Die Füße auf zwei Spuren führen','Das Standknie in Fußrichtung halten','Bei der Rückkehr beide Füße absetzen','Im Einbeinstand bis zwei zählen'),
  ('lungehold','en','Forward lunge to a balance stop','Brake the return from a forward lunge','Stand tall with arms out to the sides and room ahead and on either side.','Step into a short right forward lunge with a small bend in both knees.','Press back from the right foot and briefly hover it beside the left foot before setting it down and switching sides.','Keep feet on two tracks','Track the supporting knee over the foot','Put both feet down on return','Balance for a count of two'),
  ('elbowbox','de','Liegestütz an der Box mit engem Ellenbogenweg','Beim Drücken die Ellenbogen dicht am Körper führen','Hände schulterbreit vollständig auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.','Die Brust etwas zur Box senken und beide Ellenbogen dicht neben den Rippen nach hinten führen.','Über beide Hände wieder hochdrücken und dann zur Box herantreten.','Schultern tief lassen','Mit dem Gesicht Abstand zur Kante halten','An einer festen Wand üben','Langsamer absenken'),
  ('elbowbox','en','Tucked-elbow box push-up','Keep the elbows near the ribs during the press','Plant palms fully on a fixed non-slip box at shoulder width and step back into an incline plank.','Lower the chest a little towards the box and bend both elbows back close to the ribs.','Press back up through both hands and then step towards the box.','Relax the shoulders','Keep the face clear of the edge','Practise on a solid wall','Lower more slowly'),
  ('heelbridge','de','Kleine Beckenbrücke auf den Fersen','Das Becken mit Druck über die Fersen anheben','Auf einer Matte in Rückenlage beide Knie beugen und die Fersen bei angehobenen Fußspitzen aufsetzen.','Die Fersen in die Matte drücken und das Becken ein kleines Stück anheben, Arme bleiben am Boden.','Das Becken langsam ablegen und die Fußspitzen entspannen.','Die Knie parallel halten','Den Kopf ruhig auf der Matte lassen','Die Füße ganz aufstellen','Oben kurz ruhig halten'),
  ('heelbridge','en','Low heel-supported bridge','Lift the hips by pressing through the heels','Lie on a mat with knees bent and heels planted, toes lifted off the mat.','Press heels down and lift the hips a short way with arms on the ground.','Lower hips slowly and relax the toes.','Keep knees parallel','Keep the head resting on the mat','Plant both feet flat','Pause briefly at the top'),
  ('bridgeopen','de','Knie in der kleinen Brücke öffnen','Bei einer Beinbewegung das Becken stabil halten','Auf der Matte in Rückenlage beide Füße aufstellen und das Becken leicht anheben, die Arme liegen seitlich am Boden.','Das rechte Knie etwas nach außen öffnen, das linke Knie bleibt ruhig und das Becken waagerecht.','Das Knie zurück zur Mitte führen, das Becken ablegen und danach die Seite wechseln.','Beide Füße am Boden lassen','Das Becken nicht verdrehen','Das Knie mit abgelegtem Becken öffnen','Das Knie besonders langsam zurückführen'),
  ('bridgeopen','en','Small knee opening in a low bridge','Steady the pelvis while one leg moves','Lie on a mat with both feet planted, arms on the ground and hips raised a little.','Let the right knee open out slightly while the left knee stays still and the pelvis stays level.','Return the knee to centre, lower the hips and then switch sides.','Keep both feet down','Avoid twisting the pelvis','Open the knee with hips down','Bring the knee back extra slowly'),
  ('longbridge','de','Beckenbrücke mit langem Bein auf der Ferse','Die Last mit zwei ungleich aufgestellten Beinen verteilen','In Rückenlage auf der Matte den linken Fuß nah am Gesäß aufstellen, das rechte Bein mit der Ferse am Boden lang ausstrecken.','Über den linken Fuß das Becken wenig anheben, die rechte Ferse berührt weiter die Matte.','Das Becken langsam senken und danach die Beinstellung tauschen.','Das Becken waagerecht halten','Den Kopf auf der Matte lassen','Beide Füße nah am Gesäß aufstellen','Das Becken langsamer absenken'),
  ('longbridge','en','Staggered bridge with long heel contact','Share the load between legs in different positions','Lie on a mat with the left foot planted close to the hips and the right leg long with heel on the ground.','Press through the left foot to lift hips slightly while the right heel stays on the mat.','Lower the hips slowly and then change leg positions.','Keep hips level','Leave head resting on the mat','Plant both feet near the hips','Lower more slowly'),
  ('oneleglift','de','Ein langes Bein in Rückenlage anheben','Ein Bein bei ruhigem Becken anheben','In Rückenlage auf der Matte den linken Fuß aufstellen, das rechte Bein lang ablegen und die Arme neben den Körper legen.','Das rechte Bein ein kleines Stück anheben, der linke Fuß bleibt stehen.','Die rechte Ferse sanft ablegen und die Seite wechseln.','Den Kopf liegen lassen','Bei abhebendem Rücken die Bewegung verkleinern','Das rechte Knie etwas beugen','Die Ferse besonders langsam senken'),
  ('oneleglift','en','Single straight-leg lift on the back','Raise one leg while keeping the pelvis still','Lie on a mat with left foot planted, right leg resting long and arms beside the body.','Lift the long right leg a short distance with the left foot still planted.','Rest the right heel gently down and switch sides.','Rest the head down','Reduce the range if the back lifts','Bend the right knee slightly','Lower the heel extra slowly'),
  ('chesttap','de','Liegestütz mit Brusttippen im oberen Stütz','Erst nach dem Hochdrücken eine Hand lösen','Auf griffigem Boden in den hohen Stütz gehen, die Füße etwas breiter als die Hüften setzen.','Beide Arme beugen und die Brust kontrolliert absenken, beide Hände bleiben am Boden.','Wieder hochdrücken, im stabilen hohen Stütz mit der rechten Hand die Brustmitte antippen, die Hand aufsetzen und danach wechseln.','Das Becken ruhig halten','Nur ganz oben eine Hand lösen','Mit beiden Knien am Boden üben','Vor dem Tippen kurz stabilisieren'),
  ('chesttap','en','Push-up with a chest tap at the top','Lift a hand only after pressing back up','Set a high plank on grippy ground with feet slightly wider than the hips.','Bend both arms to lower the chest under control, keeping both hands on the ground.','Press back up, steady the high plank, tap the centre of the chest with the right hand, replace it and then alternate.','Keep hips still','Only lift a hand at the very top','Practise with both knees down','Pause before the tap'),
  ('walkout','de','Schrittburpee an der Box ohne Sprung','Zwischen Stand und schrägem Stütz wechseln','Vor einer festen rutschfreien Box stehen, hinter den Füßen Platz lassen und beide Hände auf die Box setzen.','Mit den Füßen einzeln zurücktreten, bis der Körper im schrägen Stütz lang ist.','Einzeln zur Box vorsteigen, dann die Hände lösen und aufrecht hinstellen.','Den Wechsel ohne Sprung machen','Die Box vor dem Start auf festen Stand prüfen','Nur einen Fuß zurücksetzen','Abwechselnd rechts und links beginnen'),
  ('walkout','en','Step-back burpee on a box without a jump','Move between standing and an incline plank','Stand facing a fixed non-slip box with room behind the feet and place both hands on the box.','Step back one foot at a time until the body forms a long incline plank.','Step back in one foot at a time, then release the hands and stand tall.','Step without jumping','Check the box is secure before starting','Step back with one foot only','Alternate the leading foot'),
  ('diagonaltouch','de','Schulter und Gegenknie in Rückenlage annähern','Ein Knie bei kleiner Rumpfdrehung heranführen','Auf der Matte in Rückenlage die Füße aufstellen und die Arme locker vor der Brust kreuzen.','Die rechte Schulter leicht anheben und das linke Knie annähern, der rechte Fuß bleibt stehen.','Schulter und Fuß wieder ablegen und dann die Seite wechseln.','Den Nacken lang lassen','Keinen Kontakt erzwingen','Nur das Knie anheben','Die Rückkehr verlangsamen'),
  ('diagonaltouch','en','Opposite shoulder and knee curl','Bring one knee in during a small trunk rotation','Lie on a mat with feet flat, knees bent and arms loosely crossed over the chest.','Lift the right shoulder slightly and draw the left knee closer while the right foot stays planted.','Rest the shoulder and foot back down and then switch sides.','Keep the neck long','Never force contact','Lift just the knee','Slow the return'),
  ('splitplank','de','Seitstütz mit versetzten Füßen','Den Rumpf auf zwei Fußkanten stabilisieren','Auf der Matte links seitlich auf den Unterarm stützen, Ellenbogen unter der Schulter, Beine lang und den rechten Fuß knapp vor den linken stellen.','Die Hüfte anheben, bis Beine und Rumpf eine Linie bilden, die rechte Hand liegt an der Hüfte.','Die Hüfte kontrolliert ablegen und dann die Seite wechseln.','Beide Füße am Boden lassen','Nicht in die Stützschulter sinken','Das untere Knie gebeugt absetzen','Oben kurz ruhig atmen'),
  ('splitplank','en','Forearm side plank with staggered feet','Stabilise the trunk on two foot edges','Lie on the left forearm on a mat with elbow under shoulder, legs long and the right foot just in front of the left.','Lift hips until legs and trunk form a line with the right hand on the hip.','Lower hips under control and then change sides.','Keep both feet down','Avoid sinking into the supporting shoulder','Rest the bent lower knee down','Breathe calmly at the top'),
  ('seatfold','de','Beide Fersen im Sitz vor die Box stellen','Die Beinrückseiten mit langer Wirbelsäule dehnen','Auf einer standfesten niedrigen Box sitzen und die Hände auf beide Oberschenkel legen.','Beide Fersen nach vorne schieben, die Knie weich lassen und mit langem Rücken leicht aus der Hüfte vorbeugen.','Wieder aufrichten und beide Füße flach aufstellen.','Die Hände nur auflegen','Nicht an den Füßen ziehen','Die Knie mehr beugen','Beim Vorneigen ruhig ausatmen'),
  ('seatfold','en','Seated two-heel hamstring stretch on a box','Stretch both backs of the thighs with a long spine','Sit on a solid low box and rest hands on both thighs.','Slide both heels forward, keep knees soft and tip slightly forward from the hips with a long back.','Sit tall and plant both feet flat again.','Rest hands lightly','Do not pull on the feet','Bend knees more','Exhale gently while leaning forward'),
  ('lookside','de','Im Stand zur Seite schauen','Den Kopf ohne Handdruck ruhig drehen','Aufrecht stehen, Schultern entspannen und die Hände an den Hüften lassen.','Den Kopf ein kleines Stück nach rechts drehen, die Nase bleibt auf gleicher Höhe.','Wieder geradeaus schauen und dann langsam nach links drehen.','Den Brustkorb nach vorne richten','Nur im angenehmen Bereich drehen','Nur den Blick zur Seite führen','Bei der Rückkehr ruhig ausatmen'),
  ('lookside','en','Gentle standing head turn','Turn the head gently without hand pressure','Stand tall, relax the shoulders and keep hands on the hips.','Turn the head a little to the right, keeping the nose at the same height.','Look forward again and then slowly turn to the left.','Keep chest facing forward','Turn only within a comfortable range','Move just the eyes sideways','Exhale softly on the return'),
  ('stepline','de','Über die Linie in den kurzen Ausfallschritt','Die Schrittlänge an einer Bodenmarkierung steuern','Kurz vor einer gemalten Querlinie stehen, Füße hüftbreit und Hände an den Hüften.','Den rechten Fuß knapp über die Linie setzen und beide Knie leicht beugen, der linke Fuß bleibt dahinter.','Den rechten Fuß wieder hinter die Linie stellen und danach links beginnen.','Den Oberkörper aufrecht halten','Das vordere Knie in Fußrichtung führen','Nur die Linie antippen','Nach dem Aufsetzen kurz ruhig stehen'),
  ('stepline','en','Short lunge over a painted line','Control stride length with a ground marking','Stand just behind a painted crosswise line with feet hip-width and hands on hips.','Step just across the line with the right foot and bend both knees slightly with the left foot still behind the line.','Return the right foot behind the line and then lead left.','Stay tall','Track the front knee over the foot','Just tap the line','Pause after placing the foot'),
  ('heelshift','de','Beidbeinig hoch und auf einem Fuß absenken','Das Absenken einer Ferse kontrollieren','Beide Hände an eine feste Wand legen und die Füße hüftbreit aufstellen.','Beide Fersen anheben und oben den rechten Fuß knapp vom Boden lösen.','Die linke Ferse langsam absenken, rechts wieder auftreten und die Seite wechseln.','Den Oberkörper aufrecht halten','Nur mit sicherem Halt auf ebenem Boden üben','Auf beiden Füßen absenken','Beim Absenken bis drei zählen'),
  ('heelshift','en','Two-foot rise and single-heel lowering','Control the descent on one calf','Place both hands on a stable wall with feet hip-width apart.','Rise on both forefeet and just lift the right foot clear at the top.','Lower the left heel slowly, set the right foot down and switch sides.','Keep the trunk tall','Only practise on level ground with firm support','Lower on both feet','Count to three on the descent'),
  ('bridgehold','de','Beckenbrücke für einen ruhigen Atemzug','Bei gehaltener Hüfte ruhig weiteratmen','Auf der Matte in Rückenlage beide Füße aufstellen und die Arme neben dem Körper ablegen.','Die Hüfte anheben und für einen ruhigen Atemzug oben halten, beide Füße bleiben flach am Boden.','Das Becken langsam wieder auf die Matte senken.','Die Knie parallel halten','Den Kopf auf der Matte lassen','Die Hüfte nur wenig anheben','Oben zwei ruhige Atemzüge bleiben'),
  ('bridgehold','en','Glute bridge held for one breath','Keep breathing while holding the hips steady','Lie on a mat with knees bent, both feet planted and arms at the sides.','Raise the hips and hold for one calm breath with both feet flat on the mat.','Lower the hips slowly back to the mat.','Keep knees parallel','Keep the head resting down','Lift the hips just a little','Stay for two calm breaths'),
  ('kneepress','de','Hände und Oberschenkel sanft gegeneinander drücken','Den Bauch bei ruhigem Kopf anspannen','Auf der Matte in Rückenlage beide Füße aufstellen und den Kopf ablegen.','Die Knie nacheinander über die Hüften heben und mit beiden Händen sanft gegen die Vorderseite der Oberschenkel drücken.','Die Hände lösen und die Füße einzeln wieder absetzen.','Ruhig weiteratmen','Den Rücken nicht ins Hohlkreuz ziehen','Nur eine Hand gegen einen Oberschenkel drücken','Einen ruhigen Atemzug halten'),
  ('kneepress','en','Supine palm to thigh press','Brace the trunk with the head resting down','Lie on a mat with knees bent, feet flat and head resting down.','Raise knees one at a time above the hips and gently press both palms against the fronts of the thighs.','Release the hands and set feet down one at a time.','Keep breathing freely','Avoid arching the back','Press one palm against one thigh','Hold for one calm breath'),
  ('triwall','de','Vom Unterarmstütz an der Wand auf die Hände drücken','Die Ellenbogen bei stabilem Körper strecken','Beide Unterarme aufrecht an die feste Wand legen, Hände über den Ellenbogen und Füße etwas zurücksetzen.','Die Handflächen an der Wand lassen und die Ellenbogen strecken, bis sich die Unterarme lösen.','Beide Ellenbogen langsam beugen und die Unterarme wieder anlegen.','Die Hände parallel lassen','Bei wegrutschenden Händen sofort stoppen','Näher an die Wand treten','Die Unterarme besonders leise anlegen'),
  ('triwall','en','Wall forearm press to palms','Extend the elbows with a steady trunk','Rest both forearms vertically on a solid wall with hands above elbows and feet a little back.','Keep palms on the wall and extend the elbows to lift the forearms away.','Slowly bend both elbows and return both forearms to the wall.','Keep hands parallel','Stop immediately if hands slip','Step closer to the wall','Return the forearms extra quietly'),
  ('narrowfloor','de','Enger Liegestütz im Zehenstütz','Mit körpernahen Ellenbogen vom Boden wegdrücken','Auf griffigem Boden in den hohen Stütz gehen, beide Hände knapp innerhalb der Schulterbreite aufsetzen.','Die Arme beugen und den geraden Körper etwas senken, die Ellenbogen bleiben nah an den Rippen.','Über beide Hände gleichmäßig in den hohen Stütz zurückdrücken.','Den Nacken lang halten','Die Hüfte nicht durchhängen lassen','Die Knie aufsetzen','Auf dem Weg nach unten kurz anhalten'),
  ('narrowfloor','en','Narrow-hand push-up on toes','Press away from the ground with elbows near the ribs','Set a high plank on grippy ground with both palms just inside shoulder width.','Bend both arms to lower the straight body slightly with elbows near the ribs.','Press evenly through both hands to return to the high plank.','Keep the neck long','Avoid sagging at the hips','Rest both knees down','Pause briefly on the descent')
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
  CASE WHEN code='walkout' THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material;
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material;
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
  'image/png',m.w,m.h,m.digest,'exercise_sequence','OCRCraft',IF(length(m.source_id)=7,'exercisedb.dev#','hasaneyldrm/exercises-dataset#')||m.source_id,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,3
FROM (VALUES
  ('named/grove/linebalance-v1.png','0043870dfb419f4dd1ea56598e9ddfb17c404ce88c5b85d73b2f024bcd6a452c',2149,732,'balance board','0020','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9e76db27-0168-4481-8627-1ec2f545ccd1

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance

German exercise reference
Name: Gewicht verlagern auf einer Bodenlinie
Summary: Im versetzten Stand das Gleichgewicht finden
Purpose: Im versetzten Stand das Gleichgewicht finden
Setup: Auf ebenem griffigem Boden einen Fuß knapp vor den anderen auf eine gemalte Linie stellen, Arme seitlich öffnen.
Starting position: Auf ebenem griffigem Boden einen Fuß knapp vor den anderen auf eine gemalte Linie stellen, Arme seitlich öffnen.
Ordered execution: 1. Auf ebenem griffigem Boden einen Fuß knapp vor den anderen auf eine gemalte Linie stellen, Arme seitlich öffnen.
2. Das Gewicht langsam auf den vorderen Fuß verlagern, die hinteren Zehen bleiben auf der Linie.
3. Das Gewicht zurücknehmen, beide Füße nebeneinander stellen und die Reihenfolge wechseln.
Finish and reset: Das Gewicht zurücknehmen, beide Füße nebeneinander stellen und die Reihenfolge wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Blick geradeaus richten; Beide Füße in Bodenkontakt lassen
Quality criteria: Blick geradeaus richten. Beide Füße in Bodenkontakt lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Blick geradeaus richten. Die Füße etwas breiter setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße in Bodenkontakt lassen.
Prerequisites: Stoppsignal verstehen. Beide Füße in Bodenkontakt lassen.
Fallback: Die Füße etwas breiter setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Weight shift on a painted line
Summary: Balance in a staggered stance
Purpose: Balance in a staggered stance
Setup: On level grippy ground place one foot just ahead of the other on a painted line and open the arms sideways.
Starting position: On level grippy ground place one foot just ahead of the other on a painted line and open the arms sideways.
Ordered execution: 1. On level grippy ground place one foot just ahead of the other on a painted line and open the arms sideways.
2. Shift weight slowly onto the front foot, keeping the back toes on the line.
3. Shift back, place feet side by side and switch the lead foot.
Finish and reset: Shift back, place feet side by side and switch the lead foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look ahead; Keep both feet in contact with the ground
Quality criteria: Look ahead. Keep both feet in contact with the ground.
Common mistakes and corrections: Control is lost. → Look ahead. Widen the stance slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet in contact with the ground.
Prerequisites: Understand the stop signal. Keep both feet in contact with the ground.
Fallback: Widen the stance slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Keep the entire painted stripe completely flat on the ground, no raised surface or equipment. Both shoes on this stripe in frames 1 and 2, then side by side in frame 3.'),
  ('named/grove/hugopen-v1.png','2b9aeb5ef8f5d81fc145c4836940056234ee2131ddc676127ff90f88255a0edf',2172,724,'chest and front of shoulder stretch micro','iDGtjyi','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9489ee4e-1ac8-48bb-ab9b-5f870d6d23b0

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Schultern umarmen und Ellenbogen öffnen
Summary: Die Schulterblätter bewusst bewegen
Purpose: Die Schulterblätter bewusst bewegen
Setup: Aufrecht mit Platz zu beiden Seiten stehen, Arme locker hängen lassen.
Starting position: Aufrecht mit Platz zu beiden Seiten stehen, Arme locker hängen lassen.
Ordered execution: 1. Aufrecht mit Platz zu beiden Seiten stehen, Arme locker hängen lassen.
2. Die Hände locker auf die jeweils andere Schulter legen und die Ellenbogen vor der Brust annähern.
3. Die Hände lösen und die gebeugten Arme seitlich öffnen, dann beim Umarmen die Armfolge wechseln.
Finish and reset: Die Hände lösen und die gebeugten Arme seitlich öffnen, dann beim Umarmen die Armfolge wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern locker lassen; Die Arme ohne Schwung öffnen
Quality criteria: Die Schultern locker lassen. Die Arme ohne Schwung öffnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern locker lassen. Nur die Oberarme berühren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Arme ohne Schwung öffnen.
Prerequisites: Stoppsignal verstehen. Die Arme ohne Schwung öffnen.
Fallback: Nur die Oberarme berühren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Self-hug and bent-arm opening
Summary: Move the shoulder blades deliberately
Purpose: Move the shoulder blades deliberately
Setup: Stand tall with space on either side and arms resting down.
Starting position: Stand tall with space on either side and arms resting down.
Ordered execution: 1. Stand tall with space on either side and arms resting down.
2. Rest each hand lightly on the opposite shoulder and bring the elbows closer in front of the chest.
3. Release the hands and open the bent arms out to the sides, then switch the upper arm on the next hug.
Finish and reset: Release the hands and open the bent arms out to the sides, then switch the upper arm on the next hug.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax the shoulders; Open the arms without swinging
Quality criteria: Relax the shoulders. Open the arms without swinging.
Common mistakes and corrections: Control is lost. → Relax the shoulders. Just touch the upper arms.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Open the arms without swinging.
Prerequisites: Understand the stop signal. Open the arms without swinging.
Fallback: Just touch the upper arms
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/grove/wallglide-v1.png','0f2518be1b641bcf26baeaaff1cff6e9b645b6a080c4afb0cd92d3fcd8a25962',2172,724,'high style scapula push-up','gMyx3Qn','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: adab7aa7-ff72-42b3-9159-b341fbe93f48

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Drücken / Push

German exercise reference
Name: Schulterblätter an der Wand bewegen
Summary: Die Schultern bei langen Armen vor und zurück bewegen
Purpose: Die Schultern bei langen Armen vor und zurück bewegen
Setup: Vor einer festen Wand stehen und beide Handflächen auf Schulterhöhe anlegen, Arme lang lassen.
Starting position: Vor einer festen Wand stehen und beide Handflächen auf Schulterhöhe anlegen, Arme lang lassen.
Ordered execution: 1. Vor einer festen Wand stehen und beide Handflächen auf Schulterhöhe anlegen, Arme lang lassen.
2. Den Brustkorb mit langen Armen ein kleines Stück zur Wand gleiten lassen.
3. Die Wand sanft wegdrücken, bis sich die Schulterblätter etwas voneinander entfernen.
Finish and reset: Die Wand sanft wegdrücken, bis sich die Schulterblätter etwas voneinander entfernen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Verlängerung des Rückens halten; Die Ellenbogen nicht durchdrücken
Quality criteria: Den Kopf in Verlängerung des Rückens halten. Die Ellenbogen nicht durchdrücken.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Verlängerung des Rückens halten. Näher an die Wand treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Ellenbogen nicht durchdrücken.
Prerequisites: Stoppsignal verstehen. Die Ellenbogen nicht durchdrücken.
Fallback: Näher an die Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing wall shoulder blade glide
Summary: Move the shoulders forward and back with long arms
Purpose: Move the shoulders forward and back with long arms
Setup: Stand facing a solid wall with palms against it at shoulder height and arms long.
Starting position: Stand facing a solid wall with palms against it at shoulder height and arms long.
Ordered execution: 1. Stand facing a solid wall with palms against it at shoulder height and arms long.
2. Let the chest glide slightly towards the wall while keeping the arms long.
3. Gently push the wall away until the shoulder blades spread a little.
Finish and reset: Gently push the wall away until the shoulder blades spread a little.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the back; Avoid locking the elbows
Quality criteria: Keep the head in line with the back. Avoid locking the elbows.
Common mistakes and corrections: Control is lost. → Keep the head in line with the back. Stand closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid locking the elbows.
Prerequisites: Understand the stop signal. Avoid locking the elbows.
Fallback: Stand closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view. Elbows remain long in every frame. This small movement is at the shoulder blades, no bending into a wall push-up.'),
  ('named/grove/onerow-v1.png','b3c5c8f0a1b97664995233b48d928390a915f5648f8f36a77eda97961cc8eceb',2172,724,'one arm towel row','1773','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aceca7f8-99c9-4c3f-93d9-1339a0ee7628

Category and type: mobility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiger Ruderzug ohne Last mit Handstütz
Summary: Eine Armbewegung bei ruhigem Rumpf üben
Purpose: Eine Armbewegung bei ruhigem Rumpf üben
Setup: Im kleinen Schrittstand links vorne leicht vorbeugen, linke Hand am linken Oberschenkel abstützen, rechte Hand hängen lassen.
Starting position: Im kleinen Schrittstand links vorne leicht vorbeugen, linke Hand am linken Oberschenkel abstützen, rechte Hand hängen lassen.
Ordered execution: 1. Im kleinen Schrittstand links vorne leicht vorbeugen, linke Hand am linken Oberschenkel abstützen, rechte Hand hängen lassen.
2. Den rechten Ellenbogen eng am Körper zurückziehen, bis die leere Hand neben den Rippen ist.
3. Den Arm langsam sinken lassen, aufrichten und die Seite wechseln.
Finish and reset: Den Arm langsam sinken lassen, aufrichten und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten; Die Brust nicht aufdrehen
Quality criteria: Den Rücken lang halten. Die Brust nicht aufdrehen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten. Im aufrechten Stand ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Brust nicht aufdrehen.
Prerequisites: Stoppsignal verstehen. Die Brust nicht aufdrehen.
Fallback: Im aufrechten Stand ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported single-arm row rehearsal without load
Summary: Practise one arm moving with a steady trunk
Purpose: Practise one arm moving with a steady trunk
Setup: Step the left foot slightly forward, hinge a little, rest the left hand on the left thigh and let the empty right hand hang.
Starting position: Step the left foot slightly forward, hinge a little, rest the left hand on the left thigh and let the empty right hand hang.
Ordered execution: 1. Step the left foot slightly forward, hinge a little, rest the left hand on the left thigh and let the empty right hand hang.
2. Draw the right elbow back close to the body until the hand is beside the ribs.
3. Lower the arm slowly, stand tall and change sides.
Finish and reset: Lower the arm slowly, stand tall and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long back; Avoid rotating the chest
Quality criteria: Keep a long back. Avoid rotating the chest.
Common mistakes and corrections: Control is lost. → Keep a long back. Rehearse standing upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid rotating the chest.
Prerequisites: Understand the stop signal. Avoid rotating the chest.
Fallback: Rehearse standing upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Three-quarter view of the right side. The athlete''s left hand stays on the left thigh as support, while only the empty right hand rows in frame 2. Show the lowering phase still hinged in frame 3.'),
  ('named/grove/boxstand-v1.png','9e5c562762e7d6031f6d4ce6d186de78994c2b484dd0df82d7d5d44d7c5577c4',2172,724,'potty squat','3119','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8676383a-6b94-4d34-86e1-9ce04b0d9073

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Aufstehen und Hinsetzen / Sit to Stand, Kniebeuge / Squat

German exercise reference
Name: Von der Box aufstehen und leise hinsetzen
Summary: Aufstehen und Hinsetzen ohne Schwung verbinden
Purpose: Aufstehen und Hinsetzen ohne Schwung verbinden
Setup: Auf einer standfesten Box sitzen, beide Füße voll aufsetzen und die Arme vorstrecken.
Starting position: Auf einer standfesten Box sitzen, beide Füße voll aufsetzen und die Arme vorstrecken.
Ordered execution: 1. Auf einer standfesten Box sitzen, beide Füße voll aufsetzen und die Arme vorstrecken.
2. Den Oberkörper etwas nach vorne neigen und über beide Füße zum Stand aufrichten.
3. Die Hüfte zurückführen und wieder ruhig auf der Box Platz nehmen.
Finish and reset: Die Hüfte zurückführen und wieder ruhig auf der Box Platz nehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie in Fußrichtung führen; Nur eine rutschfeste Box mit passender Sitzhöhe nutzen
Quality criteria: Knie in Fußrichtung führen. Nur eine rutschfeste Box mit passender Sitzhöhe nutzen.
Common mistakes and corrections: Kontrolle geht verloren. → Knie in Fußrichtung führen. Die Hände an den Oberschenkeln abstützen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur eine rutschfeste Box mit passender Sitzhöhe nutzen.
Prerequisites: Stoppsignal verstehen. Nur eine rutschfeste Box mit passender Sitzhöhe nutzen.
Fallback: Die Hände an den Oberschenkeln abstützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Stand up from a box and sit softly
Summary: Stand and sit without momentum
Purpose: Stand and sit without momentum
Setup: Sit on a stable box with both feet flat and arms reaching forward.
Starting position: Sit on a stable box with both feet flat and arms reaching forward.
Ordered execution: 1. Sit on a stable box with both feet flat and arms reaching forward.
2. Lean the trunk slightly forward and stand tall through both feet.
3. Send hips back and sit gently on the box again.
Finish and reset: Send hips back and sit gently on the box again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over toes; Use a non-slip box at a suitable sitting height
Quality criteria: Track knees over toes. Use a non-slip box at a suitable sitting height.
Common mistakes and corrections: Control is lost. → Track knees over toes. Rest hands on the thighs for support.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a non-slip box at a suitable sitting height.
Prerequisites: Understand the stop signal. Use a non-slip box at a suitable sitting height.
Fallback: Rest hands on the thighs for support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view. Show exactly three poses, seated on the box, standing straight with box behind legs, seated again. Same rectangular seat-height box stays put on the ground in all three panels.'),
  ('named/grove/shouldersweep-v1.png','c2274eda09ed3e41eaad0e40535c8638c81d40821d664e95641e6b4eed4a83f9',2172,724,'rear deltoid stretch','0669','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ffc00b34-635b-4fbc-8a1b-43f9761b0849

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Arm locker vor der Brust vorbeiführen
Summary: Die Schulter aktiv und ohne Zug bewegen
Purpose: Die Schulter aktiv und ohne Zug bewegen
Setup: Hüftbreit stehen und den rechten Arm locker nach vorne anheben, die linke Hand bleibt an der Hüfte.
Starting position: Hüftbreit stehen und den rechten Arm locker nach vorne anheben, die linke Hand bleibt an der Hüfte.
Ordered execution: 1. Hüftbreit stehen und den rechten Arm locker nach vorne anheben, die linke Hand bleibt an der Hüfte.
2. Den rechten Arm ohne Hilfe sanft vor der Brust nach links führen.
3. Den Arm zurück zur Mitte führen und absenken, dann links wiederholen.
Finish and reset: Den Arm zurück zur Mitte führen und absenken, dann links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulter unten lassen; Nicht mit der anderen Hand ziehen
Quality criteria: Die Schulter unten lassen. Nicht mit der anderen Hand ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulter unten lassen. Den Arm tiefer führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht mit der anderen Hand ziehen.
Prerequisites: Stoppsignal verstehen. Nicht mit der anderen Hand ziehen.
Fallback: Den Arm tiefer führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unassisted arm sweep across the chest
Summary: Move the shoulder actively without pulling
Purpose: Move the shoulder actively without pulling
Setup: Stand hip-width and lift the right arm comfortably forward, with the left hand resting on the hip.
Starting position: Stand hip-width and lift the right arm comfortably forward, with the left hand resting on the hip.
Ordered execution: 1. Stand hip-width and lift the right arm comfortably forward, with the left hand resting on the hip.
2. Sweep the right arm gently to the left across the chest without assistance.
3. Return to centre and lower the arm, then repeat on the left.
Finish and reset: Return to centre and lower the arm, then repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulder down; Do not pull with the other hand
Quality criteria: Keep the shoulder down. Do not pull with the other hand.
Common mistakes and corrections: Control is lost. → Keep the shoulder down. Keep the arm lower.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull with the other hand.
Prerequisites: Understand the stop signal. Do not pull with the other hand.
Fallback: Keep the arm lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front view. The arm from viewer left moves toward viewer right in panel 2. The hand on viewer right stays on the hip throughout.'),
  ('named/grove/elbowfold-v1.png','fc547a3b0ea9d2da3f26e57d3c8144b403e308d1dcd2f19055145392332941bd',2048,768,'triceps stretch','0817','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e8150c6-a145-4836-b774-49b1daa34300

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Bizeps / Biceps, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Ellenbogen über Kopf ohne Nachdrücken beugen
Summary: Den Ellenbogen über Kopf aktiv bewegen
Purpose: Den Ellenbogen über Kopf aktiv bewegen
Setup: Aufrecht stehen und den rechten Arm bequem nach oben heben, die linke Hand bleibt an der Hüfte.
Starting position: Aufrecht stehen und den rechten Arm bequem nach oben heben, die linke Hand bleibt an der Hüfte.
Ordered execution: 1. Aufrecht stehen und den rechten Arm bequem nach oben heben, die linke Hand bleibt an der Hüfte.
2. Den rechten Ellenbogen langsam beugen und die Hand locker hinter den Kopf führen.
3. Den Arm nach oben strecken und absenken, dann die Seite wechseln.
Finish and reset: Den Arm nach oben strecken und absenken, dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang lassen; Nur so hoch heben wie angenehm
Quality criteria: Den Rücken lang lassen. Nur so hoch heben wie angenehm.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang lassen. Den Ellenbogen vor der Brust beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so hoch heben wie angenehm.
Prerequisites: Stoppsignal verstehen. Nur so hoch heben wie angenehm.
Fallback: Den Ellenbogen vor der Brust beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unassisted overhead elbow bend
Summary: Move the elbow actively overhead
Purpose: Move the elbow actively overhead
Setup: Stand tall and lift the right arm comfortably overhead, left hand resting on the hip.
Starting position: Stand tall and lift the right arm comfortably overhead, left hand resting on the hip.
Ordered execution: 1. Stand tall and lift the right arm comfortably overhead, left hand resting on the hip.
2. Bend the right elbow slowly and let the hand move loosely behind the head.
3. Straighten the arm upwards and lower it, then change sides.
Finish and reset: Straighten the arm upwards and lower it, then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long back; Raise the arm only as high as comfortable
Quality criteria: Keep a long back. Raise the arm only as high as comfortable.
Common mistakes and corrections: Control is lost. → Keep a long back. Bend the elbow in front of the chest.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Raise the arm only as high as comfortable.
Prerequisites: Understand the stop signal. Raise the arm only as high as comfortable.
Fallback: Bend the elbow in front of the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front view. Show the athlete''s own right arm on viewer left, straight up in 1, bent overhead with hand behind head in 2 and back up in 3. Other hand stays on hip.'),
  ('named/grove/staggerraise-v1.png','9bef37ef276ee0061093f35cb1cbc8fcea3d9f981c999d5a459a165e99f423f4',2172,724,'bodyweight standing calf raise','1373','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a2fb04ae-d4e7-4bce-8d84-d19c6804e0aa

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Balancieren / Balance

German exercise reference
Name: Wadenheben im kleinen Schrittstand
Summary: Im versetzten Stand beide Fersen gleichmäßig anheben
Purpose: Im versetzten Stand beide Fersen gleichmäßig anheben
Setup: Mit beiden Händen eine feste Wand berühren und den rechten Fuß eine halbe Fußlänge vor den linken stellen.
Starting position: Mit beiden Händen eine feste Wand berühren und den rechten Fuß eine halbe Fußlänge vor den linken stellen.
Ordered execution: 1. Mit beiden Händen eine feste Wand berühren und den rechten Fuß eine halbe Fußlänge vor den linken stellen.
2. Beide Fersen langsam anheben, die Fußballen bleiben fest am Boden.
3. Beide Fersen leise absetzen und danach den vorderen Fuß wechseln.
Finish and reset: Beide Fersen leise absetzen und danach den vorderen Fuß wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Die Knöchel nicht nach außen kippen
Quality criteria: Den Oberkörper aufrecht halten. Die Knöchel nicht nach außen kippen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Die Füße nebeneinander stellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Knöchel nicht nach außen kippen.
Prerequisites: Stoppsignal verstehen. Die Knöchel nicht nach außen kippen.
Fallback: Die Füße nebeneinander stellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Staggered wall calf raise
Summary: Raise both heels evenly in a staggered stance
Purpose: Raise both heels evenly in a staggered stance
Setup: Touch a solid wall with both hands and place the right foot half a foot length ahead of the left.
Starting position: Touch a solid wall with both hands and place the right foot half a foot length ahead of the left.
Ordered execution: 1. Touch a solid wall with both hands and place the right foot half a foot length ahead of the left.
2. Slowly lift both heels with the balls of both feet firmly grounded.
3. Lower both heels quietly and then swap the lead foot.
Finish and reset: Lower both heels quietly and then swap the lead foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright; Avoid rolling the ankles outwards
Quality criteria: Stay upright. Avoid rolling the ankles outwards.
Common mistakes and corrections: Control is lost. → Stay upright. Start with feet side by side.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid rolling the ankles outwards.
Prerequisites: Understand the stop signal. Avoid rolling the ankles outwards.
Fallback: Start with feet side by side
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view, shoes staggered on flat ground half a shoe apart. Frame 2 both heels rise at once; no step or block.'),
  ('named/grove/wallwide-v1.png','22858b339f14c196f7e9e3e50189c803ecb9641941c6ad7989e3b42865523bef',2172,724,'push-up (wall) v. 2','0658','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9b06927c-7a9d-4556-b5ed-2abe58dd6866

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wandliegestütz mit etwas breiterer Handstellung
Summary: Bei etwas breiterer Handstellung gleichmäßig drücken
Purpose: Bei etwas breiterer Handstellung gleichmäßig drücken
Setup: Hände auf Schulterhöhe etwas mehr als schulterbreit an eine feste Wand legen und einen kleinen Schritt zurücktreten.
Starting position: Hände auf Schulterhöhe etwas mehr als schulterbreit an eine feste Wand legen und einen kleinen Schritt zurücktreten.
Ordered execution: 1. Hände auf Schulterhöhe etwas mehr als schulterbreit an eine feste Wand legen und einen kleinen Schritt zurücktreten.
2. Beide Arme beugen und den geraden Körper zur Wand neigen, Ellenbogen schräg nach unten führen.
3. Mit beiden Händen gleichmäßig zurückdrücken, die Füße bleiben stehen.
Finish and reset: Mit beiden Händen gleichmäßig zurückdrücken, die Füße bleiben stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper als Einheit bewegen; Die Ellenbogen unter Schulterhöhe lassen
Quality criteria: Den Körper als Einheit bewegen. Die Ellenbogen unter Schulterhöhe lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper als Einheit bewegen. Näher an die Wand treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Ellenbogen unter Schulterhöhe lassen.
Prerequisites: Stoppsignal verstehen. Die Ellenbogen unter Schulterhöhe lassen.
Fallback: Näher an die Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slightly wider wall push-up
Summary: Press evenly with hands slightly wider apart
Purpose: Press evenly with hands slightly wider apart
Setup: Set palms at shoulder height just beyond shoulder width on a solid wall and take a small step back.
Starting position: Set palms at shoulder height just beyond shoulder width on a solid wall and take a small step back.
Ordered execution: 1. Set palms at shoulder height just beyond shoulder width on a solid wall and take a small step back.
2. Bend both arms to lean the straight body towards the wall, elbows angled down.
3. Press back evenly through both hands with the feet still.
Finish and reset: Press back evenly through both hands with the feet still.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move the body as a unit; Keep elbows below shoulder height
Quality criteria: Move the body as a unit. Keep elbows below shoulder height.
Common mistakes and corrections: Control is lost. → Move the body as a unit. Step closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep elbows below shoulder height.
Prerequisites: Understand the stop signal. Keep elbows below shoulder height.
Fallback: Step closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Rear three-quarter view to show the distance between hands on a plain wall clearly. Both hands remain on wall in all frames.'),
  ('named/grove/boxtap-v1.png','c697cd155d5f0da623f63e4ac725f24dcdea272c523dda071f677b3390c24816',2172,724,'intermediate style kneeling plank tap shoulder (male)','tuIZFDt','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 285fc3d7-35a6-4476-8228-d8ac86ab047a

Category and type: core; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Schultertippen im schrägen Stütz an der Box
Summary: Den Rumpf beim Wechsel der Stützhand ruhig halten
Purpose: Den Rumpf beim Wechsel der Stützhand ruhig halten
Setup: Beide Hände auf eine feste rutschfreie Box setzen und mit hüftbreiten Füßen in den schrägen Stütz zurücktreten.
Starting position: Beide Hände auf eine feste rutschfreie Box setzen und mit hüftbreiten Füßen in den schrägen Stütz zurücktreten.
Ordered execution: 1. Beide Hände auf eine feste rutschfreie Box setzen und mit hüftbreiten Füßen in den schrägen Stütz zurücktreten.
2. Mit der rechten Hand die linke Schulter antippen, die linke Hand bleibt auf der Box.
3. Die rechte Hand wieder aufsetzen, stabilisieren und danach die Seite wechseln.
Finish and reset: Die rechte Hand wieder aufsetzen, stabilisieren und danach die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper lang halten; Bei wackelnder Box sofort stoppen
Quality criteria: Den Körper lang halten. Bei wackelnder Box sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper lang halten. Nur eine Hand kurz entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei wackelnder Box sofort stoppen.
Prerequisites: Stoppsignal verstehen. Bei wackelnder Box sofort stoppen.
Fallback: Nur eine Hand kurz entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline shoulder tap on a box
Summary: Keep the trunk still when changing supporting hands
Purpose: Keep the trunk still when changing supporting hands
Setup: Plant both palms on a fixed non-slip box and step back into an incline plank with feet hip-width apart.
Starting position: Plant both palms on a fixed non-slip box and step back into an incline plank with feet hip-width apart.
Ordered execution: 1. Plant both palms on a fixed non-slip box and step back into an incline plank with feet hip-width apart.
2. Tap the left shoulder with the right hand, keeping the left hand on the box.
3. Replace the right hand, steady yourself and then switch sides.
Finish and reset: Replace the right hand, steady yourself and then switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long body line; Stop immediately if the box moves
Quality criteria: Keep a long body line. Stop immediately if the box moves.
Common mistakes and corrections: Control is lost. → Keep a long body line. Just unweight one hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop immediately if the box moves.
Prerequisites: Understand the stop signal. Stop immediately if the box moves.
Fallback: Just unweight one hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front oblique view facing the athlete over the box. In frame 2 the hand from viewer LEFT crosses to the shoulder at viewer RIGHT. The other palm remains on top of the box. Frames 1 and 3 both palms on the box.'),
  ('named/grove/lungehold-v1.png','066d336a0f8dce4abe8afd033dae46d0d3d99c6a012003ef9918bd9877965228',2172,724,'fierce style forward lunge (male)','iqH55N8','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0d506b36-db56-4c4b-865a-f630cba031ac

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Ausfallschritt mit Rückkehr in den Einbeinstand
Summary: Den Rückweg aus dem Ausfallschritt abbremsen
Purpose: Den Rückweg aus dem Ausfallschritt abbremsen
Setup: Aufrecht stehen und die Arme seitlich öffnen, vor und neben dem Körper Platz lassen.
Starting position: Aufrecht stehen und die Arme seitlich öffnen, vor und neben dem Körper Platz lassen.
Ordered execution: 1. Aufrecht stehen und die Arme seitlich öffnen, vor und neben dem Körper Platz lassen.
2. Mit rechts einen kurzen Ausfallschritt nach vorne machen und beide Knie leicht beugen.
3. Über den rechten Fuß zurückdrücken und den rechten Fuß neben dem linken kurz schweben lassen, dann absetzen und wechseln.
Finish and reset: Über den rechten Fuß zurückdrücken und den rechten Fuß neben dem linken kurz schweben lassen, dann absetzen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße auf zwei Spuren führen; Das Standknie in Fußrichtung halten
Quality criteria: Die Füße auf zwei Spuren führen. Das Standknie in Fußrichtung halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße auf zwei Spuren führen. Bei der Rückkehr beide Füße absetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Standknie in Fußrichtung halten.
Prerequisites: Stoppsignal verstehen. Das Standknie in Fußrichtung halten.
Fallback: Bei der Rückkehr beide Füße absetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward lunge to a balance stop
Summary: Brake the return from a forward lunge
Purpose: Brake the return from a forward lunge
Setup: Stand tall with arms out to the sides and room ahead and on either side.
Starting position: Stand tall with arms out to the sides and room ahead and on either side.
Ordered execution: 1. Stand tall with arms out to the sides and room ahead and on either side.
2. Step into a short right forward lunge with a small bend in both knees.
3. Press back from the right foot and briefly hover it beside the left foot before setting it down and switching sides.
Finish and reset: Press back from the right foot and briefly hover it beside the left foot before setting it down and switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet on two tracks; Track the supporting knee over the foot
Quality criteria: Keep feet on two tracks. Track the supporting knee over the foot.
Common mistakes and corrections: Control is lost. → Keep feet on two tracks. Put both feet down on return.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track the supporting knee over the foot.
Prerequisites: Understand the stop signal. Track the supporting knee over the foot.
Fallback: Put both feet down on return
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front view, arms out sideways. In panel 2 the foot on viewer LEFT is forward. Panel 3 is the balance stop, weight on viewer RIGHT leg, left side of the image shows free shoe just off ground beside the other ankle.'),
  ('named/grove/elbowbox-v1.png','9dc966f35ccc5e154458d74a5afb37a3f7ac7f8601ab9fc62140b4c0a3f1f2ad',2172,724,'incline close-grip push-up','0490','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8fd9eb48-4e11-43d8-99c3-20779442df0a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz an der Box mit engem Ellenbogenweg
Summary: Beim Drücken die Ellenbogen dicht am Körper führen
Purpose: Beim Drücken die Ellenbogen dicht am Körper führen
Setup: Hände schulterbreit vollständig auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
Starting position: Hände schulterbreit vollständig auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
Ordered execution: 1. Hände schulterbreit vollständig auf eine feste rutschfreie Box setzen und in den schrägen Stütz zurücktreten.
2. Die Brust etwas zur Box senken und beide Ellenbogen dicht neben den Rippen nach hinten führen.
3. Über beide Hände wieder hochdrücken und dann zur Box herantreten.
Finish and reset: Über beide Hände wieder hochdrücken und dann zur Box herantreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Mit dem Gesicht Abstand zur Kante halten
Quality criteria: Schultern tief lassen. Mit dem Gesicht Abstand zur Kante halten.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. An einer festen Wand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Mit dem Gesicht Abstand zur Kante halten.
Prerequisites: Stoppsignal verstehen. Mit dem Gesicht Abstand zur Kante halten.
Fallback: An einer festen Wand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tucked-elbow box push-up
Summary: Keep the elbows near the ribs during the press
Purpose: Keep the elbows near the ribs during the press
Setup: Plant palms fully on a fixed non-slip box at shoulder width and step back into an incline plank.
Starting position: Plant palms fully on a fixed non-slip box at shoulder width and step back into an incline plank.
Ordered execution: 1. Plant palms fully on a fixed non-slip box at shoulder width and step back into an incline plank.
2. Lower the chest a little towards the box and bend both elbows back close to the ribs.
3. Press back up through both hands and then step towards the box.
Finish and reset: Press back up through both hands and then step towards the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax the shoulders; Keep the face clear of the edge
Quality criteria: Relax the shoulders. Keep the face clear of the edge.
Common mistakes and corrections: Control is lost. → Relax the shoulders. Practise on a solid wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the face clear of the edge.
Prerequisites: Understand the stop signal. Keep the face clear of the edge.
Fallback: Practise on a solid wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view of the box. In the middle panel both elbows go backwards close to the sides. Final panel is the top incline plank.'),
  ('named/grove/heelbridge-v1.png','ea91a4b55308556cfd913df067841d1b5dd547e8a9d03c208b10e10c230c9f2e',2172,724,'low glute bridge on floor','3013','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a4becacd-333a-42c0-abac-eedf87e87c50

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kleine Beckenbrücke auf den Fersen
Summary: Das Becken mit Druck über die Fersen anheben
Purpose: Das Becken mit Druck über die Fersen anheben
Setup: Auf einer Matte in Rückenlage beide Knie beugen und die Fersen bei angehobenen Fußspitzen aufsetzen.
Starting position: Auf einer Matte in Rückenlage beide Knie beugen und die Fersen bei angehobenen Fußspitzen aufsetzen.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Knie beugen und die Fersen bei angehobenen Fußspitzen aufsetzen.
2. Die Fersen in die Matte drücken und das Becken ein kleines Stück anheben, Arme bleiben am Boden.
3. Das Becken langsam ablegen und die Fußspitzen entspannen.
Finish and reset: Das Becken langsam ablegen und die Fußspitzen entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie parallel halten; Den Kopf ruhig auf der Matte lassen
Quality criteria: Die Knie parallel halten. Den Kopf ruhig auf der Matte lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie parallel halten. Die Füße ganz aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Kopf ruhig auf der Matte lassen.
Prerequisites: Stoppsignal verstehen. Den Kopf ruhig auf der Matte lassen.
Fallback: Die Füße ganz aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low heel-supported bridge
Summary: Lift the hips by pressing through the heels
Purpose: Lift the hips by pressing through the heels
Setup: Lie on a mat with knees bent and heels planted, toes lifted off the mat.
Starting position: Lie on a mat with knees bent and heels planted, toes lifted off the mat.
Ordered execution: 1. Lie on a mat with knees bent and heels planted, toes lifted off the mat.
2. Press heels down and lift the hips a short way with arms on the ground.
3. Lower hips slowly and relax the toes.
Finish and reset: Lower hips slowly and relax the toes.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees parallel; Keep the head resting on the mat
Quality criteria: Keep knees parallel. Keep the head resting on the mat.
Common mistakes and corrections: Control is lost. → Keep knees parallel. Plant both feet flat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the head resting on the mat.
Prerequisites: Understand the stop signal. Keep the head resting on the mat.
Fallback: Plant both feet flat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side profile. In frame 2 both heels stay on the mat, toes clearly elevated in 1 and 2. In frame 3 toes relax.'),
  ('named/grove/bridgeopen-v1.png','7a1dab5717f232d9c307e9a58e269d963979e6466408ec8cdffc3faf88c38b5d',2172,724,'twist hip lift','1466','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2901abd7-bfd7-4f45-aaf7-1c3b26d06bff

Category and type: core; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Knie in der kleinen Brücke öffnen
Summary: Bei einer Beinbewegung das Becken stabil halten
Purpose: Bei einer Beinbewegung das Becken stabil halten
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und das Becken leicht anheben, die Arme liegen seitlich am Boden.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und das Becken leicht anheben, die Arme liegen seitlich am Boden.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und das Becken leicht anheben, die Arme liegen seitlich am Boden.
2. Das rechte Knie etwas nach außen öffnen, das linke Knie bleibt ruhig und das Becken waagerecht.
3. Das Knie zurück zur Mitte führen, das Becken ablegen und danach die Seite wechseln.
Finish and reset: Das Knie zurück zur Mitte führen, das Becken ablegen und danach die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße am Boden lassen; Das Becken nicht verdrehen
Quality criteria: Beide Füße am Boden lassen. Das Becken nicht verdrehen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße am Boden lassen. Das Knie mit abgelegtem Becken öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Becken nicht verdrehen.
Prerequisites: Stoppsignal verstehen. Das Becken nicht verdrehen.
Fallback: Das Knie mit abgelegtem Becken öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small knee opening in a low bridge
Summary: Steady the pelvis while one leg moves
Purpose: Steady the pelvis while one leg moves
Setup: Lie on a mat with both feet planted, arms on the ground and hips raised a little.
Starting position: Lie on a mat with both feet planted, arms on the ground and hips raised a little.
Ordered execution: 1. Lie on a mat with both feet planted, arms on the ground and hips raised a little.
2. Let the right knee open out slightly while the left knee stays still and the pelvis stays level.
3. Return the knee to centre, lower the hips and then switch sides.
Finish and reset: Return the knee to centre, lower the hips and then switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet down; Avoid twisting the pelvis
Quality criteria: Keep both feet down. Avoid twisting the pelvis.
Common mistakes and corrections: Control is lost. → Keep both feet down. Open the knee with hips down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid twisting the pelvis.
Prerequisites: Understand the stop signal. Avoid twisting the pelvis.
Fallback: Open the knee with hips down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: View from the feet. Frame 1 both knees bent with both feet planted, pelvis a bit above the mat. In frame 2 only the knee on viewer LEFT inclines outwards. Frame 3 both knees upright with the hips resting down.'),
  ('named/grove/longbridge-v1.png','ad514678b73f72490cd97b78ac416d9592d1b2f773be7b26e3e04f8989ec1bdf',2172,724,'single leg bridge with outstretched leg','3645','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 600d9c4a-8918-4583-8823-cb502ddd57fe

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke mit langem Bein auf der Ferse
Summary: Die Last mit zwei ungleich aufgestellten Beinen verteilen
Purpose: Die Last mit zwei ungleich aufgestellten Beinen verteilen
Setup: In Rückenlage auf der Matte den linken Fuß nah am Gesäß aufstellen, das rechte Bein mit der Ferse am Boden lang ausstrecken.
Starting position: In Rückenlage auf der Matte den linken Fuß nah am Gesäß aufstellen, das rechte Bein mit der Ferse am Boden lang ausstrecken.
Ordered execution: 1. In Rückenlage auf der Matte den linken Fuß nah am Gesäß aufstellen, das rechte Bein mit der Ferse am Boden lang ausstrecken.
2. Über den linken Fuß das Becken wenig anheben, die rechte Ferse berührt weiter die Matte.
3. Das Becken langsam senken und danach die Beinstellung tauschen.
Finish and reset: Das Becken langsam senken und danach die Beinstellung tauschen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken waagerecht halten; Den Kopf auf der Matte lassen
Quality criteria: Das Becken waagerecht halten. Den Kopf auf der Matte lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken waagerecht halten. Beide Füße nah am Gesäß aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Kopf auf der Matte lassen.
Prerequisites: Stoppsignal verstehen. Den Kopf auf der Matte lassen.
Fallback: Beide Füße nah am Gesäß aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Staggered bridge with long heel contact
Summary: Share the load between legs in different positions
Purpose: Share the load between legs in different positions
Setup: Lie on a mat with the left foot planted close to the hips and the right leg long with heel on the ground.
Starting position: Lie on a mat with the left foot planted close to the hips and the right leg long with heel on the ground.
Ordered execution: 1. Lie on a mat with the left foot planted close to the hips and the right leg long with heel on the ground.
2. Press through the left foot to lift hips slightly while the right heel stays on the mat.
3. Lower the hips slowly and then change leg positions.
Finish and reset: Lower the hips slowly and then change leg positions.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Leave head resting on the mat
Quality criteria: Keep hips level. Leave head resting on the mat.
Common mistakes and corrections: Control is lost. → Keep hips level. Plant both feet near the hips.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Leave head resting on the mat.
Prerequisites: Understand the stop signal. Leave head resting on the mat.
Fallback: Plant both feet near the hips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side profile. The near right leg is always flat with its heel resting on the ground far from the hips, the other knee is bent and foot planted close to the hips. Only the hips lift in frame 2.'),
  ('named/grove/oneleglift-v1.png','999a8a98c5ed91df9a51df1f1bc0430226501545549e62b45f3b145c6933ed34',2172,724,'lying leg-hip raise','0865','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e0ddaacf-276d-4177-9dca-58502b7b80d2

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Ein langes Bein in Rückenlage anheben
Summary: Ein Bein bei ruhigem Becken anheben
Purpose: Ein Bein bei ruhigem Becken anheben
Setup: In Rückenlage auf der Matte den linken Fuß aufstellen, das rechte Bein lang ablegen und die Arme neben den Körper legen.
Starting position: In Rückenlage auf der Matte den linken Fuß aufstellen, das rechte Bein lang ablegen und die Arme neben den Körper legen.
Ordered execution: 1. In Rückenlage auf der Matte den linken Fuß aufstellen, das rechte Bein lang ablegen und die Arme neben den Körper legen.
2. Das rechte Bein ein kleines Stück anheben, der linke Fuß bleibt stehen.
3. Die rechte Ferse sanft ablegen und die Seite wechseln.
Finish and reset: Die rechte Ferse sanft ablegen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf liegen lassen; Bei abhebendem Rücken die Bewegung verkleinern
Quality criteria: Den Kopf liegen lassen. Bei abhebendem Rücken die Bewegung verkleinern.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf liegen lassen. Das rechte Knie etwas beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei abhebendem Rücken die Bewegung verkleinern.
Prerequisites: Stoppsignal verstehen. Bei abhebendem Rücken die Bewegung verkleinern.
Fallback: Das rechte Knie etwas beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single straight-leg lift on the back
Summary: Raise one leg while keeping the pelvis still
Purpose: Raise one leg while keeping the pelvis still
Setup: Lie on a mat with left foot planted, right leg resting long and arms beside the body.
Starting position: Lie on a mat with left foot planted, right leg resting long and arms beside the body.
Ordered execution: 1. Lie on a mat with left foot planted, right leg resting long and arms beside the body.
2. Lift the long right leg a short distance with the left foot still planted.
3. Rest the right heel gently down and switch sides.
Finish and reset: Rest the right heel gently down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head down; Reduce the range if the back lifts
Quality criteria: Rest the head down. Reduce the range if the back lifts.
Common mistakes and corrections: Control is lost. → Rest the head down. Bend the right knee slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Reduce the range if the back lifts.
Prerequisites: Understand the stop signal. Reduce the range if the back lifts.
Fallback: Bend the right knee slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side profile with athlete''s head toward image left, feet toward image right. Nearest visible leg is straight throughout, rising just a small distance in frame 2. Far knee always bent with that foot grounded.'),
  ('named/grove/chesttap-v1.png','0e7764d6e9d801b8373d79bf709a8a3ff7ac567902310aa4e2e197aded085d4e',2172,724,'chest tap push-up (male)','3216','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c38a6f80-901e-4984-b228-73b8fdba9df7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit Brusttippen im oberen Stütz
Summary: Erst nach dem Hochdrücken eine Hand lösen
Purpose: Erst nach dem Hochdrücken eine Hand lösen
Setup: Auf griffigem Boden in den hohen Stütz gehen, die Füße etwas breiter als die Hüften setzen.
Starting position: Auf griffigem Boden in den hohen Stütz gehen, die Füße etwas breiter als die Hüften setzen.
Ordered execution: 1. Auf griffigem Boden in den hohen Stütz gehen, die Füße etwas breiter als die Hüften setzen.
2. Beide Arme beugen und die Brust kontrolliert absenken, beide Hände bleiben am Boden.
3. Wieder hochdrücken, im stabilen hohen Stütz mit der rechten Hand die Brustmitte antippen, die Hand aufsetzen und danach wechseln.
Finish and reset: Wieder hochdrücken, im stabilen hohen Stütz mit der rechten Hand die Brustmitte antippen, die Hand aufsetzen und danach wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken ruhig halten; Nur ganz oben eine Hand lösen
Quality criteria: Das Becken ruhig halten. Nur ganz oben eine Hand lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken ruhig halten. Mit beiden Knien am Boden üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur ganz oben eine Hand lösen.
Prerequisites: Stoppsignal verstehen. Nur ganz oben eine Hand lösen.
Fallback: Mit beiden Knien am Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with a chest tap at the top
Summary: Lift a hand only after pressing back up
Purpose: Lift a hand only after pressing back up
Setup: Set a high plank on grippy ground with feet slightly wider than the hips.
Starting position: Set a high plank on grippy ground with feet slightly wider than the hips.
Ordered execution: 1. Set a high plank on grippy ground with feet slightly wider than the hips.
2. Bend both arms to lower the chest under control, keeping both hands on the ground.
3. Press back up, steady the high plank, tap the centre of the chest with the right hand, replace it and then alternate.
Finish and reset: Press back up, steady the high plank, tap the centre of the chest with the right hand, replace it and then alternate.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips still; Only lift a hand at the very top
Quality criteria: Keep hips still. Only lift a hand at the very top.
Common mistakes and corrections: Control is lost. → Keep hips still. Practise with both knees down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only lift a hand at the very top.
Prerequisites: Understand the stop signal. Only lift a hand at the very top.
Fallback: Practise with both knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front view from the head end. Frame 2 both hands clearly planted on the ground. Frame 3 high plank on one straight arm on viewer right while the hand from viewer left touches the middle of the chest.'),
  ('named/grove/walkout-v1.png','8df3a144758873de74789bc717196496f987027d826eac1b2f7549fe33d01cd9',2172,724,'jack burpee','0501','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c2644ba4-40f9-45e7-9213-181420c4758c

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat, Gehen / Walk

German exercise reference
Name: Schrittburpee an der Box ohne Sprung
Summary: Zwischen Stand und schrägem Stütz wechseln
Purpose: Zwischen Stand und schrägem Stütz wechseln
Setup: Vor einer festen rutschfreien Box stehen, hinter den Füßen Platz lassen und beide Hände auf die Box setzen.
Starting position: Vor einer festen rutschfreien Box stehen, hinter den Füßen Platz lassen und beide Hände auf die Box setzen.
Ordered execution: 1. Vor einer festen rutschfreien Box stehen, hinter den Füßen Platz lassen und beide Hände auf die Box setzen.
2. Mit den Füßen einzeln zurücktreten, bis der Körper im schrägen Stütz lang ist.
3. Einzeln zur Box vorsteigen, dann die Hände lösen und aufrecht hinstellen.
Finish and reset: Einzeln zur Box vorsteigen, dann die Hände lösen und aufrecht hinstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Wechsel ohne Sprung machen; Die Box vor dem Start auf festen Stand prüfen
Quality criteria: Den Wechsel ohne Sprung machen. Die Box vor dem Start auf festen Stand prüfen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Wechsel ohne Sprung machen. Nur einen Fuß zurücksetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Box vor dem Start auf festen Stand prüfen.
Prerequisites: Stoppsignal verstehen. Die Box vor dem Start auf festen Stand prüfen.
Fallback: Nur einen Fuß zurücksetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Step-back burpee on a box without a jump
Summary: Move between standing and an incline plank
Purpose: Move between standing and an incline plank
Setup: Stand facing a fixed non-slip box with room behind the feet and place both hands on the box.
Starting position: Stand facing a fixed non-slip box with room behind the feet and place both hands on the box.
Ordered execution: 1. Stand facing a fixed non-slip box with room behind the feet and place both hands on the box.
2. Step back one foot at a time until the body forms a long incline plank.
3. Step back in one foot at a time, then release the hands and stand tall.
Finish and reset: Step back in one foot at a time, then release the hands and stand tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Step without jumping; Check the box is secure before starting
Quality criteria: Step without jumping. Check the box is secure before starting.
Common mistakes and corrections: Control is lost. → Step without jumping. Step back with one foot only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the box is secure before starting.
Prerequisites: Understand the stop signal. Check the box is secure before starting.
Fallback: Step back with one foot only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view. Same fixed waist-high box. Panel 1 bent at hips with both hands on the box near feet. Panel 2 feet further back and body a straight incline. Panel 3 standing next to the box hands down.'),
  ('named/grove/diagonaltouch-v1.png','7001e95da1edcfe4faf8c12d584f090fbd575573ae8ea5d55a20734faf515acb',2172,724,'elbow-to-knee','0443','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 985f6952-876a-4fe3-8fe4-8b75fe86f158

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Schulter und Gegenknie in Rückenlage annähern
Summary: Ein Knie bei kleiner Rumpfdrehung heranführen
Purpose: Ein Knie bei kleiner Rumpfdrehung heranführen
Setup: Auf der Matte in Rückenlage die Füße aufstellen und die Arme locker vor der Brust kreuzen.
Starting position: Auf der Matte in Rückenlage die Füße aufstellen und die Arme locker vor der Brust kreuzen.
Ordered execution: 1. Auf der Matte in Rückenlage die Füße aufstellen und die Arme locker vor der Brust kreuzen.
2. Die rechte Schulter leicht anheben und das linke Knie annähern, der rechte Fuß bleibt stehen.
3. Schulter und Fuß wieder ablegen und dann die Seite wechseln.
Finish and reset: Schulter und Fuß wieder ablegen und dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Keinen Kontakt erzwingen
Quality criteria: Den Nacken lang lassen. Keinen Kontakt erzwingen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Nur das Knie anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keinen Kontakt erzwingen.
Prerequisites: Stoppsignal verstehen. Keinen Kontakt erzwingen.
Fallback: Nur das Knie anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Opposite shoulder and knee curl
Summary: Bring one knee in during a small trunk rotation
Purpose: Bring one knee in during a small trunk rotation
Setup: Lie on a mat with feet flat, knees bent and arms loosely crossed over the chest.
Starting position: Lie on a mat with feet flat, knees bent and arms loosely crossed over the chest.
Ordered execution: 1. Lie on a mat with feet flat, knees bent and arms loosely crossed over the chest.
2. Lift the right shoulder slightly and draw the left knee closer while the right foot stays planted.
3. Rest the shoulder and foot back down and then switch sides.
Finish and reset: Rest the shoulder and foot back down and then switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Never force contact
Quality criteria: Keep the neck long. Never force contact.
Common mistakes and corrections: Control is lost. → Keep the neck long. Lift just the knee.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never force contact.
Prerequisites: Understand the stop signal. Never force contact.
Fallback: Lift just the knee
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Front view from the feet. Panel 2 athlete''s left bent knee on viewer RIGHT is raised up toward the opposite shoulder while the other foot stays planted. Fold both arms on chest throughout.'),
  ('named/grove/splitplank-v1.png','e7b91b642c94a08026f12978f01420cd093f6cffc8e5b17369608397e7e294ac',2172,724,'side bridge v. 2','0705','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2297d892-3112-40ec-84ad-4302dc6bbf70

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitstütz mit versetzten Füßen
Summary: Den Rumpf auf zwei Fußkanten stabilisieren
Purpose: Den Rumpf auf zwei Fußkanten stabilisieren
Setup: Auf der Matte links seitlich auf den Unterarm stützen, Ellenbogen unter der Schulter, Beine lang und den rechten Fuß knapp vor den linken stellen.
Starting position: Auf der Matte links seitlich auf den Unterarm stützen, Ellenbogen unter der Schulter, Beine lang und den rechten Fuß knapp vor den linken stellen.
Ordered execution: 1. Auf der Matte links seitlich auf den Unterarm stützen, Ellenbogen unter der Schulter, Beine lang und den rechten Fuß knapp vor den linken stellen.
2. Die Hüfte anheben, bis Beine und Rumpf eine Linie bilden, die rechte Hand liegt an der Hüfte.
3. Die Hüfte kontrolliert ablegen und dann die Seite wechseln.
Finish and reset: Die Hüfte kontrolliert ablegen und dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße am Boden lassen; Nicht in die Stützschulter sinken
Quality criteria: Beide Füße am Boden lassen. Nicht in die Stützschulter sinken.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße am Boden lassen. Das untere Knie gebeugt absetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht in die Stützschulter sinken.
Prerequisites: Stoppsignal verstehen. Nicht in die Stützschulter sinken.
Fallback: Das untere Knie gebeugt absetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forearm side plank with staggered feet
Summary: Stabilise the trunk on two foot edges
Purpose: Stabilise the trunk on two foot edges
Setup: Lie on the left forearm on a mat with elbow under shoulder, legs long and the right foot just in front of the left.
Starting position: Lie on the left forearm on a mat with elbow under shoulder, legs long and the right foot just in front of the left.
Ordered execution: 1. Lie on the left forearm on a mat with elbow under shoulder, legs long and the right foot just in front of the left.
2. Lift hips until legs and trunk form a line with the right hand on the hip.
3. Lower hips under control and then change sides.
Finish and reset: Lower hips under control and then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet down; Avoid sinking into the supporting shoulder
Quality criteria: Keep both feet down. Avoid sinking into the supporting shoulder.
Common mistakes and corrections: Control is lost. → Keep both feet down. Rest the bent lower knee down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid sinking into the supporting shoulder.
Prerequisites: Understand the stop signal. Avoid sinking into the supporting shoulder.
Fallback: Rest the bent lower knee down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Essential: the two shoes must be separated by a visible gap of about one shoe length on the ground, NEVER STACKED, NEVER OVERLAPPING. Show the feet from a three-quarter view from the foot end so one shoe is in foreground, one behind, and both touch the mat in every frame. Left forearm planted under shoulder. Hips down, hips lifted to a straight side plank, hips down. Right hand rests on hip.'),
  ('named/grove/seatfold-v1.png','79997985d0e82e5e6ec5cafdb6e4951a17177e41366d4ba78164b7db39843301',2172,724,'chair leg extended stretch with modified','fF6GKVh','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cb4c7565-a12b-49da-a93f-1514d80884b1

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Beide Fersen im Sitz vor die Box stellen
Summary: Die Beinrückseiten mit langer Wirbelsäule dehnen
Purpose: Die Beinrückseiten mit langer Wirbelsäule dehnen
Setup: Auf einer standfesten niedrigen Box sitzen und die Hände auf beide Oberschenkel legen.
Starting position: Auf einer standfesten niedrigen Box sitzen und die Hände auf beide Oberschenkel legen.
Ordered execution: 1. Auf einer standfesten niedrigen Box sitzen und die Hände auf beide Oberschenkel legen.
2. Beide Fersen nach vorne schieben, die Knie weich lassen und mit langem Rücken leicht aus der Hüfte vorbeugen.
3. Wieder aufrichten und beide Füße flach aufstellen.
Finish and reset: Wieder aufrichten und beide Füße flach aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände nur auflegen; Nicht an den Füßen ziehen
Quality criteria: Die Hände nur auflegen. Nicht an den Füßen ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände nur auflegen. Die Knie mehr beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht an den Füßen ziehen.
Prerequisites: Stoppsignal verstehen. Nicht an den Füßen ziehen.
Fallback: Die Knie mehr beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-heel hamstring stretch on a box
Summary: Stretch both backs of the thighs with a long spine
Purpose: Stretch both backs of the thighs with a long spine
Setup: Sit on a solid low box and rest hands on both thighs.
Starting position: Sit on a solid low box and rest hands on both thighs.
Ordered execution: 1. Sit on a solid low box and rest hands on both thighs.
2. Slide both heels forward, keep knees soft and tip slightly forward from the hips with a long back.
3. Sit tall and plant both feet flat again.
Finish and reset: Sit tall and plant both feet flat again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest hands lightly; Do not pull on the feet
Quality criteria: Rest hands lightly. Do not pull on the feet.
Common mistakes and corrections: Control is lost. → Rest hands lightly. Bend knees more.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull on the feet.
Prerequisites: Understand the stop signal. Do not pull on the feet.
Fallback: Bend knees more
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view. In 2 BOTH heels are far forward, resting on the ground, knees still slightly bent, hands on thighs. In 1 and 3 feet are flat directly under knees.'),
  ('named/grove/lookside-v1.png','490a086446efbedd3714d2ec2061ea413dee0fe7c99febec2a9628c7144b2de5',2172,724,'side push neck stretch','0716','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5bf94484-6a0b-418d-ae5a-acd15eded3a3

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Nacken / Neck, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: Im Stand zur Seite schauen
Summary: Den Kopf ohne Handdruck ruhig drehen
Purpose: Den Kopf ohne Handdruck ruhig drehen
Setup: Aufrecht stehen, Schultern entspannen und die Hände an den Hüften lassen.
Starting position: Aufrecht stehen, Schultern entspannen und die Hände an den Hüften lassen.
Ordered execution: 1. Aufrecht stehen, Schultern entspannen und die Hände an den Hüften lassen.
2. Den Kopf ein kleines Stück nach rechts drehen, die Nase bleibt auf gleicher Höhe.
3. Wieder geradeaus schauen und dann langsam nach links drehen.
Finish and reset: Wieder geradeaus schauen und dann langsam nach links drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb nach vorne richten; Nur im angenehmen Bereich drehen
Quality criteria: Den Brustkorb nach vorne richten. Nur im angenehmen Bereich drehen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb nach vorne richten. Nur den Blick zur Seite führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur im angenehmen Bereich drehen.
Prerequisites: Stoppsignal verstehen. Nur im angenehmen Bereich drehen.
Fallback: Nur den Blick zur Seite führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Gentle standing head turn
Summary: Turn the head gently without hand pressure
Purpose: Turn the head gently without hand pressure
Setup: Stand tall, relax the shoulders and keep hands on the hips.
Starting position: Stand tall, relax the shoulders and keep hands on the hips.
Ordered execution: 1. Stand tall, relax the shoulders and keep hands on the hips.
2. Turn the head a little to the right, keeping the nose at the same height.
3. Look forward again and then slowly turn to the left.
Finish and reset: Look forward again and then slowly turn to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep chest facing forward; Turn only within a comfortable range
Quality criteria: Keep chest facing forward. Turn only within a comfortable range.
Common mistakes and corrections: Control is lost. → Keep chest facing forward. Move just the eyes sideways.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Turn only within a comfortable range.
Prerequisites: Understand the stop signal. Turn only within a comfortable range.
Fallback: Move just the eyes sideways
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Full front view, hands on hips in all panels, torso and shoulders face directly forward throughout. Frame 1 look ahead. In 2 nose points toward viewer LEFT and in 3 toward viewer RIGHT.'),
  ('named/grove/stepline-v1.png','ebbddae3f82dd7e77c4c70ff034f234f88d8f08c25563cde19a093b0037b5444',2172,724,'forward lunge (male) with bench','Ql4g5s8','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 858a3418-a4a9-4e0d-9885-6f5d7ed9dd0a

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Über die Linie in den kurzen Ausfallschritt
Summary: Die Schrittlänge an einer Bodenmarkierung steuern
Purpose: Die Schrittlänge an einer Bodenmarkierung steuern
Setup: Kurz vor einer gemalten Querlinie stehen, Füße hüftbreit und Hände an den Hüften.
Starting position: Kurz vor einer gemalten Querlinie stehen, Füße hüftbreit und Hände an den Hüften.
Ordered execution: 1. Kurz vor einer gemalten Querlinie stehen, Füße hüftbreit und Hände an den Hüften.
2. Den rechten Fuß knapp über die Linie setzen und beide Knie leicht beugen, der linke Fuß bleibt dahinter.
3. Den rechten Fuß wieder hinter die Linie stellen und danach links beginnen.
Finish and reset: Den rechten Fuß wieder hinter die Linie stellen und danach links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Das vordere Knie in Fußrichtung führen
Quality criteria: Den Oberkörper aufrecht halten. Das vordere Knie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Nur die Linie antippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das vordere Knie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Das vordere Knie in Fußrichtung führen.
Fallback: Nur die Linie antippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short lunge over a painted line
Summary: Control stride length with a ground marking
Purpose: Control stride length with a ground marking
Setup: Stand just behind a painted crosswise line with feet hip-width and hands on hips.
Starting position: Stand just behind a painted crosswise line with feet hip-width and hands on hips.
Ordered execution: 1. Stand just behind a painted crosswise line with feet hip-width and hands on hips.
2. Step just across the line with the right foot and bend both knees slightly with the left foot still behind the line.
3. Return the right foot behind the line and then lead left.
Finish and reset: Return the right foot behind the line and then lead left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay tall; Track the front knee over the foot
Quality criteria: Stay tall. Track the front knee over the foot.
Common mistakes and corrections: Control is lost. → Stay tall. Just tap the line.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track the front knee over the foot.
Prerequisites: Understand the stop signal. Track the front knee over the foot.
Fallback: Just tap the line
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side profile facing right. A single flat painted line across path under the feet. Frame 2 one shoe across the painted line, one behind, no jumping. Both feet behind line in 1 and 3.'),
  ('named/grove/heelshift-v1.png','016909dc5eaeee1b21d2112955ad0b7b15e3f2357db1c5b91855d3fa1e8b200b',1774,887,'one leg donkey calf raise','1386','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4a0428d2-da13-43bd-aa50-4482d7893210

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Balancieren / Balance

German exercise reference
Name: Beidbeinig hoch und auf einem Fuß absenken
Summary: Das Absenken einer Ferse kontrollieren
Purpose: Das Absenken einer Ferse kontrollieren
Setup: Beide Hände an eine feste Wand legen und die Füße hüftbreit aufstellen.
Starting position: Beide Hände an eine feste Wand legen und die Füße hüftbreit aufstellen.
Ordered execution: 1. Beide Hände an eine feste Wand legen und die Füße hüftbreit aufstellen.
2. Beide Fersen anheben und oben den rechten Fuß knapp vom Boden lösen.
3. Die linke Ferse langsam absenken, rechts wieder auftreten und die Seite wechseln.
Finish and reset: Die linke Ferse langsam absenken, rechts wieder auftreten und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Nur mit sicherem Halt auf ebenem Boden üben
Quality criteria: Den Oberkörper aufrecht halten. Nur mit sicherem Halt auf ebenem Boden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Auf beiden Füßen absenken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Halt auf ebenem Boden üben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Halt auf ebenem Boden üben.
Fallback: Auf beiden Füßen absenken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-foot rise and single-heel lowering
Summary: Control the descent on one calf
Purpose: Control the descent on one calf
Setup: Place both hands on a stable wall with feet hip-width apart.
Starting position: Place both hands on a stable wall with feet hip-width apart.
Ordered execution: 1. Place both hands on a stable wall with feet hip-width apart.
2. Rise on both forefeet and just lift the right foot clear at the top.
3. Lower the left heel slowly, set the right foot down and switch sides.
Finish and reset: Lower the left heel slowly, set the right foot down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk tall; Only practise on level ground with firm support
Quality criteria: Keep the trunk tall. Only practise on level ground with firm support.
Common mistakes and corrections: Control is lost. → Keep the trunk tall. Lower on both feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only practise on level ground with firm support.
Prerequisites: Understand the stop signal. Only practise on level ground with firm support.
Fallback: Lower on both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Rear three-quarter view. Panel 2 both heels up, right shoe floats clear and left forefoot supports. In panel 3 left heel descends to ground, right shoe hovering. Both hands on wall.'),
  ('named/grove/bridgehold-v1.png','7b9b14fd0788bb1aa6417339beceff98c6d6149131799e17d32d0fd76b05badd',2172,724,'rear decline bridge','0668','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b186176b-d833-4046-9031-214642b9b41e

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke für einen ruhigen Atemzug
Summary: Bei gehaltener Hüfte ruhig weiteratmen
Purpose: Bei gehaltener Hüfte ruhig weiteratmen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und die Arme neben dem Körper ablegen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und die Arme neben dem Körper ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und die Arme neben dem Körper ablegen.
2. Die Hüfte anheben und für einen ruhigen Atemzug oben halten, beide Füße bleiben flach am Boden.
3. Das Becken langsam wieder auf die Matte senken.
Finish and reset: Das Becken langsam wieder auf die Matte senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie parallel halten; Den Kopf auf der Matte lassen
Quality criteria: Die Knie parallel halten. Den Kopf auf der Matte lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie parallel halten. Die Hüfte nur wenig anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Kopf auf der Matte lassen.
Prerequisites: Stoppsignal verstehen. Den Kopf auf der Matte lassen.
Fallback: Die Hüfte nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Glute bridge held for one breath
Summary: Keep breathing while holding the hips steady
Purpose: Keep breathing while holding the hips steady
Setup: Lie on a mat with knees bent, both feet planted and arms at the sides.
Starting position: Lie on a mat with knees bent, both feet planted and arms at the sides.
Ordered execution: 1. Lie on a mat with knees bent, both feet planted and arms at the sides.
2. Raise the hips and hold for one calm breath with both feet flat on the mat.
3. Lower the hips slowly back to the mat.
Finish and reset: Lower the hips slowly back to the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees parallel; Keep the head resting down
Quality criteria: Keep knees parallel. Keep the head resting down.
Common mistakes and corrections: Control is lost. → Keep knees parallel. Lift the hips just a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the head resting down.
Prerequisites: Understand the stop signal. Keep the head resting down.
Fallback: Lift the hips just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/grove/kneepress-v1.png','b47eba54305f430cf4ffcf4a761c252a5549bb9bd320822bb0378d0cc4c74df6',2172,724,'flexion leg sit up (bent knee)','0456','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 81b4e618-d8b6-44a0-9b31-9708aae259d1

Category and type: core; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Hände und Oberschenkel sanft gegeneinander drücken
Summary: Den Bauch bei ruhigem Kopf anspannen
Purpose: Den Bauch bei ruhigem Kopf anspannen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und den Kopf ablegen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und den Kopf ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und den Kopf ablegen.
2. Die Knie nacheinander über die Hüften heben und mit beiden Händen sanft gegen die Vorderseite der Oberschenkel drücken.
3. Die Hände lösen und die Füße einzeln wieder absetzen.
Finish and reset: Die Hände lösen und die Füße einzeln wieder absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ruhig weiteratmen; Den Rücken nicht ins Hohlkreuz ziehen
Quality criteria: Ruhig weiteratmen. Den Rücken nicht ins Hohlkreuz ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Ruhig weiteratmen. Nur eine Hand gegen einen Oberschenkel drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Rücken nicht ins Hohlkreuz ziehen.
Prerequisites: Stoppsignal verstehen. Den Rücken nicht ins Hohlkreuz ziehen.
Fallback: Nur eine Hand gegen einen Oberschenkel drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine palm to thigh press
Summary: Brace the trunk with the head resting down
Purpose: Brace the trunk with the head resting down
Setup: Lie on a mat with knees bent, feet flat and head resting down.
Starting position: Lie on a mat with knees bent, feet flat and head resting down.
Ordered execution: 1. Lie on a mat with knees bent, feet flat and head resting down.
2. Raise knees one at a time above the hips and gently press both palms against the fronts of the thighs.
3. Release the hands and set feet down one at a time.
Finish and reset: Release the hands and set feet down one at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep breathing freely; Avoid arching the back
Quality criteria: Keep breathing freely. Avoid arching the back.
Common mistakes and corrections: Control is lost. → Keep breathing freely. Press one palm against one thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid arching the back.
Prerequisites: Understand the stop signal. Avoid arching the back.
Fallback: Press one palm against one thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view: panel 2 both knees bent 90 degrees, shins parallel to floor. Both arms reaching from shoulders to knees, palms pressing on front of thighs just above knees. Head resting on mat throughout.'),
  ('named/grove/triwall-v1.png','d53a8927a2d1665aa0911df206f75eec0c4f7eec4942ecb407a99bb2dfd7bd79',2112,744,'bodyweight kneeling triceps extension','1771','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 08dec7c0-a559-40a8-9306-c96f88182f40

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Vom Unterarmstütz an der Wand auf die Hände drücken
Summary: Die Ellenbogen bei stabilem Körper strecken
Purpose: Die Ellenbogen bei stabilem Körper strecken
Setup: Beide Unterarme aufrecht an die feste Wand legen, Hände über den Ellenbogen und Füße etwas zurücksetzen.
Starting position: Beide Unterarme aufrecht an die feste Wand legen, Hände über den Ellenbogen und Füße etwas zurücksetzen.
Ordered execution: 1. Beide Unterarme aufrecht an die feste Wand legen, Hände über den Ellenbogen und Füße etwas zurücksetzen.
2. Die Handflächen an der Wand lassen und die Ellenbogen strecken, bis sich die Unterarme lösen.
3. Beide Ellenbogen langsam beugen und die Unterarme wieder anlegen.
Finish and reset: Beide Ellenbogen langsam beugen und die Unterarme wieder anlegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände parallel lassen; Bei wegrutschenden Händen sofort stoppen
Quality criteria: Die Hände parallel lassen. Bei wegrutschenden Händen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände parallel lassen. Näher an die Wand treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei wegrutschenden Händen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Bei wegrutschenden Händen sofort stoppen.
Fallback: Näher an die Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall forearm press to palms
Summary: Extend the elbows with a steady trunk
Purpose: Extend the elbows with a steady trunk
Setup: Rest both forearms vertically on a solid wall with hands above elbows and feet a little back.
Starting position: Rest both forearms vertically on a solid wall with hands above elbows and feet a little back.
Ordered execution: 1. Rest both forearms vertically on a solid wall with hands above elbows and feet a little back.
2. Keep palms on the wall and extend the elbows to lift the forearms away.
3. Slowly bend both elbows and return both forearms to the wall.
Finish and reset: Slowly bend both elbows and return both forearms to the wall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hands parallel; Stop immediately if hands slip
Quality criteria: Keep hands parallel. Stop immediately if hands slip.
Common mistakes and corrections: Control is lost. → Keep hands parallel. Step closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop immediately if hands slip.
Prerequisites: Understand the stop signal. Stop immediately if hands slip.
Fallback: Step closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Pose clarification: Side view. In panels 1 and 3 forearms flat and vertical against a wall from hands to elbows, palms completely on wall, fingers pointing upward. Panel 2 palms stay planted high on same wall, elbows extend away from wall as body leans away.'),
  ('named/grove/narrowfloor-v1.png','cfd05e86c6c27cd247ba23782d17fe00e373b60fa44bbfc353a96d02f8693ff9',2172,724,'macro style close-grip push-up','VsopqcV','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e3ddac66-cd78-4398-9457-425aecfaafef

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enger Liegestütz im Zehenstütz
Summary: Mit körpernahen Ellenbogen vom Boden wegdrücken
Purpose: Mit körpernahen Ellenbogen vom Boden wegdrücken
Setup: Auf griffigem Boden in den hohen Stütz gehen, beide Hände knapp innerhalb der Schulterbreite aufsetzen.
Starting position: Auf griffigem Boden in den hohen Stütz gehen, beide Hände knapp innerhalb der Schulterbreite aufsetzen.
Ordered execution: 1. Auf griffigem Boden in den hohen Stütz gehen, beide Hände knapp innerhalb der Schulterbreite aufsetzen.
2. Die Arme beugen und den geraden Körper etwas senken, die Ellenbogen bleiben nah an den Rippen.
3. Über beide Hände gleichmäßig in den hohen Stütz zurückdrücken.
Finish and reset: Über beide Hände gleichmäßig in den hohen Stütz zurückdrücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Die Hüfte nicht durchhängen lassen
Quality criteria: Den Nacken lang halten. Die Hüfte nicht durchhängen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Die Knie aufsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Hüfte nicht durchhängen lassen.
Prerequisites: Stoppsignal verstehen. Die Hüfte nicht durchhängen lassen.
Fallback: Die Knie aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow-hand push-up on toes
Summary: Press away from the ground with elbows near the ribs
Purpose: Press away from the ground with elbows near the ribs
Setup: Set a high plank on grippy ground with both palms just inside shoulder width.
Starting position: Set a high plank on grippy ground with both palms just inside shoulder width.
Ordered execution: 1. Set a high plank on grippy ground with both palms just inside shoulder width.
2. Bend both arms to lower the straight body slightly with elbows near the ribs.
3. Press evenly through both hands to return to the high plank.
Finish and reset: Press evenly through both hands to return to the high plank.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Avoid sagging at the hips
Quality criteria: Keep the neck long. Avoid sagging at the hips.
Common mistakes and corrections: Control is lost. → Keep the neck long. Rest both knees down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid sagging at the hips.
Prerequisites: Understand the stop signal. Avoid sagging at the hips.
Fallback: Rest both knees down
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
INSERT INTO schema_migrations(version,name) VALUES (114,'bodyweight_progressions');
