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
SELECT 'flat-bench','Tragbare Flachbank mit durchgehender Auflage','Portable flat bench with full support',0
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key='flat-bench')
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name IN ('dumbbell lying supine biceps curl','dumbbell one arm prone curl','dumbbell lying pronation'));

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('dumbbell alternate biceps curl (with arm blaster)','4a30f15e9ae0dcfe5999c2edd9d5f7dc9321a7e307b70c9c8f766c0fc24439ce','2403','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell alternate seated hammer curl','e1cddfc778f3592b233e807a6d05afdb2d8ddfc6da0e2763c7a718e8ecda7726','1648','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell alternating seated bicep curl on exercise ball','ce5459d6d8308618eb22a5aedad347b171a868fee2778f87bdf5354b6a4a752d','1650','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell bicep curl with stork stance','612ba46876a87d041a29fe02fdd49adfa254c250984793245d7df679d3fd2a4c','1653','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell biceps curl reverse','40435aa7535bee1f9e4950cf726f6150efdb10d26d9c30756ac77ad992d4fd5d','1654','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell biceps curl v sit on bosu ball','1a301025baa3bddd08e1775e9e91658863651672ce99eb3c91d17dacc384fb61','1656','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell cross body hammer curl','6c80f423484acf97ec9a3183eb8a8f9bf368c9b1139fefe0932934f027644238','0298','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell finger curls','d01e071ccf42a6d455283cec22cd557977a220cab4a208be585f950b74afb327','1437','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell hammer curl with traditional','4ab565ec3dbb8e1153bf53e2bca0d1e7221852316a9b6c9ec8ab758f08b50de8','79AmJsI','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell hammer curls (with arm blaster)','08d81e1050c25545093f4c6dd638c64968cebe4161583db13252760f0e90d1ab','2402','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell high curl','6fc0b91aeea3076bd80f8245e5954cbeeb1e1b6951fa176a07c252f420566d4a','1664','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell kneeling bicep curl exercise ball','4f6cdf2bfe41c06bb3999b2ce0a166faa3e146e4ce4509cb17f0c272a130135c','1660','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying pronation','da728c673302d9fadceda78992e6dad93f163fc7cbfc0d42e41935d2180ffc19','0347','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying pronation on floor','6e2d2038d7e34a494ae857295924123b66ffb2138858462718fea094837299d8','2705','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying supination','54c9b1586d5ea923fe6b4ed08cd5e4daf826133a4b8b203bedb3c8f39c2d1dd6','0349','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying supination on floor','736fa485f53541ef19e3e6e792a8f70e9dedf7b436c4a6685327ec105c14044a','2706','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying supine biceps curl','6c9c602a138bf8305d775cd61dfa1553db337415ddbf08b7d9c48aed7acbfac5','0350','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying wide curl','82388a83752ea28e367dc7dc205c647589b2376562a23d026fdee2da1b868e98','1662','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm concentration curl (on stability ball)','5100a828af30ed5cd3e9d69c585b7732c4d8f522b1a5d0e6834bc295b78054d7','0353','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm prone curl','bf354deb391be1b005bef7198236de370afbb507fc3fd1350f5bd9dc76e74da7','1665','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm reverse spider curl','86ba63961ca75a306cfcdcc16b8a2e7e5155680687d2f3b52f837e2ffac8bc83','1667','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm seated bicep curl on exercise ball','1412139c9335c6ff6596a52bf867f0a2bd54d692089bbb68cc38364f71ed1aca','1668','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm seated hammer curl','c8aeb53bebb778ff27200691912bcaa3933dc5a8cf0d6ec05cf35758cc03d964','1669','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm seated neutral wrist curl','5dca490f8875bd985a2f0aabef96e902067f0656f7a906380f5a792b2a43ae45','1415','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm wrist curl','c6a0d7d02ac12baac64f81abc9c553bf16e118c9e5490704104eb945f6d093de','0358','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell over bench neutral wrist curl','eb6895ed6f01cf09080595b689eaf103eec680c64f4df9a61cb28e0efcc67a9b','0365','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell over bench one arm wrist curl - strength variation','cb507e3e53abfb9ea5d6d865743773e70fb745e60ea751e9c5beca93ad9eba3e','0367','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell over bench wrist curl','63c67db8e75e4f0c60b326639cccae3fdc4f8009a70e128d77962b92937e256e','0368','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell peacher hammer curl','b20249037ce62b3fc1b8eaeb9c4f3e7382beb5e51c78e2419f686d1f0e284202','0312','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell revers grip biceps curl','3b100ccea321991eb302f3ed58d904674ccac9a7c118dc2d922a2b8eea9c7843','0382','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse spider curl','7d697adc0f81ebe4509a188543fc44ab803ecac0d281ca9a19669d5458dd4635','1675','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated alternate hammer curl on exercise ball','92ebbf44bb45478324248d3aa3a56c865353a046a14b55459ec10197ee9fce77','1659','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated bicep curl','da5ffbad99d5e622f5203a7b46100bd8db8943d0f9ea305c3bc2567075ace433','0391','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated biceps curl (on stability ball)','0c957bed23dc53c42f448b391947d5dfeb81808dab2792c3c0d32be91664db20','0390','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated biceps curl to shoulder press','021af1d8314eadee2b1df2131a4033b3b93c8996681fa5107384cc83d0d603cc','3547','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated inner biceps curl','3dad7417fae9749aa98a304caaeb04c2590902daea4d1cbb77c121d8795b48fb','0393','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated neutral wrist curl','bf18d88809b78e873732ca6ed042a5cd97ed970b26fbd1c1e977d364225a975f','0397','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated one arm bicep curl on exercise ball with leg raised','f1b73c7c811e36198d32e88cd2a533c8a8199ce0d52cebc8fe9c279cf5b32e3d','1652','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated revers grip concentration curl','0ba48cc814b7a0c2187f08e1080ccb6912937b7e4ff30c6ae06ce4bc92d02171','0403','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing alternate hammer curl and press','51fb5ede435afc21ca3550b7595b2bc37072ec479b6b9fcd16b747583cb6af1d','3560','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing concentration curl','6d3cdf0bb7695539656fb0a7213ff6080b1f17cb69de228ffab43a8e1fdbe7c1','0297','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing one arm concentration curl','bbe601f2f56618a51f3734f8229e2d3904394697a02b5a429a318ff04ab0633d','0421','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing one arm reverse curl','98ad44ffb26451273b766e1ca7e039743ae947655fd1ca672ad24117f688ccfb','0425','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing reverse curl','e0aa892305001476e61dacfb07bc556d485eb7ca57d0702f93f1f81b4894130a','0429','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell waiter biceps curl','5872d152224870b8e59e51fff8da6b8b27bd22592b95336d744a323a8bef69a9','5201','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('intermediate style dumbbell preacher curl over exercise ball','81c8b0ab9651d876a67750e5e20decc8cd463f5660f21e9ff250e6cfa5b755c7','1673','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('biceps leg concentration curl','b54b8bc6ab4978044386e5834585a68da77420e9d20a5c450e8d4b33bde1b4c8',NULL,14,'box,external-dumbbell'),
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
  ('dumbbell biceps curl reverse','dumbbell revers grip biceps curl','Die Handflächen zeigen nach unten. Zwei Hanteln werden im Stand gleichzeitig bis zur Schulter gebeugt.'),
  ('dumbbell standing one arm reverse curl','dumbbell one arm reverse spider curl','Einarmiger Obergriff im aufrechten Stand. In beiden Anleitungen fehlt ein für die Bezeichnung Spider Curl typischer Aufbau.'),
  ('dumbbell standing reverse curl','dumbbell reverse spider curl','Beide Varianten stehen frei und behalten den neutralen Griff mit den Handflächen zum Körper bei.'),
  ('dumbbell standing biceps curl','dumbbell hammer curl with traditional','Die Hände drehen vor dem Beugen in den Untergriff. Danach folgt in beiden Sprachen ein gleichzeitiger Curl im Stand.'),
  ('dumbbell standing biceps curl','dumbbell hammer curls (with arm blaster)','Der Ablauf beginnt nach der Griffdrehung im Untergriff. Die Oberarmstütze kommt nur im Titel vor.'),
  ('dumbbell standing biceps curl','dumbbell high curl','Beim Beugen bis zur Schulter bleiben die Oberarme in der Ausgangsstellung. Es gibt keine separate hohe Armposition.'),
  ('dumbbell standing biceps curl','dumbbell peacher hammer curl','Keine Auflage oder Bank im Ablauf. Beide Hände drehen bereits vor dem Beugen nach vorne.'),
  ('dumbbell standing biceps curl','dumbbell waiter biceps curl','Beide Hände greifen je eine Kurzhantel mit Handflächen nach vorn. Eine einzelne Hantel auf den Handflächen kommt in den Schritten nicht vor.'),
  ('dumbbell one arm seated bicep curl on exercise ball','dumbbell seated one arm bicep curl on exercise ball with leg raised','Beide Anleitungen beginnen mit beiden Füßen am Boden und beschreiben den einarmigen Curl am Ball. Der im Titel genannte Beinheber fehlt.'),
  ('dumbbell lying supine biceps curl','dumbbell lying supination','Beidarmiger Curl auf der flachen Bank mit beiden Handflächen nach oben. Der Ablauf enthält keine zusätzliche Unterarmdrehung.'),
  ('dumbbell lying supine biceps curl','dumbbell lying wide curl','Der Ablauf beschreibt die gleiche Rückenlage auf der Bank und den gleichen Untergriff. Es fehlt jede Angabe zu einer veränderten Armweite.'),
  ('biceps leg concentration curl','dumbbell seated revers grip concentration curl','Einseitiger Curl im Sitzen mit dem Oberarm an der Oberschenkelinnenseite. Die Anleitungen nennen ausdrücklich die Handfläche nach oben trotz umgekehrter Griffangabe im Titel.')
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
  ('fingers','1437','dumbbell finger curls','d01e071ccf42a6d455283cec22cd557977a220cab4a208be585f950b74afb327',6,'warmup','skill','balance-agility','coordination,strength_endurance','brace','forearms-grip,upper-arms','unilateral','sagittal',1,'soft-play-ball','low','low','low'),
  ('reach','2705','dumbbell lying pronation on floor','6e2d2038d7e34a494ae857295924123b66ffb2138858462718fea094837299d8',9,'warmup','skill','balance-agility','coordination,strength_endurance','brace','shoulders,upper-back,core','bilateral','sagittal',1,'mat','low','low','low'),
  ('alternate','2403','dumbbell alternate biceps curl (with arm blaster)','4a30f15e9ae0dcfe5999c2edd9d5f7dc9321a7e307b70c9c8f766c0fc24439ce',14,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','alternating','sagittal',1,'external-dumbbell','low','medium','low'),
  ('toe','1653','dumbbell bicep curl with stork stance','612ba46876a87d041a29fe02fdd49adfa254c250984793245d7df679d3fd2a4c',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core,ankles-feet','alternating','sagittal',1,'external-dumbbell','low','medium','low'),
  ('reverse','1654','dumbbell biceps curl reverse','40435aa7535bee1f9e4950cf726f6150efdb10d26d9c30756ac77ad992d4fd5d',14,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('reverseone','0425','dumbbell standing one arm reverse curl','98ad44ffb26451273b766e1ca7e039743ae947655fd1ca672ad24117f688ccfb',14,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('hammer','0429','dumbbell standing reverse curl','e0aa892305001476e61dacfb07bc556d485eb7ca57d0702f93f1f81b4894130a',14,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('across','0298','dumbbell cross body hammer curl','6c80f423484acf97ec9a3183eb8a8f9bf368c9b1139fefe0932934f027644238',16,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','alternating','multiplanar',1,'external-dumbbell','low','medium','low'),
  ('leanhammer','0297','dumbbell standing concentration curl','6d3cdf0bb7695539656fb0a7213ff6080b1f17cb69de228ffab43a8e1fdbe7c1',16,'main','strength','strength','strength','pull,hinge','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('leanpalm','0421','dumbbell standing one arm concentration curl','bbe601f2f56618a51f3734f8229e2d3904394697a02b5a429a318ff04ab0633d',16,'main','strength','strength','strength','pull,hinge','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('altpress','3560','dumbbell standing alternate hammer curl and press','51fb5ede435afc21ca3550b7595b2bc37072ec479b6b9fcd16b747583cb6af1d',18,'main','strength','strength','strength','pull,push','biceps,shoulders,triceps,core','alternating','sagittal',1,'external-dumbbell','low','high','low'),
  ('seat','0391','dumbbell seated bicep curl','da5ffbad99d5e622f5203a7b46100bd8db8943d0f9ea305c3bc2567075ace433',14,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatalt','1648','dumbbell alternate seated hammer curl','e1cddfc778f3592b233e807a6d05afdb2d8ddfc6da0e2763c7a718e8ecda7726',14,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seathammer','1669','dumbbell one arm seated hammer curl','c8aeb53bebb778ff27200691912bcaa3933dc5a8cf0d6ec05cf35758cc03d964',14,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('inside','0393','dumbbell seated inner biceps curl','3dad7417fae9749aa98a304caaeb04c2590902daea4d1cbb77c121d8795b48fb',16,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('innerneutral','0397','dumbbell seated neutral wrist curl','bf18d88809b78e873732ca6ed042a5cd97ed970b26fbd1c1e977d364225a975f',16,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatpress','3547','dumbbell seated biceps curl to shoulder press','021af1d8314eadee2b1df2131a4033b3b93c8996681fa5107384cc83d0d603cc',18,'main','strength','strength','strength','pull,push','biceps,shoulders,triceps,core','bilateral','sagittal',1,'external-dumbbell,box','low','high','low'),
  ('palmup','1415','dumbbell one arm seated neutral wrist curl','5dca490f8875bd985a2f0aabef96e902067f0656f7a906380f5a792b2a43ae45',14,'main','strength','grip-rig','grip,strength','pull','forearms-grip,upper-arms','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('roll','0358','dumbbell one arm wrist curl','c6a0d7d02ac12baac64f81abc9c553bf16e118c9e5490704104eb945f6d093de',9,'warmup','skill','balance-agility','coordination,strength_endurance','pull','forearms-grip,upper-arms','unilateral','sagittal',1,'hand-towel,box','low','low','low'),
  ('palmdown','0367','dumbbell over bench one arm wrist curl - strength variation','cb507e3e53abfb9ea5d6d865743773e70fb745e60ea751e9c5beca93ad9eba3e',14,'main','strength','grip-rig','grip,strength','pull','forearms-grip,upper-arms','unilateral','sagittal',1,'external-dumbbell,box,mat','low','medium','low'),
  ('bothup','0368','dumbbell over bench wrist curl','63c67db8e75e4f0c60b326639cccae3fdc4f8009a70e128d77962b92937e256e',16,'main','strength','grip-rig','grip,strength','pull','forearms-grip,upper-arms','bilateral','sagittal',1,'external-dumbbell,box,mat','low','medium','low'),
  ('bolster','0365','dumbbell over bench neutral wrist curl','eb6895ed6f01cf09080595b689eaf103eec680c64f4df9a61cb28e0efcc67a9b',16,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','bilateral','sagittal',1,'external-dumbbell,box,mat','low','medium','low'),
  ('supine','2706','dumbbell lying supination on floor','736fa485f53541ef19e3e6e792a8f70e9dedf7b436c4a6685327ec105c14044a',16,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','bilateral','sagittal',1,'external-dumbbell,mat','low','medium','low'),
  ('flat','0350','dumbbell lying supine biceps curl','6c9c602a138bf8305d775cd61dfa1553db337415ddbf08b7d9c48aed7acbfac5',18,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','bilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('prone','1665','dumbbell one arm prone curl','bf354deb391be1b005bef7198236de370afbb507fc3fd1350f5bd9dc76e74da7',18,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','unilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('turn','0347','dumbbell lying pronation','da728c673302d9fadceda78992e6dad93f163fc7cbfc0d42e41935d2180ffc19',18,'main','strength','strength','strength','pull,rotate','forearms-grip,biceps,upper-arms','bilateral','multiplanar',1,'external-dumbbell,flat-bench','low','high','low'),
  ('dome','1656','dumbbell biceps curl v sit on bosu ball','1a301025baa3bddd08e1775e9e91658863651672ce99eb3c91d17dacc384fb61',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','bilateral','sagittal',1,'external-dumbbell,external-bosu-ball','low','medium','low'),
  ('ballalt','1650','dumbbell alternating seated bicep curl on exercise ball','ce5459d6d8308618eb22a5aedad347b171a868fee2778f87bdf5354b6a4a752d',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','alternating','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','medium','low'),
  ('ballhammer','1659','dumbbell seated alternate hammer curl on exercise ball','92ebbf44bb45478324248d3aa3a56c865353a046a14b55459ec10197ee9fce77',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','alternating','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','medium','low'),
  ('ballboth','0390','dumbbell seated biceps curl (on stability ball)','0c957bed23dc53c42f448b391947d5dfeb81808dab2792c3c0d32be91664db20',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','bilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','medium','low'),
  ('ballone','1668','dumbbell one arm seated bicep curl on exercise ball','1412139c9335c6ff6596a52bf867f0a2bd54d692089bbb68cc38364f71ed1aca',16,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','medium','low'),
  ('ballinner','0353','dumbbell one arm concentration curl (on stability ball)','5100a828af30ed5cd3e9d69c585b7732c4d8f522b1a5d0e6834bc295b78054d7',18,'main','strength','strength','strength','pull,balance','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','high','low'),
  ('kneel','1660','dumbbell kneeling bicep curl exercise ball','4f6cdf2bfe41c06bb3999b2ce0a166faa3e146e4ce4509cb17f0c272a130135c',18,'main','strength','strength','strength','pull,brace','biceps,forearms-grip,core','bilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall,mat','low','high','low'),
  ('kneelone','1673','intermediate style dumbbell preacher curl over exercise ball','81c8b0ab9651d876a67750e5e20decc8cd463f5660f21e9ff250e6cfa5b755c7',18,'main','strength','strength','strength','pull,brace','biceps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall,mat','low','high','low')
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
  ('fingers','de','Schaumstoffball mit den Fingern einrollen','Die Finger nacheinander einsetzen und das Handgelenk ruhig halten','Im Stand den rechten Unterarm auf der linken Hand ablegen. Ein kleiner weicher Schaumstoffball liegt bei nach oben offener Hand am Fingeransatz.','Den Ball mit den Fingern langsam zur Handmitte rollen, ohne ihn zu drücken.','Den Ball kontrolliert zum Fingeransatz zurückrollen und die Hand wechseln.','Die Handfläche bleibt oben','Nur einen gut greifbaren weichen Ball verwenden und bei Verkrampfung lockern','Die Finger ohne Ball bewegen','Den Ball in der Handmitte kurz anhalten'),
  ('fingers','en','Finger roll with a small foam ball','Move the fingers in sequence with a quiet wrist','Stand with the right forearm resting on the left hand. Place a small soft foam ball at the base of the fingers on the open upward-facing palm.','Use the fingers to roll the ball slowly towards the middle of the palm without squeezing.','Roll the ball back to the base of the fingers with control and switch hands.','Keep the palm up','Use only a soft ball that fits the hand and relax if the fingers cramp','Move the fingers without a ball','Pause the ball in the middle of the palm'),
  ('reach','de','Beide Arme in Bauchlage leicht anheben','Die Schultern beim langen Ausstrecken aktivieren','Auf dem Bauch auf einer Matte liegen, die Arme nach vorne ausstrecken und die Handflächen zur Matte drehen.','Die Arme lang machen und beide Hände nur wenig von der Matte abheben.','Die Hände wieder sanft ablegen und die Schultern entspannen.','Die Beine und die Brust bleiben liegen','Ohne Last üben und bei Spannung im Nacken die Hände am Boden lassen','Die Arme nur nach vorne schieben','Die Hände kurz über der Matte halten'),
  ('reach','en','Small prone lift with both arms extended','Activate the shoulders in a long reach','Lie face down on a mat with arms reaching forwards and palms facing the mat.','Lengthen both arms and lift the hands just clear of the mat.','Lower both hands gently and relax the shoulders.','Keep the legs and chest down','Use no added load and keep hands down if the neck tenses','Just slide the arms forward','Hold the hands briefly above the mat'),
  ('alternate','de','Kurzhantelcurl im Stand im Wechsel','Die Ellenbogen abwechselnd beugen und den Rumpf ruhig halten','Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und die Handflächen nach vorne drehen.','Die rechte Hantel zur Schulter führen und den linken Arm lang lassen.','Die rechte Hantel langsam senken und danach den linken Arm beugen.','Die Ellenbogen bleiben neben dem Körper','Nur mit sicherem Griff unter direkter Aufsicht üben und bei Schwung aus dem Rücken stoppen','Mit leeren Händen abwechseln','Die Rückkehr verlangsamen'),
  ('alternate','en','Alternating standing dumbbell curl','Flex the elbows in turn without rocking the trunk','Stand tall with a light dumbbell in each hand and turn the palms forward.','Curl the right weight towards the shoulder while keeping the left arm long.','Lower the right weight slowly and then bend the left arm.','Keep elbows beside the trunk','Require a secure grip and direct supervision and stop if the back swings','Alternate with empty hands','Slow the return'),
  ('toe','de','Kurzhantelcurl mit hinterer Zehenstütze','Beide Arme beugen und im versetzten Stand stabil bleiben','Mit je einer leichten Kurzhantel und den Handflächen nach vorne stehen. Die linken Zehen einen kleinen Schritt hinter dem rechten Fuß aufsetzen.','Beide Ellenbogen beugen und die Hanteln zu den Schultern führen. Der hintere Vorfuß bleibt am Boden.','Die Hanteln langsam senken und den Stand vor dem Wechsel schließen.','Das Becken bleibt waagerecht','Nur bei sicherem Schrittstand unter direkter Aufsicht üben und bei Wackeln beide Füße flach aufsetzen','Im Parallelstand üben','Am oberen Punkt kurz halten'),
  ('toe','en','Two-dumbbell curl with rear toe support','Bend both elbows while keeping a steady staggered stance','Stand with a light dumbbell in each hand and palms forward. Place the left toes a short step behind the right foot.','Bend both elbows and bring the weights to the shoulders. Keep the rear forefoot grounded.','Lower the weights slowly and bring the feet together before switching.','Keep the pelvis level','Require direct supervision and a stable staggered stance and plant both feet flat if unsteady','Practise with feet parallel','Hold briefly at the top'),
  ('reverse','de','Beidarmiger Kurzhantelcurl im Obergriff','Beim Beugen der Arme den Obergriff stabil halten','Im Stand zwei sehr leichte Kurzhanteln vor den Oberschenkeln halten, beide Handrücken zeigen nach vorne.','Beide Ellenbogen beugen und die Handrücken Richtung Schultern führen.','Die Hanteln langsam bis vor die Oberschenkel senken.','Die Handgelenke bleiben gerade','Nur unter direkter Aufsicht und mit sicherem Obergriff üben und bei abknickendem Handgelenk stoppen','Ohne Hanteln üben','Kurz auf halber Höhe halten'),
  ('reverse','en','Two-arm overhand dumbbell curl','Maintain an overhand grip during elbow flexion','Stand with two very light dumbbells in front of the thighs and the backs of both hands facing forward.','Bend both elbows and guide the backs of the hands towards the shoulders.','Lower the weights slowly to the front of the thighs.','Keep wrists straight','Require direct supervision and a secure overhand grip and stop if either wrist bends','Practise empty-handed','Pause briefly halfway'),
  ('reverseone','de','Einarmiger Kurzhantelcurl im Obergriff','Den Obergriff auf einer Seite stabilisieren','Aufrecht stehen und rechts eine sehr leichte Kurzhantel vor dem Oberschenkel halten. Der Handrücken zeigt nach vorne.','Den rechten Ellenbogen beugen und den Handrücken Richtung Schulter führen.','Die Hantel langsam senken und erst dann die Hand wechseln.','Die rechte Schulter bleibt tief','Nur unter direkter Aufsicht nach sicherem Obergriff ohne Last trainieren und bei Abknicken stoppen','Den Weg verkürzen','Die Hantel langsamer senken'),
  ('reverseone','en','Single-arm overhand dumbbell curl','Steady the overhand grip on one side','Stand upright holding a very light dumbbell in front of the right thigh with the back of the hand facing forward.','Bend the right elbow and guide the back of the hand towards the shoulder.','Lower the weight slowly before switching hands.','Keep the right shoulder down','Require direct supervision and a stable unloaded overhand position and stop if the wrist bends','Shorten the range','Lower the weight more slowly'),
  ('hammer','de','Beidarmiger Hammercurl im Stand','Die Ellenbogen bei neutralem Griff beugen','Aufrecht mit einer leichten Kurzhantel an jeder Seite stehen und die Handflächen zu den Oberschenkeln richten.','Die Hanteln gleichzeitig nach oben führen. Die Daumen zeigen zu den Schultern.','Mit unverändertem Griff langsam in die Ausgangsstellung zurückkehren.','Die Oberarme liegen seitlich an','Nur unter direkter Aufsicht mit sicherem Griff üben und bei Schwung stoppen','Ohne Hanteln beginnen','Die Hanteln auf halber Höhe anhalten'),
  ('hammer','en','Standing two-arm hammer curl','Bend the elbows with a neutral grip','Stand tall with a light dumbbell at each side and palms facing the thighs.','Curl both weights together with the thumbs leading towards the shoulders.','Return slowly to the start without changing the grip.','Keep the upper arms beside the body','Require direct supervision and a secure grip and stop if swinging','Start without weights','Pause the weights halfway'),
  ('across','de','Diagonaler Hammercurl im Wechsel','Den Unterarm diagonal zur Gegenseite führen','Je eine leichte Kurzhantel seitlich mit den Handflächen zum Körper halten und aufrecht stehen.','Die rechte Hantel mit dem Daumen voran schräg zur linken Schulter führen. Links bleibt der Arm lang.','Die rechte Hantel wieder neben den Körper senken und erst dann links beginnen.','Die Brust zeigt nach vorne','Nur nach stabilem Hammercurl unter direkter Aufsicht üben und bei Rumpfdrehung abbrechen','Nur bis zur Körpermitte führen','Langsamer absenken'),
  ('across','en','Alternating cross-body hammer curl','Guide the forearm diagonally across the body','Stand tall holding one light dumbbell at each side with the palms facing inward.','Lead with the right thumb and curl the weight diagonally towards the left shoulder. Keep the left arm long.','Lower the right weight to the side before starting on the left.','Keep the chest facing forward','Require a steady hammer curl and direct supervision and stop if the trunk turns','Curl only to the midline','Lower more slowly'),
  ('leanhammer','de','Abgestützter Hammercurl im Stand','Den neutralen Griff in leichter Vorneigung halten','Mit weichen Knien aus der Hüfte vorbeugen und links am linken Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach innen.','Den rechten Ellenbogen beugen und den Daumen zur Schulter führen.','Die Hantel langsam senken und vor dem Wechsel aufrichten.','Den Oberarm ruhig hängen lassen','Erst nach stabiler Hüftbeugung unter direkter Aufsicht üben und bei rundem Rücken aufrichten','Im aufrechten Stand üben','Oben kurz halten'),
  ('leanhammer','en','Supported standing hammer curl','Keep a neutral grip during a small forward lean','Soften the knees, hinge slightly and brace the left hand on the left thigh. Let a light dumbbell hang on the right with the palm inward.','Bend the right elbow and lead with the thumb towards the shoulder.','Lower the weight slowly and stand tall before switching.','Keep the upper arm hanging still','Require direct supervision and a steady hinge first and stand up if the back rounds','Practise upright','Pause briefly at the top'),
  ('leanpalm','de','Abgestützter Kurzhantelcurl im Stand mit Untergriff','Den Untergriff bei ruhigem Oberarm halten','Die Knie leicht beugen, aus der Hüfte nach vorne neigen und links am Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach vorne.','Die Hantel mit der Handfläche zur Schulter führen und den Ellenbogen ruhig halten.','Die Hantel langsam senken und vor dem Seitenwechsel aufrichten.','Das Handgelenk bleibt gerade','Nur nach sicherer Hüftbeugung unter direkter Aufsicht üben und bei Rumpfschwung stoppen','Aufrecht üben','Den Rückweg verlangsamen'),
  ('leanpalm','en','Supported standing underhand curl','Maintain the underhand grip with a quiet upper arm','Soften the knees, hinge forward and support the left hand on the thigh. Let a light dumbbell hang on the right with palm forward.','Curl with palm towards the shoulder and hold the elbow still.','Lower the weight slowly and stand up before changing sides.','Keep the wrist straight','Require a steady hinge and direct supervision and stop if the trunk swings','Practise upright','Slow the return'),
  ('altpress','de','Hammercurl und Schulterdrücken im Wechsel','Die Bewegung über eine stabile Schulterposition verbinden','Mit je einer leichten Kurzhantel seitlich im neutralen Griff aufrecht stehen und die Fläche über dem Kopf prüfen.','Die rechte Hantel mit dem Daumen voran zur Schulter führen und aus sicherer Position gerade nach oben drücken. Links bleibt der Arm lang.','Die Hantel über die Schulter langsam zur Seite zurückführen und dann links üben.','Das Becken bleibt unter dem Brustkorb','Nur nach sicherem einarmigem Drücken und Hammercurl unter direkter Aufsicht üben und bei Rücklage stoppen','Nur bis zur Schulter beugen','Vor dem Drücken kurz halten'),
  ('altpress','en','Alternating hammer curl to single-arm press','Link the movements through a stable shoulder position','Stand tall with a light dumbbell at each side in neutral grip and check overhead clearance.','Lead with the right thumb to curl to the shoulder and press straight overhead from a secure position. Keep the left arm long.','Lower the weight slowly via the shoulder to the side and then change arms.','Keep pelvis under rib cage','Require a steady one-arm press and hammer curl and direct supervision and stop if leaning back','Curl only to the shoulder','Pause before pressing'),
  ('seat','de','Beidarmiger Kurzhantelcurl im Sitzen','Beide Ellenbogen aus stabilem Sitz gleichmäßig beugen','Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel mit der Handfläche nach vorne halten.','Beide Ellenbogen beugen und die Hanteln gleichzeitig zu den Schultern führen.','Die Hanteln kontrolliert neben die Box senken.','Die Oberarme bleiben am Rumpf','Unter direkter Aufsicht Sitz und seitlichen Abstand prüfen und bei Schwung stoppen','Ohne Hanteln üben','Kurz auf halber Höhe halten'),
  ('seat','en','Seated two-dumbbell underhand curl','Bend both elbows evenly from a stable seat','Sit on a solid box with feet planted and a light dumbbell at each side with palms forward.','Bend both elbows and curl both weights towards the shoulders together.','Lower the weights with control beside the box.','Keep upper arms close to the torso','Check the seat and side clearance under direct supervision and stop if swinging','Practise without weights','Pause briefly halfway'),
  ('seatalt','de','Hammercurl im Sitzen im Wechsel','Im Sitzen beide Seiten nacheinander belasten','Auf einer festen Box mit flachen Füßen sitzen und je eine leichte Kurzhantel mit der Handfläche zum Körper halten.','Rechts die Hantel mit dem Daumen voran zur Schulter führen und den linken Arm lang lassen.','Erst rechts absenken und dann links beugen.','Den Oberkörper aufrecht halten','Unter direkter Aufsicht den Sitz prüfen und bei seitlichem Ausweichen stoppen','Abwechselnd ohne Last üben','Die Arme langsamer strecken'),
  ('seatalt','en','Alternating seated hammer curl','Load one arm at a time while seated','Sit on a firm box with feet flat and a light dumbbell at each side with palms inward.','Curl the right weight towards the shoulder with thumb leading and the left arm long.','Lower the right weight before curling on the left.','Keep the trunk upright','Check the seat under direct supervision and stop if leaning sideways','Alternate without weights','Extend the arms more slowly'),
  ('seathammer','de','Einarmiger Hammercurl im Sitzen','Mit einem Arm im neutralen Griff arbeiten','Aufrecht auf einer festen Box sitzen und die linke Hand auf dem linken Oberschenkel ablegen. Rechts eine leichte Kurzhantel mit der Handfläche zum Bein halten.','Die rechte Hantel mit dem Daumen voran zur Schulter führen.','Die Hantel neben die Box senken und vor dem Handwechsel sicher ablegen.','Die rechte Schulter bleibt tief','Unter direkter Aufsicht einen sicheren Sitz und freien Armweg prüfen und bei Schwung stoppen','Den Weg verkürzen','Oben kurz innehalten'),
  ('seathammer','en','Single-arm seated hammer curl','Work one arm with a neutral grip','Sit upright on a firm box with the left hand resting on the left thigh. Hold a light dumbbell on the right with palm towards the leg.','Lead with the right thumb and curl the weight towards the shoulder.','Lower beside the box and set the weight down securely before switching hands.','Keep the right shoulder down','Check seat stability and arm clearance under direct supervision and stop if swinging','Shorten the range','Pause briefly at the top'),
  ('inside','de','Beidarmiger Curl mit den Oberarmen an den Innenschenkeln','Beide Arme mit seitlicher Abstützung beugen','Auf einer festen Box breit sitzen und beide Oberarme innen an den Oberschenkeln anlegen. Zwei leichte Kurzhanteln im Untergriff mit Abstand halten.','Beide Hanteln mit den Handflächen nach oben in getrennten Bahnen zu den Schultern führen.','Die Arme langsam wieder zwischen die Beine senken.','Die Oberarme behalten Kontakt','Unter direkter Aufsicht nach stabilem Sitz üben und bei zu wenig Platz für beide Hanteln einzeln arbeiten','Nur eine Seite üben','Den Rückweg verlangsamen'),
  ('inside','en','Two-arm underhand curl braced against inner thighs','Bend both arms with side support','Sit wide on a firm box and brace the upper arms against the inner thighs. Hold two light dumbbells apart in an underhand grip.','Curl both weights on separate paths towards the shoulders with palms up.','Slowly lower the arms between the legs again.','Keep the upper arms in contact','Require a steady seat and direct supervision and work one side at a time if clearance is limited','Work one side only','Slow the return'),
  ('innerneutral','de','Abgestützter Hammercurl zwischen den Knien','Beide Arme mit parallelen Handflächen beugen','Auf einer festen Box breit sitzen und beide Ellenbogen innen an den Oberschenkeln anlegen. Je eine leichte Kurzhantel mit den Handflächen zueinander halten.','Beide Daumen nach oben führen und die Hanteln mit Abstand zu den Schultern heben.','Die Hanteln mit unverändertem Griff langsam zwischen die Knie senken.','Die Handgelenke bleiben gerade','Nur unter direkter Aufsicht bei stabilem Sitz und ausreichend Platz üben und bei Kontakt der Hanteln stoppen','Nur einen Arm beugen','Kurz auf halbem Weg halten'),
  ('innerneutral','en','Supported hammer curl between the knees','Bend both arms with palms facing each other','Sit wide on a firm box and brace the elbows against the inner thighs. Hold one light dumbbell in each hand with palms facing each other.','Lead with both thumbs and curl towards the shoulders with space between the weights.','Lower the weights slowly between the knees without changing grip.','Keep the wrists straight','Require a steady seat, adequate clearance and direct supervision and stop if the weights touch','Curl one arm only','Pause briefly halfway'),
  ('seatpress','de','Kurzhantelcurl mit Schulterdrücken im Sitzen','Beide Arme vom Untergriff in die Druckposition führen','Mit festen Füßen auf einer stabilen Box sitzen und zwei leichte Kurzhanteln seitlich im Untergriff halten.','Beide Hanteln zu den Schultern führen, die Handflächen ruhig nach vorne drehen und die Hanteln gerade nach oben drücken.','Die Hanteln erst zu den Schultern und dann langsam zu den Seiten zurückführen.','Die Rippen bleiben über dem Becken','Nur nach sicherem Drücken und Curl unter direkter Aufsicht mit freier Fläche über dem Kopf üben und bei Rücklage stoppen','Nur bis zu den Schultern beugen','Zwischen Beugen und Drücken kurz warten'),
  ('seatpress','en','Seated dumbbell curl to shoulder press','Move both arms from an underhand grip into a press','Sit on a stable box with feet planted and two light dumbbells at the sides in an underhand grip.','Curl both weights to the shoulders, smoothly turn palms forward and press straight overhead.','Lower to the shoulders first and then slowly down to the sides.','Keep ribs over the pelvis','Require direct supervision, steady presses and curls and overhead clearance and stop if leaning back','Curl only to shoulder height','Pause briefly between curl and press'),
  ('palmup','de','Einseitiges Handgelenkbeugen im Sitzen','Die Handfläche bei ruhigem Unterarm anheben','Auf einer stabilen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Die Hand ragt mit einer sehr leichten Kurzhantel im Untergriff über das Knie hinaus.','Die Handfläche aus dem Handgelenk nur wenig anheben und den Griff geschlossen halten.','Langsam in die neutrale Stellung zurückkehren und nach dem Absetzen wechseln.','Der Unterarm liegt durchgehend auf','Nur unter direkter Aufsicht nach freier Bewegung ohne Last üben und bei Ziehen stoppen','Die Hand ohne Hantel bewegen','Die kleine Bewegung verlangsamen'),
  ('palmup','en','Seated single-wrist flexion with a dumbbell','Lift the palm while keeping the forearm still','Sit on a stable box with right forearm resting on the thigh. Hold a very light dumbbell just beyond the knee with palm up.','Lift the palm a little at the wrist with the grip closed.','Return slowly to neutral and change sides after setting the weight down.','Keep the forearm fully supported','Require direct supervision and comfortable unloaded motion first and stop if there is pulling discomfort','Move the hand without weight','Slow the small movement'),
  ('roll','de','Handtuch mit den Fingern zur Handfläche ziehen','Finger und Handgelenk beim Greifen koordinieren','Auf einer festen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Bei offener Handfläche ein kleines gerolltes Handtuch auf die Finger legen.','Das Handtuch mit den Fingern in die Hand ziehen und die Handfläche etwas anheben.','Das Handgelenk begradigen, die Finger öffnen und das Tuch in die andere Hand legen.','Der Unterarm bleibt liegen','Das Tuch locker greifen und bei Spannung in den Fingern lösen','Nur die Finger schließen','Die Hand langsamer öffnen'),
  ('roll','en','Fingertip towel draw with a small wrist curl','Coordinate fingers and wrist during a grip','Sit on a firm box with the right forearm resting on the thigh. Place a small rolled towel across the fingers of the open upward-facing hand.','Draw the towel into the palm with the fingers and lift the palm slightly.','Straighten the wrist, open the fingers and transfer the towel to the other hand.','Keep the forearm supported','Grip the towel gently and release if the fingers tense up','Close the fingers only','Open the hand more slowly'),
  ('palmdown','de','Einseitiges Handgelenkstrecken an der Box','Den Handrücken mit abgestütztem Unterarm anheben','Auf einer Matte vor einer niedrigen festen Box knien und den rechten Unterarm darauf ablegen. Die Hand hält eine sehr leichte Kurzhantel im Obergriff über die Kante hinaus.','Den Handrücken bei geschlossenem Griff nur wenig anheben.','Zur neutralen Handstellung zurückkehren und die Hantel vor dem Wechsel ablegen.','Der Ellenbogen bleibt auf der Box','Unter direkter Aufsicht die Kante und den Halt prüfen und bei Druck auf Knie oder Unterarm stoppen','Ohne Hantel üben','Die Hand langsamer senken'),
  ('palmdown','en','Single-wrist extension supported on a box','Raise the back of the hand with the forearm supported','Kneel on a mat at a low stable box and rest the right forearm on it. Hold a very light dumbbell just past the edge with palm down.','Raise the back of the hand a little with the grip closed.','Return to neutral and set the weight down before switching.','Keep the elbow on the box','Check the edge and grip under direct supervision and stop for pressure on knees or forearm','Practise without weight','Lower the hand more slowly'),
  ('bothup','de','Beidseitiges Handgelenkbeugen im Kniestand','Beide Handflächen gleichzeitig an der Box heben','Auf einer Matte vor einer festen niedrigen Box knien und die Unterarme darauflegen. Je eine sehr leichte Kurzhantel im Untergriff knapp über die Kante hinaus halten.','Beide Handflächen gleichzeitig mit einem kleinen Weg im Handgelenk anheben.','Beide Hände langsam zur neutralen Stellung absenken und die Hanteln ablegen.','Die Unterarme bleiben parallel auf der Box','Unter direkter Aufsicht freien Platz und geschlossenen Griff prüfen und bei Druck auf den Unterarm stoppen','Nur eine Seite ohne Last bewegen','Das Absenken verlangsamen'),
  ('bothup','en','Kneeling two-wrist flexion over a box','Lift both palms together at the edge of a box','Kneel on a mat at a low firm box with both forearms supported on top. Hold a very light dumbbell in each hand just past the edge with palms up.','Lift both palms together through a small wrist movement.','Lower both hands slowly to neutral and put the weights down.','Keep forearms parallel on the box','Check clearance and closed grips under direct supervision and stop for forearm pressure','Move one side without load','Slow the descent'),
  ('bolster','de','Beidarmiger Curl mit Oberarmauflage auf der Box','Die Ellenbogen mit aufgelegten Oberarmen beugen','Auf einer Matte vor einer niedrigen festen Box knien und die Oberarme auf der gepolsterten Oberseite ablegen. Zwei leichte Kurzhanteln im Untergriff vor der Kante halten.','Beide Ellenbogen beugen und die Hanteln mit geraden Handgelenken in Richtung Schultern führen.','Die Unterarme kontrolliert bis kurz vor die Streckung senken.','Die Oberarme bleiben auf der Auflage','Unter direkter Aufsicht Polsterung und freien Hantelweg prüfen und bei Druck an den Ellenbogen abbrechen','Ohne Last üben','Die Hanteln langsamer absenken'),
  ('bolster','en','Two-arm curl with upper arms supported on a box','Bend the elbows while the upper arms are supported','Kneel on a mat at a low firm box with upper arms resting on its padded top. Hold two light dumbbells beyond the edge with palms up.','Bend both elbows and curl the weights towards the shoulders with straight wrists.','Lower the forearms with control until just short of full extension.','Keep upper arms on the support','Check padding and clearance under direct supervision and stop for pressure at the elbows','Practise without load','Lower the weights more slowly'),
  ('supine','de','Kurzer Untergriffcurl in Rückenlage auf der Matte','Die Unterarme bei fest aufliegenden Oberarmen bewegen','Mit aufgestellten Füßen auf einer Matte auf dem Rücken liegen. Zwei sehr leichte Kurzhanteln neben der Hüfte mit den Handflächen nach oben halten.','Beide Ellenbogen beugen und die Hanteln nur bis senkrecht über die Ellenbogen führen.','Beide Unterarme langsam neben dem Körper zur Matte zurückführen.','Die Oberarme bleiben auf der Matte','Nur unter direkter Aufsicht mit sicherem Griff und freier Ablage neben der Hüfte üben und vor dem Kippen zum Gesicht stoppen','Die Bewegung ohne Hanteln üben','Langsamer ablegen'),
  ('supine','en','Short supine underhand curl on a mat','Move the forearms with upper arms firmly grounded','Lie on the back on a mat with feet planted. Hold two very light dumbbells beside the hips with palms up.','Bend both elbows and bring the weights only to vertical above the elbows.','Slowly return both forearms to the mat beside the body.','Keep the upper arms on the mat','Require direct supervision, secure grips and space beside the hips and stop before tipping towards the face','Practise without weights','Lower more slowly'),
  ('flat','de','Untergriffcurl in Rückenlage auf der Flachbank','Die Ellenbogen neben der Bank kontrolliert beugen','Auf einer geprüften Flachbank in Rückenlage Kopf und Rücken abstützen und die Füße aufstellen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben neben den Hüften halten.','Die Ellenbogen bei ruhigen Oberarmen beugen, bis die Hanteln seitlich senkrecht über den Ellenbogen stehen.','Beide Hanteln langsam neben die Hüften senken und gesichert abgeben.','Die Gewichte bleiben seitlich neben dem Körper','Nur mit direkter Übergabe durch die Aufsicht nach sicherem Bodencurl üben und bei Schulterzug stoppen','Ohne Hanteln auf der Matte üben','Den Rückweg verlangsamen'),
  ('flat','en','Supine underhand curl on a flat bench','Control elbow flexion beside the bench','Lie face up on a checked flat bench with head and back supported and feet planted. Hold two very light dumbbells beside the hips with palms up.','Keep the upper arms still and curl until the weights are vertical above the elbows at the sides.','Slowly lower both weights beside the hips and hand them back securely.','Keep weights beside the body','Require a supervised handoff and a steady floor curl first and stop for shoulder discomfort','Practise on a mat without weights','Slow the return'),
  ('prone','de','Einarmiger Obergriffcurl in Bauchlage auf der Flachbank','Den Ellenbogen bei frei hängendem Oberarm beugen','Auf einer standsicheren Flachbank bäuchlings liegen, die Füße am Boden und links an der Bank abstützen. Rechts hängt eine sehr leichte Kurzhantel im Obergriff seitlich frei.','Den rechten Ellenbogen beugen und den Handrücken nach oben führen, solange die Hantel frei an der Bank vorbeigeht.','Den Arm langsam strecken und vor dem Wechsel die Hantel gesichert abgeben.','Der Nacken bleibt lang und die Atmung frei','Nur mit direkter Übergabe durch die Aufsicht und sicherer Auflage üben und bei Kontakt mit der Bank abbrechen','Im Stand ohne Last üben','Kontrollierter absenken'),
  ('prone','en','Prone single-arm overhand curl on a flat bench','Bend the elbow with the upper arm hanging freely','Lie face down on a stable flat bench with feet planted and left hand braced on the bench. Let one very light dumbbell hang freely on the right in an overhand grip.','Bend the right elbow and lead with the back of the hand while keeping the weight clear of the bench.','Straighten the arm slowly and hand back the weight securely before changing sides.','Keep the neck long and breathing free','Require stable support and a supervised handoff and stop if the weight contacts the bench','Practise standing without a load','Lower with more control'),
  ('turn','de','Kurzhantelcurl in Bauchlage mit Unterarmdrehung','Die Griffdrehung während der Armbeugung dosieren','Bäuchlings auf einer standsicheren Flachbank mit festen Füßen liegen und zwei sehr leichte Kurzhanteln seitlich mit den Handflächen nach vorne hängen lassen.','Beide Ellenbogen wenig beugen und die Unterarme langsam nach innen drehen, bis die Handflächen zum Boden zeigen.','Die Drehung zurücknehmen, beide Arme langsam strecken und die Hanteln gesichert abgeben.','Die Handgelenke bleiben gerade','Nur mit direkter Übergabe durch die Aufsicht und freier Atmung nach sicherer Drehung ohne Last üben und bei Zug stoppen','Die Hände ohne Gewicht drehen','Die Drehung verlangsamen'),
  ('turn','en','Prone dumbbell curl with forearm rotation','Control forearm rotation during elbow flexion','Lie face down on a stable flat bench with feet planted and two very light dumbbells hanging at the sides with palms forward.','Bend both elbows slightly and slowly turn the forearms inward until the palms face the ground.','Reverse the turn, slowly straighten both arms and hand the weights back securely.','Keep wrists straight','Require a supervised handoff, free breathing and comfortable unloaded rotation first and stop if pulling occurs','Turn empty hands','Slow the rotation'),
  ('dome','de','Kurzhantelcurl im Sitz auf der Balancehalbkugel','Den Sitz während der Armbewegung stabilisieren','Auf der gewölbten Seite einer rutschfesten Balancehalbkugel sitzen und beide Füße flach aufstellen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.','Beide Ellenbogen beugen und die Hanteln zu den Schultern führen, ohne die Füße anzuheben.','Die Hanteln langsam senken und vor dem Aufstehen ablegen.','Die flache Seite der Halbkugel liegt unten','Nur unter direkter Aufsicht nach sicherem Sitz ohne Last üben und bei Kippen sofort abbrechen','Den Ablauf ohne Hanteln üben','Vor dem Absenken kurz halten'),
  ('dome','en','Seated dumbbell curl on a balance dome','Stay steady while moving both arms','Sit on the rounded side of a non-slip balance dome with both feet flat. Hold a very light dumbbell at each side with palms forward.','Bend both elbows and curl to the shoulders without lifting the feet.','Lower the weights slowly and put them down before standing.','Keep the flat base of the dome down','Require direct supervision and a stable unloaded seat first and stop immediately if tipping','Practise without weights','Pause before lowering'),
  ('ballalt','de','Wechselcurl im Untergriff auf dem Gymnastikball','Den Sitz beim wechselseitigen Beugen stabilisieren','Auf einem an der Wand gesicherten Gymnastikball sitzen, die Füße breit aufstellen und je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.','Die rechte Hantel mit der Handfläche nach oben zur Schulter führen und den linken Arm ruhig lassen.','Die rechte Hand senken und dann die linke Hantel heben.','Beide Sohlen bleiben am Boden','Nur unter direkter Aufsicht nach sicherem Ballsitz ohne Last üben und bei Rollen stoppen','Ohne Hanteln abwechseln','Die Hantel langsamer senken'),
  ('ballalt','en','Alternating underhand curl on a stability ball','Steady the seat during alternating curls','Sit on a stability ball secured against a wall with feet wide and a very light dumbbell at each side with palms forward.','Curl the right weight palm up towards the shoulder with the left arm still.','Lower the right hand and then raise the left weight.','Keep both soles planted','Require a steady unloaded ball seat and direct supervision and stop if the ball rolls','Alternate without weights','Lower the weight more slowly'),
  ('ballhammer','de','Hammercurl im Wechsel auf dem Gymnastikball','Mit neutralem Griff die Seiten im stabilen Sitz wechseln','Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Je eine sehr leichte Kurzhantel mit der Handfläche zum Bein halten.','Die rechte Hantel mit dem Daumen voran zur Schulter führen und die linke neben dem Ball halten.','Erst rechts absenken und dann links den Ellenbogen beugen.','Der Oberkörper bleibt aufrecht','Nur bei sicherem Ballsitz und unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen','Mit leeren Händen abwechseln','Die Rückkehr verlangsamen'),
  ('ballhammer','en','Alternating hammer curl on a stability ball','Switch sides in a steady seat with a neutral grip','Sit on a stability ball secured against a wall and plant feet wide. Hold a very light dumbbell in each hand with palms facing the legs.','Curl the right weight towards the shoulder with thumb leading and the left weight beside the ball.','Lower on the right before bending the left elbow.','Keep the trunk upright','Require a steady ball seat and direct supervision and stop if leaning sideways','Alternate with empty hands','Slow the return'),
  ('ballboth','de','Beidarmiger Untergriffcurl auf dem Gymnastikball','Beide Arme gleichzeitig aus stabilem Ballsitz beugen','Einen Gymnastikball an der Wand sichern und mit breitem Fußstand darauf sitzen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.','Beide Hanteln gleichzeitig mit den Handflächen nach oben zu den Schultern führen.','Die Hanteln ruhig neben den Ball senken und vor dem Aufstehen ablegen.','Die Füße bleiben belastet','Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Rollen sofort stoppen','Ohne Hanteln beginnen','Oben kurz ruhig bleiben'),
  ('ballboth','en','Simultaneous underhand curl on a stability ball','Bend both arms together from a stable ball seat','Secure a stability ball against a wall and sit with feet planted wide. Hold a very light dumbbell at each side with palms forward.','Curl both weights together with palms up towards the shoulders.','Lower the weights smoothly beside the ball and put them down before standing.','Keep pressure through the feet','Require a steady ball seat and direct supervision and stop immediately if rolling','Start without weights','Pause briefly at the top'),
  ('ballone','de','Einarmiger freier Curl auf dem Gymnastikball','Den Rumpf bei einseitiger Last aufrecht halten','Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen. Links die Hand an die Hüfte legen und rechts eine sehr leichte Kurzhantel im Untergriff halten.','Den rechten Ellenbogen frei neben dem Körper beugen und die Handfläche zur Schulter führen.','Die rechte Hantel senken und vor dem Seitenwechsel sicher ablegen.','Beide Füße bleiben fest am Boden','Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Neigung zur Seite abbrechen','Ohne Gewicht beginnen','Kurz auf halber Höhe halten'),
  ('ballone','en','Free single-arm curl seated on a stability ball','Stay upright with a one-sided load','Sit on a stability ball secured against a wall with both feet planted wide. Rest the left hand on the hip and hold one very light dumbbell on the right with palm forward.','Bend the right elbow freely at the side and curl the palm towards the shoulder.','Lower the weight and set it down securely before switching sides.','Keep both feet firmly grounded','Require a steady ball seat and direct supervision and stop if leaning sideways','Start without weight','Pause briefly halfway'),
  ('ballinner','de','Konzentrationscurl mit Oberarmstütze im Ballsitz','Den Oberarm im stabilen Ballsitz am Bein abstützen','Auf einem an der Wand gesicherten Gymnastikball breit sitzen. Rechts den Oberarm am Innenschenkel anlegen und eine sehr leichte Kurzhantel im Untergriff halten.','Die Hantel mit der Handfläche zur Schulter führen und den Kontakt zum Oberschenkel halten.','Den Arm langsam strecken und vor dem Wechsel die Hantel abgeben.','Beide Füße bleiben breit und flach am Boden','Nur nach sicherem Ballsitz und abgestütztem Curl unter direkter Aufsicht üben und bei Rollen abbrechen','Ohne Hantel sitzen und den Arm beugen','Den Rückweg verlangsamen'),
  ('ballinner','en','Thigh-supported concentration curl on a stability ball','Brace the upper arm against the leg in a steady ball seat','Sit wide on a stability ball secured against a wall. Brace the right upper arm on the inner thigh and hold one very light dumbbell palm up.','Curl the weight towards the shoulder with the palm leading and keep contact with the thigh.','Straighten slowly and hand back the weight before switching.','Keep both feet wide and flat on the ground','Require a steady ball seat, a supported curl and direct supervision and stop if rolling','Practise seated without weight','Slow the return'),
  ('kneel','de','Beidarmiger Curl mit Oberarmstütze am Gymnastikball','Die Arme mit gesicherter Ballauflage beugen','Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und die Oberarme auf dem Ball ablegen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben und genügend Abstand halten.','Beide Ellenbogen langsam beugen und die Hanteln in getrennten Bahnen zu den Schultern führen.','Die Arme kontrolliert bis kurz vor die Streckung senken und die Hanteln gesichert abgeben.','Die Oberarme liegen ruhig auf','Nur unter direkter Aufsicht nach sicherem Curl auf fester Auflage und mit freiem Abstand zur Wand üben und bei Rollen abbrechen','Ohne Hanteln üben','Langsamer absenken'),
  ('kneel','en','Two-arm curl with upper arms supported on a stability ball','Bend the arms on a secured ball support','Kneel on a mat facing a stability ball secured against a wall and rest upper arms on the ball. Hold two very light dumbbells palms up with adequate space between them.','Slowly bend both elbows and curl the weights towards the shoulders on separate paths.','Lower the arms with control until just short of straight and hand the weights back securely.','Keep upper arms resting quietly','Require direct supervision, a steady curl on firm support first and wall clearance and stop if the ball rolls','Practise without weights','Lower more slowly'),
  ('kneelone','de','Einarmiger Curl mit Oberarmstütze am Gymnastikball','Einen Arm mit gesicherter Ballauflage beugen','Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und rechts den Oberarm auflegen. Eine sehr leichte Kurzhantel im Untergriff halten und links den Ball sichern.','Den rechten Ellenbogen beugen und die Hantel in Richtung Schulter führen.','Den Arm langsam bis kurz vor die Streckung senken und vor dem Wechsel die Hantel abgeben.','Der Oberarm liegt durchgehend auf','Nur nach sicherem Curl auf fester Auflage unter direkter Aufsicht mit freiem Abstand zur Wand üben und bei Rollen sofort stoppen','Die Bewegung mit leerer Hand üben','Den Rückweg verlangsamen'),
  ('kneelone','en','Single-arm curl with upper arm supported on a stability ball','Curl one arm on a secured ball support','Kneel on a mat facing a stability ball secured against a wall and rest the right upper arm on top. Hold one very light dumbbell palm up and steady the ball with the left hand.','Bend the right elbow and curl the weight towards the shoulder.','Lower slowly until just short of straight and hand the weight back before switching.','Keep the upper arm supported throughout','Require a steady curl on firm support first, direct supervision and wall clearance and stop immediately if rolling','Rehearse empty-handed','Slow the return')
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
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('alternate','toe','reverse','hammer','across','altpress','seat','seatalt','inside','innerneutral','seatpress','bothup','bolster','supine','flat','turn','dome','ballalt','ballhammer','ballboth','kneel') THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('alternate','toe','reverse','hammer','across','altpress','seat','seatalt','inside','innerneutral','seatpress','bothup','bolster','supine','flat','turn','dome','ballalt','ballhammer','ballboth','kneel') THEN 2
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
  ('named/ash/fingers-v1.png','59c6c7b9de1cc5fb07c4b61765f9b609c432c7d658c2586f37e3f585d5dd5965',2172,724,'dumbbell finger curls','1437','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 176e9caf-82e1-4a04-b304-616a213b8ebb

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Schaumstoffball mit den Fingern einrollen
Summary: Die Finger nacheinander einsetzen und das Handgelenk ruhig halten
Purpose: Die Finger nacheinander einsetzen und das Handgelenk ruhig halten
Setup: Im Stand den rechten Unterarm auf der linken Hand ablegen. Ein kleiner weicher Schaumstoffball liegt bei nach oben offener Hand am Fingeransatz.
Starting position: Im Stand den rechten Unterarm auf der linken Hand ablegen. Ein kleiner weicher Schaumstoffball liegt bei nach oben offener Hand am Fingeransatz.
Ordered execution: 1. Im Stand den rechten Unterarm auf der linken Hand ablegen. Ein kleiner weicher Schaumstoffball liegt bei nach oben offener Hand am Fingeransatz.
2. Den Ball mit den Fingern langsam zur Handmitte rollen, ohne ihn zu drücken.
3. Den Ball kontrolliert zum Fingeransatz zurückrollen und die Hand wechseln.
Finish and reset: Den Ball kontrolliert zum Fingeransatz zurückrollen und die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handfläche bleibt oben; Nur einen gut greifbaren weichen Ball verwenden und bei Verkrampfung lockern
Quality criteria: Die Handfläche bleibt oben. Nur einen gut greifbaren weichen Ball verwenden und bei Verkrampfung lockern.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handfläche bleibt oben. Die Finger ohne Ball bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einen gut greifbaren weichen Ball verwenden und bei Verkrampfung lockern.
Prerequisites: Stoppsignal verstehen. Nur einen gut greifbaren weichen Ball verwenden und bei Verkrampfung lockern.
Fallback: Die Finger ohne Ball bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Finger roll with a small foam ball
Summary: Move the fingers in sequence with a quiet wrist
Purpose: Move the fingers in sequence with a quiet wrist
Setup: Stand with the right forearm resting on the left hand. Place a small soft foam ball at the base of the fingers on the open upward-facing palm.
Starting position: Stand with the right forearm resting on the left hand. Place a small soft foam ball at the base of the fingers on the open upward-facing palm.
Ordered execution: 1. Stand with the right forearm resting on the left hand. Place a small soft foam ball at the base of the fingers on the open upward-facing palm.
2. Use the fingers to roll the ball slowly towards the middle of the palm without squeezing.
3. Roll the ball back to the base of the fingers with control and switch hands.
Finish and reset: Roll the ball back to the base of the fingers with control and switch hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the palm up; Use only a soft ball that fits the hand and relax if the fingers cramp
Quality criteria: Keep the palm up. Use only a soft ball that fits the hand and relax if the fingers cramp.
Common mistakes and corrections: Control is lost. → Keep the palm up. Move the fingers without a ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a soft ball that fits the hand and relax if the fingers cramp.
Prerequisites: Understand the stop signal. Use only a soft ball that fits the hand and relax if the fingers cramp.
Fallback: Move the fingers without a ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Keep right palm facing up supported on the other hand. Tiny foam ball rolls from base of fingers to palm and back.'),
  ('named/ash/reach-v1.png','ccd9eee76a3e372eabfe5151461706f5560668346009bb2a6e9dd5bc6b57aa58',2172,724,'dumbbell lying pronation on floor','2705','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 12d99391-b94b-4b63-8fbb-6e240977a729

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beide Arme in Bauchlage leicht anheben
Summary: Die Schultern beim langen Ausstrecken aktivieren
Purpose: Die Schultern beim langen Ausstrecken aktivieren
Setup: Auf dem Bauch auf einer Matte liegen, die Arme nach vorne ausstrecken und die Handflächen zur Matte drehen.
Starting position: Auf dem Bauch auf einer Matte liegen, die Arme nach vorne ausstrecken und die Handflächen zur Matte drehen.
Ordered execution: 1. Auf dem Bauch auf einer Matte liegen, die Arme nach vorne ausstrecken und die Handflächen zur Matte drehen.
2. Die Arme lang machen und beide Hände nur wenig von der Matte abheben.
3. Die Hände wieder sanft ablegen und die Schultern entspannen.
Finish and reset: Die Hände wieder sanft ablegen und die Schultern entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Beine und die Brust bleiben liegen; Ohne Last üben und bei Spannung im Nacken die Hände am Boden lassen
Quality criteria: Die Beine und die Brust bleiben liegen. Ohne Last üben und bei Spannung im Nacken die Hände am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Beine und die Brust bleiben liegen. Die Arme nur nach vorne schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Last üben und bei Spannung im Nacken die Hände am Boden lassen.
Prerequisites: Stoppsignal verstehen. Ohne Last üben und bei Spannung im Nacken die Hände am Boden lassen.
Fallback: Die Arme nur nach vorne schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small prone lift with both arms extended
Summary: Activate the shoulders in a long reach
Purpose: Activate the shoulders in a long reach
Setup: Lie face down on a mat with arms reaching forwards and palms facing the mat.
Starting position: Lie face down on a mat with arms reaching forwards and palms facing the mat.
Ordered execution: 1. Lie face down on a mat with arms reaching forwards and palms facing the mat.
2. Lengthen both arms and lift the hands just clear of the mat.
3. Lower both hands gently and relax the shoulders.
Finish and reset: Lower both hands gently and relax the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the legs and chest down; Use no added load and keep hands down if the neck tenses
Quality criteria: Keep the legs and chest down. Use no added load and keep hands down if the neck tenses.
Common mistakes and corrections: Control is lost. → Keep the legs and chest down. Just slide the arms forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use no added load and keep hands down if the neck tenses.
Prerequisites: Understand the stop signal. Use no added load and keep hands down if the neck tenses.
Fallback: Just slide the arms forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone on mat, head down, arms overhead touching mat then both arms hover slightly then relax. No weights.'),
  ('named/ash/alternate-v1.png','7ca8bb2fec3cc004d59fb4155047bd0da82d1bd63c56821376e72532b6dffe7f',2172,724,'dumbbell alternate biceps curl (with arm blaster)','2403','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 44077177-25ed-455b-a7b2-6aa65a37e669

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzhantelcurl im Stand im Wechsel
Summary: Die Ellenbogen abwechselnd beugen und den Rumpf ruhig halten
Purpose: Die Ellenbogen abwechselnd beugen und den Rumpf ruhig halten
Setup: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und die Handflächen nach vorne drehen.
Starting position: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und die Handflächen nach vorne drehen.
Ordered execution: 1. Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen und die Handflächen nach vorne drehen.
2. Die rechte Hantel zur Schulter führen und den linken Arm lang lassen.
3. Die rechte Hantel langsam senken und danach den linken Arm beugen.
Finish and reset: Die rechte Hantel langsam senken und danach den linken Arm beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben neben dem Körper; Nur mit sicherem Griff unter direkter Aufsicht üben und bei Schwung aus dem Rücken stoppen
Quality criteria: Die Ellenbogen bleiben neben dem Körper. Nur mit sicherem Griff unter direkter Aufsicht üben und bei Schwung aus dem Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben neben dem Körper. Mit leeren Händen abwechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Griff unter direkter Aufsicht üben und bei Schwung aus dem Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Griff unter direkter Aufsicht üben und bei Schwung aus dem Rücken stoppen.
Fallback: Mit leeren Händen abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating standing dumbbell curl
Summary: Flex the elbows in turn without rocking the trunk
Purpose: Flex the elbows in turn without rocking the trunk
Setup: Stand tall with a light dumbbell in each hand and turn the palms forward.
Starting position: Stand tall with a light dumbbell in each hand and turn the palms forward.
Ordered execution: 1. Stand tall with a light dumbbell in each hand and turn the palms forward.
2. Curl the right weight towards the shoulder while keeping the left arm long.
3. Lower the right weight slowly and then bend the left arm.
Finish and reset: Lower the right weight slowly and then bend the left arm.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows beside the trunk; Require a secure grip and direct supervision and stop if the back swings
Quality criteria: Keep elbows beside the trunk. Require a secure grip and direct supervision and stop if the back swings.
Common mistakes and corrections: Control is lost. → Keep elbows beside the trunk. Alternate with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure grip and direct supervision and stop if the back swings.
Prerequisites: Understand the stop signal. Require a secure grip and direct supervision and stop if the back swings.
Fallback: Alternate with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One dumbbell in each hand, both at sides, then right arm curls with palm up, then left arm curls as right hangs straight.'),
  ('named/ash/toe-v1.png','eb3f407e72e7566a704cd6b4d66b6e8bab94c52ee6959bbbe83821567b07e078',2172,724,'dumbbell bicep curl with stork stance','1653','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 115355ae-87f5-4bc2-9514-6354aa7caa4a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Kurzhantelcurl mit hinterer Zehenstütze
Summary: Beide Arme beugen und im versetzten Stand stabil bleiben
Purpose: Beide Arme beugen und im versetzten Stand stabil bleiben
Setup: Mit je einer leichten Kurzhantel und den Handflächen nach vorne stehen. Die linken Zehen einen kleinen Schritt hinter dem rechten Fuß aufsetzen.
Starting position: Mit je einer leichten Kurzhantel und den Handflächen nach vorne stehen. Die linken Zehen einen kleinen Schritt hinter dem rechten Fuß aufsetzen.
Ordered execution: 1. Mit je einer leichten Kurzhantel und den Handflächen nach vorne stehen. Die linken Zehen einen kleinen Schritt hinter dem rechten Fuß aufsetzen.
2. Beide Ellenbogen beugen und die Hanteln zu den Schultern führen. Der hintere Vorfuß bleibt am Boden.
3. Die Hanteln langsam senken und den Stand vor dem Wechsel schließen.
Finish and reset: Die Hanteln langsam senken und den Stand vor dem Wechsel schließen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt waagerecht; Nur bei sicherem Schrittstand unter direkter Aufsicht üben und bei Wackeln beide Füße flach aufsetzen
Quality criteria: Das Becken bleibt waagerecht. Nur bei sicherem Schrittstand unter direkter Aufsicht üben und bei Wackeln beide Füße flach aufsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt waagerecht. Im Parallelstand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Schrittstand unter direkter Aufsicht üben und bei Wackeln beide Füße flach aufsetzen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Schrittstand unter direkter Aufsicht üben und bei Wackeln beide Füße flach aufsetzen.
Fallback: Im Parallelstand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell curl with rear toe support
Summary: Bend both elbows while keeping a steady staggered stance
Purpose: Bend both elbows while keeping a steady staggered stance
Setup: Stand with a light dumbbell in each hand and palms forward. Place the left toes a short step behind the right foot.
Starting position: Stand with a light dumbbell in each hand and palms forward. Place the left toes a short step behind the right foot.
Ordered execution: 1. Stand with a light dumbbell in each hand and palms forward. Place the left toes a short step behind the right foot.
2. Bend both elbows and bring the weights to the shoulders. Keep the rear forefoot grounded.
3. Lower the weights slowly and bring the feet together before switching.
Finish and reset: Lower the weights slowly and bring the feet together before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis level; Require direct supervision and a stable staggered stance and plant both feet flat if unsteady
Quality criteria: Keep the pelvis level. Require direct supervision and a stable staggered stance and plant both feet flat if unsteady.
Common mistakes and corrections: Control is lost. → Keep the pelvis level. Practise with feet parallel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable staggered stance and plant both feet flat if unsteady.
Prerequisites: Understand the stop signal. Require direct supervision and a stable staggered stance and plant both feet flat if unsteady.
Fallback: Practise with feet parallel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells palms up. Rear toes grounded behind front foot. Both elbows curl then lower.'),
  ('named/ash/reverse-v1.png','dfd74e2126166e316e5a560886c3d266979eb6ffb70163d2d65c218f912cf490',2172,724,'dumbbell biceps curl reverse','1654','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2c9fd7ad-0228-47c8-af31-91b3ceb837cb

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Kurzhantelcurl im Obergriff
Summary: Beim Beugen der Arme den Obergriff stabil halten
Purpose: Beim Beugen der Arme den Obergriff stabil halten
Setup: Im Stand zwei sehr leichte Kurzhanteln vor den Oberschenkeln halten, beide Handrücken zeigen nach vorne.
Starting position: Im Stand zwei sehr leichte Kurzhanteln vor den Oberschenkeln halten, beide Handrücken zeigen nach vorne.
Ordered execution: 1. Im Stand zwei sehr leichte Kurzhanteln vor den Oberschenkeln halten, beide Handrücken zeigen nach vorne.
2. Beide Ellenbogen beugen und die Handrücken Richtung Schultern führen.
3. Die Hanteln langsam bis vor die Oberschenkel senken.
Finish and reset: Die Hanteln langsam bis vor die Oberschenkel senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur unter direkter Aufsicht und mit sicherem Obergriff üben und bei abknickendem Handgelenk stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur unter direkter Aufsicht und mit sicherem Obergriff üben und bei abknickendem Handgelenk stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht und mit sicherem Obergriff üben und bei abknickendem Handgelenk stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht und mit sicherem Obergriff üben und bei abknickendem Handgelenk stoppen.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm overhand dumbbell curl
Summary: Maintain an overhand grip during elbow flexion
Purpose: Maintain an overhand grip during elbow flexion
Setup: Stand with two very light dumbbells in front of the thighs and the backs of both hands facing forward.
Starting position: Stand with two very light dumbbells in front of the thighs and the backs of both hands facing forward.
Ordered execution: 1. Stand with two very light dumbbells in front of the thighs and the backs of both hands facing forward.
2. Bend both elbows and guide the backs of the hands towards the shoulders.
3. Lower the weights slowly to the front of the thighs.
Finish and reset: Lower the weights slowly to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a secure overhand grip and stop if either wrist bends
Quality criteria: Keep wrists straight. Require direct supervision and a secure overhand grip and stop if either wrist bends.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Practise empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure overhand grip and stop if either wrist bends.
Prerequisites: Understand the stop signal. Require direct supervision and a secure overhand grip and stop if either wrist bends.
Fallback: Practise empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells in OVERHAND grip. Knuckles forward at start, knuckles lead while curling both elbows, return.'),
  ('named/ash/reverseone-v1.png','d8b74912ab4a17b3e9aa69b2df2c79fe7a9ee1d2b685ee0ba09bdec85272b889',2149,732,'dumbbell standing one arm reverse curl','0425','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2f5beb3e-8241-4a1e-866d-792bb29b4ce8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Kurzhantelcurl im Obergriff
Summary: Den Obergriff auf einer Seite stabilisieren
Purpose: Den Obergriff auf einer Seite stabilisieren
Setup: Aufrecht stehen und rechts eine sehr leichte Kurzhantel vor dem Oberschenkel halten. Der Handrücken zeigt nach vorne.
Starting position: Aufrecht stehen und rechts eine sehr leichte Kurzhantel vor dem Oberschenkel halten. Der Handrücken zeigt nach vorne.
Ordered execution: 1. Aufrecht stehen und rechts eine sehr leichte Kurzhantel vor dem Oberschenkel halten. Der Handrücken zeigt nach vorne.
2. Den rechten Ellenbogen beugen und den Handrücken Richtung Schulter führen.
3. Die Hantel langsam senken und erst dann die Hand wechseln.
Finish and reset: Die Hantel langsam senken und erst dann die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die rechte Schulter bleibt tief; Nur unter direkter Aufsicht nach sicherem Obergriff ohne Last trainieren und bei Abknicken stoppen
Quality criteria: Die rechte Schulter bleibt tief. Nur unter direkter Aufsicht nach sicherem Obergriff ohne Last trainieren und bei Abknicken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die rechte Schulter bleibt tief. Den Weg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Obergriff ohne Last trainieren und bei Abknicken stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Obergriff ohne Last trainieren und bei Abknicken stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm overhand dumbbell curl
Summary: Steady the overhand grip on one side
Purpose: Steady the overhand grip on one side
Setup: Stand upright holding a very light dumbbell in front of the right thigh with the back of the hand facing forward.
Starting position: Stand upright holding a very light dumbbell in front of the right thigh with the back of the hand facing forward.
Ordered execution: 1. Stand upright holding a very light dumbbell in front of the right thigh with the back of the hand facing forward.
2. Bend the right elbow and guide the back of the hand towards the shoulder.
3. Lower the weight slowly before switching hands.
Finish and reset: Lower the weight slowly before switching hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the right shoulder down; Require direct supervision and a stable unloaded overhand position and stop if the wrist bends
Quality criteria: Keep the right shoulder down. Require direct supervision and a stable unloaded overhand position and stop if the wrist bends.
Common mistakes and corrections: Control is lost. → Keep the right shoulder down. Shorten the range.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable unloaded overhand position and stop if the wrist bends.
Prerequisites: Understand the stop signal. Require direct supervision and a stable unloaded overhand position and stop if the wrist bends.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE dumbbell in right hand only, overhand palm down grip. Right elbow bends then extends.'),
  ('named/ash/hammer-v1.png','d3bf2289b578509f0e331dac33547b22db05d589de89d5974ccedd0880e9eb68',2172,724,'dumbbell standing reverse curl','0429','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d367ffd5-0d92-4132-ace1-424cbc9ea93c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Hammercurl im Stand
Summary: Die Ellenbogen bei neutralem Griff beugen
Purpose: Die Ellenbogen bei neutralem Griff beugen
Setup: Aufrecht mit einer leichten Kurzhantel an jeder Seite stehen und die Handflächen zu den Oberschenkeln richten.
Starting position: Aufrecht mit einer leichten Kurzhantel an jeder Seite stehen und die Handflächen zu den Oberschenkeln richten.
Ordered execution: 1. Aufrecht mit einer leichten Kurzhantel an jeder Seite stehen und die Handflächen zu den Oberschenkeln richten.
2. Die Hanteln gleichzeitig nach oben führen. Die Daumen zeigen zu den Schultern.
3. Mit unverändertem Griff langsam in die Ausgangsstellung zurückkehren.
Finish and reset: Mit unverändertem Griff langsam in die Ausgangsstellung zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme liegen seitlich an; Nur unter direkter Aufsicht mit sicherem Griff üben und bei Schwung stoppen
Quality criteria: Die Oberarme liegen seitlich an. Nur unter direkter Aufsicht mit sicherem Griff üben und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme liegen seitlich an. Ohne Hanteln beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherem Griff üben und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherem Griff üben und bei Schwung stoppen.
Fallback: Ohne Hanteln beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-arm hammer curl
Summary: Bend the elbows with a neutral grip
Purpose: Bend the elbows with a neutral grip
Setup: Stand tall with a light dumbbell at each side and palms facing the thighs.
Starting position: Stand tall with a light dumbbell at each side and palms facing the thighs.
Ordered execution: 1. Stand tall with a light dumbbell at each side and palms facing the thighs.
2. Curl both weights together with the thumbs leading towards the shoulders.
3. Return slowly to the start without changing the grip.
Finish and reset: Return slowly to the start without changing the grip.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms beside the body; Require direct supervision and a secure grip and stop if swinging
Quality criteria: Keep the upper arms beside the body. Require direct supervision and a secure grip and stop if swinging.
Common mistakes and corrections: Control is lost. → Keep the upper arms beside the body. Start without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure grip and stop if swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a secure grip and stop if swinging.
Fallback: Start without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands with dumbbells parallel, palms inward. Thumbs lead upward and both weights stand vertically at the shoulders in middle panel.'),
  ('named/ash/across-v1.png','6666d1f3b3fee1d040c679c7541a1b9a1368e8115d6e10282eb0b3e0cfe5854a',2172,724,'dumbbell cross body hammer curl','0298','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b6983689-9e5a-450b-ba4e-3a46bc2954a3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Diagonaler Hammercurl im Wechsel
Summary: Den Unterarm diagonal zur Gegenseite führen
Purpose: Den Unterarm diagonal zur Gegenseite führen
Setup: Je eine leichte Kurzhantel seitlich mit den Handflächen zum Körper halten und aufrecht stehen.
Starting position: Je eine leichte Kurzhantel seitlich mit den Handflächen zum Körper halten und aufrecht stehen.
Ordered execution: 1. Je eine leichte Kurzhantel seitlich mit den Handflächen zum Körper halten und aufrecht stehen.
2. Die rechte Hantel mit dem Daumen voran schräg zur linken Schulter führen. Links bleibt der Arm lang.
3. Die rechte Hantel wieder neben den Körper senken und erst dann links beginnen.
Finish and reset: Die rechte Hantel wieder neben den Körper senken und erst dann links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust zeigt nach vorne; Nur nach stabilem Hammercurl unter direkter Aufsicht üben und bei Rumpfdrehung abbrechen
Quality criteria: Die Brust zeigt nach vorne. Nur nach stabilem Hammercurl unter direkter Aufsicht üben und bei Rumpfdrehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust zeigt nach vorne. Nur bis zur Körpermitte führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabilem Hammercurl unter direkter Aufsicht üben und bei Rumpfdrehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach stabilem Hammercurl unter direkter Aufsicht üben und bei Rumpfdrehung abbrechen.
Fallback: Nur bis zur Körpermitte führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating cross-body hammer curl
Summary: Guide the forearm diagonally across the body
Purpose: Guide the forearm diagonally across the body
Setup: Stand tall holding one light dumbbell at each side with the palms facing inward.
Starting position: Stand tall holding one light dumbbell at each side with the palms facing inward.
Ordered execution: 1. Stand tall holding one light dumbbell at each side with the palms facing inward.
2. Lead with the right thumb and curl the weight diagonally towards the left shoulder. Keep the left arm long.
3. Lower the right weight to the side before starting on the left.
Finish and reset: Lower the right weight to the side before starting on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest facing forward; Require a steady hammer curl and direct supervision and stop if the trunk turns
Quality criteria: Keep the chest facing forward. Require a steady hammer curl and direct supervision and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the chest facing forward. Curl only to the midline.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady hammer curl and direct supervision and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require a steady hammer curl and direct supervision and stop if the trunk turns.
Fallback: Curl only to the midline
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells. Only one curls towards OPPOSITE shoulder diagonally across chest. Other arm hangs straight.'),
  ('named/ash/leanhammer-v1.png','6c132fa4e91c62323f4c2a7fa2567e44f5476bdffc483b65c8532bd790008a8e',2172,724,'dumbbell standing concentration curl','0297','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ff33754-e070-4539-afc5-d9329451067e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Abgestützter Hammercurl im Stand
Summary: Den neutralen Griff in leichter Vorneigung halten
Purpose: Den neutralen Griff in leichter Vorneigung halten
Setup: Mit weichen Knien aus der Hüfte vorbeugen und links am linken Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach innen.
Starting position: Mit weichen Knien aus der Hüfte vorbeugen und links am linken Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach innen.
Ordered execution: 1. Mit weichen Knien aus der Hüfte vorbeugen und links am linken Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach innen.
2. Den rechten Ellenbogen beugen und den Daumen zur Schulter führen.
3. Die Hantel langsam senken und vor dem Wechsel aufrichten.
Finish and reset: Die Hantel langsam senken und vor dem Wechsel aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberarm ruhig hängen lassen; Erst nach stabiler Hüftbeugung unter direkter Aufsicht üben und bei rundem Rücken aufrichten
Quality criteria: Den Oberarm ruhig hängen lassen. Erst nach stabiler Hüftbeugung unter direkter Aufsicht üben und bei rundem Rücken aufrichten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberarm ruhig hängen lassen. Im aufrechten Stand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Hüftbeugung unter direkter Aufsicht üben und bei rundem Rücken aufrichten.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Hüftbeugung unter direkter Aufsicht üben und bei rundem Rücken aufrichten.
Fallback: Im aufrechten Stand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported standing hammer curl
Summary: Keep a neutral grip during a small forward lean
Purpose: Keep a neutral grip during a small forward lean
Setup: Soften the knees, hinge slightly and brace the left hand on the left thigh. Let a light dumbbell hang on the right with the palm inward.
Starting position: Soften the knees, hinge slightly and brace the left hand on the left thigh. Let a light dumbbell hang on the right with the palm inward.
Ordered execution: 1. Soften the knees, hinge slightly and brace the left hand on the left thigh. Let a light dumbbell hang on the right with the palm inward.
2. Bend the right elbow and lead with the thumb towards the shoulder.
3. Lower the weight slowly and stand tall before switching.
Finish and reset: Lower the weight slowly and stand tall before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm hanging still; Require direct supervision and a steady hinge first and stand up if the back rounds
Quality criteria: Keep the upper arm hanging still. Require direct supervision and a steady hinge first and stand up if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the upper arm hanging still. Practise upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady hinge first and stand up if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady hinge first and stand up if the back rounds.
Fallback: Practise upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE weight in right hand with palm facing inward, left hand resting on thigh in a small hip hinge. Thumb leads, middle frame weight vertical.'),
  ('named/ash/leanpalm-v1.png','6cf703ba0008949c99ba967d416726c1c99c8f29cc660f99836e328d2da37c59',2172,724,'dumbbell standing one arm concentration curl','0421','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c01ee929-8f67-43a5-98b8-f3e1808c5a42

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Abgestützter Kurzhantelcurl im Stand mit Untergriff
Summary: Den Untergriff bei ruhigem Oberarm halten
Purpose: Den Untergriff bei ruhigem Oberarm halten
Setup: Die Knie leicht beugen, aus der Hüfte nach vorne neigen und links am Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach vorne.
Starting position: Die Knie leicht beugen, aus der Hüfte nach vorne neigen und links am Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach vorne.
Ordered execution: 1. Die Knie leicht beugen, aus der Hüfte nach vorne neigen und links am Oberschenkel abstützen. Rechts hängt eine leichte Kurzhantel mit der Handfläche nach vorne.
2. Die Hantel mit der Handfläche zur Schulter führen und den Ellenbogen ruhig halten.
3. Die Hantel langsam senken und vor dem Seitenwechsel aufrichten.
Finish and reset: Die Hantel langsam senken und vor dem Seitenwechsel aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt gerade; Nur nach sicherer Hüftbeugung unter direkter Aufsicht üben und bei Rumpfschwung stoppen
Quality criteria: Das Handgelenk bleibt gerade. Nur nach sicherer Hüftbeugung unter direkter Aufsicht üben und bei Rumpfschwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt gerade. Aufrecht üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Hüftbeugung unter direkter Aufsicht üben und bei Rumpfschwung stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Hüftbeugung unter direkter Aufsicht üben und bei Rumpfschwung stoppen.
Fallback: Aufrecht üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported standing underhand curl
Summary: Maintain the underhand grip with a quiet upper arm
Purpose: Maintain the underhand grip with a quiet upper arm
Setup: Soften the knees, hinge forward and support the left hand on the thigh. Let a light dumbbell hang on the right with palm forward.
Starting position: Soften the knees, hinge forward and support the left hand on the thigh. Let a light dumbbell hang on the right with palm forward.
Ordered execution: 1. Soften the knees, hinge forward and support the left hand on the thigh. Let a light dumbbell hang on the right with palm forward.
2. Curl with palm towards the shoulder and hold the elbow still.
3. Lower the weight slowly and stand up before changing sides.
Finish and reset: Lower the weight slowly and stand up before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Require a steady hinge and direct supervision and stop if the trunk swings
Quality criteria: Keep the wrist straight. Require a steady hinge and direct supervision and stop if the trunk swings.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Practise upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady hinge and direct supervision and stop if the trunk swings.
Prerequisites: Understand the stop signal. Require a steady hinge and direct supervision and stop if the trunk swings.
Fallback: Practise upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE weight in right underhand grip, left hand resting on thigh in a small hip hinge. Palm faces up in curl, middle frame weight horizontal.'),
  ('named/ash/altpress-v1.png','7b36ba7901e0af655adfa2fd121dd00a345c25fbc7512d869c2fc992c7a62ba1',2172,724,'dumbbell standing alternate hammer curl and press','3560','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d930e665-a420-4d7c-a881-371fe69d6b02

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull, Drücken / Push

German exercise reference
Name: Hammercurl und Schulterdrücken im Wechsel
Summary: Die Bewegung über eine stabile Schulterposition verbinden
Purpose: Die Bewegung über eine stabile Schulterposition verbinden
Setup: Mit je einer leichten Kurzhantel seitlich im neutralen Griff aufrecht stehen und die Fläche über dem Kopf prüfen.
Starting position: Mit je einer leichten Kurzhantel seitlich im neutralen Griff aufrecht stehen und die Fläche über dem Kopf prüfen.
Ordered execution: 1. Mit je einer leichten Kurzhantel seitlich im neutralen Griff aufrecht stehen und die Fläche über dem Kopf prüfen.
2. Die rechte Hantel mit dem Daumen voran zur Schulter führen und aus sicherer Position gerade nach oben drücken. Links bleibt der Arm lang.
3. Die Hantel über die Schulter langsam zur Seite zurückführen und dann links üben.
Finish and reset: Die Hantel über die Schulter langsam zur Seite zurückführen und dann links üben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt unter dem Brustkorb; Nur nach sicherem einarmigem Drücken und Hammercurl unter direkter Aufsicht üben und bei Rücklage stoppen
Quality criteria: Das Becken bleibt unter dem Brustkorb. Nur nach sicherem einarmigem Drücken und Hammercurl unter direkter Aufsicht üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt unter dem Brustkorb. Nur bis zur Schulter beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem einarmigem Drücken und Hammercurl unter direkter Aufsicht üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem einarmigem Drücken und Hammercurl unter direkter Aufsicht üben und bei Rücklage stoppen.
Fallback: Nur bis zur Schulter beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating hammer curl to single-arm press
Summary: Link the movements through a stable shoulder position
Purpose: Link the movements through a stable shoulder position
Setup: Stand tall with a light dumbbell at each side in neutral grip and check overhead clearance.
Starting position: Stand tall with a light dumbbell at each side in neutral grip and check overhead clearance.
Ordered execution: 1. Stand tall with a light dumbbell at each side in neutral grip and check overhead clearance.
2. Lead with the right thumb to curl to the shoulder and press straight overhead from a secure position. Keep the left arm long.
3. Lower the weight slowly via the shoulder to the side and then change arms.
Finish and reset: Lower the weight slowly via the shoulder to the side and then change arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep pelvis under rib cage; Require a steady one-arm press and hammer curl and direct supervision and stop if leaning back
Quality criteria: Keep pelvis under rib cage. Require a steady one-arm press and hammer curl and direct supervision and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep pelvis under rib cage. Curl only to the shoulder.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady one-arm press and hammer curl and direct supervision and stop if leaning back.
Prerequisites: Understand the stop signal. Require a steady one-arm press and hammer curl and direct supervision and stop if leaning back.
Fallback: Curl only to the shoulder
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two dumbbells. Left stays by thigh throughout, right presses overhead then returns to right shoulder.'),
  ('named/ash/seat-v1.png','a8b6bfb2ac970a0f21f443af24b7a39ac1feeb36fa6ecae97cabc7567a3b373c',2172,724,'dumbbell seated bicep curl','0391','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2b97e9ce-8d1a-41a5-a6fe-3b3108378d0f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Kurzhantelcurl im Sitzen
Summary: Beide Ellenbogen aus stabilem Sitz gleichmäßig beugen
Purpose: Beide Ellenbogen aus stabilem Sitz gleichmäßig beugen
Setup: Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel mit der Handfläche nach vorne halten.
Starting position: Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel mit der Handfläche nach vorne halten.
Ordered execution: 1. Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel mit der Handfläche nach vorne halten.
2. Beide Ellenbogen beugen und die Hanteln gleichzeitig zu den Schultern führen.
3. Die Hanteln kontrolliert neben die Box senken.
Finish and reset: Die Hanteln kontrolliert neben die Box senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben am Rumpf; Unter direkter Aufsicht Sitz und seitlichen Abstand prüfen und bei Schwung stoppen
Quality criteria: Die Oberarme bleiben am Rumpf. Unter direkter Aufsicht Sitz und seitlichen Abstand prüfen und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben am Rumpf. Ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht Sitz und seitlichen Abstand prüfen und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht Sitz und seitlichen Abstand prüfen und bei Schwung stoppen.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-dumbbell underhand curl
Summary: Bend both elbows evenly from a stable seat
Purpose: Bend both elbows evenly from a stable seat
Setup: Sit on a solid box with feet planted and a light dumbbell at each side with palms forward.
Starting position: Sit on a solid box with feet planted and a light dumbbell at each side with palms forward.
Ordered execution: 1. Sit on a solid box with feet planted and a light dumbbell at each side with palms forward.
2. Bend both elbows and curl both weights towards the shoulders together.
3. Lower the weights with control beside the box.
Finish and reset: Lower the weights with control beside the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms close to the torso; Check the seat and side clearance under direct supervision and stop if swinging
Quality criteria: Keep upper arms close to the torso. Check the seat and side clearance under direct supervision and stop if swinging.
Common mistakes and corrections: Control is lost. → Keep upper arms close to the torso. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the seat and side clearance under direct supervision and stop if swinging.
Prerequisites: Understand the stop signal. Check the seat and side clearance under direct supervision and stop if swinging.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on a box. Two dumbbells hanging, then both curled palms up then lower.'),
  ('named/ash/seatalt-v1.png','e1426efab3e62a870c719af3baa01cbeefc475b2101263dcef8397811358f234',2172,724,'dumbbell alternate seated hammer curl','1648','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 007070a7-834c-4f22-a8cb-f661aa743faf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hammercurl im Sitzen im Wechsel
Summary: Im Sitzen beide Seiten nacheinander belasten
Purpose: Im Sitzen beide Seiten nacheinander belasten
Setup: Auf einer festen Box mit flachen Füßen sitzen und je eine leichte Kurzhantel mit der Handfläche zum Körper halten.
Starting position: Auf einer festen Box mit flachen Füßen sitzen und je eine leichte Kurzhantel mit der Handfläche zum Körper halten.
Ordered execution: 1. Auf einer festen Box mit flachen Füßen sitzen und je eine leichte Kurzhantel mit der Handfläche zum Körper halten.
2. Rechts die Hantel mit dem Daumen voran zur Schulter führen und den linken Arm lang lassen.
3. Erst rechts absenken und dann links beugen.
Finish and reset: Erst rechts absenken und dann links beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Unter direkter Aufsicht den Sitz prüfen und bei seitlichem Ausweichen stoppen
Quality criteria: Den Oberkörper aufrecht halten. Unter direkter Aufsicht den Sitz prüfen und bei seitlichem Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Abwechselnd ohne Last üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht den Sitz prüfen und bei seitlichem Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht den Sitz prüfen und bei seitlichem Ausweichen stoppen.
Fallback: Abwechselnd ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating seated hammer curl
Summary: Load one arm at a time while seated
Purpose: Load one arm at a time while seated
Setup: Sit on a firm box with feet flat and a light dumbbell at each side with palms inward.
Starting position: Sit on a firm box with feet flat and a light dumbbell at each side with palms inward.
Ordered execution: 1. Sit on a firm box with feet flat and a light dumbbell at each side with palms inward.
2. Curl the right weight towards the shoulder with thumb leading and the left arm long.
3. Lower the right weight before curling on the left.
Finish and reset: Lower the right weight before curling on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk upright; Check the seat under direct supervision and stop if leaning sideways
Quality criteria: Keep the trunk upright. Check the seat under direct supervision and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep the trunk upright. Alternate without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the seat under direct supervision and stop if leaning sideways.
Prerequisites: Understand the stop signal. Check the seat under direct supervision and stop if leaning sideways.
Fallback: Alternate without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box with two dumbbells in neutral grip, curl right only, then left only, thumbs upward.'),
  ('named/ash/seathammer-v1.png','59076e3c49bb4898fde063327e269e6693e68463f20f79fce5c4e54bf39bacec',2172,724,'dumbbell one arm seated hammer curl','1669','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f593900b-fc2c-4bff-a898-a628ff3aa4a5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Hammercurl im Sitzen
Summary: Mit einem Arm im neutralen Griff arbeiten
Purpose: Mit einem Arm im neutralen Griff arbeiten
Setup: Aufrecht auf einer festen Box sitzen und die linke Hand auf dem linken Oberschenkel ablegen. Rechts eine leichte Kurzhantel mit der Handfläche zum Bein halten.
Starting position: Aufrecht auf einer festen Box sitzen und die linke Hand auf dem linken Oberschenkel ablegen. Rechts eine leichte Kurzhantel mit der Handfläche zum Bein halten.
Ordered execution: 1. Aufrecht auf einer festen Box sitzen und die linke Hand auf dem linken Oberschenkel ablegen. Rechts eine leichte Kurzhantel mit der Handfläche zum Bein halten.
2. Die rechte Hantel mit dem Daumen voran zur Schulter führen.
3. Die Hantel neben die Box senken und vor dem Handwechsel sicher ablegen.
Finish and reset: Die Hantel neben die Box senken und vor dem Handwechsel sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die rechte Schulter bleibt tief; Unter direkter Aufsicht einen sicheren Sitz und freien Armweg prüfen und bei Schwung stoppen
Quality criteria: Die rechte Schulter bleibt tief. Unter direkter Aufsicht einen sicheren Sitz und freien Armweg prüfen und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die rechte Schulter bleibt tief. Den Weg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht einen sicheren Sitz und freien Armweg prüfen und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht einen sicheren Sitz und freien Armweg prüfen und bei Schwung stoppen.
Fallback: Den Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm seated hammer curl
Summary: Work one arm with a neutral grip
Purpose: Work one arm with a neutral grip
Setup: Sit upright on a firm box with the left hand resting on the left thigh. Hold a light dumbbell on the right with palm towards the leg.
Starting position: Sit upright on a firm box with the left hand resting on the left thigh. Hold a light dumbbell on the right with palm towards the leg.
Ordered execution: 1. Sit upright on a firm box with the left hand resting on the left thigh. Hold a light dumbbell on the right with palm towards the leg.
2. Lead with the right thumb and curl the weight towards the shoulder.
3. Lower beside the box and set the weight down securely before switching hands.
Finish and reset: Lower beside the box and set the weight down securely before switching hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the right shoulder down; Check seat stability and arm clearance under direct supervision and stop if swinging
Quality criteria: Keep the right shoulder down. Check seat stability and arm clearance under direct supervision and stop if swinging.
Common mistakes and corrections: Control is lost. → Keep the right shoulder down. Shorten the range.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check seat stability and arm clearance under direct supervision and stop if swinging.
Prerequisites: Understand the stop signal. Check seat stability and arm clearance under direct supervision and stop if swinging.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on a box, ONE dumbbell in right hand vertical at shoulder in panel 2. Other hand rests on thigh.'),
  ('named/ash/inside-v1.png','1b395fb13bd2a8429de1a40a9e76302656a31e63f5419e3c6fb313aff6a12037',2172,724,'dumbbell seated inner biceps curl','0393','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 98e71eea-d8bf-4290-bab5-a147cd483d8b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Curl mit den Oberarmen an den Innenschenkeln
Summary: Beide Arme mit seitlicher Abstützung beugen
Purpose: Beide Arme mit seitlicher Abstützung beugen
Setup: Auf einer festen Box breit sitzen und beide Oberarme innen an den Oberschenkeln anlegen. Zwei leichte Kurzhanteln im Untergriff mit Abstand halten.
Starting position: Auf einer festen Box breit sitzen und beide Oberarme innen an den Oberschenkeln anlegen. Zwei leichte Kurzhanteln im Untergriff mit Abstand halten.
Ordered execution: 1. Auf einer festen Box breit sitzen und beide Oberarme innen an den Oberschenkeln anlegen. Zwei leichte Kurzhanteln im Untergriff mit Abstand halten.
2. Beide Hanteln mit den Handflächen nach oben in getrennten Bahnen zu den Schultern führen.
3. Die Arme langsam wieder zwischen die Beine senken.
Finish and reset: Die Arme langsam wieder zwischen die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme behalten Kontakt; Unter direkter Aufsicht nach stabilem Sitz üben und bei zu wenig Platz für beide Hanteln einzeln arbeiten
Quality criteria: Die Oberarme behalten Kontakt. Unter direkter Aufsicht nach stabilem Sitz üben und bei zu wenig Platz für beide Hanteln einzeln arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme behalten Kontakt. Nur eine Seite üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach stabilem Sitz üben und bei zu wenig Platz für beide Hanteln einzeln arbeiten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach stabilem Sitz üben und bei zu wenig Platz für beide Hanteln einzeln arbeiten.
Fallback: Nur eine Seite üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm underhand curl braced against inner thighs
Summary: Bend both arms with side support
Purpose: Bend both arms with side support
Setup: Sit wide on a firm box and brace the upper arms against the inner thighs. Hold two light dumbbells apart in an underhand grip.
Starting position: Sit wide on a firm box and brace the upper arms against the inner thighs. Hold two light dumbbells apart in an underhand grip.
Ordered execution: 1. Sit wide on a firm box and brace the upper arms against the inner thighs. Hold two light dumbbells apart in an underhand grip.
2. Curl both weights on separate paths towards the shoulders with palms up.
3. Slowly lower the arms between the legs again.
Finish and reset: Slowly lower the arms between the legs again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms in contact; Require a steady seat and direct supervision and work one side at a time if clearance is limited
Quality criteria: Keep the upper arms in contact. Require a steady seat and direct supervision and work one side at a time if clearance is limited.
Common mistakes and corrections: Control is lost. → Keep the upper arms in contact. Work one side only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady seat and direct supervision and work one side at a time if clearance is limited.
Prerequisites: Understand the stop signal. Require a steady seat and direct supervision and work one side at a time if clearance is limited.
Fallback: Work one side only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting wide on box. Two separate horizontal dumbbells palms up, elbows inside thighs. Curl both, lower both.'),
  ('named/ash/innerneutral-v1.png','a7e27015ef358b4d0f15df78b48afe13bda3ba28114325d362a44f5e7a57c98a',2172,724,'dumbbell seated neutral wrist curl','0397','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 728e0a16-d6d0-482a-ba13-58d12fab98d6

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Abgestützter Hammercurl zwischen den Knien
Summary: Beide Arme mit parallelen Handflächen beugen
Purpose: Beide Arme mit parallelen Handflächen beugen
Setup: Auf einer festen Box breit sitzen und beide Ellenbogen innen an den Oberschenkeln anlegen. Je eine leichte Kurzhantel mit den Handflächen zueinander halten.
Starting position: Auf einer festen Box breit sitzen und beide Ellenbogen innen an den Oberschenkeln anlegen. Je eine leichte Kurzhantel mit den Handflächen zueinander halten.
Ordered execution: 1. Auf einer festen Box breit sitzen und beide Ellenbogen innen an den Oberschenkeln anlegen. Je eine leichte Kurzhantel mit den Handflächen zueinander halten.
2. Beide Daumen nach oben führen und die Hanteln mit Abstand zu den Schultern heben.
3. Die Hanteln mit unverändertem Griff langsam zwischen die Knie senken.
Finish and reset: Die Hanteln mit unverändertem Griff langsam zwischen die Knie senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur unter direkter Aufsicht bei stabilem Sitz und ausreichend Platz üben und bei Kontakt der Hanteln stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur unter direkter Aufsicht bei stabilem Sitz und ausreichend Platz üben und bei Kontakt der Hanteln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Nur einen Arm beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei stabilem Sitz und ausreichend Platz üben und bei Kontakt der Hanteln stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei stabilem Sitz und ausreichend Platz üben und bei Kontakt der Hanteln stoppen.
Fallback: Nur einen Arm beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported hammer curl between the knees
Summary: Bend both arms with palms facing each other
Purpose: Bend both arms with palms facing each other
Setup: Sit wide on a firm box and brace the elbows against the inner thighs. Hold one light dumbbell in each hand with palms facing each other.
Starting position: Sit wide on a firm box and brace the elbows against the inner thighs. Hold one light dumbbell in each hand with palms facing each other.
Ordered execution: 1. Sit wide on a firm box and brace the elbows against the inner thighs. Hold one light dumbbell in each hand with palms facing each other.
2. Lead with both thumbs and curl towards the shoulders with space between the weights.
3. Lower the weights slowly between the knees without changing grip.
Finish and reset: Lower the weights slowly between the knees without changing grip.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Require a steady seat, adequate clearance and direct supervision and stop if the weights touch
Quality criteria: Keep the wrists straight. Require a steady seat, adequate clearance and direct supervision and stop if the weights touch.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Curl one arm only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady seat, adequate clearance and direct supervision and stop if the weights touch.
Prerequisites: Understand the stop signal. Require a steady seat, adequate clearance and direct supervision and stop if the weights touch.
Fallback: Curl one arm only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit wide on box, elbows on inner thighs. Both dumbbells in neutral grip with thumbs up, parallel as they rise then fall.'),
  ('named/ash/seatpress-v1.png','2a8f8b2ebda25d9e6a8a513157771716ecdcdbdd13745ba02d3c4f502d8f8f70',2172,724,'dumbbell seated biceps curl to shoulder press','3547','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0d6d6ceb-4799-493a-8ad8-bb09fec2be10

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull, Drücken / Push

German exercise reference
Name: Kurzhantelcurl mit Schulterdrücken im Sitzen
Summary: Beide Arme vom Untergriff in die Druckposition führen
Purpose: Beide Arme vom Untergriff in die Druckposition führen
Setup: Mit festen Füßen auf einer stabilen Box sitzen und zwei leichte Kurzhanteln seitlich im Untergriff halten.
Starting position: Mit festen Füßen auf einer stabilen Box sitzen und zwei leichte Kurzhanteln seitlich im Untergriff halten.
Ordered execution: 1. Mit festen Füßen auf einer stabilen Box sitzen und zwei leichte Kurzhanteln seitlich im Untergriff halten.
2. Beide Hanteln zu den Schultern führen, die Handflächen ruhig nach vorne drehen und die Hanteln gerade nach oben drücken.
3. Die Hanteln erst zu den Schultern und dann langsam zu den Seiten zurückführen.
Finish and reset: Die Hanteln erst zu den Schultern und dann langsam zu den Seiten zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur nach sicherem Drücken und Curl unter direkter Aufsicht mit freier Fläche über dem Kopf üben und bei Rücklage stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Nur nach sicherem Drücken und Curl unter direkter Aufsicht mit freier Fläche über dem Kopf üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Nur bis zu den Schultern beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Drücken und Curl unter direkter Aufsicht mit freier Fläche über dem Kopf üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Drücken und Curl unter direkter Aufsicht mit freier Fläche über dem Kopf üben und bei Rücklage stoppen.
Fallback: Nur bis zu den Schultern beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated dumbbell curl to shoulder press
Summary: Move both arms from an underhand grip into a press
Purpose: Move both arms from an underhand grip into a press
Setup: Sit on a stable box with feet planted and two light dumbbells at the sides in an underhand grip.
Starting position: Sit on a stable box with feet planted and two light dumbbells at the sides in an underhand grip.
Ordered execution: 1. Sit on a stable box with feet planted and two light dumbbells at the sides in an underhand grip.
2. Curl both weights to the shoulders, smoothly turn palms forward and press straight overhead.
3. Lower to the shoulders first and then slowly down to the sides.
Finish and reset: Lower to the shoulders first and then slowly down to the sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require direct supervision, steady presses and curls and overhead clearance and stop if leaning back
Quality criteria: Keep ribs over the pelvis. Require direct supervision, steady presses and curls and overhead clearance and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Curl only to shoulder height.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, steady presses and curls and overhead clearance and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision, steady presses and curls and overhead clearance and stop if leaning back.
Fallback: Curl only to shoulder height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box. Two dumbbells at sides, both pressed overhead, both return to shoulders.'),
  ('named/ash/palmup-v1.png','70d2bdc84e23aadf57013ec187d50d893b65ad002e955aca2298ce0f5c7ed852',2172,724,'dumbbell one arm seated neutral wrist curl','1415','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c6291d3e-87d2-40a7-b773-9f28aee1e410

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einseitiges Handgelenkbeugen im Sitzen
Summary: Die Handfläche bei ruhigem Unterarm anheben
Purpose: Die Handfläche bei ruhigem Unterarm anheben
Setup: Auf einer stabilen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Die Hand ragt mit einer sehr leichten Kurzhantel im Untergriff über das Knie hinaus.
Starting position: Auf einer stabilen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Die Hand ragt mit einer sehr leichten Kurzhantel im Untergriff über das Knie hinaus.
Ordered execution: 1. Auf einer stabilen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Die Hand ragt mit einer sehr leichten Kurzhantel im Untergriff über das Knie hinaus.
2. Die Handfläche aus dem Handgelenk nur wenig anheben und den Griff geschlossen halten.
3. Langsam in die neutrale Stellung zurückkehren und nach dem Absetzen wechseln.
Finish and reset: Langsam in die neutrale Stellung zurückkehren und nach dem Absetzen wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Unterarm liegt durchgehend auf; Nur unter direkter Aufsicht nach freier Bewegung ohne Last üben und bei Ziehen stoppen
Quality criteria: Der Unterarm liegt durchgehend auf. Nur unter direkter Aufsicht nach freier Bewegung ohne Last üben und bei Ziehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Unterarm liegt durchgehend auf. Die Hand ohne Hantel bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach freier Bewegung ohne Last üben und bei Ziehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach freier Bewegung ohne Last üben und bei Ziehen stoppen.
Fallback: Die Hand ohne Hantel bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-wrist flexion with a dumbbell
Summary: Lift the palm while keeping the forearm still
Purpose: Lift the palm while keeping the forearm still
Setup: Sit on a stable box with right forearm resting on the thigh. Hold a very light dumbbell just beyond the knee with palm up.
Starting position: Sit on a stable box with right forearm resting on the thigh. Hold a very light dumbbell just beyond the knee with palm up.
Ordered execution: 1. Sit on a stable box with right forearm resting on the thigh. Hold a very light dumbbell just beyond the knee with palm up.
2. Lift the palm a little at the wrist with the grip closed.
3. Return slowly to neutral and change sides after setting the weight down.
Finish and reset: Return slowly to neutral and change sides after setting the weight down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearm fully supported; Require direct supervision and comfortable unloaded motion first and stop if there is pulling discomfort
Quality criteria: Keep the forearm fully supported. Require direct supervision and comfortable unloaded motion first and stop if there is pulling discomfort.
Common mistakes and corrections: Control is lost. → Keep the forearm fully supported. Move the hand without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and comfortable unloaded motion first and stop if there is pulling discomfort.
Prerequisites: Understand the stop signal. Require direct supervision and comfortable unloaded motion first and stop if there is pulling discomfort.
Fallback: Move the hand without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, forearm supported on thigh throughout. One tiny dumbbell palm UP, bend at wrist only.'),
  ('named/ash/roll-v1.png','70b1b103945074d53780eb6746f6d67f31d596f64815c7b83580f71441de8f63',2172,724,'dumbbell one arm wrist curl','0358','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48c8ec8b-b2d7-4fe6-a0d9-bd93f67f3431

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handtuch mit den Fingern zur Handfläche ziehen
Summary: Finger und Handgelenk beim Greifen koordinieren
Purpose: Finger und Handgelenk beim Greifen koordinieren
Setup: Auf einer festen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Bei offener Handfläche ein kleines gerolltes Handtuch auf die Finger legen.
Starting position: Auf einer festen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Bei offener Handfläche ein kleines gerolltes Handtuch auf die Finger legen.
Ordered execution: 1. Auf einer festen Box sitzen und den rechten Unterarm auf dem Oberschenkel ablegen. Bei offener Handfläche ein kleines gerolltes Handtuch auf die Finger legen.
2. Das Handtuch mit den Fingern in die Hand ziehen und die Handfläche etwas anheben.
3. Das Handgelenk begradigen, die Finger öffnen und das Tuch in die andere Hand legen.
Finish and reset: Das Handgelenk begradigen, die Finger öffnen und das Tuch in die andere Hand legen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Unterarm bleibt liegen; Das Tuch locker greifen und bei Spannung in den Fingern lösen
Quality criteria: Der Unterarm bleibt liegen. Das Tuch locker greifen und bei Spannung in den Fingern lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Unterarm bleibt liegen. Nur die Finger schließen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Tuch locker greifen und bei Spannung in den Fingern lösen.
Prerequisites: Stoppsignal verstehen. Das Tuch locker greifen und bei Spannung in den Fingern lösen.
Fallback: Nur die Finger schließen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Fingertip towel draw with a small wrist curl
Summary: Coordinate fingers and wrist during a grip
Purpose: Coordinate fingers and wrist during a grip
Setup: Sit on a firm box with the right forearm resting on the thigh. Place a small rolled towel across the fingers of the open upward-facing hand.
Starting position: Sit on a firm box with the right forearm resting on the thigh. Place a small rolled towel across the fingers of the open upward-facing hand.
Ordered execution: 1. Sit on a firm box with the right forearm resting on the thigh. Place a small rolled towel across the fingers of the open upward-facing hand.
2. Draw the towel into the palm with the fingers and lift the palm slightly.
3. Straighten the wrist, open the fingers and transfer the towel to the other hand.
Finish and reset: Straighten the wrist, open the fingers and transfer the towel to the other hand.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearm supported; Grip the towel gently and release if the fingers tense up
Quality criteria: Keep the forearm supported. Grip the towel gently and release if the fingers tense up.
Common mistakes and corrections: Control is lost. → Keep the forearm supported. Close the fingers only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Grip the towel gently and release if the fingers tense up.
Prerequisites: Understand the stop signal. Grip the towel gently and release if the fingers tense up.
Fallback: Close the fingers only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, forearm on thigh. Small rolled towel on palm, close fingers around towel then open hand.'),
  ('named/ash/palmdown-v2.png','856c2d1e492ad5aa0f477242d7e0236dbe3bf9d2e3ca32fca2666c1ff1c98a9c',2172,724,'dumbbell over bench one arm wrist curl - strength variation','0367','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4db34cc7-6735-4c80-839d-7771d8c37af7

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einseitiges Handgelenkstrecken an der Box
Summary: Den Handrücken mit abgestütztem Unterarm anheben
Purpose: Den Handrücken mit abgestütztem Unterarm anheben
Setup: Auf einer Matte vor einer niedrigen festen Box knien und den rechten Unterarm darauf ablegen. Die Hand hält eine sehr leichte Kurzhantel im Obergriff über die Kante hinaus.
Starting position: Auf einer Matte vor einer niedrigen festen Box knien und den rechten Unterarm darauf ablegen. Die Hand hält eine sehr leichte Kurzhantel im Obergriff über die Kante hinaus.
Ordered execution: 1. Auf einer Matte vor einer niedrigen festen Box knien und den rechten Unterarm darauf ablegen. Die Hand hält eine sehr leichte Kurzhantel im Obergriff über die Kante hinaus.
2. Den Handrücken bei geschlossenem Griff nur wenig anheben.
3. Zur neutralen Handstellung zurückkehren und die Hantel vor dem Wechsel ablegen.
Finish and reset: Zur neutralen Handstellung zurückkehren und die Hantel vor dem Wechsel ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogen bleibt auf der Box; Unter direkter Aufsicht die Kante und den Halt prüfen und bei Druck auf Knie oder Unterarm stoppen
Quality criteria: Der Ellenbogen bleibt auf der Box. Unter direkter Aufsicht die Kante und den Halt prüfen und bei Druck auf Knie oder Unterarm stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogen bleibt auf der Box. Ohne Hantel üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht die Kante und den Halt prüfen und bei Druck auf Knie oder Unterarm stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht die Kante und den Halt prüfen und bei Druck auf Knie oder Unterarm stoppen.
Fallback: Ohne Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-wrist extension supported on a box
Summary: Raise the back of the hand with the forearm supported
Purpose: Raise the back of the hand with the forearm supported
Setup: Kneel on a mat at a low stable box and rest the right forearm on it. Hold a very light dumbbell just past the edge with palm down.
Starting position: Kneel on a mat at a low stable box and rest the right forearm on it. Hold a very light dumbbell just past the edge with palm down.
Ordered execution: 1. Kneel on a mat at a low stable box and rest the right forearm on it. Hold a very light dumbbell just past the edge with palm down.
2. Raise the back of the hand a little with the grip closed.
3. Return to neutral and set the weight down before switching.
Finish and reset: Return to neutral and set the weight down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow on the box; Check the edge and grip under direct supervision and stop for pressure on knees or forearm
Quality criteria: Keep the elbow on the box. Check the edge and grip under direct supervision and stop for pressure on knees or forearm.
Common mistakes and corrections: Control is lost. → Keep the elbow on the box. Practise without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the edge and grip under direct supervision and stop for pressure on knees or forearm.
Prerequisites: Understand the stop signal. Check the edge and grip under direct supervision and stop for pressure on knees or forearm.
Fallback: Practise without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on mat facing box. Right forearm supported on top of box. One tiny dumbbell beyond edge, palm DOWN, move only wrist. Important correction. True side view kneeling FACING right, box directly in front, right ELBOW AND ENTIRE FOREARM from elbow to wrist lie flat on the padded TOP of the box at all times. Only fist extends a few cm beyond far edge. Palm faces down in all views, arrow shows just fist lifting. Left hand rests on thigh.'),
  ('named/ash/bothup-v3.png','0d20fe973f32370faa3d3b1d62ae2cec47247521670a7d1f22b95c0441b5a24b',2146,733,'dumbbell over bench wrist curl','0368','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e3a462a2-2fd4-49c2-836b-ead44ba8eb42

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidseitiges Handgelenkbeugen im Kniestand
Summary: Beide Handflächen gleichzeitig an der Box heben
Purpose: Beide Handflächen gleichzeitig an der Box heben
Setup: Auf einer Matte vor einer festen niedrigen Box knien und die Unterarme darauflegen. Je eine sehr leichte Kurzhantel im Untergriff knapp über die Kante hinaus halten.
Starting position: Auf einer Matte vor einer festen niedrigen Box knien und die Unterarme darauflegen. Je eine sehr leichte Kurzhantel im Untergriff knapp über die Kante hinaus halten.
Ordered execution: 1. Auf einer Matte vor einer festen niedrigen Box knien und die Unterarme darauflegen. Je eine sehr leichte Kurzhantel im Untergriff knapp über die Kante hinaus halten.
2. Beide Handflächen gleichzeitig mit einem kleinen Weg im Handgelenk anheben.
3. Beide Hände langsam zur neutralen Stellung absenken und die Hanteln ablegen.
Finish and reset: Beide Hände langsam zur neutralen Stellung absenken und die Hanteln ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben parallel auf der Box; Unter direkter Aufsicht freien Platz und geschlossenen Griff prüfen und bei Druck auf den Unterarm stoppen
Quality criteria: Die Unterarme bleiben parallel auf der Box. Unter direkter Aufsicht freien Platz und geschlossenen Griff prüfen und bei Druck auf den Unterarm stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben parallel auf der Box. Nur eine Seite ohne Last bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht freien Platz und geschlossenen Griff prüfen und bei Druck auf den Unterarm stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht freien Platz und geschlossenen Griff prüfen und bei Druck auf den Unterarm stoppen.
Fallback: Nur eine Seite ohne Last bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling two-wrist flexion over a box
Summary: Lift both palms together at the edge of a box
Purpose: Lift both palms together at the edge of a box
Setup: Kneel on a mat at a low firm box with both forearms supported on top. Hold a very light dumbbell in each hand just past the edge with palms up.
Starting position: Kneel on a mat at a low firm box with both forearms supported on top. Hold a very light dumbbell in each hand just past the edge with palms up.
Ordered execution: 1. Kneel on a mat at a low firm box with both forearms supported on top. Hold a very light dumbbell in each hand just past the edge with palms up.
2. Lift both palms together through a small wrist movement.
3. Lower both hands slowly to neutral and put the weights down.
Finish and reset: Lower both hands slowly to neutral and put the weights down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms parallel on the box; Check clearance and closed grips under direct supervision and stop for forearm pressure
Quality criteria: Keep forearms parallel on the box. Check clearance and closed grips under direct supervision and stop for forearm pressure.
Common mistakes and corrections: Control is lost. → Keep forearms parallel on the box. Move one side without load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check clearance and closed grips under direct supervision and stop for forearm pressure.
Prerequisites: Understand the stop signal. Check clearance and closed grips under direct supervision and stop for forearm pressure.
Fallback: Move one side without load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on mat facing low box. Forearms horizontal resting on box, two tiny dumbbells palms UP hanging over edge. Only wrists move. Important correction. Wrists protrude beyond box edge. In EVERY frame show the open side of the hands facing UP, visible fingers curled around handles, as in receiving two gifts from above, with forearms resting flat on top of the box. Show a small wrist bend ONLY. Correction supersedes all previous visual directions. In every panel draw unmistakable underhand grip. Add a large circular close up of the hand resting PALM UP under the dumbbell in each panel. The steel handle rests on the open upward-facing palm with the finger pads visible wrapping up from BELOW the dumbbell, back of hand faces the ground. Side view. NO OVERHAND GRIP!'),
  ('named/ash/bolster-v1.png','38ddd37e2779445459a92d2c2d3040f5a4cb35f72e9046d3562530e2453deb88',2172,724,'dumbbell over bench neutral wrist curl','0365','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2fbf912d-4e95-4460-b553-b3cbd5067eca

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Curl mit Oberarmauflage auf der Box
Summary: Die Ellenbogen mit aufgelegten Oberarmen beugen
Purpose: Die Ellenbogen mit aufgelegten Oberarmen beugen
Setup: Auf einer Matte vor einer niedrigen festen Box knien und die Oberarme auf der gepolsterten Oberseite ablegen. Zwei leichte Kurzhanteln im Untergriff vor der Kante halten.
Starting position: Auf einer Matte vor einer niedrigen festen Box knien und die Oberarme auf der gepolsterten Oberseite ablegen. Zwei leichte Kurzhanteln im Untergriff vor der Kante halten.
Ordered execution: 1. Auf einer Matte vor einer niedrigen festen Box knien und die Oberarme auf der gepolsterten Oberseite ablegen. Zwei leichte Kurzhanteln im Untergriff vor der Kante halten.
2. Beide Ellenbogen beugen und die Hanteln mit geraden Handgelenken in Richtung Schultern führen.
3. Die Unterarme kontrolliert bis kurz vor die Streckung senken.
Finish and reset: Die Unterarme kontrolliert bis kurz vor die Streckung senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben auf der Auflage; Unter direkter Aufsicht Polsterung und freien Hantelweg prüfen und bei Druck an den Ellenbogen abbrechen
Quality criteria: Die Oberarme bleiben auf der Auflage. Unter direkter Aufsicht Polsterung und freien Hantelweg prüfen und bei Druck an den Ellenbogen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben auf der Auflage. Ohne Last üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht Polsterung und freien Hantelweg prüfen und bei Druck an den Ellenbogen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht Polsterung und freien Hantelweg prüfen und bei Druck an den Ellenbogen abbrechen.
Fallback: Ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm curl with upper arms supported on a box
Summary: Bend the elbows while the upper arms are supported
Purpose: Bend the elbows while the upper arms are supported
Setup: Kneel on a mat at a low firm box with upper arms resting on its padded top. Hold two light dumbbells beyond the edge with palms up.
Starting position: Kneel on a mat at a low firm box with upper arms resting on its padded top. Hold two light dumbbells beyond the edge with palms up.
Ordered execution: 1. Kneel on a mat at a low firm box with upper arms resting on its padded top. Hold two light dumbbells beyond the edge with palms up.
2. Bend both elbows and curl the weights towards the shoulders with straight wrists.
3. Lower the forearms with control until just short of full extension.
Finish and reset: Lower the forearms with control until just short of full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms on the support; Check padding and clearance under direct supervision and stop for pressure at the elbows
Quality criteria: Keep upper arms on the support. Check padding and clearance under direct supervision and stop for pressure at the elbows.
Common mistakes and corrections: Control is lost. → Keep upper arms on the support. Practise without load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check padding and clearance under direct supervision and stop for pressure at the elbows.
Prerequisites: Understand the stop signal. Check padding and clearance under direct supervision and stop for pressure at the elbows.
Fallback: Practise without load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on mat facing box, upper arms on top. BOTH dumbbells curl up as elbows bend and then lower, elbows stay on box.'),
  ('named/ash/supine-v1.png','2f5020cbcfa783a38d43b994e15803c0d4617adfb0560f6d2ceedaf90c243066',2172,724,'dumbbell lying supination on floor','2706','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bfaf73ce-cc98-452a-ac2e-b185936ba1a3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzer Untergriffcurl in Rückenlage auf der Matte
Summary: Die Unterarme bei fest aufliegenden Oberarmen bewegen
Purpose: Die Unterarme bei fest aufliegenden Oberarmen bewegen
Setup: Mit aufgestellten Füßen auf einer Matte auf dem Rücken liegen. Zwei sehr leichte Kurzhanteln neben der Hüfte mit den Handflächen nach oben halten.
Starting position: Mit aufgestellten Füßen auf einer Matte auf dem Rücken liegen. Zwei sehr leichte Kurzhanteln neben der Hüfte mit den Handflächen nach oben halten.
Ordered execution: 1. Mit aufgestellten Füßen auf einer Matte auf dem Rücken liegen. Zwei sehr leichte Kurzhanteln neben der Hüfte mit den Handflächen nach oben halten.
2. Beide Ellenbogen beugen und die Hanteln nur bis senkrecht über die Ellenbogen führen.
3. Beide Unterarme langsam neben dem Körper zur Matte zurückführen.
Finish and reset: Beide Unterarme langsam neben dem Körper zur Matte zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben auf der Matte; Nur unter direkter Aufsicht mit sicherem Griff und freier Ablage neben der Hüfte üben und vor dem Kippen zum Gesicht stoppen
Quality criteria: Die Oberarme bleiben auf der Matte. Nur unter direkter Aufsicht mit sicherem Griff und freier Ablage neben der Hüfte üben und vor dem Kippen zum Gesicht stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben auf der Matte. Die Bewegung ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherem Griff und freier Ablage neben der Hüfte üben und vor dem Kippen zum Gesicht stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherem Griff und freier Ablage neben der Hüfte üben und vor dem Kippen zum Gesicht stoppen.
Fallback: Die Bewegung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short supine underhand curl on a mat
Summary: Move the forearms with upper arms firmly grounded
Purpose: Move the forearms with upper arms firmly grounded
Setup: Lie on the back on a mat with feet planted. Hold two very light dumbbells beside the hips with palms up.
Starting position: Lie on the back on a mat with feet planted. Hold two very light dumbbells beside the hips with palms up.
Ordered execution: 1. Lie on the back on a mat with feet planted. Hold two very light dumbbells beside the hips with palms up.
2. Bend both elbows and bring the weights only to vertical above the elbows.
3. Slowly return both forearms to the mat beside the body.
Finish and reset: Slowly return both forearms to the mat beside the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms on the mat; Require direct supervision, secure grips and space beside the hips and stop before tipping towards the face
Quality criteria: Keep the upper arms on the mat. Require direct supervision, secure grips and space beside the hips and stop before tipping towards the face.
Common mistakes and corrections: Control is lost. → Keep the upper arms on the mat. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, secure grips and space beside the hips and stop before tipping towards the face.
Prerequisites: Understand the stop signal. Require direct supervision, secure grips and space beside the hips and stop before tipping towards the face.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat feet planted. Two tiny dumbbells by hips, both forearms vertical then lower to mat, head remains on mat.'),
  ('named/ash/flat-v2.png','381a7cd833992f565baca2542ed11ef9db39fb7a7c7d5f3aa705406df03fae64',2172,724,'dumbbell lying supine biceps curl','0350','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2220bdd6-a44d-404a-a1c8-142907fac57a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Untergriffcurl in Rückenlage auf der Flachbank
Summary: Die Ellenbogen neben der Bank kontrolliert beugen
Purpose: Die Ellenbogen neben der Bank kontrolliert beugen
Setup: Auf einer geprüften Flachbank in Rückenlage Kopf und Rücken abstützen und die Füße aufstellen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben neben den Hüften halten.
Starting position: Auf einer geprüften Flachbank in Rückenlage Kopf und Rücken abstützen und die Füße aufstellen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben neben den Hüften halten.
Ordered execution: 1. Auf einer geprüften Flachbank in Rückenlage Kopf und Rücken abstützen und die Füße aufstellen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben neben den Hüften halten.
2. Die Ellenbogen bei ruhigen Oberarmen beugen, bis die Hanteln seitlich senkrecht über den Ellenbogen stehen.
3. Beide Hanteln langsam neben die Hüften senken und gesichert abgeben.
Finish and reset: Beide Hanteln langsam neben die Hüften senken und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Gewichte bleiben seitlich neben dem Körper; Nur mit direkter Übergabe durch die Aufsicht nach sicherem Bodencurl üben und bei Schulterzug stoppen
Quality criteria: Die Gewichte bleiben seitlich neben dem Körper. Nur mit direkter Übergabe durch die Aufsicht nach sicherem Bodencurl üben und bei Schulterzug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Gewichte bleiben seitlich neben dem Körper. Ohne Hanteln auf der Matte üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht nach sicherem Bodencurl üben und bei Schulterzug stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht nach sicherem Bodencurl üben und bei Schulterzug stoppen.
Fallback: Ohne Hanteln auf der Matte üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine underhand curl on a flat bench
Summary: Control elbow flexion beside the bench
Purpose: Control elbow flexion beside the bench
Setup: Lie face up on a checked flat bench with head and back supported and feet planted. Hold two very light dumbbells beside the hips with palms up.
Starting position: Lie face up on a checked flat bench with head and back supported and feet planted. Hold two very light dumbbells beside the hips with palms up.
Ordered execution: 1. Lie face up on a checked flat bench with head and back supported and feet planted. Hold two very light dumbbells beside the hips with palms up.
2. Keep the upper arms still and curl until the weights are vertical above the elbows at the sides.
3. Slowly lower both weights beside the hips and hand them back securely.
Finish and reset: Slowly lower both weights beside the hips and hand them back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weights beside the body; Require a supervised handoff and a steady floor curl first and stop for shoulder discomfort
Quality criteria: Keep weights beside the body. Require a supervised handoff and a steady floor curl first and stop for shoulder discomfort.
Common mistakes and corrections: Control is lost. → Keep weights beside the body. Practise on a mat without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a supervised handoff and a steady floor curl first and stop for shoulder discomfort.
Prerequisites: Understand the stop signal. Require a supervised handoff and a steady floor curl first and stop for shoulder discomfort.
Fallback: Practise on a mat without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face up on flat bench supporting head with both feet on floor. Two weights by hips, forearms vertical then lower. Important correction. Shoulders and upper arms must remain horizontal and supported on the cushioned wide flat bench. Upper arms parallel to floor. Start AND end with tiny dumbbells BESIDE THE HIPS AT BENCH HEIGHT (never beneath bench height). In middle forearms point straight to ceiling with dumbbells above elbows.'),
  ('named/ash/prone-v1.png','1e70e079d4e66bffd01ee6d29fc9b2504319398de9201e75ade53e91d8b1e7f3',2172,724,'dumbbell one arm prone curl','1665','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 27deaaab-c233-4d0c-bec5-9a126e87aef5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Obergriffcurl in Bauchlage auf der Flachbank
Summary: Den Ellenbogen bei frei hängendem Oberarm beugen
Purpose: Den Ellenbogen bei frei hängendem Oberarm beugen
Setup: Auf einer standsicheren Flachbank bäuchlings liegen, die Füße am Boden und links an der Bank abstützen. Rechts hängt eine sehr leichte Kurzhantel im Obergriff seitlich frei.
Starting position: Auf einer standsicheren Flachbank bäuchlings liegen, die Füße am Boden und links an der Bank abstützen. Rechts hängt eine sehr leichte Kurzhantel im Obergriff seitlich frei.
Ordered execution: 1. Auf einer standsicheren Flachbank bäuchlings liegen, die Füße am Boden und links an der Bank abstützen. Rechts hängt eine sehr leichte Kurzhantel im Obergriff seitlich frei.
2. Den rechten Ellenbogen beugen und den Handrücken nach oben führen, solange die Hantel frei an der Bank vorbeigeht.
3. Den Arm langsam strecken und vor dem Wechsel die Hantel gesichert abgeben.
Finish and reset: Den Arm langsam strecken und vor dem Wechsel die Hantel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt lang und die Atmung frei; Nur mit direkter Übergabe durch die Aufsicht und sicherer Auflage üben und bei Kontakt mit der Bank abbrechen
Quality criteria: Der Nacken bleibt lang und die Atmung frei. Nur mit direkter Übergabe durch die Aufsicht und sicherer Auflage üben und bei Kontakt mit der Bank abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt lang und die Atmung frei. Im Stand ohne Last üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht und sicherer Auflage üben und bei Kontakt mit der Bank abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht und sicherer Auflage üben und bei Kontakt mit der Bank abbrechen.
Fallback: Im Stand ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone single-arm overhand curl on a flat bench
Summary: Bend the elbow with the upper arm hanging freely
Purpose: Bend the elbow with the upper arm hanging freely
Setup: Lie face down on a stable flat bench with feet planted and left hand braced on the bench. Let one very light dumbbell hang freely on the right in an overhand grip.
Starting position: Lie face down on a stable flat bench with feet planted and left hand braced on the bench. Let one very light dumbbell hang freely on the right in an overhand grip.
Ordered execution: 1. Lie face down on a stable flat bench with feet planted and left hand braced on the bench. Let one very light dumbbell hang freely on the right in an overhand grip.
2. Bend the right elbow and lead with the back of the hand while keeping the weight clear of the bench.
3. Straighten the arm slowly and hand back the weight securely before changing sides.
Finish and reset: Straighten the arm slowly and hand back the weight securely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long and breathing free; Require stable support and a supervised handoff and stop if the weight contacts the bench
Quality criteria: Keep the neck long and breathing free. Require stable support and a supervised handoff and stop if the weight contacts the bench.
Common mistakes and corrections: Control is lost. → Keep the neck long and breathing free. Practise standing without a load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable support and a supervised handoff and stop if the weight contacts the bench.
Prerequisites: Understand the stop signal. Require stable support and a supervised handoff and stop if the weight contacts the bench.
Fallback: Practise standing without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face DOWN on flat bench with both feet on floor. ONE weight in near hand hanging down then elbow curls then lower.'),
  ('named/ash/turn-v1.png','ee970f6b4d2c0d18fd89e873e56974dcd9fe443292795591b646b8e7a6556380',2172,724,'dumbbell lying pronation','0347','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e429f93b-e235-4472-bd10-4a4c7736a4bb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Kurzhantelcurl in Bauchlage mit Unterarmdrehung
Summary: Die Griffdrehung während der Armbeugung dosieren
Purpose: Die Griffdrehung während der Armbeugung dosieren
Setup: Bäuchlings auf einer standsicheren Flachbank mit festen Füßen liegen und zwei sehr leichte Kurzhanteln seitlich mit den Handflächen nach vorne hängen lassen.
Starting position: Bäuchlings auf einer standsicheren Flachbank mit festen Füßen liegen und zwei sehr leichte Kurzhanteln seitlich mit den Handflächen nach vorne hängen lassen.
Ordered execution: 1. Bäuchlings auf einer standsicheren Flachbank mit festen Füßen liegen und zwei sehr leichte Kurzhanteln seitlich mit den Handflächen nach vorne hängen lassen.
2. Beide Ellenbogen wenig beugen und die Unterarme langsam nach innen drehen, bis die Handflächen zum Boden zeigen.
3. Die Drehung zurücknehmen, beide Arme langsam strecken und die Hanteln gesichert abgeben.
Finish and reset: Die Drehung zurücknehmen, beide Arme langsam strecken und die Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur mit direkter Übergabe durch die Aufsicht und freier Atmung nach sicherer Drehung ohne Last üben und bei Zug stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur mit direkter Übergabe durch die Aufsicht und freier Atmung nach sicherer Drehung ohne Last üben und bei Zug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Hände ohne Gewicht drehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht und freier Atmung nach sicherer Drehung ohne Last üben und bei Zug stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht und freier Atmung nach sicherer Drehung ohne Last üben und bei Zug stoppen.
Fallback: Die Hände ohne Gewicht drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone dumbbell curl with forearm rotation
Summary: Control forearm rotation during elbow flexion
Purpose: Control forearm rotation during elbow flexion
Setup: Lie face down on a stable flat bench with feet planted and two very light dumbbells hanging at the sides with palms forward.
Starting position: Lie face down on a stable flat bench with feet planted and two very light dumbbells hanging at the sides with palms forward.
Ordered execution: 1. Lie face down on a stable flat bench with feet planted and two very light dumbbells hanging at the sides with palms forward.
2. Bend both elbows slightly and slowly turn the forearms inward until the palms face the ground.
3. Reverse the turn, slowly straighten both arms and hand the weights back securely.
Finish and reset: Reverse the turn, slowly straighten both arms and hand the weights back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require a supervised handoff, free breathing and comfortable unloaded rotation first and stop if pulling occurs
Quality criteria: Keep wrists straight. Require a supervised handoff, free breathing and comfortable unloaded rotation first and stop if pulling occurs.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Turn empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a supervised handoff, free breathing and comfortable unloaded rotation first and stop if pulling occurs.
Prerequisites: Understand the stop signal. Require a supervised handoff, free breathing and comfortable unloaded rotation first and stop if pulling occurs.
Fallback: Turn empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Face DOWN on flat bench with feet on floor. Two dumbbells hanging, then small curl with palms turning towards floor, lower again.'),
  ('named/ash/dome-v1.png','d239efb5958b309346353662de6a9ce22c1d8c538ad4c8c9e6d1b2ecbec77d26',2172,724,'dumbbell biceps curl v sit on bosu ball','1656','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 46fb7bd2-4fc7-45e7-a6ca-2a5233c40743

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Balance-Halbkugel / Balance dome (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Kurzhantelcurl im Sitz auf der Balancehalbkugel
Summary: Den Sitz während der Armbewegung stabilisieren
Purpose: Den Sitz während der Armbewegung stabilisieren
Setup: Auf der gewölbten Seite einer rutschfesten Balancehalbkugel sitzen und beide Füße flach aufstellen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Starting position: Auf der gewölbten Seite einer rutschfesten Balancehalbkugel sitzen und beide Füße flach aufstellen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Ordered execution: 1. Auf der gewölbten Seite einer rutschfesten Balancehalbkugel sitzen und beide Füße flach aufstellen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
2. Beide Ellenbogen beugen und die Hanteln zu den Schultern führen, ohne die Füße anzuheben.
3. Die Hanteln langsam senken und vor dem Aufstehen ablegen.
Finish and reset: Die Hanteln langsam senken und vor dem Aufstehen ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die flache Seite der Halbkugel liegt unten; Nur unter direkter Aufsicht nach sicherem Sitz ohne Last üben und bei Kippen sofort abbrechen
Quality criteria: Die flache Seite der Halbkugel liegt unten. Nur unter direkter Aufsicht nach sicherem Sitz ohne Last üben und bei Kippen sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die flache Seite der Halbkugel liegt unten. Den Ablauf ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Sitz ohne Last üben und bei Kippen sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Sitz ohne Last üben und bei Kippen sofort abbrechen.
Fallback: Den Ablauf ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated dumbbell curl on a balance dome
Summary: Stay steady while moving both arms
Purpose: Stay steady while moving both arms
Setup: Sit on the rounded side of a non-slip balance dome with both feet flat. Hold a very light dumbbell at each side with palms forward.
Starting position: Sit on the rounded side of a non-slip balance dome with both feet flat. Hold a very light dumbbell at each side with palms forward.
Ordered execution: 1. Sit on the rounded side of a non-slip balance dome with both feet flat. Hold a very light dumbbell at each side with palms forward.
2. Bend both elbows and curl to the shoulders without lifting the feet.
3. Lower the weights slowly and put them down before standing.
Finish and reset: Lower the weights slowly and put them down before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the flat base of the dome down; Require direct supervision and a stable unloaded seat first and stop immediately if tipping
Quality criteria: Keep the flat base of the dome down. Require direct supervision and a stable unloaded seat first and stop immediately if tipping.
Common mistakes and corrections: Control is lost. → Keep the flat base of the dome down. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable unloaded seat first and stop immediately if tipping.
Prerequisites: Understand the stop signal. Require direct supervision and a stable unloaded seat first and stop immediately if tipping.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on rounded balance half-dome with flat side on ground. Feet planted. Two dumbbells down then curl together then lower.'),
  ('named/ash/ballalt-v1.png','409c46da7999944cba3f6e60548da38c5cf085eceb989705b8f3e27b05aae1c7',2148,732,'dumbbell alternating seated bicep curl on exercise ball','1650','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 51f78b34-529b-4345-9360-8a38e5acb5a2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Wechselcurl im Untergriff auf dem Gymnastikball
Summary: Den Sitz beim wechselseitigen Beugen stabilisieren
Purpose: Den Sitz beim wechselseitigen Beugen stabilisieren
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen, die Füße breit aufstellen und je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen, die Füße breit aufstellen und je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen, die Füße breit aufstellen und je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
2. Die rechte Hantel mit der Handfläche nach oben zur Schulter führen und den linken Arm ruhig lassen.
3. Die rechte Hand senken und dann die linke Hantel heben.
Finish and reset: Die rechte Hand senken und dann die linke Hantel heben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sohlen bleiben am Boden; Nur unter direkter Aufsicht nach sicherem Ballsitz ohne Last üben und bei Rollen stoppen
Quality criteria: Beide Sohlen bleiben am Boden. Nur unter direkter Aufsicht nach sicherem Ballsitz ohne Last üben und bei Rollen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sohlen bleiben am Boden. Ohne Hanteln abwechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Ballsitz ohne Last üben und bei Rollen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Ballsitz ohne Last üben und bei Rollen stoppen.
Fallback: Ohne Hanteln abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating underhand curl on a stability ball
Summary: Steady the seat during alternating curls
Purpose: Steady the seat during alternating curls
Setup: Sit on a stability ball secured against a wall with feet wide and a very light dumbbell at each side with palms forward.
Starting position: Sit on a stability ball secured against a wall with feet wide and a very light dumbbell at each side with palms forward.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet wide and a very light dumbbell at each side with palms forward.
2. Curl the right weight palm up towards the shoulder with the left arm still.
3. Lower the right hand and then raise the left weight.
Finish and reset: Lower the right hand and then raise the left weight.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both soles planted; Require a steady unloaded ball seat and direct supervision and stop if the ball rolls
Quality criteria: Keep both soles planted. Require a steady unloaded ball seat and direct supervision and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep both soles planted. Alternate without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded ball seat and direct supervision and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require a steady unloaded ball seat and direct supervision and stop if the ball rolls.
Fallback: Alternate without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball touching wall, two dumbbells horizontal, only right curls palm up then only left.'),
  ('named/ash/ballhammer-v1.png','99436f5034d0c2c15482d62ed58a3ecef4178a2421d4fce9a6c83c296c5604b7',2172,724,'dumbbell seated alternate hammer curl on exercise ball','1659','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89b2a2a6-42a0-4c72-867d-03816dfbcfe8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Hammercurl im Wechsel auf dem Gymnastikball
Summary: Mit neutralem Griff die Seiten im stabilen Sitz wechseln
Purpose: Mit neutralem Griff die Seiten im stabilen Sitz wechseln
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Je eine sehr leichte Kurzhantel mit der Handfläche zum Bein halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Je eine sehr leichte Kurzhantel mit der Handfläche zum Bein halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Je eine sehr leichte Kurzhantel mit der Handfläche zum Bein halten.
2. Die rechte Hantel mit dem Daumen voran zur Schulter führen und die linke neben dem Ball halten.
3. Erst rechts absenken und dann links den Ellenbogen beugen.
Finish and reset: Erst rechts absenken und dann links den Ellenbogen beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberkörper bleibt aufrecht; Nur bei sicherem Ballsitz und unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen
Quality criteria: Der Oberkörper bleibt aufrecht. Nur bei sicherem Ballsitz und unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberkörper bleibt aufrecht. Mit leeren Händen abwechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Ballsitz und unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Ballsitz und unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Fallback: Mit leeren Händen abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating hammer curl on a stability ball
Summary: Switch sides in a steady seat with a neutral grip
Purpose: Switch sides in a steady seat with a neutral grip
Setup: Sit on a stability ball secured against a wall and plant feet wide. Hold a very light dumbbell in each hand with palms facing the legs.
Starting position: Sit on a stability ball secured against a wall and plant feet wide. Hold a very light dumbbell in each hand with palms facing the legs.
Ordered execution: 1. Sit on a stability ball secured against a wall and plant feet wide. Hold a very light dumbbell in each hand with palms facing the legs.
2. Curl the right weight towards the shoulder with thumb leading and the left weight beside the ball.
3. Lower on the right before bending the left elbow.
Finish and reset: Lower on the right before bending the left elbow.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk upright; Require a steady ball seat and direct supervision and stop if leaning sideways
Quality criteria: Keep the trunk upright. Require a steady ball seat and direct supervision and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep the trunk upright. Alternate with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat and direct supervision and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require a steady ball seat and direct supervision and stop if leaning sideways.
Fallback: Alternate with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on stability ball against wall, neutral grip with two dumbbells. Right thumb leads up in middle frame then left thumb in last frame.'),
  ('named/ash/ballboth-v1.png','f4993c18053682a2f61dc9ce555540afc97e70442d3674b80fe6bab98bf704fc',2149,732,'dumbbell seated biceps curl (on stability ball)','0390','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d47cb9e-686a-4b6d-b98e-6129a8137084

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Beidarmiger Untergriffcurl auf dem Gymnastikball
Summary: Beide Arme gleichzeitig aus stabilem Ballsitz beugen
Purpose: Beide Arme gleichzeitig aus stabilem Ballsitz beugen
Setup: Einen Gymnastikball an der Wand sichern und mit breitem Fußstand darauf sitzen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Starting position: Einen Gymnastikball an der Wand sichern und mit breitem Fußstand darauf sitzen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
Ordered execution: 1. Einen Gymnastikball an der Wand sichern und mit breitem Fußstand darauf sitzen. Je eine sehr leichte Kurzhantel seitlich mit der Handfläche nach vorne halten.
2. Beide Hanteln gleichzeitig mit den Handflächen nach oben zu den Schultern führen.
3. Die Hanteln ruhig neben den Ball senken und vor dem Aufstehen ablegen.
Finish and reset: Die Hanteln ruhig neben den Ball senken und vor dem Aufstehen ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben belastet; Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Rollen sofort stoppen
Quality criteria: Die Füße bleiben belastet. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Rollen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben belastet. Ohne Hanteln beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Rollen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Rollen sofort stoppen.
Fallback: Ohne Hanteln beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Simultaneous underhand curl on a stability ball
Summary: Bend both arms together from a stable ball seat
Purpose: Bend both arms together from a stable ball seat
Setup: Secure a stability ball against a wall and sit with feet planted wide. Hold a very light dumbbell at each side with palms forward.
Starting position: Secure a stability ball against a wall and sit with feet planted wide. Hold a very light dumbbell at each side with palms forward.
Ordered execution: 1. Secure a stability ball against a wall and sit with feet planted wide. Hold a very light dumbbell at each side with palms forward.
2. Curl both weights together with palms up towards the shoulders.
3. Lower the weights smoothly beside the ball and put them down before standing.
Finish and reset: Lower the weights smoothly beside the ball and put them down before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep pressure through the feet; Require a steady ball seat and direct supervision and stop immediately if rolling
Quality criteria: Keep pressure through the feet. Require a steady ball seat and direct supervision and stop immediately if rolling.
Common mistakes and corrections: Control is lost. → Keep pressure through the feet. Start without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat and direct supervision and stop immediately if rolling.
Prerequisites: Understand the stop signal. Require a steady ball seat and direct supervision and stop immediately if rolling.
Fallback: Start without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball touching wall. Feet planted wide. Both dumbbells palms up curl together then lower.'),
  ('named/ash/ballone-v1.png','79c38938d71999282e0dcbee96420884deee71e3c12cc114b3bab1936e6e8d8c',2149,732,'dumbbell one arm seated bicep curl on exercise ball','1668','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 411b0292-d3ec-476a-b37a-c10cd47aaee9

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Einarmiger freier Curl auf dem Gymnastikball
Summary: Den Rumpf bei einseitiger Last aufrecht halten
Purpose: Den Rumpf bei einseitiger Last aufrecht halten
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen. Links die Hand an die Hüfte legen und rechts eine sehr leichte Kurzhantel im Untergriff halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen. Links die Hand an die Hüfte legen und rechts eine sehr leichte Kurzhantel im Untergriff halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und beide Füße breit aufstellen. Links die Hand an die Hüfte legen und rechts eine sehr leichte Kurzhantel im Untergriff halten.
2. Den rechten Ellenbogen frei neben dem Körper beugen und die Handfläche zur Schulter führen.
3. Die rechte Hantel senken und vor dem Seitenwechsel sicher ablegen.
Finish and reset: Die rechte Hantel senken und vor dem Seitenwechsel sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße bleiben fest am Boden; Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Neigung zur Seite abbrechen
Quality criteria: Beide Füße bleiben fest am Boden. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Neigung zur Seite abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße bleiben fest am Boden. Ohne Gewicht beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Neigung zur Seite abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ballsitz unter direkter Aufsicht üben und bei Neigung zur Seite abbrechen.
Fallback: Ohne Gewicht beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Free single-arm curl seated on a stability ball
Summary: Stay upright with a one-sided load
Purpose: Stay upright with a one-sided load
Setup: Sit on a stability ball secured against a wall with both feet planted wide. Rest the left hand on the hip and hold one very light dumbbell on the right with palm forward.
Starting position: Sit on a stability ball secured against a wall with both feet planted wide. Rest the left hand on the hip and hold one very light dumbbell on the right with palm forward.
Ordered execution: 1. Sit on a stability ball secured against a wall with both feet planted wide. Rest the left hand on the hip and hold one very light dumbbell on the right with palm forward.
2. Bend the right elbow freely at the side and curl the palm towards the shoulder.
3. Lower the weight and set it down securely before switching sides.
Finish and reset: Lower the weight and set it down securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet firmly grounded; Require a steady ball seat and direct supervision and stop if leaning sideways
Quality criteria: Keep both feet firmly grounded. Require a steady ball seat and direct supervision and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep both feet firmly grounded. Start without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat and direct supervision and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require a steady ball seat and direct supervision and stop if leaning sideways.
Fallback: Start without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball against wall, left hand on hip, both feet planted, ONE right dumbbell curls freely then lowers.'),
  ('named/ash/ballinner-v1.png','ebabf52c793ba03ebc80c63e42242597c07725f801f35deb0282464ee52aae50',2172,724,'dumbbell one arm concentration curl (on stability ball)','0353','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 25cf5046-0bd3-4370-9dc1-e763ef382498

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Konzentrationscurl mit Oberarmstütze im Ballsitz
Summary: Den Oberarm im stabilen Ballsitz am Bein abstützen
Purpose: Den Oberarm im stabilen Ballsitz am Bein abstützen
Setup: Auf einem an der Wand gesicherten Gymnastikball breit sitzen. Rechts den Oberarm am Innenschenkel anlegen und eine sehr leichte Kurzhantel im Untergriff halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball breit sitzen. Rechts den Oberarm am Innenschenkel anlegen und eine sehr leichte Kurzhantel im Untergriff halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball breit sitzen. Rechts den Oberarm am Innenschenkel anlegen und eine sehr leichte Kurzhantel im Untergriff halten.
2. Die Hantel mit der Handfläche zur Schulter führen und den Kontakt zum Oberschenkel halten.
3. Den Arm langsam strecken und vor dem Wechsel die Hantel abgeben.
Finish and reset: Den Arm langsam strecken und vor dem Wechsel die Hantel abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße bleiben breit und flach am Boden; Nur nach sicherem Ballsitz und abgestütztem Curl unter direkter Aufsicht üben und bei Rollen abbrechen
Quality criteria: Beide Füße bleiben breit und flach am Boden. Nur nach sicherem Ballsitz und abgestütztem Curl unter direkter Aufsicht üben und bei Rollen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße bleiben breit und flach am Boden. Ohne Hantel sitzen und den Arm beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ballsitz und abgestütztem Curl unter direkter Aufsicht üben und bei Rollen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ballsitz und abgestütztem Curl unter direkter Aufsicht üben und bei Rollen abbrechen.
Fallback: Ohne Hantel sitzen und den Arm beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Thigh-supported concentration curl on a stability ball
Summary: Brace the upper arm against the leg in a steady ball seat
Purpose: Brace the upper arm against the leg in a steady ball seat
Setup: Sit wide on a stability ball secured against a wall. Brace the right upper arm on the inner thigh and hold one very light dumbbell palm up.
Starting position: Sit wide on a stability ball secured against a wall. Brace the right upper arm on the inner thigh and hold one very light dumbbell palm up.
Ordered execution: 1. Sit wide on a stability ball secured against a wall. Brace the right upper arm on the inner thigh and hold one very light dumbbell palm up.
2. Curl the weight towards the shoulder with the palm leading and keep contact with the thigh.
3. Straighten slowly and hand back the weight before switching.
Finish and reset: Straighten slowly and hand back the weight before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet wide and flat on the ground; Require a steady ball seat, a supported curl and direct supervision and stop if rolling
Quality criteria: Keep both feet wide and flat on the ground. Require a steady ball seat, a supported curl and direct supervision and stop if rolling.
Common mistakes and corrections: Control is lost. → Keep both feet wide and flat on the ground. Practise seated without weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat, a supported curl and direct supervision and stop if rolling.
Prerequisites: Understand the stop signal. Require a steady ball seat, a supported curl and direct supervision and stop if rolling.
Fallback: Practise seated without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on ball touching wall feet wide, right elbow on inner thigh. ONE weight in right hand curls up then lowers.'),
  ('named/ash/kneel-v1.png','c949c379e7b2edf57876bde45cebc8263811c3c2229fa309689e0273db2ccccc',2172,724,'dumbbell kneeling bicep curl exercise ball','1660','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aa577674-54d4-4549-8ebd-045e95142aa6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Beidarmiger Curl mit Oberarmstütze am Gymnastikball
Summary: Die Arme mit gesicherter Ballauflage beugen
Purpose: Die Arme mit gesicherter Ballauflage beugen
Setup: Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und die Oberarme auf dem Ball ablegen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben und genügend Abstand halten.
Starting position: Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und die Oberarme auf dem Ball ablegen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben und genügend Abstand halten.
Ordered execution: 1. Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und die Oberarme auf dem Ball ablegen. Zwei sehr leichte Kurzhanteln mit den Handflächen nach oben und genügend Abstand halten.
2. Beide Ellenbogen langsam beugen und die Hanteln in getrennten Bahnen zu den Schultern führen.
3. Die Arme kontrolliert bis kurz vor die Streckung senken und die Hanteln gesichert abgeben.
Finish and reset: Die Arme kontrolliert bis kurz vor die Streckung senken und die Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme liegen ruhig auf; Nur unter direkter Aufsicht nach sicherem Curl auf fester Auflage und mit freiem Abstand zur Wand üben und bei Rollen abbrechen
Quality criteria: Die Oberarme liegen ruhig auf. Nur unter direkter Aufsicht nach sicherem Curl auf fester Auflage und mit freiem Abstand zur Wand üben und bei Rollen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme liegen ruhig auf. Ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Curl auf fester Auflage und mit freiem Abstand zur Wand üben und bei Rollen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Curl auf fester Auflage und mit freiem Abstand zur Wand üben und bei Rollen abbrechen.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm curl with upper arms supported on a stability ball
Summary: Bend the arms on a secured ball support
Purpose: Bend the arms on a secured ball support
Setup: Kneel on a mat facing a stability ball secured against a wall and rest upper arms on the ball. Hold two very light dumbbells palms up with adequate space between them.
Starting position: Kneel on a mat facing a stability ball secured against a wall and rest upper arms on the ball. Hold two very light dumbbells palms up with adequate space between them.
Ordered execution: 1. Kneel on a mat facing a stability ball secured against a wall and rest upper arms on the ball. Hold two very light dumbbells palms up with adequate space between them.
2. Slowly bend both elbows and curl the weights towards the shoulders on separate paths.
3. Lower the arms with control until just short of straight and hand the weights back securely.
Finish and reset: Lower the arms with control until just short of straight and hand the weights back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms resting quietly; Require direct supervision, a steady curl on firm support first and wall clearance and stop if the ball rolls
Quality criteria: Keep upper arms resting quietly. Require direct supervision, a steady curl on firm support first and wall clearance and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep upper arms resting quietly. Practise without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady curl on firm support first and wall clearance and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision, a steady curl on firm support first and wall clearance and stop if the ball rolls.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. KNEEL on mat behind ball braced against wall. Both upper arms on top of ball. Two dumbbells palms up, elbows bend to curl then straighten.'),
  ('named/ash/kneelone-v1.png','fe66df4ca0d97bf923d945cd05d1372ec15e0149cfad5113494f63c877cc67bf',2172,724,'intermediate style dumbbell preacher curl over exercise ball','1673','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 277a7a75-641b-486e-9fce-d5d386476d04

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Gymnastikball / Stability ball (quantity 1), Matte / Mat (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiger Curl mit Oberarmstütze am Gymnastikball
Summary: Einen Arm mit gesicherter Ballauflage beugen
Purpose: Einen Arm mit gesicherter Ballauflage beugen
Setup: Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und rechts den Oberarm auflegen. Eine sehr leichte Kurzhantel im Untergriff halten und links den Ball sichern.
Starting position: Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und rechts den Oberarm auflegen. Eine sehr leichte Kurzhantel im Untergriff halten und links den Ball sichern.
Ordered execution: 1. Auf einer Matte vor einem an der Wand gesicherten Gymnastikball knien und rechts den Oberarm auflegen. Eine sehr leichte Kurzhantel im Untergriff halten und links den Ball sichern.
2. Den rechten Ellenbogen beugen und die Hantel in Richtung Schulter führen.
3. Den Arm langsam bis kurz vor die Streckung senken und vor dem Wechsel die Hantel abgeben.
Finish and reset: Den Arm langsam bis kurz vor die Streckung senken und vor dem Wechsel die Hantel abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberarm liegt durchgehend auf; Nur nach sicherem Curl auf fester Auflage unter direkter Aufsicht mit freiem Abstand zur Wand üben und bei Rollen sofort stoppen
Quality criteria: Der Oberarm liegt durchgehend auf. Nur nach sicherem Curl auf fester Auflage unter direkter Aufsicht mit freiem Abstand zur Wand üben und bei Rollen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberarm liegt durchgehend auf. Die Bewegung mit leerer Hand üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Curl auf fester Auflage unter direkter Aufsicht mit freiem Abstand zur Wand üben und bei Rollen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Curl auf fester Auflage unter direkter Aufsicht mit freiem Abstand zur Wand üben und bei Rollen sofort stoppen.
Fallback: Die Bewegung mit leerer Hand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm curl with upper arm supported on a stability ball
Summary: Curl one arm on a secured ball support
Purpose: Curl one arm on a secured ball support
Setup: Kneel on a mat facing a stability ball secured against a wall and rest the right upper arm on top. Hold one very light dumbbell palm up and steady the ball with the left hand.
Starting position: Kneel on a mat facing a stability ball secured against a wall and rest the right upper arm on top. Hold one very light dumbbell palm up and steady the ball with the left hand.
Ordered execution: 1. Kneel on a mat facing a stability ball secured against a wall and rest the right upper arm on top. Hold one very light dumbbell palm up and steady the ball with the left hand.
2. Bend the right elbow and curl the weight towards the shoulder.
3. Lower slowly until just short of straight and hand the weight back before switching.
Finish and reset: Lower slowly until just short of straight and hand the weight back before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm supported throughout; Require a steady curl on firm support first, direct supervision and wall clearance and stop immediately if rolling
Quality criteria: Keep the upper arm supported throughout. Require a steady curl on firm support first, direct supervision and wall clearance and stop immediately if rolling.
Common mistakes and corrections: Control is lost. → Keep the upper arm supported throughout. Rehearse empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady curl on firm support first, direct supervision and wall clearance and stop immediately if rolling.
Prerequisites: Understand the stop signal. Require a steady curl on firm support first, direct supervision and wall clearance and stop immediately if rolling.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. KNEEL on mat behind ball braced against wall. Right upper arm on ball. ONE dumbbell in right hand curls, left hand on ball.')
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
INSERT INTO schema_migrations(version,name) VALUES (123,'curls_and_grip');
