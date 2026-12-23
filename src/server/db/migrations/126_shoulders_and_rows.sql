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
  ('dumbbell alternate side press','4c409c0c6d879c15be5ae71661e7e9ed9d3a253565875d89e7f01cfd6087efca','0286','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell arnold press','0b502bb3e2bdcd190c529a9af98abae47f8afbb246e974fe7064685500ff8301','2137','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell bent over row','402ea0536109f17f25bc399c840ea53dad24d43af6bb9a54c1c5aff663050eb6','0293','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell cuban press','5af556c0e7ecc850b3eb97fb80bd72a2dee3bdcda6f3573d0fdcc6fcc37103c8','0299','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell full can lateral raise','26ee29def6a2243df9193ca39071270ae093e02b18005c5591abd5debd75886d','0311','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell iron cross','70328d16f0b131aae8e4ba11d20a3047afba6d1e18143f3342da79dc8465a375','0332','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell iron cross - improved variation','accecaa1b8091f5624b2302ddb629493c09b853fc531e1a8b6969a896dedc713','1RIkUHT','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lateral raise','dc40e38d91848d2871e2227a989fe5a3ca15d71820655adb12460bf61f4ecdfc','0334','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lateral to front raise','dba21969331d61de4d101f6c0cf8f2839035719da778fd8aab759025feefcb7b','0335','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying external shoulder rotation','d4f76ac30ff35c2504c0198354c8a0bf6099ff84c035b8253eefac82057c4124','0863','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying on floor rear delt raise','67b05ed955c14a48d3a7f16970f866aa238ca21c72e856f3ebda925156109462','2470','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying one arm deltoid rear','9eea37ebba581517c54e1a0135bddce95690efc56c091064574accd5c194ba25','0341','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying one arm rear lateral raise','18dec2f89b4f74a5d45f609295f565b000e25c42efff1ec4b3f64b608e3d13af','0345','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying rear delt row','981fe4d4fec66d0f9eab1eedea0bbf0f331f7b253122b95802e8136c10411d5a','1328','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying rear lateral raise','4f263d26ce5fbd632bc587cc91a3b9c77d8450ebd4c656833825b4040994ada3','0348','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm bent-over row','7103b355c56a77da6aec1ab9dc8a63a0ca550dcf14c00299661661f2c7e8cf98','0292','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm lateral raise','d9caec9434606696a536c3bcc05c5c3c56bf519b1d0d53390bb9c87b845df563','0323','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm lateral raise with support','a2a80166f0df648104221c97b61562ca4f47866fa8ad307a9d55e0e298078ff0','0356','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm reverse fly (with support)','160983a92933d0b8ecb1b9c89d07ea53523fce9d3c6c1f4b0af571747921a8f7','0359','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm shoulder press v. 2','1df13bdbdd4fd5e571e7fc26a28ebea407aa45e773a35783952923f13b0f19af','0360','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm snatch','cc7cab79afeb2c516e5bebcaf5f20e394e52595805fde31f0a5fb3307f1a3a39','3888','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm upright row','07e0a671b6e5fee909221c58333b260456376586ce916b3600c97df26ca751b4','0363','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell palm rotational bent over row','d49e56bb97426925b1984e19cc6ad9dd64f3376113b85fc1ccf1b9f428e4cbb4','1329','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell rear delt row_shoulder','fcdd6f67be9624f3239b762b87378a05b1bd6aebac6e5c3382870652cfc52624','0377','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell reverse grip row (female) hold','00bdb8b3600d51af616988c94ee618a2238c34ab4b645bb6c6fc9fe21f02f3e4','2327','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell scott press','ba263e758b3c8ea3bdb15ef9f8aa64a9d16b9a6dc38edcf019fc8bdb7c480ab0','2397','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated alternate front raise','a6c989927b20dfa5fe362268615f54d29ef26a603b7c788d3d162c7dc550186b','0387','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated alternate press','a4a46b569d5a6cedde093d89e07085c1417716f3158bb959a7fea1180313ca27','0388','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated alternate shoulder','67ca21375e2a5364257bc9d946eca94b94db1da28a0d4b0d8de4f4522e01f572','3546','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated bent arm lateral raise','151390f88eae339eed5fad2756cdbe664c2a1c68fd0dfcf0bd0dcba2f4875030','2317','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated one arm rotate','a39849e03aa4bd14d181cded3828e2464f36caacc34c3e32eb2a1191e363d50e','0399','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell shrug','47212809c8f614e67d1b96f6bd745cbb8c0eab4b41d2f6937ee92513218a39ab','0406','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell side bend','398e4192dd71741c3ad1a9308ae7334c73a8916a3f6e97e7f40888f6e58e53e9','0407','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell side lying one hand raise','3c58a2fdb29547a55fac06c37f132974f7c2dc66ac700a2c730cab0dceccf983','0408','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell side plank with rear fly','fb010fb74d3400da2dd917656a8238ab46f46500a6450ebfbe6a92c6303cb2df','3664','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing alternate raise','69754c9aa705e3f427a9fbf1d8685a67ed130331392355ad14bb23ddc42bd708','0415','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing around world','b7edbb37f8d0d271b52171c02bdb646e8da7bfb0587707dcc03d5fc9b3db0ea7','2143','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing front raise above head','6326f7e50618ffb3433512eb556d197c682eae160f26bbbbf2b2790cb32fbc34','0419','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing one arm palm in press','a87402209fa72534f7f11ab4a6d9e587e1733a1efac5bbd1fdd66aba151c0a82','0424','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing overhead press','4fb5956058cb226a0a241a9b45d8112905eb05b1ca8734cd22a6f9d19f368b90','0414','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing palms in press','06734adcce88b1d61cb2761ebcdcbe13d177e8be1252dc120dc7de40e1663343','0427','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell upright row','c37bd8167474520f1202437c1eff8d9bd551867a5501082aa9d1aef298c7dc15','0437','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell upright shoulder external rotation','1160a20539d15b02375baf227e47e74bf630d4f8239bad9aa13f73d7505a6aae','0864','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell w-press','00b4b158ffeca50be9f85c324a49e8100d2adafea816b269b949be5ee7b299a3','0438','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('bodyweight standing close-grip one arm row','2697765c5252ccee35a8d4feb1f778fdb7bf423442e66b1a04860057cbeb8881',NULL,16,'external-dumbbell'),
  ('dumbbell rear fly','b7b755b20cd2097d2cbf1ec6e0f6955f3042df7ea207e08570bcec74182181c2',NULL,16,'external-dumbbell'),
  ('dumbbell seated shoulder press','4b04ec83cb67c050dd59a720adbb6c580689663f380969435d97398717d80ef3',NULL,16,'box,external-dumbbell')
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
  ('dumbbell lateral raise','dumbbell iron cross','Beidarmiges Seitheben im Stand bis zur T-Position. Keine zusätzliche Halteaufgabe in den Anleitungen.'),
  ('dumbbell lateral raise','dumbbell iron cross - improved variation','Das beschriebene Seitheben unterscheidet sich nur durch einen unspezifischen Intensitätshinweis.'),
  ('dumbbell seated shoulder press','dumbbell scott press','Im Sitzen beide Hanteln von Schulterhöhe gerade nach oben drücken. Eine abweichende Armführung fehlt.'),
  ('dumbbell seated shoulder press','dumbbell w-press','Beide Fassungen zeigen paralleles Drücken aus dem Sitz mit nach vorne zeigenden Handflächen. Nur der Titel erwähnt ein W.'),
  ('dumbbell rear fly','dumbbell rear delt row_shoulder','Der beschriebene Weg führt die Hanteln mit leicht gebeugten Armen seitlich nach außen. Der Titel nennt Rudern, die Bewegung entspricht dem vorgebeugten Seitheben.'),
  ('bodyweight standing close-grip one arm row','dumbbell one arm bent-over row','Freies einarmiges Rudern aus der Hüftbeugung mit neutralem Griff und körpernahem Ellenbogen entspricht der bereits angepassten Kurzhantelübung.'),
  ('dumbbell lateral raise','dumbbell full can lateral raise','Gleicher Griff, leicht gebeugte Ellenbogen, freies Seitheben bis zur Waagerechten. Der Titelzusatz zur Daumenstellung ist in keiner Fassung ausgeführt.'),
  ('dumbbell bent over row','dumbbell reverse grip row (female) hold','Beide Texte beschreiben beidarmiges Rudern in Vorneigung mit einer Pause oben. Ein Untergriff fehlt in beiden Schrittreihen der Kopie.')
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
  ('pronearc','2470','dumbbell lying on floor rear delt raise','67b05ed955c14a48d3a7f16970f866aa238ca21c72e856f3ebda925156109462',9,'warmup','mobility','mobility','mobility,coordination','pull,brace','rear-delts,upper-back,shoulders,core','bilateral','multiplanar',1,'mat','low','low','low'),
  ('forearm','0399','dumbbell seated one arm rotate','a39849e03aa4bd14d181cded3828e2464f36caacc34c3e32eb2a1191e363d50e',9,'warmup','mobility','mobility','mobility,coordination','rotate','shoulders,rear-delts,upper-back','unilateral','transverse',1,'box,soft-play-ball','low','low','low'),
  ('circle','2143','dumbbell standing around world','b7edbb37f8d0d271b52171c02bdb646e8da7bfb0587707dcc03d5fc9b3db0ea7',9,'warmup','mobility','mobility','mobility,coordination','mobility,rotate','shoulders,upper-back,core','bilateral','multiplanar',1,'','low','low','low'),
  ('upfront','0419','dumbbell standing front raise above head','6326f7e50618ffb3433512eb556d197c682eae160f26bbbbf2b2790cb32fbc34',9,'warmup','mobility','mobility','mobility,coordination','mobility,brace','shoulders,upper-back,core','bilateral','sagittal',1,'hand-towel','low','low','low'),
  ('goalpost','0864','dumbbell upright shoulder external rotation','1160a20539d15b02375baf227e47e74bf630d4f8239bad9aa13f73d7505a6aae',12,'main','skill','balance-agility','balance,coordination','rotate,brace','shoulders,rear-delts,upper-back','bilateral','multiplanar',1,'','low','medium','low'),
  ('bend','0407','dumbbell side bend','398e4192dd71741c3ad1a9308ae7334c73a8916a3f6e97e7f40888f6e58e53e9',14,'main','strength','core','strength_endurance,strength','brace','obliques,core,forearms-grip','unilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('shrug','0406','dumbbell shrug','47212809c8f614e67d1b96f6bd745cbb8c0eab4b41d2f6937ee92513218a39ab',14,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('lateral','0334','dumbbell lateral raise','dc40e38d91848d2871e2227a989fe5a3ca15d71820655adb12460bf61f4ecdfc',14,'main','strength','strength','strength','pull','shoulders,upper-back,traps','bilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('lateralone','0323','dumbbell one arm lateral raise','d9caec9434606696a536c3bcc05c5c3c56bf519b1d0d53390bb9c87b845df563',14,'main','strength','strength','strength','pull,brace','shoulders,upper-back,core','unilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('wall','0356','dumbbell one arm lateral raise with support','a2a80166f0df648104221c97b61562ca4f47866fa8ad307a9d55e0e298078ff0',14,'main','strength','strength','strength','pull,brace','shoulders,upper-back,core','unilateral','frontal',1,'external-dumbbell,wall','low','medium','low'),
  ('lateralalt','0415','dumbbell standing alternate raise','69754c9aa705e3f427a9fbf1d8685a67ed130331392355ad14bb23ddc42bd708',16,'main','strength','strength','strength','pull,brace','shoulders,upper-back,core','alternating','frontal',1,'external-dumbbell','low','medium','low'),
  ('bothways','0335','dumbbell lateral to front raise','dba21969331d61de4d101f6c0cf8f2839035719da778fd8aab759025feefcb7b',16,'main','strength','strength','strength','pull,brace','shoulders,upper-back,core','bilateral','multiplanar',1,'external-dumbbell','low','medium','low'),
  ('seatfront','0387','dumbbell seated alternate front raise','a6c989927b20dfa5fe362268615f54d29ef26a603b7c788d3d162c7dc550186b',14,'main','strength','strength','strength','pull','shoulders,upper-back,core','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatbend','2317','dumbbell seated bent arm lateral raise','151390f88eae339eed5fad2756cdbe664c2a1c68fd0dfcf0bd0dcba2f4875030',14,'main','strength','strength','strength','pull','shoulders,upper-back,traps','bilateral','frontal',1,'external-dumbbell,box','low','medium','low'),
  ('turn','0863','dumbbell lying external shoulder rotation','d4f76ac30ff35c2504c0198354c8a0bf6099ff84c035b8253eefac82057c4124',14,'main','strength','strength','strength','rotate','rear-delts,shoulders,upper-back','unilateral','transverse',1,'external-dumbbell,mat,hand-towel','low','medium','low'),
  ('side','0408','dumbbell side lying one hand raise','3c58a2fdb29547a55fac06c37f132974f7c2dc66ac700a2c730cab0dceccf983',16,'main','strength','strength','strength','pull','shoulders,upper-back,core','unilateral','frontal',1,'external-dumbbell,mat','low','medium','low'),
  ('sideopen','3664','dumbbell side plank with rear fly','fb010fb74d3400da2dd917656a8238ab46f46500a6450ebfbe6a92c6303cb2df',16,'main','strength','core','strength_endurance,strength','brace,rotate','obliques,core,shoulders,rear-delts','unilateral','transverse',1,'mat,soft-play-ball','low','medium','low'),
  ('row','0293','dumbbell bent over row','402ea0536109f17f25bc399c840ea53dad24d43af6bb9a54c1c5aff663050eb6',16,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('rowturn','1329','dumbbell palm rotational bent over row','d49e56bb97426925b1984e19cc6ad9dd64f3376113b85fc1ccf1b9f428e4cbb4',18,'main','strength','strength','strength','pull,hinge,rotate','upper-back,lats,biceps,forearms-grip,core','bilateral','multiplanar',1,'external-dumbbell','low','high','low'),
  ('rowprone','1328','dumbbell lying rear delt row','981fe4d4fec66d0f9eab1eedea0bbf0f331f7b253122b95802e8136c10411d5a',18,'main','strength','strength','strength','pull','upper-back,rear-delts,lats,biceps','bilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('back','0341','dumbbell lying one arm deltoid rear','9eea37ebba581517c54e1a0135bddce95690efc56c091064574accd5c194ba25',18,'main','strength','strength','strength','pull','rear-delts,lats,upper-back,shoulders','unilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('flyone','0345','dumbbell lying one arm rear lateral raise','18dec2f89b4f74a5d45f609295f565b000e25c42efff1ec4b3f64b608e3d13af',18,'main','strength','strength','strength','pull','rear-delts,upper-back,shoulders','unilateral','transverse',1,'external-dumbbell,flat-bench','low','high','low'),
  ('fly','0348','dumbbell lying rear lateral raise','4f263d26ce5fbd632bc587cc91a3b9c77d8450ebd4c656833825b4040994ada3',18,'main','strength','strength','strength','pull','rear-delts,upper-back,shoulders','bilateral','transverse',1,'external-dumbbell,flat-bench','low','high','low'),
  ('seatedfly','0359','dumbbell one arm reverse fly (with support)','160983a92933d0b8ecb1b9c89d07ea53523fce9d3c6c1f4b0af571747921a8f7',16,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,shoulders,core','unilateral','transverse',1,'external-dumbbell,box','low','medium','low'),
  ('uprightone','0363','dumbbell one arm upright row','07e0a671b6e5fee909221c58333b260456376586ce916b3600c97df26ca751b4',16,'main','strength','strength','strength','pull','shoulders,traps,upper-back,biceps','unilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('upright','0437','dumbbell upright row','c37bd8167474520f1202437c1eff8d9bd551867a5501082aa9d1aef298c7dc15',16,'main','strength','strength','strength','pull','shoulders,traps,upper-back,biceps','bilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('onepress','0360','dumbbell one arm shoulder press v. 2','1df13bdbdd4fd5e571e7fc26a28ebea407aa45e773a35783952923f13b0f19af',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('oneneutral','0424','dumbbell standing one arm palm in press','a87402209fa72534f7f11ab4a6d9e587e1733a1efac5bbd1fdd66aba151c0a82',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('press','0414','dumbbell standing overhead press','4fb5956058cb226a0a241a9b45d8112905eb05b1ca8734cd22a6f9d19f368b90',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('neutral','0427','dumbbell standing palms in press','06734adcce88b1d61cb2761ebcdcbe13d177e8be1252dc120dc7de40e1663343',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('alternate','0286','dumbbell alternate side press','4c409c0c6d879c15be5ae71661e7e9ed9d3a253565875d89e7f01cfd6087efca',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core,obliques','alternating','sagittal',1,'external-dumbbell','low','high','low'),
  ('seatedalt','0388','dumbbell seated alternate press','a4a46b569d5a6cedde093d89e07085c1417716f3158bb959a7fea1180313ca27',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatneutral','3546','dumbbell seated alternate shoulder','67ca21375e2a5364257bc9d946eca94b94db1da28a0d4b0d8de4f4522e01f572',16,'main','strength','strength','strength','push,brace','shoulders,triceps,core','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatturn','2137','dumbbell arnold press','0b502bb3e2bdcd190c529a9af98abae47f8afbb246e974fe7064685500ff8301',18,'main','strength','strength','strength','push,rotate','shoulders,triceps,upper-back,core','bilateral','multiplanar',1,'external-dumbbell,box,wall','low','high','low'),
  ('standturn','0299','dumbbell cuban press','5af556c0e7ecc850b3eb97fb80bd72a2dee3bdcda6f3573d0fdcc6fcc37103c8',18,'main','strength','strength','strength','push,rotate','shoulders,triceps,upper-back,core','bilateral','multiplanar',1,'external-dumbbell','low','high','low'),
  ('snatch','3888','dumbbell one arm snatch','cc7cab79afeb2c516e5bebcaf5f20e394e52595805fde31f0a5fb3307f1a3a39',18,'main','strength','strength','strength','hinge,pull,catch','glutes,hamstrings,quadriceps,shoulders,traps,forearms-grip,core','unilateral','sagittal',1,'external-dumbbell','low','high','low')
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
  ('pronearc','de','Armbogen in Bauchlage','Die Schulterblätter beim Öffnen der Arme führen','Auf einer Matte in Bauchlage die Arme lang nach vorn legen. Der Blick geht zur Matte.','Beide Hände knapp anheben und in weitem Bogen bis etwa auf Schulterhöhe nach außen führen.','Die Hände zur Matte senken und entspannt nach vorn zurückführen.','Brust und Becken bleiben auf der Matte','Unter Aufsicht ohne Gewichte üben und bei Nackenspannung pausieren','Die Hände über die Matte gleiten lassen','Den Bogen langsamer ausführen'),
  ('pronearc','en','Prone arm sweep','Guide the shoulder blades as the arms open','Lie face down on a mat with arms reaching forward. Look down at the mat.','Lift both hands just clear and sweep them out in a wide arc to shoulder level.','Lower the hands and slide them forward to reset.','Keep the chest and pelvis on the mat','Practise under supervision without weights and pause if the neck tenses','Slide the hands along the mat','Slow the outward sweep'),
  ('forearm','de','Schulter im Sitzen mit Softball nach außen drehen','Den Oberarm drehen und dabei den Ellenbogen am Körper halten','Auf einem festen Kasten aufrecht sitzen. Einen kleinen Softball vor dem Bauch halten, Ellenbogen am Rumpf und Unterarm waagerecht.','Den Ball mit dem Unterarm nach außen schwenken, ohne den Oberkörper mitzudrehen.','Den Ball wieder vor den Bauch führen und nach dem Durchgang die Hand wechseln.','Den Ball locker greifen','Unter Aufsicht im angenehmen Bereich bleiben und bei Ausweichen des Ellenbogens anhalten','Die Bewegung mit leerer Hand üben','Am Umkehrpunkt kurz innehalten'),
  ('forearm','en','Seated shoulder rotation with a soft ball','Rotate the upper arm while keeping the elbow tucked in','Sit tall on a stable box. Hold a small foam ball in front of the belly with the elbow tucked in and forearm horizontal.','Swing the forearm and ball outwards without turning the trunk.','Bring the ball back in front of the belly and change hands after the set.','Use a relaxed grip','Work within a comfortable range under supervision and stop if the elbow drifts','Practise with an empty hand','Pause briefly before returning'),
  ('circle','de','Armbogen vom T über vorn nach oben','Die Schultern in mehreren Richtungen mobilisieren','Mit viel Platz aufrecht stehen und die Arme locker seitlich bis zum T öffnen.','Beide Hände vor der Brust zusammenführen und gemeinsam so weit wie angenehm über den Kopf heben.','Die Arme in einem weiten Bogen seitlich zum T öffnen und absenken.','Die Rippen bleiben über dem Becken','Unter Aufsicht ohne Last üben und bei Schulterbeschwerden stoppen','Den oberen Bogen kleiner halten','Die Übergänge fließend verbinden'),
  ('circle','en','Standing T to overhead arm circle','Mobilise the shoulders in several directions','Stand tall with plenty of space and reach the arms out to form a T.','Sweep the hands together in front of the chest and lift them comfortably overhead.','Open the arms in a wide arc back to the T and lower them.','Keep the ribs over the pelvis','Practise without weights under supervision and stop for shoulder discomfort','Make the upper arc smaller','Link the transitions smoothly'),
  ('upfront','de','Handtuch vor dem Körper hochführen','Beide Arme gemeinsam nach vorn und oben führen','Aufrecht stehen und ein kleines Handtuch mit beiden Händen schulterbreit vor den Oberschenkeln halten.','Das Tuch mit weichen Ellenbogen vor der Brust bis bequem über den Kopf anheben.','Das Tuch auf demselben Weg langsam zu den Oberschenkeln führen.','Den Bauch ruhig halten und weiteratmen','Unter Aufsicht üben und vor dem Hohlkreuz umkehren','Nur bis Brusthöhe anheben','Den Rückweg bewusst verlangsamen'),
  ('upfront','en','Overhead towel front raise','Guide both arms forwards and up together','Stand tall holding a small towel shoulder-width apart in front of the thighs.','With soft elbows lift the towel past the chest and comfortably overhead.','Slowly retrace the same path to the thighs.','Keep the trunk steady and breathe freely','Practise under supervision and turn back before the lower back arches','Stop at chest height','Slow the return deliberately'),
  ('goalpost','de','Schulterrotation zum Torpfosten','Die Schultern bei ruhigen Ellenbogen nach außen drehen','Aufrecht stehen, Oberarme seitlich knapp unter Schulterhöhe anheben und die gebeugten Unterarme nach vorn richten.','Beide Unterarme nach oben drehen, bis Hände und Ellenbogen bequem übereinanderstehen.','Zurück nach vorn drehen und die Arme locker senken.','Die Ellenbogen behalten ihre Höhe','Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und bei Enge stoppen','Die Ellenbogen tiefer halten','Die aufrechte Unterarmposition kurz halten'),
  ('goalpost','en','Goalpost shoulder rotation','Rotate the shoulders outwards with steady elbows','Stand tall with upper arms out slightly below shoulder height and bent forearms pointing forward.','Rotate both forearms up until the hands are comfortably above the elbows.','Rotate forward again and relax the arms down.','Keep the elbows at the same height','Require direct supervision and a comfortable arm raise first and stop if the shoulder pinches','Keep the elbows lower','Briefly hold the upright forearm position'),
  ('bend','de','Seitneigung mit einer Kurzhantel','Die seitliche Rumpfmuskulatur beim Aufrichten einsetzen','Stabil stehen und eine leichte Kurzhantel neben einem Oberschenkel halten. Die freie Hand liegt an der Hüfte.','Den Oberkörper wenige Zentimeter zur Hantelseite neigen. Das Gewicht gleitet am Bein entlang.','Aus der Taille kontrolliert aufrichten und nach dem Satz die Seite wechseln.','Das Becken bleibt mittig und der Brustkorb zeigt nach vorn','Unter direkter Aufsicht erst nach stabiler Seitneigung ohne Last üben und bei Rückenschmerz stoppen','Ohne Hantel seitwärts neigen','Die Rückkehr verlangsamen'),
  ('bend','en','Single dumbbell side bend','Use the side of the trunk to return upright','Stand firmly holding a light dumbbell beside one thigh. Rest the free hand on the hip.','Bend a few centimetres towards the weight, letting it travel alongside the leg.','Straighten under control and switch sides after the set.','Centre the pelvis and face the chest forward','Require direct supervision and a steady unloaded bend first and stop for back pain','Bend without a weight','Slow the return to standing'),
  ('shrug','de','Schulterheben mit zwei Kurzhanteln','Die Schultern ohne Kreisen anheben und absenken','Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen. Die Arme hängen neben dem Körper.','Beide Schultern gerade nach oben ziehen und einen Moment halten.','Die Schultern kontrolliert in die Ausgangslage senken.','Den Kopf ruhig und die Arme lang lassen','Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackenschmerzen stoppen','Ohne Hanteln üben','Das Absenken verlangsamen'),
  ('shrug','en','Two-dumbbell shrug','Raise and lower the shoulders without rolling them','Stand tall with a light dumbbell in each hand and arms hanging by the sides.','Lift both shoulders straight up and pause briefly.','Lower the shoulders under control to their starting position.','Keep the head still and the arms long','Require direct supervision and a secure hold first and stop for neck pain','Practise without weights','Slow the lowering phase'),
  ('lateral','de','Seitheben mit zwei Kurzhanteln','Beide Oberarme gleichmäßig seitlich anheben','Mit je einer leichten Kurzhantel neben den Oberschenkeln aufrecht stehen und die Ellenbogen leicht beugen.','Die Arme etwas vor der Körperlinie seitlich bis höchstens auf Schulterhöhe anheben.','Die Hanteln gleichmäßig neben die Beine senken.','Hände und Ellenbogen steigen gemeinsam','Unter direkter Aufsicht erst nach freiem Seitheben üben und bei Schwung stoppen','Ohne Hanteln beginnen','Die Hanteln langsamer absenken'),
  ('lateral','en','Two-dumbbell lateral raise','Lift both upper arms evenly out to the sides','Stand tall with a light dumbbell beside each thigh and elbows slightly bent.','Lift the arms out and slightly forward to no higher than shoulder level.','Lower the weights evenly to the sides of the legs.','Raise the hands and elbows together','Require direct supervision and an unloaded raise first and stop if momentum takes over','Begin without weights','Lower the weights more slowly'),
  ('lateralone','de','Freies einarmiges Seitheben','Eine Schulter kräftigen und seitliches Ausweichen verhindern','Hüftbreit stehen und eine leichte Kurzhantel neben einem Bein halten. Die freie Hand liegt an der Hüfte.','Den leicht gebeugten Arm seitlich etwas nach vorn bis höchstens auf Schulterhöhe heben.','Die Hantel ruhig absenken und nach dem Satz die Seite wechseln.','Beide Füße gleichmäßig belasten','Unter direkter Aufsicht erst nach stabilem Stand ohne Last üben und bei Seitneigung stoppen','Mit leerer Hand anheben','Den Arm auf halber Höhe kurz halten'),
  ('lateralone','en','Unsupported single-arm lateral raise','Strengthen one shoulder while resisting a sideways lean','Stand hip-width apart with a light dumbbell beside one leg and the free hand on the hip.','Raise the softly bent arm out and slightly forward to no higher than shoulder level.','Lower the weight smoothly and switch sides after the set.','Keep even pressure on both feet','Require direct supervision and a steady unloaded stance first and stop if the trunk leans','Raise an empty hand','Pause briefly halfway up'),
  ('wall','de','Einarmiges Seitheben mit Wandstütze','Die äußere Schulter mit einer festen Stütze führen','Seitlich neben einer festen Wand stehen. Eine Hand anlegen und die leichte Kurzhantel in der äußeren Hand halten.','Den äußeren Arm mit weichem Ellenbogen seitlich bis höchstens auf Schulterhöhe heben.','Die Hantel zum Bein senken und für die andere Seite den Stand umdrehen.','Die Stützhand liegt locker an der Wand','Unter direkter Aufsicht erst nach sicherem Stand üben und bei seitlichem Wegkippen stoppen','Den Außenarm ohne Hantel heben','Die Hantel kontrolliert über drei Zählzeiten senken'),
  ('wall','en','Wall-supported single-arm lateral raise','Guide the outer shoulder using a fixed support','Stand side-on to a solid wall. Rest one hand on it and hold a light dumbbell in the outside hand.','Lift the outside arm sideways with a soft elbow to no higher than shoulder level.','Lower the weight to the leg and turn around for the other side.','Rest the supporting hand lightly against the wall','Require direct supervision and secure footing first and stop if the trunk tilts','Raise the outside arm without a weight','Lower the weight over three counts'),
  ('lateralalt','de','Kurzhanteln abwechselnd seitlich heben','Zwischen den Schultern wechseln und den Rumpf stabil halten','Aufrecht stehen und je eine leichte Kurzhantel neben den Beinen halten.','Einen Arm mit leicht gebeugtem Ellenbogen seitlich bis höchstens auf Schulterhöhe führen. Die zweite Hantel ruht am Bein.','Ganz absenken und erst dann den anderen Arm heben.','Das Becken bleibt ruhig','Unter direkter Aufsicht erst nach sicherem einarmigem Heben üben und bei Pendeln stoppen','Den Wechsel mit leeren Händen üben','Vor jedem Wechsel kurz stillstehen'),
  ('lateralalt','en','Alternating dumbbell lateral raise','Alternate shoulders while keeping the trunk steady','Stand tall holding one light dumbbell beside each leg.','Raise one arm out to the side with a soft elbow to no higher than shoulder level. Keep the second weight still beside the leg.','Lower fully before lifting the other arm.','Keep the pelvis still','Require direct supervision and a steady single-arm raise first and stop if the weights swing','Practise the switch with empty hands','Pause in stillness between sides'),
  ('bothways','de','Seitheben und Frontheben im Wechsel','Zwei Hebewege mit einer ruhigen Zwischenposition verbinden','Mit zwei leichten Kurzhanteln neben den Oberschenkeln aufrecht stehen.','Beide Arme seitlich bis höchstens auf Schulterhöhe heben und ganz absenken.','Beide Arme nach vorn bis höchstens auf Schulterhöhe führen und wieder neben die Beine senken.','Jeder Hebeweg beginnt aus der Ruhe','Unter direkter Aufsicht erst nach sicheren Einzelbewegungen üben und bei Ausweichen im Rücken stoppen','Beide Wege ohne Gewicht üben','Die Zwischenposition länger halten'),
  ('bothways','en','Lateral raise followed by front raise','Combine two lifting paths with a still reset between them','Stand tall with two light dumbbells beside the thighs.','Raise both arms out to the sides to no higher than shoulder level and lower fully.','Lift both arms forward to no higher than shoulder level and lower them to the sides again.','Start each lift from stillness','Require direct supervision and control of each lift first and stop if the back arches','Practise both paths without weights','Hold the reset position longer'),
  ('seatfront','de','Frontheben im Sitzen im Wechsel','Die Arme im stabilen Sitz einzeln nach vorn heben','Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln seitlich halten.','Einen Arm mit weichem Ellenbogen nach vorn bis höchstens auf Schulterhöhe heben. Die andere Hantel bleibt unten.','Die Hantel neben den Kasten senken und die Seite wechseln.','Beide Sitzbeinhöcker gleichmäßig belasten','Unter direkter Aufsicht erst nach stabilem Sitz üben und bei Rücklage stoppen','Mit leeren Händen abwechseln','Die Hantel langsamer senken'),
  ('seatfront','en','Seated alternating front raise','Raise one arm at a time from a steady seat','Sit tall on a firm box with feet planted and two light dumbbells at the sides.','Raise one arm forward with a soft elbow to no higher than shoulder level. Keep the other weight down.','Lower the weight beside the box and switch sides.','Keep even pressure on both sitting bones','Require direct supervision and a stable seat first and stop if leaning back','Alternate empty hands','Lower the weight more slowly'),
  ('seatbend','de','Seitheben im Sitzen mit gebeugten Armen','Beide Oberarme mit kurzem Hebel seitlich anheben','Auf einem festen Kasten sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit rechtwinklig gebeugten Ellenbogen vor der Taille halten.','Die Ellenbogen seitlich bis knapp unter Schulterhöhe anheben. Die Unterarme zeigen nach vorn.','Die Ellenbogen im gleichen Winkel wieder zum Rumpf führen.','Die Schultern bleiben weg von den Ohren','Unter direkter Aufsicht erst nach unbelasteter Probe üben und bei Schulterdruck stoppen','Den Weg ohne Hanteln üben','Auf halbem Weg kurz anhalten'),
  ('seatbend','en','Seated bent-arm lateral raise','Lift both upper arms sideways with a short lever','Sit on a solid box with feet planted and hold two light dumbbells in front of the waist with elbows bent at right angles.','Lift the elbows sideways to just below shoulder height. Point the forearms forward.','Bring the elbows back to the sides at the same angle.','Keep the shoulders away from the ears','Require direct supervision and an unloaded rehearsal first and stop for shoulder pressure','Practise without weights','Pause halfway through the lift'),
  ('turn','de','Außenrotation in Seitenlage mit Kurzhantel','Die hintere Schulter bei angelegtem Ellenbogen kräftigen','Auf einer Matte in Seitenlage den Kopf mit einem gefalteten Handtuch stützen. Oben eine sehr leichte Kurzhantel vor dem Bauch halten, Ellenbogen rechtwinklig an der Seite.','Den Unterarm nach oben drehen, bis der Oberarm gerade noch am Rumpf bleibt.','Langsam zum Bauch zurückdrehen und nach dem Satz die Seite wechseln.','Die Schultern bleiben übereinander','Erst nach sauberer Drehung ohne Last unter direkter Aufsicht üben und bei Schulterschmerz stoppen','Ohne Hantel drehen','Den Rückweg verlangsamen'),
  ('turn','en','Side-lying dumbbell external rotation','Strengthen the back of the shoulder with the elbow tucked in','Lie on one side on a mat with a folded towel supporting the head. Hold a very light dumbbell in the top hand near the belly with the elbow bent at a right angle against the side.','Rotate the forearm upwards only as far as the upper arm stays against the trunk.','Rotate slowly back towards the belly and switch sides after the set.','Stack the shoulders','Require direct supervision and smooth unloaded rotation first and stop for shoulder pain','Rotate without a weight','Slow the return'),
  ('side','de','Einarmiges Seitheben in Seitenlage','Den oberen Arm gegen die Schwerkraft seitlich vom Bein wegführen','Auf einer Matte seitlich liegen und den Kopf auf dem unteren Arm ablegen. Oben eine leichte Kurzhantel seitlich am Oberschenkel halten.','Den langen oberen Arm in einem Bogen vom Bein weg bis höchstens senkrecht über die Schulter führen.','Die Hantel zum Oberschenkel senken und nach dem Satz die Seite wechseln.','Die Hüften bleiben übereinander','Erst nach stabiler Seitenlage unter direkter Aufsicht üben und bei Rückwärtsrollen stoppen','Den Arm ohne Hantel heben','Den Arm langsamer senken'),
  ('side','en','Side-lying single-arm lateral raise','Lift the top arm away from the thigh against gravity','Lie on one side on a mat with the head resting on the lower arm. Hold a light dumbbell against the outside of the upper thigh.','Sweep the long top arm away from the leg to no further than vertical above the shoulder.','Lower to the thigh and change sides after the set.','Keep the hips stacked','Require direct supervision and a steady side-lying position first and stop if rolling backwards','Raise the arm without a weight','Lower the arm more slowly'),
  ('sideopen','de','Seitstütz mit Softball öffnen','Im Seitstütz die Hüfte halten und den oberen Arm öffnen','Auf einer Matte in den Seitstütz kommen, Ellenbogen unter der Schulter und Füße versetzt. Oben einen kleinen Softball vor der Brust zur Matte führen.','Den langen oberen Arm öffnen und den Ball über die Schulter führen, während das Becken oben bleibt.','Den Ball wieder nach vorn senken, die Hüfte absetzen und die Seite wechseln.','Vom Kopf bis zu den Füßen eine Linie halten','Erst nach stabilem Seitstütz unter direkter Aufsicht üben und bei sinkender Hüfte abbrechen','Auf den Knien ohne Ball stützen','Den Ball oben kurz ruhig halten'),
  ('sideopen','en','Side plank with soft ball opening','Maintain hip height in a side plank while opening the top arm','Take a side plank on a mat with elbow under shoulder and feet staggered. Reach a small soft ball towards the mat in front of the chest with the top hand.','Open the long top arm and bring the ball above the shoulder while keeping the pelvis raised.','Lower the ball forward, set the hip down and switch sides.','Hold a line from head to feet','Require direct supervision and a steady side plank first and stop if the hips drop','Support on bent knees without a ball','Steady the ball briefly at the top'),
  ('row','de','Beidarmiges Rudern in Vorneigung','Den oberen Rücken bei stabiler Hüftbeugung kräftigen','Mit zwei leichten Kurzhanteln die Hüfte nach hinten schieben und die Knie leicht beugen. Die Arme hängen mit einander zugewandten Handflächen unter den Schultern.','Beide Ellenbogen nach hinten ziehen und die Hanteln an den unteren Rippen kurz halten.','Beide Arme langsam strecken und erst nach dem Satz aufrichten.','Den Rücken lang und den Kopf in Verlängerung halten','Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen','Die Zugbewegung ohne Gewichte üben','Oben etwas länger halten'),
  ('row','en','Two-arm bent-over dumbbell row','Strengthen the upper back in a stable hip hinge','Hold two light dumbbells, shift the hips back and soften the knees. Let the arms hang beneath the shoulders with palms facing each other.','Draw both elbows back and pause with the weights beside the lower ribs.','Slowly straighten both arms and stand tall only after the set.','Keep a long back and the head in line','Require direct supervision and a steady hinge first and stop if the back rounds','Practise the pull without weights','Lengthen the pause at the ribs'),
  ('rowturn','de','Vorgebeugtes Rudern mit Griffdrehung','Den Zug zum Rumpf mit einer Unterarmdrehung verbinden','Mit zwei leichten Kurzhanteln aus der Hüfte vorbeugen, Knie weich lassen und die Handflächen zu den Beinen richten.','Die Ellenbogen eng nach hinten ziehen und beim Zug zu den Rippen die Handflächen sanft Richtung Untergriff drehen.','Die Hanteln langsam absenken und die Griffe gleichzeitig zurückdrehen.','Die Handgelenke bleiben gerade','Nur für im Rudern erfahrene Erwachsene unter direkter Aufsicht und bei erzwungener Drehung stoppen','Mit neutralem Griff ohne Drehung rudern','Die Umkehr an den Rippen kurz halten'),
  ('rowturn','en','Bent-over row with grip rotation','Coordinate a pull to the trunk with forearm rotation','Hinge at the hips with two light dumbbells, knees soft and palms facing the legs.','Pull the elbows close past the sides and gently turn the palms towards an underhand grip as the weights approach the ribs.','Lower slowly while turning the grips back.','Keep the wrists straight','Only for adults experienced in rowing under direct supervision and stop if rotation feels forced','Row with a fixed neutral grip','Pause briefly at the ribs'),
  ('rowprone','de','Beidarmiges Rudern in Bauchlage auf der Flachbank','Den oberen Rücken mit gestützter Brust kräftigen','Auf einer standsicheren Flachbank mit Bodenfreiheit für beide Hanteln bäuchlings liegen. Zwei leichte Kurzhanteln unter den Schultern halten, Handflächen zueinander.','Die Ellenbogen beugen und beide Hanteln seitlich zu den Rippen ziehen.','Kontrolliert bis kurz vor den Boden absenken und die Gewichte vor dem Aufstehen ablegen.','Die Brust bleibt auf der Bank','Nur für Erwachsene mit sicherer Rudertechnik unter direkter Aufsicht und bei wackelnder Bank abbrechen','Den Zug mit leeren Händen üben','Den Zug oben kurz halten'),
  ('rowprone','en','Prone two-arm flat bench row','Strengthen the upper back with chest support','Lie face down on a stable flat bench with clearance for both weights. Hold two light dumbbells below the shoulders with palms facing each other.','Bend the elbows and pull both weights up alongside the ribs.','Lower under control to just clear of the ground and set the weights down before getting up.','Keep the chest on the bench','Only for adults with sound rowing technique under direct supervision and stop if the bench shifts','Rehearse with empty hands','Pause briefly at the top'),
  ('back','de','Einarmiges Rückheben in Bauchlage','Die hintere Schulter beim Führen des Arms zur Hüfte kräftigen','Bäuchlings auf einer standsicheren Flachbank liegen. Eine Hand greift die Bank, die andere hält eine leichte Kurzhantel unter der Schulter.','Den fast gestreckten Arm dicht am Körper nach hinten bis neben die Hüfte führen.','Die Hantel langsam unter die Schulter senken, ablegen und die Seite wechseln.','Den Oberkörper auf der Bank lassen','Nur für Erwachsene mit sicherer Schulterkontrolle unter direkter Aufsicht und bei Schwung abbrechen','Ohne Hantel zur Hüfte greifen','Kurz vor der Hüfte innehalten'),
  ('back','en','Prone single-arm shoulder extension','Strengthen the rear shoulder as the arm reaches towards the hip','Lie face down on a stable flat bench. Hold the bench with one hand and a light dumbbell under the shoulder with the other.','Sweep the nearly straight arm back close to the body until it reaches the hip.','Slowly lower the weight below the shoulder, set it down and change sides.','Keep the torso on the bench','Only for adults with steady shoulder control under direct supervision and stop if the arm swings','Reach to the hip without a weight','Pause just before the hip'),
  ('flyone','de','Einarmiges T-Heben auf der Flachbank','Die hintere Schulter einseitig kräftigen und die Brust ruhig halten','In Bauchlage auf einer festen Flachbank eine Hand an der Bank lassen. Die andere hält eine leichte Kurzhantel unter der Schulter.','Den leicht gebeugten Arm seitlich bis höchstens auf Rumpfhöhe heben.','Die Hantel wieder unter die Schulter senken, ablegen und die Seite wechseln.','Beide Schultern zeigen zum Boden','Nur für Erwachsene nach sicherem Heben ohne Gewicht unter direkter Aufsicht und bei Rumpfdrehung stoppen','Mit leerer Hand seitlich öffnen','Den Rückweg verlangsamen'),
  ('flyone','en','Single-arm prone reverse fly on a flat bench','Work one rear shoulder while keeping the chest still','Lie face down on a stable flat bench with one hand on the bench. Hold a light dumbbell beneath the other shoulder.','Raise the slightly bent arm out to the side no higher than the torso.','Lower beneath the shoulder, set the weight down and switch sides.','Face both shoulders towards the ground','Only for adults with a controlled unloaded lift under direct supervision and stop if the torso turns','Open sideways with an empty hand','Slow the return'),
  ('fly','de','Beidarmiges T-Heben auf der Flachbank','Beide hinteren Schultern im gestützten T-Heben kräftigen','Bäuchlings auf einer festen Flachbank liegen und zwei leichte Kurzhanteln unter den Schultern frei halten. Die Handflächen zeigen zueinander.','Beide Arme mit weichen Ellenbogen seitlich bis höchstens auf Rumpfhöhe öffnen.','Beide Hanteln langsam nach unten führen und vor dem Aufstehen sicher ablegen.','Die Arme bilden oben ein breites T','Nur für Erwachsene mit kontrolliertem Seitheben unter direkter Aufsicht und bei Schulterdruck stoppen','Beide Arme ohne Hanteln öffnen','Die T-Position kurz halten'),
  ('fly','en','Two-arm prone reverse fly on a flat bench','Strengthen both rear shoulders in a supported T raise','Lie face down on a stable flat bench with two light dumbbells hanging clear beneath the shoulders. Face the palms towards each other.','Open both arms sideways with soft elbows to no higher than the torso.','Lower both weights slowly and set them down securely before getting up.','Form a wide T with the arms at the top','Only for adults with controlled lateral raises under direct supervision and stop for shoulder pressure','Open both arms without weights','Pause briefly in the T position'),
  ('seatedfly','de','Einarmiges Rückwärtsfliegen im gestützten Sitz','Die hintere Schulter im vorgebeugten Sitz kräftigen','Auf einem festen Kasten sitzen, die Füße aufstellen und aus der Hüfte vorbeugen. Eine Hand am Kasten abstützen, die andere hält eine leichte Kurzhantel neben dem Unterschenkel.','Den leicht gebeugten Arm seitlich bis höchstens auf Rumpfhöhe öffnen.','Die Hantel neben das Bein senken, ablegen und die Stützhand wechseln.','Die Brust bleibt zum Boden ausgerichtet','Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rumpfdrehung stoppen','Den Arm ohne Gewicht öffnen','Kurz vor dem Absenken halten'),
  ('seatedfly','en','Supported seated single-arm reverse fly','Strengthen the rear shoulder in a forward-leaning seat','Sit on a solid box with feet planted and hinge forward. Brace one hand on the box and hold a light dumbbell beside the shin in the other.','Open the slightly bent arm sideways to no higher than the trunk.','Lower beside the leg, set down the weight and switch supporting hands.','Keep the chest facing the ground','Require direct supervision and a stable hinge first and stop if the trunk turns','Open the arm without a weight','Pause before lowering'),
  ('uprightone','de','Kurzes aufrechtes Rudern mit einer Kurzhantel','Eine Schulter im kurzen Zug bei ruhigem Rumpf kräftigen','Aufrecht stehen und eine leichte Kurzhantel vor einem Oberschenkel halten. Die Handfläche zeigt zum Bein.','Den Ellenbogen nach außen führen und die Hantel körpernah höchstens zu den unteren Rippen ziehen.','Die Hantel langsam zum Bein senken und nach dem Satz die Seite wechseln.','Der Ellenbogen bleibt deutlich unter der Schulter','Erst nach beschwerdefreiem Zug ohne Last unter direkter Aufsicht üben und bei Enge sofort stoppen','Den Weg ohne Gewicht üben','Am unteren Rippenbogen kurz halten'),
  ('uprightone','en','Short-range one-arm upright row','Strengthen one shoulder with a short pull and steady trunk','Stand tall with a light dumbbell in front of one thigh, palm facing the leg.','Lead the elbow outwards and pull the weight close to the body only as far as the lower ribs.','Lower slowly to the thigh and change sides after the set.','Keep the elbow well below the shoulder','Require direct supervision and a comfortable unloaded pull first and stop immediately for pinching','Rehearse without a weight','Pause at the lower ribs'),
  ('upright','de','Kurzes aufrechtes Rudern mit zwei Kurzhanteln','Beide Schultern mit einem kurzen gleichmäßigen Zug kräftigen','Aufrecht stehen und zwei leichte Kurzhanteln hüftbreit vor den Oberschenkeln halten, Handflächen zu den Beinen.','Beide Ellenbogen nach außen führen und die Hanteln nah am Körper nur bis zu den unteren Rippen ziehen.','Die Hanteln gleichmäßig wieder vor die Oberschenkel senken.','Die Ellenbogen bleiben deutlich unter Schulterhöhe','Erst nach schmerzfreiem Zug ohne Last unter direkter Aufsicht üben und bei Schulterdruck sofort stoppen','Die Hände nur zum Bauchnabel ziehen','Die Abwärtsbewegung verlangsamen'),
  ('upright','en','Short-range two-dumbbell upright row','Train both shoulders with an even short pull','Stand tall holding two light dumbbells hip-width apart in front of the thighs, palms facing the legs.','Lead both elbows outwards and pull the weights close to the body only as far as the lower ribs.','Lower the weights evenly to the front of the thighs.','Keep the elbows well below shoulder height','Require direct supervision and a pain-free unloaded pull first and stop immediately for shoulder pressure','Pull only to the navel','Slow the descent'),
  ('onepress','de','Einarmiges Schulterdrücken im Stand im Obergriff','Eine Hantel bei aufrechtem Rumpf über Kopf drücken','Fest stehen und eine leichte Kurzhantel auf Schulterhöhe halten, Handfläche nach vorn und Ellenbogen unter der Hand.','Die Hantel ohne Beinschwung nach oben drücken und über der Schulter stabilisieren.','Zur Schulter senken und nach dem Satz die Seite wechseln.','Die Rippen bleiben über dem Becken','Unter direkter Aufsicht erst nach stabiler Überkopfposition ohne Last üben und bei Seitneigung stoppen','Mit leerer Hand nach oben reichen','Die Hantel langsamer absenken'),
  ('onepress','en','Standing one-arm palm-forward shoulder press','Press one weight overhead with an upright trunk','Stand firmly holding a light dumbbell at shoulder height with palm forward and elbow under the hand.','Press up without leg drive and steady the weight over the shoulder.','Lower to the shoulder and switch sides after the set.','Keep the ribs over the pelvis','Require direct supervision and a steady unloaded overhead reach first and stop if leaning sideways','Reach up with an empty hand','Lower the weight more slowly'),
  ('oneneutral','de','Einarmiges Schulterdrücken im Stand im Neutralgriff','Die Hantel mit nach innen gerichteter Handfläche führen','Stabil stehen und eine leichte Kurzhantel neben der Schulter halten. Die Handfläche zeigt zum Kopf und der Ellenbogen leicht nach vorn.','Die Hantel gerade hochdrücken und den Neutralgriff über der Schulter beibehalten.','Die Hantel zur Schulter zurückführen und nach dem Satz die Seite wechseln.','Das Handgelenk bleibt über dem Ellenbogen','Erst nach sicherem Überkopfgriff unter direkter Aufsicht üben und bei Hohlkreuz stoppen','Ohne Hantel nach oben greifen','Oben kurz stabilisieren'),
  ('oneneutral','en','Standing single-arm neutral-grip press','Guide one weight with the palm facing in','Stand firmly with one light dumbbell beside the shoulder. Face the palm towards the head and the elbow slightly forward.','Press straight up and maintain the neutral grip above the shoulder.','Return the weight to the shoulder and change sides after the set.','Stack the wrist over the elbow','Require direct supervision and a steady overhead reach first and stop if the back arches','Reach up without a weight','Steady the weight briefly overhead'),
  ('press','de','Beidarmiges Schulterdrücken im Stand im Obergriff','Beide Hanteln gleichzeitig nach oben drücken','Aufrecht stehen und zwei leichte Kurzhanteln neben den Schultern halten. Die Handflächen zeigen nach vorn und die Unterarme stehen senkrecht.','Beide Hanteln ohne Beinschwung nach oben drücken und über den Schultern halten.','Die Hanteln gleichmäßig bis zu den Schultern senken.','Die Hanteln bleiben oben getrennt','Unter direkter Aufsicht erst nach stabiler Überkopfposition üben und bei Hohlkreuz stoppen','Ohne Gewichte drücken','Langsamer zu den Schultern zurückkehren'),
  ('press','en','Standing two-arm palm-forward shoulder press','Press both weights upwards together','Stand tall with two light dumbbells beside the shoulders. Face the palms forward and keep the forearms upright.','Press both weights up without leg drive and steady them above the shoulders.','Lower the weights evenly to the shoulders.','Keep the weights apart overhead','Require direct supervision and a stable overhead position first and stop if the back arches','Press without weights','Slow the return to the shoulders'),
  ('neutral','de','Beidarmiges Schulterdrücken im Stand im Neutralgriff','Beide Arme mit parallelen Griffen über Kopf strecken','Aufrecht stehen und je eine leichte Kurzhantel an den Schultern halten, Handflächen zueinander und Ellenbogen etwas vor dem Rumpf.','Beide Hanteln gleichzeitig über die Schultern drücken, ohne die Handflächen zu drehen.','Die Hanteln parallel zu den Schultern zurückführen.','Die Unterarme bleiben unter den Gewichten','Erst nach stabilem Strecken ohne Gewicht unter direkter Aufsicht üben und bei Rücklage stoppen','Mit leeren Händen strecken','Die Rückkehr in drei Zählzeiten ausführen'),
  ('neutral','en','Standing two-arm neutral-grip press','Extend both arms overhead with parallel grips','Stand tall with a light dumbbell at each shoulder, palms facing each other and elbows slightly forward.','Press both weights above the shoulders together without turning the palms.','Bring the weights back to the shoulders in parallel.','Keep the forearms beneath the weights','Require direct supervision and a steady unloaded reach first and stop if leaning back','Extend empty hands','Return over three counts'),
  ('alternate','de','Schulterdrücken im Stand im fließenden Wechsel','Zwei gegenläufige Druckbewegungen im Stand koordinieren','Im stabilen Stand zwei leichte Kurzhanteln an den Schultern halten und den Rumpf anspannen.','Eine Hantel gerade über die Schulter drücken und die andere an der Schulter lassen.','Beim Senken der oberen Hantel die andere gleichzeitig hochdrücken. Zum Abschluss beide an den Schultern sammeln.','Rippen und Becken bleiben übereinander','Nur für Erwachsene mit sicherem einarmigem Drücken unter direkter Aufsicht und bei Pendeln stoppen','Jeden Wechsel an den Schultern unterbrechen','Den Wechsel bewusst langsamer ausführen'),
  ('alternate','en','Standing alternating seesaw shoulder press','Coordinate opposing presses while standing','Stand firmly with two light dumbbells at the shoulders and brace the trunk.','Press one weight straight overhead while keeping the other at the shoulder.','As the upper weight descends press the other up simultaneously. Finish with both at shoulder height.','Keep the ribs stacked over the pelvis','Only for adults with a stable single-arm press under direct supervision and stop if swaying','Pause at the shoulders between presses','Slow the exchange deliberately'),
  ('seatedalt','de','Schulterdrücken im Sitz im Wechsel mit Pause','Jeweils einen Arm drücken und die Schultern vor dem Wechsel stabilisieren','Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit Handflächen nach vorn an den Schultern halten.','Eine Hantel nach oben drücken und wieder bis zur Schulter absenken. Beide Hände kurz ruhig halten.','Jetzt die andere Hantel hochdrücken und kontrolliert zurückführen.','Die Füße bleiben fest am Boden','Unter direkter Aufsicht erst nach sicherem einarmigem Drücken üben und bei Seitneigung stoppen','Die Folge mit leeren Händen üben','Die Pause vor dem Wechsel verlängern'),
  ('seatedalt','en','Seated alternating shoulder press with a pause','Press one arm at a time and stabilise before switching','Sit tall on a solid box with feet planted and two light dumbbells at the shoulders, palms forward.','Press one weight up and lower it back to the shoulder. Pause with both hands still.','Press the other weight up and return under control.','Keep the feet firmly planted','Require direct supervision and a steady one-arm press first and stop if leaning sideways','Rehearse with empty hands','Extend the pause before switching'),
  ('seatneutral','de','Schulterdrücken im Sitz im fließenden Neutralgriffwechsel','Das gleichzeitige Heben und Senken im Neutralgriff abstimmen','Auf einem stabilen Kasten aufrecht sitzen und die Füße aufstellen. Zwei leichte Kurzhanteln an den Schultern halten, Handflächen zueinander.','Eine Hantel nach oben drücken, während die andere an der Schulter bleibt.','Die obere Hantel senken und gleichzeitig die andere heben. Am Ende beide zur Schulterhöhe bringen.','Die Handflächen bleiben einander zugewandt','Unter direkter Aufsicht erst nach sicherem Wechsel mit Pause üben und bei Rumpfbewegung stoppen','Zwischen den Seiten anhalten','Den Wechsel gleichmäßig verlangsamen'),
  ('seatneutral','en','Seated neutral-grip seesaw press','Coordinate simultaneous lifting and lowering with a neutral grip','Sit tall on a stable box and plant the feet. Hold two light dumbbells at the shoulders with palms facing each other.','Press one weight up while the other stays at the shoulder.','Lower the upper weight while pressing the other up. Finish with both at shoulder level.','Keep the palms facing each other','Require direct supervision and a steady paused exchange first and stop if the trunk moves','Pause between sides','Slow the exchange evenly'),
  ('seatturn','de','Arnold-Drücken im Sitz mit Rückenstütze','Das Drücken mit kontrollierter Schulterdrehung verbinden','Auf einem festen Kasten mit dem Rücken an einer Wand sitzen. Zwei leichte Kurzhanteln vor den Schultern halten, Handflächen zum Gesicht.','Die Ellenbogen öffnen und die Hanteln nach oben drücken. Die Arme dabei sanft drehen, bis die Handflächen nach vorn zeigen.','Auf demselben Weg zu den Schultern zurückkehren und die Handflächen wieder zum Gesicht drehen.','Die Handgelenke bleiben gerade','Nur für Erwachsene mit sicherem Schulterdrücken unter direkter Aufsicht und bei erzwungener Drehung stoppen','Mit neutralem Griff ohne Drehung drücken','Die Rückbewegung verlangsamen'),
  ('seatturn','en','Back-supported seated Arnold press','Combine pressing with controlled shoulder rotation','Sit on a solid box with the back against a wall. Hold two light dumbbells in front of the shoulders with palms facing the face.','Open the elbows and press upwards, gently rotating the arms until the palms face forward.','Retrace the path to the shoulders and turn the palms back towards the face.','Keep the wrists straight','Only for adults with a steady shoulder press under direct supervision and stop if rotation feels forced','Press with a fixed neutral grip','Slow the return'),
  ('standturn','de','Schulterdrücken im Stand mit Griffdrehung','Die Drehung beim Drücken im freien Stand kontrollieren','Aufrecht stehen und zwei leichte Kurzhanteln im Neutralgriff an den Schultern halten. Die Ellenbogen zeigen leicht nach vorn.','Beide Hanteln hochdrücken und die Arme gleichzeitig so drehen, dass die Handflächen am Ende nach vorn zeigen.','Beim Senken die Handflächen wieder zueinander drehen und an den Schultern anhalten.','Die Drehung erfolgt aus den Armen bei geraden Handgelenken','Nur für Erwachsene mit sicherem Drücken im Stand unter direkter Aufsicht und bei Hohlkreuz stoppen','Ohne Drehung im Neutralgriff drücken','Die Drehung beim Absenken verlangsamen'),
  ('standturn','en','Standing rotating dumbbell shoulder press','Control grip rotation while pressing in a free stance','Stand tall with two light dumbbells at the shoulders in a neutral grip. Point the elbows slightly forward.','Press both weights up while turning the arms so the palms finish facing forward.','Turn the palms back towards each other while lowering and stop at the shoulders.','Rotate the arms with the wrists straight','Only for adults with a steady standing press under direct supervision and stop if the back arches','Keep a fixed neutral grip','Slow the rotation on the way down'),
  ('snatch','de','Einarmiges Kurzhantelreißen aus dem Hang','Hüftstreckung und einarmiges Abfangen über Kopf verbinden','Auf freier ebener Fläche mit einer leichten Kurzhantel zwischen den Knien aus der Hüfte vorbeugen. Die Knie sind gebeugt und der Rücken bleibt lang.','Hüfte und Knie zügig strecken und die Hantel körpernah nach oben führen. Den Arm unter die Hantel bringen und sie mit weichen Knien über der Schulter abfangen.','Stabil aufrichten, die Hantel über die Schulter zum Hang senken und vor dem Handwechsel sicher ablegen.','Die Hantel bleibt dicht am Körper','Nur für erfahrene Erwachsene nach sicherem Hüftzug und Überkopfhalt unter direkter Einzelaufsicht und bei unsicherem Abfangen sofort stoppen','Hüftstreckung und Überkopfhalt getrennt ohne Last üben','Die ruhige Endposition vor dem Absenken verlängern'),
  ('snatch','en','Single-arm dumbbell hang snatch','Connect hip extension with a single-arm overhead catch','On clear level ground hinge with one light dumbbell between the knees. Bend the knees and keep a long back.','Extend hips and knees briskly and guide the weight close to the body. Move the arm under the weight and receive it above the shoulder with soft knees.','Stand tall and steady, lower via the shoulder to the hang and set down securely before switching hands.','Keep the weight close to the body','Only for experienced adults with a sound hip pull and overhead hold under direct one-to-one supervision and stop immediately for an unstable catch','Separate the hip extension and overhead hold without load','Lengthen the stable finish before lowering')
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
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('shrug','lateral','lateralalt','bothways','seatfront','seatbend','row','rowturn','rowprone','fly','upright','press','neutral','alternate','seatedalt','seatneutral','seatturn','standturn') THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('shrug','lateral','lateralalt','bothways','seatfront','seatbend','row','rowturn','rowprone','fly','upright','press','neutral','alternate','seatedalt','seatneutral','seatturn','standturn') THEN 2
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
  ('named/beech/pronearc-v1.png','18b5183c3a0371ea48630b0f01df2a74b932658995724f1b29fddf06aef6118e',2172,724,'dumbbell lying on floor rear delt raise','2470','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 22f0090b-33d3-4d49-a41e-390d04aa2d03

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Armbogen in Bauchlage
Summary: Die Schulterblätter beim Öffnen der Arme führen
Purpose: Die Schulterblätter beim Öffnen der Arme führen
Setup: Auf einer Matte in Bauchlage die Arme lang nach vorn legen. Der Blick geht zur Matte.
Starting position: Auf einer Matte in Bauchlage die Arme lang nach vorn legen. Der Blick geht zur Matte.
Ordered execution: 1. Auf einer Matte in Bauchlage die Arme lang nach vorn legen. Der Blick geht zur Matte.
2. Beide Hände knapp anheben und in weitem Bogen bis etwa auf Schulterhöhe nach außen führen.
3. Die Hände zur Matte senken und entspannt nach vorn zurückführen.
Finish and reset: Die Hände zur Matte senken und entspannt nach vorn zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brust und Becken bleiben auf der Matte; Unter Aufsicht ohne Gewichte üben und bei Nackenspannung pausieren
Quality criteria: Brust und Becken bleiben auf der Matte. Unter Aufsicht ohne Gewichte üben und bei Nackenspannung pausieren.
Common mistakes and corrections: Kontrolle geht verloren. → Brust und Becken bleiben auf der Matte. Die Hände über die Matte gleiten lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht ohne Gewichte üben und bei Nackenspannung pausieren.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht ohne Gewichte üben und bei Nackenspannung pausieren.
Fallback: Die Hände über die Matte gleiten lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone arm sweep
Summary: Guide the shoulder blades as the arms open
Purpose: Guide the shoulder blades as the arms open
Setup: Lie face down on a mat with arms reaching forward. Look down at the mat.
Starting position: Lie face down on a mat with arms reaching forward. Look down at the mat.
Ordered execution: 1. Lie face down on a mat with arms reaching forward. Look down at the mat.
2. Lift both hands just clear and sweep them out in a wide arc to shoulder level.
3. Lower the hands and slide them forward to reset.
Finish and reset: Lower the hands and slide them forward to reset.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest and pelvis on the mat; Practise under supervision without weights and pause if the neck tenses
Quality criteria: Keep the chest and pelvis on the mat. Practise under supervision without weights and pause if the neck tenses.
Common mistakes and corrections: Control is lost. → Keep the chest and pelvis on the mat. Slide the hands along the mat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under supervision without weights and pause if the neck tenses.
Prerequisites: Understand the stop signal. Practise under supervision without weights and pause if the neck tenses.
Fallback: Slide the hands along the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High oblique view, lying face down on a mat throughout. Straight arms reach ahead, sweep diagonally, open to a wide T. Empty hands.'),
  ('named/beech/forearm-v1.png','4346b869c5ed6206cf4854811fe8e92119d2033a44f92ce9f70289b8bfd1ee6a',2172,724,'dumbbell seated one arm rotate','0399','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bc9d0d0d-cc93-4ee7-a60a-af381ce1e984

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Hintere Schulter / Rear Deltoids, secondary: Oberer Rücken / Upper Back

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Schulter im Sitzen mit Softball nach außen drehen
Summary: Den Oberarm drehen und dabei den Ellenbogen am Körper halten
Purpose: Den Oberarm drehen und dabei den Ellenbogen am Körper halten
Setup: Auf einem festen Kasten aufrecht sitzen. Einen kleinen Softball vor dem Bauch halten, Ellenbogen am Rumpf und Unterarm waagerecht.
Starting position: Auf einem festen Kasten aufrecht sitzen. Einen kleinen Softball vor dem Bauch halten, Ellenbogen am Rumpf und Unterarm waagerecht.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen. Einen kleinen Softball vor dem Bauch halten, Ellenbogen am Rumpf und Unterarm waagerecht.
2. Den Ball mit dem Unterarm nach außen schwenken, ohne den Oberkörper mitzudrehen.
3. Den Ball wieder vor den Bauch führen und nach dem Durchgang die Hand wechseln.
Finish and reset: Den Ball wieder vor den Bauch führen und nach dem Durchgang die Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Ball locker greifen; Unter Aufsicht im angenehmen Bereich bleiben und bei Ausweichen des Ellenbogens anhalten
Quality criteria: Den Ball locker greifen. Unter Aufsicht im angenehmen Bereich bleiben und bei Ausweichen des Ellenbogens anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Ball locker greifen. Die Bewegung mit leerer Hand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht im angenehmen Bereich bleiben und bei Ausweichen des Ellenbogens anhalten.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht im angenehmen Bereich bleiben und bei Ausweichen des Ellenbogens anhalten.
Fallback: Die Bewegung mit leerer Hand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated shoulder rotation with a soft ball
Summary: Rotate the upper arm while keeping the elbow tucked in
Purpose: Rotate the upper arm while keeping the elbow tucked in
Setup: Sit tall on a stable box. Hold a small foam ball in front of the belly with the elbow tucked in and forearm horizontal.
Starting position: Sit tall on a stable box. Hold a small foam ball in front of the belly with the elbow tucked in and forearm horizontal.
Ordered execution: 1. Sit tall on a stable box. Hold a small foam ball in front of the belly with the elbow tucked in and forearm horizontal.
2. Swing the forearm and ball outwards without turning the trunk.
3. Bring the ball back in front of the belly and change hands after the set.
Finish and reset: Bring the ball back in front of the belly and change hands after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use a relaxed grip; Work within a comfortable range under supervision and stop if the elbow drifts
Quality criteria: Use a relaxed grip. Work within a comfortable range under supervision and stop if the elbow drifts.
Common mistakes and corrections: Control is lost. → Use a relaxed grip. Practise with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Work within a comfortable range under supervision and stop if the elbow drifts.
Prerequisites: Understand the stop signal. Work within a comfortable range under supervision and stop if the elbow drifts.
Fallback: Practise with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright on a box throughout, one tiny foam ball in right hand. Right elbow glued to waist at 90 degrees, horizontal forearm swings from across belly to forward to outward.'),
  ('named/beech/circle-v2.png','2b83a292688ef92028f0cd97266135c4ed88f8ea0584247f8a17dd99ba34cbfe',2172,724,'dumbbell standing around world','2143','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cd13f580-2cb2-4d80-b288-02fcfdccc7dd

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: Armbogen vom T über vorn nach oben
Summary: Die Schultern in mehreren Richtungen mobilisieren
Purpose: Die Schultern in mehreren Richtungen mobilisieren
Setup: Mit viel Platz aufrecht stehen und die Arme locker seitlich bis zum T öffnen.
Starting position: Mit viel Platz aufrecht stehen und die Arme locker seitlich bis zum T öffnen.
Ordered execution: 1. Mit viel Platz aufrecht stehen und die Arme locker seitlich bis zum T öffnen.
2. Beide Hände vor der Brust zusammenführen und gemeinsam so weit wie angenehm über den Kopf heben.
3. Die Arme in einem weiten Bogen seitlich zum T öffnen und absenken.
Finish and reset: Die Arme in einem weiten Bogen seitlich zum T öffnen und absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Unter Aufsicht ohne Last üben und bei Schulterbeschwerden stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Unter Aufsicht ohne Last üben und bei Schulterbeschwerden stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den oberen Bogen kleiner halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht ohne Last üben und bei Schulterbeschwerden stoppen.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht ohne Last üben und bei Schulterbeschwerden stoppen.
Fallback: Den oberen Bogen kleiner halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing T to overhead arm circle
Summary: Mobilise the shoulders in several directions
Purpose: Mobilise the shoulders in several directions
Setup: Stand tall with plenty of space and reach the arms out to form a T.
Starting position: Stand tall with plenty of space and reach the arms out to form a T.
Ordered execution: 1. Stand tall with plenty of space and reach the arms out to form a T.
2. Sweep the hands together in front of the chest and lift them comfortably overhead.
3. Open the arms in a wide arc back to the T and lower them.
Finish and reset: Open the arms in a wide arc back to the T and lower them.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Practise without weights under supervision and stop for shoulder discomfort
Quality criteria: Keep the ribs over the pelvis. Practise without weights under supervision and stop for shoulder discomfort.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Make the upper arc smaller.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise without weights under supervision and stop for shoulder discomfort.
Prerequisites: Understand the stop signal. Practise without weights under supervision and stop for shoulder discomfort.
Fallback: Make the upper arc smaller
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand, empty hands. Arms open in a T, meet straight ahead at chest level, reach overhead. Important: left figure stands turned 45 degrees with arms extended sideways. MIDDLE figure stands in exact PROFILE reaching both arms straight horizontally FORWARD, palms together, hands at chest level. Right figure reaches vertically overhead. Include all three DIFFERENT poses.'),
  ('named/beech/upfront-v1.png','265ffa52ec943975ca2a8802dd3cc28ea4134662c4af8b513ff7b7623ef583d4',2172,724,'dumbbell standing front raise above head','0419','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 371ee71d-2d84-419a-947d-eb419e4b45fb

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Handtuch vor dem Körper hochführen
Summary: Beide Arme gemeinsam nach vorn und oben führen
Purpose: Beide Arme gemeinsam nach vorn und oben führen
Setup: Aufrecht stehen und ein kleines Handtuch mit beiden Händen schulterbreit vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und ein kleines Handtuch mit beiden Händen schulterbreit vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und ein kleines Handtuch mit beiden Händen schulterbreit vor den Oberschenkeln halten.
2. Das Tuch mit weichen Ellenbogen vor der Brust bis bequem über den Kopf anheben.
3. Das Tuch auf demselben Weg langsam zu den Oberschenkeln führen.
Finish and reset: Das Tuch auf demselben Weg langsam zu den Oberschenkeln führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Bauch ruhig halten und weiteratmen; Unter Aufsicht üben und vor dem Hohlkreuz umkehren
Quality criteria: Den Bauch ruhig halten und weiteratmen. Unter Aufsicht üben und vor dem Hohlkreuz umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Den Bauch ruhig halten und weiteratmen. Nur bis Brusthöhe anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht üben und vor dem Hohlkreuz umkehren.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht üben und vor dem Hohlkreuz umkehren.
Fallback: Nur bis Brusthöhe anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhead towel front raise
Summary: Guide both arms forwards and up together
Purpose: Guide both arms forwards and up together
Setup: Stand tall holding a small towel shoulder-width apart in front of the thighs.
Starting position: Stand tall holding a small towel shoulder-width apart in front of the thighs.
Ordered execution: 1. Stand tall holding a small towel shoulder-width apart in front of the thighs.
2. With soft elbows lift the towel past the chest and comfortably overhead.
3. Slowly retrace the same path to the thighs.
Finish and reset: Slowly retrace the same path to the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk steady and breathe freely; Practise under supervision and turn back before the lower back arches
Quality criteria: Keep the trunk steady and breathe freely. Practise under supervision and turn back before the lower back arches.
Common mistakes and corrections: Control is lost. → Keep the trunk steady and breathe freely. Stop at chest height.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under supervision and turn back before the lower back arches.
Prerequisites: Understand the stop signal. Practise under supervision and turn back before the lower back arches.
Fallback: Stop at chest height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Two hands hold one short horizontal towel at thighs, in front of chest, overhead.'),
  ('named/beech/goalpost-v1.png','cf9f96bd9ba75ab7c8b4d11c70c43a23075430e4e74215b17cbb1ef7b8de5cb5',2172,724,'dumbbell upright shoulder external rotation','0864','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1bb2237c-f11a-4c21-92b8-75fdea2337a1

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Hintere Schulter / Rear Deltoids, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Schulterrotation zum Torpfosten
Summary: Die Schultern bei ruhigen Ellenbogen nach außen drehen
Purpose: Die Schultern bei ruhigen Ellenbogen nach außen drehen
Setup: Aufrecht stehen, Oberarme seitlich knapp unter Schulterhöhe anheben und die gebeugten Unterarme nach vorn richten.
Starting position: Aufrecht stehen, Oberarme seitlich knapp unter Schulterhöhe anheben und die gebeugten Unterarme nach vorn richten.
Ordered execution: 1. Aufrecht stehen, Oberarme seitlich knapp unter Schulterhöhe anheben und die gebeugten Unterarme nach vorn richten.
2. Beide Unterarme nach oben drehen, bis Hände und Ellenbogen bequem übereinanderstehen.
3. Zurück nach vorn drehen und die Arme locker senken.
Finish and reset: Zurück nach vorn drehen und die Arme locker senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen behalten ihre Höhe; Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und bei Enge stoppen
Quality criteria: Die Ellenbogen behalten ihre Höhe. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und bei Enge stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen behalten ihre Höhe. Die Ellenbogen tiefer halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und bei Enge stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach schmerzfreier Armhebung unter direkter Aufsicht üben und bei Enge stoppen.
Fallback: Die Ellenbogen tiefer halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Goalpost shoulder rotation
Summary: Rotate the shoulders outwards with steady elbows
Purpose: Rotate the shoulders outwards with steady elbows
Setup: Stand tall with upper arms out slightly below shoulder height and bent forearms pointing forward.
Starting position: Stand tall with upper arms out slightly below shoulder height and bent forearms pointing forward.
Ordered execution: 1. Stand tall with upper arms out slightly below shoulder height and bent forearms pointing forward.
2. Rotate both forearms up until the hands are comfortably above the elbows.
3. Rotate forward again and relax the arms down.
Finish and reset: Rotate forward again and relax the arms down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows at the same height; Require direct supervision and a comfortable arm raise first and stop if the shoulder pinches
Quality criteria: Keep the elbows at the same height. Require direct supervision and a comfortable arm raise first and stop if the shoulder pinches.
Common mistakes and corrections: Control is lost. → Keep the elbows at the same height. Keep the elbows lower.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a comfortable arm raise first and stop if the shoulder pinches.
Prerequisites: Understand the stop signal. Require direct supervision and a comfortable arm raise first and stop if the shoulder pinches.
Fallback: Keep the elbows lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. No weights. Upper arms spread out, elbows bent 90 degrees. Forearms forward, rotate upward into goalpost, then forward.'),
  ('named/beech/bend-v1.png','26d274c493be00c28a7a1fe237f888ac122fdf8d31029c3efceb7282868e8194',2172,724,'dumbbell side bend','0407','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f0e1b45f-5801-454c-9e8f-545503b10f7f

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seitneigung mit einer Kurzhantel
Summary: Die seitliche Rumpfmuskulatur beim Aufrichten einsetzen
Purpose: Die seitliche Rumpfmuskulatur beim Aufrichten einsetzen
Setup: Stabil stehen und eine leichte Kurzhantel neben einem Oberschenkel halten. Die freie Hand liegt an der Hüfte.
Starting position: Stabil stehen und eine leichte Kurzhantel neben einem Oberschenkel halten. Die freie Hand liegt an der Hüfte.
Ordered execution: 1. Stabil stehen und eine leichte Kurzhantel neben einem Oberschenkel halten. Die freie Hand liegt an der Hüfte.
2. Den Oberkörper wenige Zentimeter zur Hantelseite neigen. Das Gewicht gleitet am Bein entlang.
3. Aus der Taille kontrolliert aufrichten und nach dem Satz die Seite wechseln.
Finish and reset: Aus der Taille kontrolliert aufrichten und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt mittig und der Brustkorb zeigt nach vorn; Unter direkter Aufsicht erst nach stabiler Seitneigung ohne Last üben und bei Rückenschmerz stoppen
Quality criteria: Das Becken bleibt mittig und der Brustkorb zeigt nach vorn. Unter direkter Aufsicht erst nach stabiler Seitneigung ohne Last üben und bei Rückenschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt mittig und der Brustkorb zeigt nach vorn. Ohne Hantel seitwärts neigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Seitneigung ohne Last üben und bei Rückenschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Seitneigung ohne Last üben und bei Rückenschmerz stoppen.
Fallback: Ohne Hantel seitwärts neigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single dumbbell side bend
Summary: Use the side of the trunk to return upright
Purpose: Use the side of the trunk to return upright
Setup: Stand firmly holding a light dumbbell beside one thigh. Rest the free hand on the hip.
Starting position: Stand firmly holding a light dumbbell beside one thigh. Rest the free hand on the hip.
Ordered execution: 1. Stand firmly holding a light dumbbell beside one thigh. Rest the free hand on the hip.
2. Bend a few centimetres towards the weight, letting it travel alongside the leg.
3. Straighten under control and switch sides after the set.
Finish and reset: Straighten under control and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Centre the pelvis and face the chest forward; Require direct supervision and a steady unloaded bend first and stop for back pain
Quality criteria: Centre the pelvis and face the chest forward. Require direct supervision and a steady unloaded bend first and stop for back pain.
Common mistakes and corrections: Control is lost. → Centre the pelvis and face the chest forward. Bend without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded bend first and stop for back pain.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded bend first and stop for back pain.
Fallback: Bend without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Single dumbbell on right, left hand on hip. Stand upright, slight bend toward the dumbbell side, upright again.'),
  ('named/beech/shrug-v1.png','a8ee01ada7e5a98b7a29e573a5a98df36986c7dae567f07d63cb4a4104234f76',2172,724,'dumbbell shrug','0406','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3baab656-c812-4819-ab87-34b867bfc867

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben mit zwei Kurzhanteln
Summary: Die Schultern ohne Kreisen anheben und absenken
Purpose: Die Schultern ohne Kreisen anheben und absenken
Setup: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen. Die Arme hängen neben dem Körper.
Starting position: Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen. Die Arme hängen neben dem Körper.
Ordered execution: 1. Mit einer leichten Kurzhantel in jeder Hand aufrecht stehen. Die Arme hängen neben dem Körper.
2. Beide Schultern gerade nach oben ziehen und einen Moment halten.
3. Die Schultern kontrolliert in die Ausgangslage senken.
Finish and reset: Die Schultern kontrolliert in die Ausgangslage senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf ruhig und die Arme lang lassen; Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackenschmerzen stoppen
Quality criteria: Den Kopf ruhig und die Arme lang lassen. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackenschmerzen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf ruhig und die Arme lang lassen. Ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackenschmerzen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Halten unter direkter Aufsicht üben und bei Nackenschmerzen stoppen.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell shrug
Summary: Raise and lower the shoulders without rolling them
Purpose: Raise and lower the shoulders without rolling them
Setup: Stand tall with a light dumbbell in each hand and arms hanging by the sides.
Starting position: Stand tall with a light dumbbell in each hand and arms hanging by the sides.
Ordered execution: 1. Stand tall with a light dumbbell in each hand and arms hanging by the sides.
2. Lift both shoulders straight up and pause briefly.
3. Lower the shoulders under control to their starting position.
Finish and reset: Lower the shoulders under control to their starting position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head still and the arms long; Require direct supervision and a secure hold first and stop for neck pain
Quality criteria: Keep the head still and the arms long. Require direct supervision and a secure hold first and stop for neck pain.
Common mistakes and corrections: Control is lost. → Keep the head still and the arms long. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure hold first and stop for neck pain.
Prerequisites: Understand the stop signal. Require direct supervision and a secure hold first and stop for neck pain.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two weights, arms hanging straight down at sides for every pose. Shoulders low, shrug shoulders towards ears, release down.'),
  ('named/beech/lateral-v1.png','d56eb0fa7d6597c9e4d6b9db6e73d8c6855c8a8fd477c11aceb0f529cb7ce04c',2172,724,'dumbbell lateral raise','0334','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1c3f1841-1c6f-4398-9b0c-3b81dfaa7220

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seitheben mit zwei Kurzhanteln
Summary: Beide Oberarme gleichmäßig seitlich anheben
Purpose: Beide Oberarme gleichmäßig seitlich anheben
Setup: Mit je einer leichten Kurzhantel neben den Oberschenkeln aufrecht stehen und die Ellenbogen leicht beugen.
Starting position: Mit je einer leichten Kurzhantel neben den Oberschenkeln aufrecht stehen und die Ellenbogen leicht beugen.
Ordered execution: 1. Mit je einer leichten Kurzhantel neben den Oberschenkeln aufrecht stehen und die Ellenbogen leicht beugen.
2. Die Arme etwas vor der Körperlinie seitlich bis höchstens auf Schulterhöhe anheben.
3. Die Hanteln gleichmäßig neben die Beine senken.
Finish and reset: Die Hanteln gleichmäßig neben die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hände und Ellenbogen steigen gemeinsam; Unter direkter Aufsicht erst nach freiem Seitheben üben und bei Schwung stoppen
Quality criteria: Hände und Ellenbogen steigen gemeinsam. Unter direkter Aufsicht erst nach freiem Seitheben üben und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Hände und Ellenbogen steigen gemeinsam. Ohne Hanteln beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freiem Seitheben üben und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freiem Seitheben üben und bei Schwung stoppen.
Fallback: Ohne Hanteln beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell lateral raise
Summary: Lift both upper arms evenly out to the sides
Purpose: Lift both upper arms evenly out to the sides
Setup: Stand tall with a light dumbbell beside each thigh and elbows slightly bent.
Starting position: Stand tall with a light dumbbell beside each thigh and elbows slightly bent.
Ordered execution: 1. Stand tall with a light dumbbell beside each thigh and elbows slightly bent.
2. Lift the arms out and slightly forward to no higher than shoulder level.
3. Lower the weights evenly to the sides of the legs.
Finish and reset: Lower the weights evenly to the sides of the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Raise the hands and elbows together; Require direct supervision and an unloaded raise first and stop if momentum takes over
Quality criteria: Raise the hands and elbows together. Require direct supervision and an unloaded raise first and stop if momentum takes over.
Common mistakes and corrections: Control is lost. → Raise the hands and elbows together. Begin without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and an unloaded raise first and stop if momentum takes over.
Prerequisites: Understand the stop signal. Require direct supervision and an unloaded raise first and stop if momentum takes over.
Fallback: Begin without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Two weights at sides, raise out sideways into a T, back down.'),
  ('named/beech/lateralone-v1.png','72c8d6b9c7b53ddea02cbf250d6347705a6ca5725659a42b9b89c06ff1dbf5d6',2172,724,'dumbbell one arm lateral raise','0323','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 34b9bcfe-e452-4255-8302-06867e88a92b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Freies einarmiges Seitheben
Summary: Eine Schulter kräftigen und seitliches Ausweichen verhindern
Purpose: Eine Schulter kräftigen und seitliches Ausweichen verhindern
Setup: Hüftbreit stehen und eine leichte Kurzhantel neben einem Bein halten. Die freie Hand liegt an der Hüfte.
Starting position: Hüftbreit stehen und eine leichte Kurzhantel neben einem Bein halten. Die freie Hand liegt an der Hüfte.
Ordered execution: 1. Hüftbreit stehen und eine leichte Kurzhantel neben einem Bein halten. Die freie Hand liegt an der Hüfte.
2. Den leicht gebeugten Arm seitlich etwas nach vorn bis höchstens auf Schulterhöhe heben.
3. Die Hantel ruhig absenken und nach dem Satz die Seite wechseln.
Finish and reset: Die Hantel ruhig absenken und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße gleichmäßig belasten; Unter direkter Aufsicht erst nach stabilem Stand ohne Last üben und bei Seitneigung stoppen
Quality criteria: Beide Füße gleichmäßig belasten. Unter direkter Aufsicht erst nach stabilem Stand ohne Last üben und bei Seitneigung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße gleichmäßig belasten. Mit leerer Hand anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Stand ohne Last üben und bei Seitneigung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Stand ohne Last üben und bei Seitneigung stoppen.
Fallback: Mit leerer Hand anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unsupported single-arm lateral raise
Summary: Strengthen one shoulder while resisting a sideways lean
Purpose: Strengthen one shoulder while resisting a sideways lean
Setup: Stand hip-width apart with a light dumbbell beside one leg and the free hand on the hip.
Starting position: Stand hip-width apart with a light dumbbell beside one leg and the free hand on the hip.
Ordered execution: 1. Stand hip-width apart with a light dumbbell beside one leg and the free hand on the hip.
2. Raise the softly bent arm out and slightly forward to no higher than shoulder level.
3. Lower the weight smoothly and switch sides after the set.
Finish and reset: Lower the weight smoothly and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep even pressure on both feet; Require direct supervision and a steady unloaded stance first and stop if the trunk leans
Quality criteria: Keep even pressure on both feet. Require direct supervision and a steady unloaded stance first and stop if the trunk leans.
Common mistakes and corrections: Control is lost. → Keep even pressure on both feet. Raise an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded stance first and stop if the trunk leans.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded stance first and stop if the trunk leans.
Fallback: Raise an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One dumbbell in right hand, left hand on hip. Right arm hangs down, raises sideways to horizontal, lowers.'),
  ('named/beech/wall-v1.png','ec47125cb7f9b9296f87ee7a6b452d338ad896715cc16bdcb2c53922c4dcf88f',2172,724,'dumbbell one arm lateral raise with support','0356','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2eb00214-e730-4688-bbe1-f31dfc93e900

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiges Seitheben mit Wandstütze
Summary: Die äußere Schulter mit einer festen Stütze führen
Purpose: Die äußere Schulter mit einer festen Stütze führen
Setup: Seitlich neben einer festen Wand stehen. Eine Hand anlegen und die leichte Kurzhantel in der äußeren Hand halten.
Starting position: Seitlich neben einer festen Wand stehen. Eine Hand anlegen und die leichte Kurzhantel in der äußeren Hand halten.
Ordered execution: 1. Seitlich neben einer festen Wand stehen. Eine Hand anlegen und die leichte Kurzhantel in der äußeren Hand halten.
2. Den äußeren Arm mit weichem Ellenbogen seitlich bis höchstens auf Schulterhöhe heben.
3. Die Hantel zum Bein senken und für die andere Seite den Stand umdrehen.
Finish and reset: Die Hantel zum Bein senken und für die andere Seite den Stand umdrehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stützhand liegt locker an der Wand; Unter direkter Aufsicht erst nach sicherem Stand üben und bei seitlichem Wegkippen stoppen
Quality criteria: Die Stützhand liegt locker an der Wand. Unter direkter Aufsicht erst nach sicherem Stand üben und bei seitlichem Wegkippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stützhand liegt locker an der Wand. Den Außenarm ohne Hantel heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Stand üben und bei seitlichem Wegkippen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Stand üben und bei seitlichem Wegkippen stoppen.
Fallback: Den Außenarm ohne Hantel heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported single-arm lateral raise
Summary: Guide the outer shoulder using a fixed support
Purpose: Guide the outer shoulder using a fixed support
Setup: Stand side-on to a solid wall. Rest one hand on it and hold a light dumbbell in the outside hand.
Starting position: Stand side-on to a solid wall. Rest one hand on it and hold a light dumbbell in the outside hand.
Ordered execution: 1. Stand side-on to a solid wall. Rest one hand on it and hold a light dumbbell in the outside hand.
2. Lift the outside arm sideways with a soft elbow to no higher than shoulder level.
3. Lower the weight to the leg and turn around for the other side.
Finish and reset: Lower the weight to the leg and turn around for the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the supporting hand lightly against the wall; Require direct supervision and secure footing first and stop if the trunk tilts
Quality criteria: Rest the supporting hand lightly against the wall. Require direct supervision and secure footing first and stop if the trunk tilts.
Common mistakes and corrections: Control is lost. → Rest the supporting hand lightly against the wall. Raise the outside arm without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and secure footing first and stop if the trunk tilts.
Prerequisites: Understand the stop signal. Require direct supervision and secure footing first and stop if the trunk tilts.
Fallback: Raise the outside arm without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Left palm touches a vertical wall at each stage. Right arm holding a single weight goes down, out to side at shoulder height, down.'),
  ('named/beech/lateralalt-v1.png','52052ba047c1fc18feb7405defa863ee4a73e4a1e82c3862fc077456e2ac86ea',2172,724,'dumbbell standing alternate raise','0415','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4f9d736b-c9a5-44f1-9a0b-ced962885e4a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Kurzhanteln abwechselnd seitlich heben
Summary: Zwischen den Schultern wechseln und den Rumpf stabil halten
Purpose: Zwischen den Schultern wechseln und den Rumpf stabil halten
Setup: Aufrecht stehen und je eine leichte Kurzhantel neben den Beinen halten.
Starting position: Aufrecht stehen und je eine leichte Kurzhantel neben den Beinen halten.
Ordered execution: 1. Aufrecht stehen und je eine leichte Kurzhantel neben den Beinen halten.
2. Einen Arm mit leicht gebeugtem Ellenbogen seitlich bis höchstens auf Schulterhöhe führen. Die zweite Hantel ruht am Bein.
3. Ganz absenken und erst dann den anderen Arm heben.
Finish and reset: Ganz absenken und erst dann den anderen Arm heben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt ruhig; Unter direkter Aufsicht erst nach sicherem einarmigem Heben üben und bei Pendeln stoppen
Quality criteria: Das Becken bleibt ruhig. Unter direkter Aufsicht erst nach sicherem einarmigem Heben üben und bei Pendeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt ruhig. Den Wechsel mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem einarmigem Heben üben und bei Pendeln stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem einarmigem Heben üben und bei Pendeln stoppen.
Fallback: Den Wechsel mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating dumbbell lateral raise
Summary: Alternate shoulders while keeping the trunk steady
Purpose: Alternate shoulders while keeping the trunk steady
Setup: Stand tall holding one light dumbbell beside each leg.
Starting position: Stand tall holding one light dumbbell beside each leg.
Ordered execution: 1. Stand tall holding one light dumbbell beside each leg.
2. Raise one arm out to the side with a soft elbow to no higher than shoulder level. Keep the second weight still beside the leg.
3. Lower fully before lifting the other arm.
Finish and reset: Lower fully before lifting the other arm.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Require direct supervision and a steady single-arm raise first and stop if the weights swing
Quality criteria: Keep the pelvis still. Require direct supervision and a steady single-arm raise first and stop if the weights swing.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Practise the switch with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady single-arm raise first and stop if the weights swing.
Prerequisites: Understand the stop signal. Require direct supervision and a steady single-arm raise first and stop if the weights swing.
Fallback: Practise the switch with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two weights at all times. Right arm raised sideways and left down, both down, then left out sideways with right down.'),
  ('named/beech/bothways-v1.png','9e0a7e5ab79510f06476e5ab8e6b0102cad499adf414df0d30aa02266fe1e4e9',2172,724,'dumbbell lateral to front raise','0335','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0aa4113b-190a-47cd-adde-765f645702d2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Seitheben und Frontheben im Wechsel
Summary: Zwei Hebewege mit einer ruhigen Zwischenposition verbinden
Purpose: Zwei Hebewege mit einer ruhigen Zwischenposition verbinden
Setup: Mit zwei leichten Kurzhanteln neben den Oberschenkeln aufrecht stehen.
Starting position: Mit zwei leichten Kurzhanteln neben den Oberschenkeln aufrecht stehen.
Ordered execution: 1. Mit zwei leichten Kurzhanteln neben den Oberschenkeln aufrecht stehen.
2. Beide Arme seitlich bis höchstens auf Schulterhöhe heben und ganz absenken.
3. Beide Arme nach vorn bis höchstens auf Schulterhöhe führen und wieder neben die Beine senken.
Finish and reset: Beide Arme nach vorn bis höchstens auf Schulterhöhe führen und wieder neben die Beine senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Jeder Hebeweg beginnt aus der Ruhe; Unter direkter Aufsicht erst nach sicheren Einzelbewegungen üben und bei Ausweichen im Rücken stoppen
Quality criteria: Jeder Hebeweg beginnt aus der Ruhe. Unter direkter Aufsicht erst nach sicheren Einzelbewegungen üben und bei Ausweichen im Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Jeder Hebeweg beginnt aus der Ruhe. Beide Wege ohne Gewicht üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicheren Einzelbewegungen üben und bei Ausweichen im Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicheren Einzelbewegungen üben und bei Ausweichen im Rücken stoppen.
Fallback: Beide Wege ohne Gewicht üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lateral raise followed by front raise
Summary: Combine two lifting paths with a still reset between them
Purpose: Combine two lifting paths with a still reset between them
Setup: Stand tall with two light dumbbells beside the thighs.
Starting position: Stand tall with two light dumbbells beside the thighs.
Ordered execution: 1. Stand tall with two light dumbbells beside the thighs.
2. Raise both arms out to the sides to no higher than shoulder level and lower fully.
3. Lift both arms forward to no higher than shoulder level and lower them to the sides again.
Finish and reset: Lift both arms forward to no higher than shoulder level and lower them to the sides again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Start each lift from stillness; Require direct supervision and control of each lift first and stop if the back arches
Quality criteria: Start each lift from stillness. Require direct supervision and control of each lift first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Start each lift from stillness. Practise both paths without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and control of each lift first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and control of each lift first and stop if the back arches.
Fallback: Practise both paths without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter view. Two weights. Both arms spread in T, both down, both straight forward at shoulder height.'),
  ('named/beech/seatfront-v3.png','b34d182fddd7062f48c0fef32a4e47d2cc7fd43de6ea00f9534df6cebc8cfcd2',2172,724,'dumbbell seated alternate front raise','0387','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bac4d9fa-b97d-4515-9643-ffe27f8455fc

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Frontheben im Sitzen im Wechsel
Summary: Die Arme im stabilen Sitz einzeln nach vorn heben
Purpose: Die Arme im stabilen Sitz einzeln nach vorn heben
Setup: Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln seitlich halten.
Starting position: Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln seitlich halten.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln seitlich halten.
2. Einen Arm mit weichem Ellenbogen nach vorn bis höchstens auf Schulterhöhe heben. Die andere Hantel bleibt unten.
3. Die Hantel neben den Kasten senken und die Seite wechseln.
Finish and reset: Die Hantel neben den Kasten senken und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeinhöcker gleichmäßig belasten; Unter direkter Aufsicht erst nach stabilem Sitz üben und bei Rücklage stoppen
Quality criteria: Beide Sitzbeinhöcker gleichmäßig belasten. Unter direkter Aufsicht erst nach stabilem Sitz üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeinhöcker gleichmäßig belasten. Mit leeren Händen abwechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabilem Sitz üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabilem Sitz üben und bei Rücklage stoppen.
Fallback: Mit leeren Händen abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated alternating front raise
Summary: Raise one arm at a time from a steady seat
Purpose: Raise one arm at a time from a steady seat
Setup: Sit tall on a firm box with feet planted and two light dumbbells at the sides.
Starting position: Sit tall on a firm box with feet planted and two light dumbbells at the sides.
Ordered execution: 1. Sit tall on a firm box with feet planted and two light dumbbells at the sides.
2. Raise one arm forward with a soft elbow to no higher than shoulder level. Keep the other weight down.
3. Lower the weight beside the box and switch sides.
Finish and reset: Lower the weight beside the box and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep even pressure on both sitting bones; Require direct supervision and a stable seat first and stop if leaning back
Quality criteria: Keep even pressure on both sitting bones. Require direct supervision and a stable seat first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep even pressure on both sitting bones. Alternate empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable seat first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a stable seat first and stop if leaning back.
Fallback: Alternate empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit tall on box. Two dumbbells. Right arm straight forward and left down, both down, then left forward and right down. Crucial: strict side profile facing right, seated. Both hands down at sides for first pose. Raise ONE arm FORWARD toward the RIGHT edge of the page, with the other down. Then switch. No lateral raises. Use oblique view from front right to avoid occlusion. Make arm switch visible. Show the near arm pointing ahead first, then the far arm pointing ahead while the near arm hangs down.'),
  ('named/beech/seatbend-v1.png','40ed3d1f1dc0f1d3bcc4bccde39d43ba2208d3ec33e650dfbba6472a28152aa1',2172,724,'dumbbell seated bent arm lateral raise','2317','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7eef02e5-04de-4db6-8b10-cef1c54c05dd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seitheben im Sitzen mit gebeugten Armen
Summary: Beide Oberarme mit kurzem Hebel seitlich anheben
Purpose: Beide Oberarme mit kurzem Hebel seitlich anheben
Setup: Auf einem festen Kasten sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit rechtwinklig gebeugten Ellenbogen vor der Taille halten.
Starting position: Auf einem festen Kasten sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit rechtwinklig gebeugten Ellenbogen vor der Taille halten.
Ordered execution: 1. Auf einem festen Kasten sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit rechtwinklig gebeugten Ellenbogen vor der Taille halten.
2. Die Ellenbogen seitlich bis knapp unter Schulterhöhe anheben. Die Unterarme zeigen nach vorn.
3. Die Ellenbogen im gleichen Winkel wieder zum Rumpf führen.
Finish and reset: Die Ellenbogen im gleichen Winkel wieder zum Rumpf führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben weg von den Ohren; Unter direkter Aufsicht erst nach unbelasteter Probe üben und bei Schulterdruck stoppen
Quality criteria: Die Schultern bleiben weg von den Ohren. Unter direkter Aufsicht erst nach unbelasteter Probe üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben weg von den Ohren. Den Weg ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach unbelasteter Probe üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach unbelasteter Probe üben und bei Schulterdruck stoppen.
Fallback: Den Weg ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated bent-arm lateral raise
Summary: Lift both upper arms sideways with a short lever
Purpose: Lift both upper arms sideways with a short lever
Setup: Sit on a solid box with feet planted and hold two light dumbbells in front of the waist with elbows bent at right angles.
Starting position: Sit on a solid box with feet planted and hold two light dumbbells in front of the waist with elbows bent at right angles.
Ordered execution: 1. Sit on a solid box with feet planted and hold two light dumbbells in front of the waist with elbows bent at right angles.
2. Lift the elbows sideways to just below shoulder height. Point the forearms forward.
3. Bring the elbows back to the sides at the same angle.
Finish and reset: Bring the elbows back to the sides at the same angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders away from the ears; Require direct supervision and an unloaded rehearsal first and stop for shoulder pressure
Quality criteria: Keep the shoulders away from the ears. Require direct supervision and an unloaded rehearsal first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders away from the ears. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and an unloaded rehearsal first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and an unloaded rehearsal first and stop for shoulder pressure.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Box seat, one dumbbell each hand. Both forearms point forward. Elbows bend 90 degrees throughout, at sides then raised outwards then back at sides.'),
  ('named/beech/turn-v1.png','f0bbe2e96d6ab0bcdad35048c51c1b608adb16c8b0e125b1798cf3e83688080b',2172,724,'dumbbell lying external shoulder rotation','0863','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5ac66331-2283-4ffb-99f0-49e73ddf4ab8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Außenrotation in Seitenlage mit Kurzhantel
Summary: Die hintere Schulter bei angelegtem Ellenbogen kräftigen
Purpose: Die hintere Schulter bei angelegtem Ellenbogen kräftigen
Setup: Auf einer Matte in Seitenlage den Kopf mit einem gefalteten Handtuch stützen. Oben eine sehr leichte Kurzhantel vor dem Bauch halten, Ellenbogen rechtwinklig an der Seite.
Starting position: Auf einer Matte in Seitenlage den Kopf mit einem gefalteten Handtuch stützen. Oben eine sehr leichte Kurzhantel vor dem Bauch halten, Ellenbogen rechtwinklig an der Seite.
Ordered execution: 1. Auf einer Matte in Seitenlage den Kopf mit einem gefalteten Handtuch stützen. Oben eine sehr leichte Kurzhantel vor dem Bauch halten, Ellenbogen rechtwinklig an der Seite.
2. Den Unterarm nach oben drehen, bis der Oberarm gerade noch am Rumpf bleibt.
3. Langsam zum Bauch zurückdrehen und nach dem Satz die Seite wechseln.
Finish and reset: Langsam zum Bauch zurückdrehen und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben übereinander; Erst nach sauberer Drehung ohne Last unter direkter Aufsicht üben und bei Schulterschmerz stoppen
Quality criteria: Die Schultern bleiben übereinander. Erst nach sauberer Drehung ohne Last unter direkter Aufsicht üben und bei Schulterschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben übereinander. Ohne Hantel drehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sauberer Drehung ohne Last unter direkter Aufsicht üben und bei Schulterschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sauberer Drehung ohne Last unter direkter Aufsicht üben und bei Schulterschmerz stoppen.
Fallback: Ohne Hantel drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying dumbbell external rotation
Summary: Strengthen the back of the shoulder with the elbow tucked in
Purpose: Strengthen the back of the shoulder with the elbow tucked in
Setup: Lie on one side on a mat with a folded towel supporting the head. Hold a very light dumbbell in the top hand near the belly with the elbow bent at a right angle against the side.
Starting position: Lie on one side on a mat with a folded towel supporting the head. Hold a very light dumbbell in the top hand near the belly with the elbow bent at a right angle against the side.
Ordered execution: 1. Lie on one side on a mat with a folded towel supporting the head. Hold a very light dumbbell in the top hand near the belly with the elbow bent at a right angle against the side.
2. Rotate the forearm upwards only as far as the upper arm stays against the trunk.
3. Rotate slowly back towards the belly and switch sides after the set.
Finish and reset: Rotate slowly back towards the belly and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack the shoulders; Require direct supervision and smooth unloaded rotation first and stop for shoulder pain
Quality criteria: Stack the shoulders. Require direct supervision and smooth unloaded rotation first and stop for shoulder pain.
Common mistakes and corrections: Control is lost. → Stack the shoulders. Rotate without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and smooth unloaded rotation first and stop for shoulder pain.
Prerequisites: Understand the stop signal. Require direct supervision and smooth unloaded rotation first and stop for shoulder pain.
Fallback: Rotate without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side lying on mat, head on folded towel. Top elbow fixed on waist, forearm bent 90 degrees with one tiny dumbbell at belly, rotates up, returns.'),
  ('named/beech/side-v1.png','a254bcaf107e7e99a27f6de784fc7bf54966eb131f027ec23ee5aed843d0c065',2172,724,'dumbbell side lying one hand raise','0408','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e0dfb7d-b663-4a14-a354-267eb88e3b20

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiges Seitheben in Seitenlage
Summary: Den oberen Arm gegen die Schwerkraft seitlich vom Bein wegführen
Purpose: Den oberen Arm gegen die Schwerkraft seitlich vom Bein wegführen
Setup: Auf einer Matte seitlich liegen und den Kopf auf dem unteren Arm ablegen. Oben eine leichte Kurzhantel seitlich am Oberschenkel halten.
Starting position: Auf einer Matte seitlich liegen und den Kopf auf dem unteren Arm ablegen. Oben eine leichte Kurzhantel seitlich am Oberschenkel halten.
Ordered execution: 1. Auf einer Matte seitlich liegen und den Kopf auf dem unteren Arm ablegen. Oben eine leichte Kurzhantel seitlich am Oberschenkel halten.
2. Den langen oberen Arm in einem Bogen vom Bein weg bis höchstens senkrecht über die Schulter führen.
3. Die Hantel zum Oberschenkel senken und nach dem Satz die Seite wechseln.
Finish and reset: Die Hantel zum Oberschenkel senken und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften bleiben übereinander; Erst nach stabiler Seitenlage unter direkter Aufsicht üben und bei Rückwärtsrollen stoppen
Quality criteria: Die Hüften bleiben übereinander. Erst nach stabiler Seitenlage unter direkter Aufsicht üben und bei Rückwärtsrollen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften bleiben übereinander. Den Arm ohne Hantel heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Seitenlage unter direkter Aufsicht üben und bei Rückwärtsrollen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Seitenlage unter direkter Aufsicht üben und bei Rückwärtsrollen stoppen.
Fallback: Den Arm ohne Hantel heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying single-arm lateral raise
Summary: Lift the top arm away from the thigh against gravity
Purpose: Lift the top arm away from the thigh against gravity
Setup: Lie on one side on a mat with the head resting on the lower arm. Hold a light dumbbell against the outside of the upper thigh.
Starting position: Lie on one side on a mat with the head resting on the lower arm. Hold a light dumbbell against the outside of the upper thigh.
Ordered execution: 1. Lie on one side on a mat with the head resting on the lower arm. Hold a light dumbbell against the outside of the upper thigh.
2. Sweep the long top arm away from the leg to no further than vertical above the shoulder.
3. Lower to the thigh and change sides after the set.
Finish and reset: Lower to the thigh and change sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips stacked; Require direct supervision and a steady side-lying position first and stop if rolling backwards
Quality criteria: Keep the hips stacked. Require direct supervision and a steady side-lying position first and stop if rolling backwards.
Common mistakes and corrections: Control is lost. → Keep the hips stacked. Raise the arm without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady side-lying position first and stop if rolling backwards.
Prerequisites: Understand the stop signal. Require direct supervision and a steady side-lying position first and stop if rolling backwards.
Fallback: Raise the arm without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on side flat on mat, head resting on lower arm. Long upper arm with one weight at outer thigh, then vertical above shoulder, back to thigh.'),
  ('named/beech/sideopen-v1.png','c69a3b26edfbda028c17b01d816b612b6035d8632830ebf1cd5d7fac6060214a',2172,724,'dumbbell side plank with rear fly','3664','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e85d278-5210-4f38-a6a0-d53c74241314

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hintere Schulter / Rear Deltoids, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Seitstütz mit Softball öffnen
Summary: Im Seitstütz die Hüfte halten und den oberen Arm öffnen
Purpose: Im Seitstütz die Hüfte halten und den oberen Arm öffnen
Setup: Auf einer Matte in den Seitstütz kommen, Ellenbogen unter der Schulter und Füße versetzt. Oben einen kleinen Softball vor der Brust zur Matte führen.
Starting position: Auf einer Matte in den Seitstütz kommen, Ellenbogen unter der Schulter und Füße versetzt. Oben einen kleinen Softball vor der Brust zur Matte führen.
Ordered execution: 1. Auf einer Matte in den Seitstütz kommen, Ellenbogen unter der Schulter und Füße versetzt. Oben einen kleinen Softball vor der Brust zur Matte führen.
2. Den langen oberen Arm öffnen und den Ball über die Schulter führen, während das Becken oben bleibt.
3. Den Ball wieder nach vorn senken, die Hüfte absetzen und die Seite wechseln.
Finish and reset: Den Ball wieder nach vorn senken, die Hüfte absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Vom Kopf bis zu den Füßen eine Linie halten; Erst nach stabilem Seitstütz unter direkter Aufsicht üben und bei sinkender Hüfte abbrechen
Quality criteria: Vom Kopf bis zu den Füßen eine Linie halten. Erst nach stabilem Seitstütz unter direkter Aufsicht üben und bei sinkender Hüfte abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Vom Kopf bis zu den Füßen eine Linie halten. Auf den Knien ohne Ball stützen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Seitstütz unter direkter Aufsicht üben und bei sinkender Hüfte abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Seitstütz unter direkter Aufsicht üben und bei sinkender Hüfte abbrechen.
Fallback: Auf den Knien ohne Ball stützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side plank with soft ball opening
Summary: Maintain hip height in a side plank while opening the top arm
Purpose: Maintain hip height in a side plank while opening the top arm
Setup: Take a side plank on a mat with elbow under shoulder and feet staggered. Reach a small soft ball towards the mat in front of the chest with the top hand.
Starting position: Take a side plank on a mat with elbow under shoulder and feet staggered. Reach a small soft ball towards the mat in front of the chest with the top hand.
Ordered execution: 1. Take a side plank on a mat with elbow under shoulder and feet staggered. Reach a small soft ball towards the mat in front of the chest with the top hand.
2. Open the long top arm and bring the ball above the shoulder while keeping the pelvis raised.
3. Lower the ball forward, set the hip down and switch sides.
Finish and reset: Lower the ball forward, set the hip down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold a line from head to feet; Require direct supervision and a steady side plank first and stop if the hips drop
Quality criteria: Hold a line from head to feet. Require direct supervision and a steady side plank first and stop if the hips drop.
Common mistakes and corrections: Control is lost. → Hold a line from head to feet. Support on bent knees without a ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady side plank first and stop if the hips drop.
Prerequisites: Understand the stop signal. Require direct supervision and a steady side plank first and stop if the hips drop.
Fallback: Support on bent knees without a ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side plank on forearm on mat. Top hand holds one small ball in front near mat, reaches vertically up, lowers forward.'),
  ('named/beech/row-v1.png','176a4a20662dba990b441acf5268e49a648b7fdf1d9c1b81ed8864cdc43d45e8',2172,724,'dumbbell bent over row','0293','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b063503a-a619-4701-95a0-8b14f479a213

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Beidarmiges Rudern in Vorneigung
Summary: Den oberen Rücken bei stabiler Hüftbeugung kräftigen
Purpose: Den oberen Rücken bei stabiler Hüftbeugung kräftigen
Setup: Mit zwei leichten Kurzhanteln die Hüfte nach hinten schieben und die Knie leicht beugen. Die Arme hängen mit einander zugewandten Handflächen unter den Schultern.
Starting position: Mit zwei leichten Kurzhanteln die Hüfte nach hinten schieben und die Knie leicht beugen. Die Arme hängen mit einander zugewandten Handflächen unter den Schultern.
Ordered execution: 1. Mit zwei leichten Kurzhanteln die Hüfte nach hinten schieben und die Knie leicht beugen. Die Arme hängen mit einander zugewandten Handflächen unter den Schultern.
2. Beide Ellenbogen nach hinten ziehen und die Hanteln an den unteren Rippen kurz halten.
3. Beide Arme langsam strecken und erst nach dem Satz aufrichten.
Finish and reset: Beide Arme langsam strecken und erst nach dem Satz aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang und den Kopf in Verlängerung halten; Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen
Quality criteria: Den Rücken lang und den Kopf in Verlängerung halten. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang und den Kopf in Verlängerung halten. Die Zugbewegung ohne Gewichte üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Fallback: Die Zugbewegung ohne Gewichte üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm bent-over dumbbell row
Summary: Strengthen the upper back in a stable hip hinge
Purpose: Strengthen the upper back in a stable hip hinge
Setup: Hold two light dumbbells, shift the hips back and soften the knees. Let the arms hang beneath the shoulders with palms facing each other.
Starting position: Hold two light dumbbells, shift the hips back and soften the knees. Let the arms hang beneath the shoulders with palms facing each other.
Ordered execution: 1. Hold two light dumbbells, shift the hips back and soften the knees. Let the arms hang beneath the shoulders with palms facing each other.
2. Draw both elbows back and pause with the weights beside the lower ribs.
3. Slowly straighten both arms and stand tall only after the set.
Finish and reset: Slowly straighten both arms and stand tall only after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a long back and the head in line; Require direct supervision and a steady hinge first and stop if the back rounds
Quality criteria: Keep a long back and the head in line. Require direct supervision and a steady hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep a long back and the head in line. Practise the pull without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a steady hinge first and stop if the back rounds.
Fallback: Practise the pull without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter side view. Standing hip hinge stays fixed, two weights below shoulders, both pulled to ribs with elbows back, lower.'),
  ('named/beech/rowturn-v2.png','49766d022dfb8e30323360316c65c1a503e6d18ac3a5b9646ef6218a2bdd4a4f',2172,724,'dumbbell palm rotational bent over row','1329','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21675a7e-4d2e-4917-990c-3535a5796106

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Vorgebeugtes Rudern mit Griffdrehung
Summary: Den Zug zum Rumpf mit einer Unterarmdrehung verbinden
Purpose: Den Zug zum Rumpf mit einer Unterarmdrehung verbinden
Setup: Mit zwei leichten Kurzhanteln aus der Hüfte vorbeugen, Knie weich lassen und die Handflächen zu den Beinen richten.
Starting position: Mit zwei leichten Kurzhanteln aus der Hüfte vorbeugen, Knie weich lassen und die Handflächen zu den Beinen richten.
Ordered execution: 1. Mit zwei leichten Kurzhanteln aus der Hüfte vorbeugen, Knie weich lassen und die Handflächen zu den Beinen richten.
2. Die Ellenbogen eng nach hinten ziehen und beim Zug zu den Rippen die Handflächen sanft Richtung Untergriff drehen.
3. Die Hanteln langsam absenken und die Griffe gleichzeitig zurückdrehen.
Finish and reset: Die Hanteln langsam absenken und die Griffe gleichzeitig zurückdrehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur für im Rudern erfahrene Erwachsene unter direkter Aufsicht und bei erzwungener Drehung stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur für im Rudern erfahrene Erwachsene unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Mit neutralem Griff ohne Drehung rudern.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für im Rudern erfahrene Erwachsene unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur für im Rudern erfahrene Erwachsene unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Fallback: Mit neutralem Griff ohne Drehung rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over row with grip rotation
Summary: Coordinate a pull to the trunk with forearm rotation
Purpose: Coordinate a pull to the trunk with forearm rotation
Setup: Hinge at the hips with two light dumbbells, knees soft and palms facing the legs.
Starting position: Hinge at the hips with two light dumbbells, knees soft and palms facing the legs.
Ordered execution: 1. Hinge at the hips with two light dumbbells, knees soft and palms facing the legs.
2. Pull the elbows close past the sides and gently turn the palms towards an underhand grip as the weights approach the ribs.
3. Lower slowly while turning the grips back.
Finish and reset: Lower slowly while turning the grips back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Only for adults experienced in rowing under direct supervision and stop if rotation feels forced
Quality criteria: Keep the wrists straight. Only for adults experienced in rowing under direct supervision and stop if rotation feels forced.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Row with a fixed neutral grip.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults experienced in rowing under direct supervision and stop if rotation feels forced.
Prerequisites: Understand the stop signal. Only for adults experienced in rowing under direct supervision and stop if rotation feels forced.
Fallback: Row with a fixed neutral grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent over row, two weights. Overhand below shoulders, underhand at ribs with elbows bent, overhand below shoulders. Grip change must be visible. Show distinct ends of the dumbbells, with palms facing the thighs as they hang, then palms facing sky near the ribs at the top of the row and knuckles down. Side three-quarter view.'),
  ('named/beech/rowprone-v1.png','7977573e111941f4f74449a44b9ccc0c2c451687c51b1c20efaff4cf899996c3',2172,724,'dumbbell lying rear delt row','1328','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 38198d23-cf23-461e-8648-6e353c550ed0

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiges Rudern in Bauchlage auf der Flachbank
Summary: Den oberen Rücken mit gestützter Brust kräftigen
Purpose: Den oberen Rücken mit gestützter Brust kräftigen
Setup: Auf einer standsicheren Flachbank mit Bodenfreiheit für beide Hanteln bäuchlings liegen. Zwei leichte Kurzhanteln unter den Schultern halten, Handflächen zueinander.
Starting position: Auf einer standsicheren Flachbank mit Bodenfreiheit für beide Hanteln bäuchlings liegen. Zwei leichte Kurzhanteln unter den Schultern halten, Handflächen zueinander.
Ordered execution: 1. Auf einer standsicheren Flachbank mit Bodenfreiheit für beide Hanteln bäuchlings liegen. Zwei leichte Kurzhanteln unter den Schultern halten, Handflächen zueinander.
2. Die Ellenbogen beugen und beide Hanteln seitlich zu den Rippen ziehen.
3. Kontrolliert bis kurz vor den Boden absenken und die Gewichte vor dem Aufstehen ablegen.
Finish and reset: Kontrolliert bis kurz vor den Boden absenken und die Gewichte vor dem Aufstehen ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt auf der Bank; Nur für Erwachsene mit sicherer Rudertechnik unter direkter Aufsicht und bei wackelnder Bank abbrechen
Quality criteria: Die Brust bleibt auf der Bank. Nur für Erwachsene mit sicherer Rudertechnik unter direkter Aufsicht und bei wackelnder Bank abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt auf der Bank. Den Zug mit leeren Händen üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherer Rudertechnik unter direkter Aufsicht und bei wackelnder Bank abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherer Rudertechnik unter direkter Aufsicht und bei wackelnder Bank abbrechen.
Fallback: Den Zug mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone two-arm flat bench row
Summary: Strengthen the upper back with chest support
Purpose: Strengthen the upper back with chest support
Setup: Lie face down on a stable flat bench with clearance for both weights. Hold two light dumbbells below the shoulders with palms facing each other.
Starting position: Lie face down on a stable flat bench with clearance for both weights. Hold two light dumbbells below the shoulders with palms facing each other.
Ordered execution: 1. Lie face down on a stable flat bench with clearance for both weights. Hold two light dumbbells below the shoulders with palms facing each other.
2. Bend the elbows and pull both weights up alongside the ribs.
3. Lower under control to just clear of the ground and set the weights down before getting up.
Finish and reset: Lower under control to just clear of the ground and set the weights down before getting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest on the bench; Only for adults with sound rowing technique under direct supervision and stop if the bench shifts
Quality criteria: Keep the chest on the bench. Only for adults with sound rowing technique under direct supervision and stop if the bench shifts.
Common mistakes and corrections: Control is lost. → Keep the chest on the bench. Rehearse with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with sound rowing technique under direct supervision and stop if the bench shifts.
Prerequisites: Understand the stop signal. Only for adults with sound rowing technique under direct supervision and stop if the bench shifts.
Fallback: Rehearse with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Prone flat bench. Two weights hanging down, bent elbows pull to ribs, lower both.'),
  ('named/beech/back-v2.png','83119498bbc6f086580c04ce832bf92bca9ecca0f2b75284eb8e5ae9bc653872',2172,724,'dumbbell lying one arm deltoid rear','0341','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a00d795a-4416-4e1d-8c5f-9bbfb6b3f7fb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Latissimus / Lats, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiges Rückheben in Bauchlage
Summary: Die hintere Schulter beim Führen des Arms zur Hüfte kräftigen
Purpose: Die hintere Schulter beim Führen des Arms zur Hüfte kräftigen
Setup: Bäuchlings auf einer standsicheren Flachbank liegen. Eine Hand greift die Bank, die andere hält eine leichte Kurzhantel unter der Schulter.
Starting position: Bäuchlings auf einer standsicheren Flachbank liegen. Eine Hand greift die Bank, die andere hält eine leichte Kurzhantel unter der Schulter.
Ordered execution: 1. Bäuchlings auf einer standsicheren Flachbank liegen. Eine Hand greift die Bank, die andere hält eine leichte Kurzhantel unter der Schulter.
2. Den fast gestreckten Arm dicht am Körper nach hinten bis neben die Hüfte führen.
3. Die Hantel langsam unter die Schulter senken, ablegen und die Seite wechseln.
Finish and reset: Die Hantel langsam unter die Schulter senken, ablegen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper auf der Bank lassen; Nur für Erwachsene mit sicherer Schulterkontrolle unter direkter Aufsicht und bei Schwung abbrechen
Quality criteria: Den Oberkörper auf der Bank lassen. Nur für Erwachsene mit sicherer Schulterkontrolle unter direkter Aufsicht und bei Schwung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper auf der Bank lassen. Ohne Hantel zur Hüfte greifen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherer Schulterkontrolle unter direkter Aufsicht und bei Schwung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherer Schulterkontrolle unter direkter Aufsicht und bei Schwung abbrechen.
Fallback: Ohne Hantel zur Hüfte greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone single-arm shoulder extension
Summary: Strengthen the rear shoulder as the arm reaches towards the hip
Purpose: Strengthen the rear shoulder as the arm reaches towards the hip
Setup: Lie face down on a stable flat bench. Hold the bench with one hand and a light dumbbell under the shoulder with the other.
Starting position: Lie face down on a stable flat bench. Hold the bench with one hand and a light dumbbell under the shoulder with the other.
Ordered execution: 1. Lie face down on a stable flat bench. Hold the bench with one hand and a light dumbbell under the shoulder with the other.
2. Sweep the nearly straight arm back close to the body until it reaches the hip.
3. Slowly lower the weight below the shoulder, set it down and change sides.
Finish and reset: Slowly lower the weight below the shoulder, set it down and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the torso on the bench; Only for adults with steady shoulder control under direct supervision and stop if the arm swings
Quality criteria: Keep the torso on the bench. Only for adults with steady shoulder control under direct supervision and stop if the arm swings.
Common mistakes and corrections: Control is lost. → Keep the torso on the bench. Reach to the hip without a weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with steady shoulder control under direct supervision and stop if the arm swings.
Prerequisites: Understand the stop signal. Only for adults with steady shoulder control under direct supervision and stop if the arm swings.
Fallback: Reach to the hip without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Face down lying on flat bench throughout. Single weight on viewer side, straight arm down, straight back alongside hip, down. Correction: Only a SINGLE DUMBBELL, always in the arm facing viewer. EMPTY FAR HAND RESTS ON THE BENCH SUPPORTING THE HEAD, never hanging below the bench. In the middle picture the weight clearly visible by the hip. The only items below the bench in frame two are the legs of the bench.'),
  ('named/beech/flyone-v1.png','378f5b8ccc8088e82d01101089d16bbe0699ab292166ae5d95e108bca48e1fbf',2172,724,'dumbbell lying one arm rear lateral raise','0345','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9394ddfa-8845-42b0-8ca7-a69cb5b7c51f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiges T-Heben auf der Flachbank
Summary: Die hintere Schulter einseitig kräftigen und die Brust ruhig halten
Purpose: Die hintere Schulter einseitig kräftigen und die Brust ruhig halten
Setup: In Bauchlage auf einer festen Flachbank eine Hand an der Bank lassen. Die andere hält eine leichte Kurzhantel unter der Schulter.
Starting position: In Bauchlage auf einer festen Flachbank eine Hand an der Bank lassen. Die andere hält eine leichte Kurzhantel unter der Schulter.
Ordered execution: 1. In Bauchlage auf einer festen Flachbank eine Hand an der Bank lassen. Die andere hält eine leichte Kurzhantel unter der Schulter.
2. Den leicht gebeugten Arm seitlich bis höchstens auf Rumpfhöhe heben.
3. Die Hantel wieder unter die Schulter senken, ablegen und die Seite wechseln.
Finish and reset: Die Hantel wieder unter die Schulter senken, ablegen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern zeigen zum Boden; Nur für Erwachsene nach sicherem Heben ohne Gewicht unter direkter Aufsicht und bei Rumpfdrehung stoppen
Quality criteria: Beide Schultern zeigen zum Boden. Nur für Erwachsene nach sicherem Heben ohne Gewicht unter direkter Aufsicht und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern zeigen zum Boden. Mit leerer Hand seitlich öffnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach sicherem Heben ohne Gewicht unter direkter Aufsicht und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach sicherem Heben ohne Gewicht unter direkter Aufsicht und bei Rumpfdrehung stoppen.
Fallback: Mit leerer Hand seitlich öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm prone reverse fly on a flat bench
Summary: Work one rear shoulder while keeping the chest still
Purpose: Work one rear shoulder while keeping the chest still
Setup: Lie face down on a stable flat bench with one hand on the bench. Hold a light dumbbell beneath the other shoulder.
Starting position: Lie face down on a stable flat bench with one hand on the bench. Hold a light dumbbell beneath the other shoulder.
Ordered execution: 1. Lie face down on a stable flat bench with one hand on the bench. Hold a light dumbbell beneath the other shoulder.
2. Raise the slightly bent arm out to the side no higher than the torso.
3. Lower beneath the shoulder, set the weight down and switch sides.
Finish and reset: Lower beneath the shoulder, set the weight down and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face both shoulders towards the ground; Only for adults with a controlled unloaded lift under direct supervision and stop if the torso turns
Quality criteria: Face both shoulders towards the ground. Only for adults with a controlled unloaded lift under direct supervision and stop if the torso turns.
Common mistakes and corrections: Control is lost. → Face both shoulders towards the ground. Open sideways with an empty hand.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a controlled unloaded lift under direct supervision and stop if the torso turns.
Prerequisites: Understand the stop signal. Only for adults with a controlled unloaded lift under direct supervision and stop if the torso turns.
Fallback: Open sideways with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High diagonal view, lying face down on flat bench. Only one weight, right arm hangs down, opens sideways away from bench in half T, returns.'),
  ('named/beech/fly-v1.png','bb5daa764ef386682fd19c4846426b7d38dcae29ea3fb120e8a5102ce82123cf',2172,724,'dumbbell lying rear lateral raise','0348','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 078e279f-254e-4e51-afff-c3af9bb7cac1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiges T-Heben auf der Flachbank
Summary: Beide hinteren Schultern im gestützten T-Heben kräftigen
Purpose: Beide hinteren Schultern im gestützten T-Heben kräftigen
Setup: Bäuchlings auf einer festen Flachbank liegen und zwei leichte Kurzhanteln unter den Schultern frei halten. Die Handflächen zeigen zueinander.
Starting position: Bäuchlings auf einer festen Flachbank liegen und zwei leichte Kurzhanteln unter den Schultern frei halten. Die Handflächen zeigen zueinander.
Ordered execution: 1. Bäuchlings auf einer festen Flachbank liegen und zwei leichte Kurzhanteln unter den Schultern frei halten. Die Handflächen zeigen zueinander.
2. Beide Arme mit weichen Ellenbogen seitlich bis höchstens auf Rumpfhöhe öffnen.
3. Beide Hanteln langsam nach unten führen und vor dem Aufstehen sicher ablegen.
Finish and reset: Beide Hanteln langsam nach unten führen und vor dem Aufstehen sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme bilden oben ein breites T; Nur für Erwachsene mit kontrolliertem Seitheben unter direkter Aufsicht und bei Schulterdruck stoppen
Quality criteria: Die Arme bilden oben ein breites T. Nur für Erwachsene mit kontrolliertem Seitheben unter direkter Aufsicht und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme bilden oben ein breites T. Beide Arme ohne Hanteln öffnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit kontrolliertem Seitheben unter direkter Aufsicht und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit kontrolliertem Seitheben unter direkter Aufsicht und bei Schulterdruck stoppen.
Fallback: Beide Arme ohne Hanteln öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm prone reverse fly on a flat bench
Summary: Strengthen both rear shoulders in a supported T raise
Purpose: Strengthen both rear shoulders in a supported T raise
Setup: Lie face down on a stable flat bench with two light dumbbells hanging clear beneath the shoulders. Face the palms towards each other.
Starting position: Lie face down on a stable flat bench with two light dumbbells hanging clear beneath the shoulders. Face the palms towards each other.
Ordered execution: 1. Lie face down on a stable flat bench with two light dumbbells hanging clear beneath the shoulders. Face the palms towards each other.
2. Open both arms sideways with soft elbows to no higher than the torso.
3. Lower both weights slowly and set them down securely before getting up.
Finish and reset: Lower both weights slowly and set them down securely before getting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Form a wide T with the arms at the top; Only for adults with controlled lateral raises under direct supervision and stop for shoulder pressure
Quality criteria: Form a wide T with the arms at the top. Only for adults with controlled lateral raises under direct supervision and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Form a wide T with the arms at the top. Open both arms without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with controlled lateral raises under direct supervision and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Only for adults with controlled lateral raises under direct supervision and stop for shoulder pressure.
Fallback: Open both arms without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High diagonal view lying face down on flat bench. One weight each hand. Arms hang beneath shoulders, open wide sideways in T, then down.'),
  ('named/beech/seatedfly-v1.png','c415a88ed71b7a11d7cf8341785ba23f09bc0a161c58fd91d8479c8d1eb0d812',2172,724,'dumbbell one arm reverse fly (with support)','0359','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 81e7560e-b9b8-42c7-9451-6f4f0865c89f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rückwärtsfliegen im gestützten Sitz
Summary: Die hintere Schulter im vorgebeugten Sitz kräftigen
Purpose: Die hintere Schulter im vorgebeugten Sitz kräftigen
Setup: Auf einem festen Kasten sitzen, die Füße aufstellen und aus der Hüfte vorbeugen. Eine Hand am Kasten abstützen, die andere hält eine leichte Kurzhantel neben dem Unterschenkel.
Starting position: Auf einem festen Kasten sitzen, die Füße aufstellen und aus der Hüfte vorbeugen. Eine Hand am Kasten abstützen, die andere hält eine leichte Kurzhantel neben dem Unterschenkel.
Ordered execution: 1. Auf einem festen Kasten sitzen, die Füße aufstellen und aus der Hüfte vorbeugen. Eine Hand am Kasten abstützen, die andere hält eine leichte Kurzhantel neben dem Unterschenkel.
2. Den leicht gebeugten Arm seitlich bis höchstens auf Rumpfhöhe öffnen.
3. Die Hantel neben das Bein senken, ablegen und die Stützhand wechseln.
Finish and reset: Die Hantel neben das Bein senken, ablegen und die Stützhand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt zum Boden ausgerichtet; Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rumpfdrehung stoppen
Quality criteria: Die Brust bleibt zum Boden ausgerichtet. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt zum Boden ausgerichtet. Den Arm ohne Gewicht öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Vorneigung üben und bei Rumpfdrehung stoppen.
Fallback: Den Arm ohne Gewicht öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported seated single-arm reverse fly
Summary: Strengthen the rear shoulder in a forward-leaning seat
Purpose: Strengthen the rear shoulder in a forward-leaning seat
Setup: Sit on a solid box with feet planted and hinge forward. Brace one hand on the box and hold a light dumbbell beside the shin in the other.
Starting position: Sit on a solid box with feet planted and hinge forward. Brace one hand on the box and hold a light dumbbell beside the shin in the other.
Ordered execution: 1. Sit on a solid box with feet planted and hinge forward. Brace one hand on the box and hold a light dumbbell beside the shin in the other.
2. Open the slightly bent arm sideways to no higher than the trunk.
3. Lower beside the leg, set down the weight and switch supporting hands.
Finish and reset: Lower beside the leg, set down the weight and switch supporting hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest facing the ground; Require direct supervision and a stable hinge first and stop if the trunk turns
Quality criteria: Keep the chest facing the ground. Require direct supervision and a stable hinge first and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the chest facing the ground. Open the arm without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if the trunk turns.
Fallback: Open the arm without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box leaning trunk forward throughout. Left hand braces on box. One weight in right hand by shin, arm opens sideways to horizontal, lowers.'),
  ('named/beech/uprightone-v1.png','ab3d6d51a3abb9dd9a382d13a2d971e593c2f9ad7302d5ec86d9d3411e0c35fe',2172,724,'dumbbell one arm upright row','0363','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0467f111-e83f-45dc-850b-988b770613ee

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzes aufrechtes Rudern mit einer Kurzhantel
Summary: Eine Schulter im kurzen Zug bei ruhigem Rumpf kräftigen
Purpose: Eine Schulter im kurzen Zug bei ruhigem Rumpf kräftigen
Setup: Aufrecht stehen und eine leichte Kurzhantel vor einem Oberschenkel halten. Die Handfläche zeigt zum Bein.
Starting position: Aufrecht stehen und eine leichte Kurzhantel vor einem Oberschenkel halten. Die Handfläche zeigt zum Bein.
Ordered execution: 1. Aufrecht stehen und eine leichte Kurzhantel vor einem Oberschenkel halten. Die Handfläche zeigt zum Bein.
2. Den Ellenbogen nach außen führen und die Hantel körpernah höchstens zu den unteren Rippen ziehen.
3. Die Hantel langsam zum Bein senken und nach dem Satz die Seite wechseln.
Finish and reset: Die Hantel langsam zum Bein senken und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogen bleibt deutlich unter der Schulter; Erst nach beschwerdefreiem Zug ohne Last unter direkter Aufsicht üben und bei Enge sofort stoppen
Quality criteria: Der Ellenbogen bleibt deutlich unter der Schulter. Erst nach beschwerdefreiem Zug ohne Last unter direkter Aufsicht üben und bei Enge sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogen bleibt deutlich unter der Schulter. Den Weg ohne Gewicht üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach beschwerdefreiem Zug ohne Last unter direkter Aufsicht üben und bei Enge sofort stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach beschwerdefreiem Zug ohne Last unter direkter Aufsicht üben und bei Enge sofort stoppen.
Fallback: Den Weg ohne Gewicht üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range one-arm upright row
Summary: Strengthen one shoulder with a short pull and steady trunk
Purpose: Strengthen one shoulder with a short pull and steady trunk
Setup: Stand tall with a light dumbbell in front of one thigh, palm facing the leg.
Starting position: Stand tall with a light dumbbell in front of one thigh, palm facing the leg.
Ordered execution: 1. Stand tall with a light dumbbell in front of one thigh, palm facing the leg.
2. Lead the elbow outwards and pull the weight close to the body only as far as the lower ribs.
3. Lower slowly to the thigh and change sides after the set.
Finish and reset: Lower slowly to the thigh and change sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow well below the shoulder; Require direct supervision and a comfortable unloaded pull first and stop immediately for pinching
Quality criteria: Keep the elbow well below the shoulder. Require direct supervision and a comfortable unloaded pull first and stop immediately for pinching.
Common mistakes and corrections: Control is lost. → Keep the elbow well below the shoulder. Rehearse without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a comfortable unloaded pull first and stop immediately for pinching.
Prerequisites: Understand the stop signal. Require direct supervision and a comfortable unloaded pull first and stop immediately for pinching.
Fallback: Rehearse without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single weight in front of right thigh, short pull to navel level with elbow out below chest, return. Left hand empty.'),
  ('named/beech/upright-v1.png','0ea6f342d73a0bca4b166338f990e1a3d61dcbd83c68abf419ac60d39d27d872',2172,724,'dumbbell upright row','0437','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c89e4aff-394d-4cdf-b7b7-b8f84abf3ca5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzes aufrechtes Rudern mit zwei Kurzhanteln
Summary: Beide Schultern mit einem kurzen gleichmäßigen Zug kräftigen
Purpose: Beide Schultern mit einem kurzen gleichmäßigen Zug kräftigen
Setup: Aufrecht stehen und zwei leichte Kurzhanteln hüftbreit vor den Oberschenkeln halten, Handflächen zu den Beinen.
Starting position: Aufrecht stehen und zwei leichte Kurzhanteln hüftbreit vor den Oberschenkeln halten, Handflächen zu den Beinen.
Ordered execution: 1. Aufrecht stehen und zwei leichte Kurzhanteln hüftbreit vor den Oberschenkeln halten, Handflächen zu den Beinen.
2. Beide Ellenbogen nach außen führen und die Hanteln nah am Körper nur bis zu den unteren Rippen ziehen.
3. Die Hanteln gleichmäßig wieder vor die Oberschenkel senken.
Finish and reset: Die Hanteln gleichmäßig wieder vor die Oberschenkel senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben deutlich unter Schulterhöhe; Erst nach schmerzfreiem Zug ohne Last unter direkter Aufsicht üben und bei Schulterdruck sofort stoppen
Quality criteria: Die Ellenbogen bleiben deutlich unter Schulterhöhe. Erst nach schmerzfreiem Zug ohne Last unter direkter Aufsicht üben und bei Schulterdruck sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben deutlich unter Schulterhöhe. Die Hände nur zum Bauchnabel ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach schmerzfreiem Zug ohne Last unter direkter Aufsicht üben und bei Schulterdruck sofort stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach schmerzfreiem Zug ohne Last unter direkter Aufsicht üben und bei Schulterdruck sofort stoppen.
Fallback: Die Hände nur zum Bauchnabel ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range two-dumbbell upright row
Summary: Train both shoulders with an even short pull
Purpose: Train both shoulders with an even short pull
Setup: Stand tall holding two light dumbbells hip-width apart in front of the thighs, palms facing the legs.
Starting position: Stand tall holding two light dumbbells hip-width apart in front of the thighs, palms facing the legs.
Ordered execution: 1. Stand tall holding two light dumbbells hip-width apart in front of the thighs, palms facing the legs.
2. Lead both elbows outwards and pull the weights close to the body only as far as the lower ribs.
3. Lower the weights evenly to the front of the thighs.
Finish and reset: Lower the weights evenly to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows well below shoulder height; Require direct supervision and a pain-free unloaded pull first and stop immediately for shoulder pressure
Quality criteria: Keep the elbows well below shoulder height. Require direct supervision and a pain-free unloaded pull first and stop immediately for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the elbows well below shoulder height. Pull only to the navel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a pain-free unloaded pull first and stop immediately for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a pain-free unloaded pull first and stop immediately for shoulder pressure.
Fallback: Pull only to the navel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two weights in front of thighs, short pull to navel with elbows out BELOW chest, return. Never near chin.'),
  ('named/beech/onepress-v1.png','193dc5917fe3a195317c7a4d75f7f911edc694751993233c786efe94dd309bf5',2148,732,'dumbbell one arm shoulder press v. 2','0360','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 079c9d5f-2bc4-4bed-ba91-8268cafd390b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schulterdrücken im Stand im Obergriff
Summary: Eine Hantel bei aufrechtem Rumpf über Kopf drücken
Purpose: Eine Hantel bei aufrechtem Rumpf über Kopf drücken
Setup: Fest stehen und eine leichte Kurzhantel auf Schulterhöhe halten, Handfläche nach vorn und Ellenbogen unter der Hand.
Starting position: Fest stehen und eine leichte Kurzhantel auf Schulterhöhe halten, Handfläche nach vorn und Ellenbogen unter der Hand.
Ordered execution: 1. Fest stehen und eine leichte Kurzhantel auf Schulterhöhe halten, Handfläche nach vorn und Ellenbogen unter der Hand.
2. Die Hantel ohne Beinschwung nach oben drücken und über der Schulter stabilisieren.
3. Zur Schulter senken und nach dem Satz die Seite wechseln.
Finish and reset: Zur Schulter senken und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Unter direkter Aufsicht erst nach stabiler Überkopfposition ohne Last üben und bei Seitneigung stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Unter direkter Aufsicht erst nach stabiler Überkopfposition ohne Last üben und bei Seitneigung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Mit leerer Hand nach oben reichen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Überkopfposition ohne Last üben und bei Seitneigung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Überkopfposition ohne Last üben und bei Seitneigung stoppen.
Fallback: Mit leerer Hand nach oben reichen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing one-arm palm-forward shoulder press
Summary: Press one weight overhead with an upright trunk
Purpose: Press one weight overhead with an upright trunk
Setup: Stand firmly holding a light dumbbell at shoulder height with palm forward and elbow under the hand.
Starting position: Stand firmly holding a light dumbbell at shoulder height with palm forward and elbow under the hand.
Ordered execution: 1. Stand firmly holding a light dumbbell at shoulder height with palm forward and elbow under the hand.
2. Press up without leg drive and steady the weight over the shoulder.
3. Lower to the shoulder and switch sides after the set.
Finish and reset: Lower to the shoulder and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Require direct supervision and a steady unloaded overhead reach first and stop if leaning sideways
Quality criteria: Keep the ribs over the pelvis. Require direct supervision and a steady unloaded overhead reach first and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Reach up with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded overhead reach first and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded overhead reach first and stop if leaning sideways.
Fallback: Reach up with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Single dumbbell with palm facing forward. Right shoulder, straight overhead, right shoulder. Left hand empty.'),
  ('named/beech/oneneutral-v1.png','feb3becdd07a2587c2b09748f039cb8ec887cc32216ec8d79ed2ca1ba15944d8',2172,724,'dumbbell standing one arm palm in press','0424','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c3d15938-1454-4ad2-8ed0-19b7c43311a8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Schulterdrücken im Stand im Neutralgriff
Summary: Die Hantel mit nach innen gerichteter Handfläche führen
Purpose: Die Hantel mit nach innen gerichteter Handfläche führen
Setup: Stabil stehen und eine leichte Kurzhantel neben der Schulter halten. Die Handfläche zeigt zum Kopf und der Ellenbogen leicht nach vorn.
Starting position: Stabil stehen und eine leichte Kurzhantel neben der Schulter halten. Die Handfläche zeigt zum Kopf und der Ellenbogen leicht nach vorn.
Ordered execution: 1. Stabil stehen und eine leichte Kurzhantel neben der Schulter halten. Die Handfläche zeigt zum Kopf und der Ellenbogen leicht nach vorn.
2. Die Hantel gerade hochdrücken und den Neutralgriff über der Schulter beibehalten.
3. Die Hantel zur Schulter zurückführen und nach dem Satz die Seite wechseln.
Finish and reset: Die Hantel zur Schulter zurückführen und nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt über dem Ellenbogen; Erst nach sicherem Überkopfgriff unter direkter Aufsicht üben und bei Hohlkreuz stoppen
Quality criteria: Das Handgelenk bleibt über dem Ellenbogen. Erst nach sicherem Überkopfgriff unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt über dem Ellenbogen. Ohne Hantel nach oben greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Überkopfgriff unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Überkopfgriff unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Fallback: Ohne Hantel nach oben greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm neutral-grip press
Summary: Guide one weight with the palm facing in
Purpose: Guide one weight with the palm facing in
Setup: Stand firmly with one light dumbbell beside the shoulder. Face the palm towards the head and the elbow slightly forward.
Starting position: Stand firmly with one light dumbbell beside the shoulder. Face the palm towards the head and the elbow slightly forward.
Ordered execution: 1. Stand firmly with one light dumbbell beside the shoulder. Face the palm towards the head and the elbow slightly forward.
2. Press straight up and maintain the neutral grip above the shoulder.
3. Return the weight to the shoulder and change sides after the set.
Finish and reset: Return the weight to the shoulder and change sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack the wrist over the elbow; Require direct supervision and a steady overhead reach first and stop if the back arches
Quality criteria: Stack the wrist over the elbow. Require direct supervision and a steady overhead reach first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Stack the wrist over the elbow. Reach up without a weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady overhead reach first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a steady overhead reach first and stop if the back arches.
Fallback: Reach up without a weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter view. Single dumbbell with end facing camera, palm toward head. Shoulder to overhead and back, left hand empty.'),
  ('named/beech/press-v1.png','35c80ef1294db44a61c8bb3513c6b026c102badb2c7628a7dbe781b9f377f83e',2172,724,'dumbbell standing overhead press','0414','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 29ff5b89-ee9e-4eb5-8dc8-d6fcb399811e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Beidarmiges Schulterdrücken im Stand im Obergriff
Summary: Beide Hanteln gleichzeitig nach oben drücken
Purpose: Beide Hanteln gleichzeitig nach oben drücken
Setup: Aufrecht stehen und zwei leichte Kurzhanteln neben den Schultern halten. Die Handflächen zeigen nach vorn und die Unterarme stehen senkrecht.
Starting position: Aufrecht stehen und zwei leichte Kurzhanteln neben den Schultern halten. Die Handflächen zeigen nach vorn und die Unterarme stehen senkrecht.
Ordered execution: 1. Aufrecht stehen und zwei leichte Kurzhanteln neben den Schultern halten. Die Handflächen zeigen nach vorn und die Unterarme stehen senkrecht.
2. Beide Hanteln ohne Beinschwung nach oben drücken und über den Schultern halten.
3. Die Hanteln gleichmäßig bis zu den Schultern senken.
Finish and reset: Die Hanteln gleichmäßig bis zu den Schultern senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hanteln bleiben oben getrennt; Unter direkter Aufsicht erst nach stabiler Überkopfposition üben und bei Hohlkreuz stoppen
Quality criteria: Die Hanteln bleiben oben getrennt. Unter direkter Aufsicht erst nach stabiler Überkopfposition üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hanteln bleiben oben getrennt. Ohne Gewichte drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Überkopfposition üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Überkopfposition üben und bei Hohlkreuz stoppen.
Fallback: Ohne Gewichte drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-arm palm-forward shoulder press
Summary: Press both weights upwards together
Purpose: Press both weights upwards together
Setup: Stand tall with two light dumbbells beside the shoulders. Face the palms forward and keep the forearms upright.
Starting position: Stand tall with two light dumbbells beside the shoulders. Face the palms forward and keep the forearms upright.
Ordered execution: 1. Stand tall with two light dumbbells beside the shoulders. Face the palms forward and keep the forearms upright.
2. Press both weights up without leg drive and steady them above the shoulders.
3. Lower the weights evenly to the shoulders.
Finish and reset: Lower the weights evenly to the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weights apart overhead; Require direct supervision and a stable overhead position first and stop if the back arches
Quality criteria: Keep the weights apart overhead. Require direct supervision and a stable overhead position first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the weights apart overhead. Press without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable overhead position first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable overhead position first and stop if the back arches.
Fallback: Press without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Both dumbbells horizontal, wide palms forward. Both at shoulders, both overhead, back at shoulders.'),
  ('named/beech/neutral-v1.png','5142aee3b9db596a812d0d144919478abec421425b83f803ef778ac2fba5d774',2172,724,'dumbbell standing palms in press','0427','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 795a312c-e913-4cac-a5ca-796103c58b67

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Beidarmiges Schulterdrücken im Stand im Neutralgriff
Summary: Beide Arme mit parallelen Griffen über Kopf strecken
Purpose: Beide Arme mit parallelen Griffen über Kopf strecken
Setup: Aufrecht stehen und je eine leichte Kurzhantel an den Schultern halten, Handflächen zueinander und Ellenbogen etwas vor dem Rumpf.
Starting position: Aufrecht stehen und je eine leichte Kurzhantel an den Schultern halten, Handflächen zueinander und Ellenbogen etwas vor dem Rumpf.
Ordered execution: 1. Aufrecht stehen und je eine leichte Kurzhantel an den Schultern halten, Handflächen zueinander und Ellenbogen etwas vor dem Rumpf.
2. Beide Hanteln gleichzeitig über die Schultern drücken, ohne die Handflächen zu drehen.
3. Die Hanteln parallel zu den Schultern zurückführen.
Finish and reset: Die Hanteln parallel zu den Schultern zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unter den Gewichten; Erst nach stabilem Strecken ohne Gewicht unter direkter Aufsicht üben und bei Rücklage stoppen
Quality criteria: Die Unterarme bleiben unter den Gewichten. Erst nach stabilem Strecken ohne Gewicht unter direkter Aufsicht üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unter den Gewichten. Mit leeren Händen strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Strecken ohne Gewicht unter direkter Aufsicht üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Strecken ohne Gewicht unter direkter Aufsicht üben und bei Rücklage stoppen.
Fallback: Mit leeren Händen strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-arm neutral-grip press
Summary: Extend both arms overhead with parallel grips
Purpose: Extend both arms overhead with parallel grips
Setup: Stand tall with a light dumbbell at each shoulder, palms facing each other and elbows slightly forward.
Starting position: Stand tall with a light dumbbell at each shoulder, palms facing each other and elbows slightly forward.
Ordered execution: 1. Stand tall with a light dumbbell at each shoulder, palms facing each other and elbows slightly forward.
2. Press both weights above the shoulders together without turning the palms.
3. Bring the weights back to the shoulders in parallel.
Finish and reset: Bring the weights back to the shoulders in parallel.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms beneath the weights; Require direct supervision and a steady unloaded reach first and stop if leaning back
Quality criteria: Keep the forearms beneath the weights. Require direct supervision and a steady unloaded reach first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the forearms beneath the weights. Extend empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady unloaded reach first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a steady unloaded reach first and stop if leaning back.
Fallback: Extend empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front oblique, both dumbbells end-on, palms inward facing each other, from shoulders up overhead then back to shoulders.'),
  ('named/beech/alternate-v1.png','64c08ae4ccee88a5ed1643f002ffcb78d4521e3504604770fd31a191ade436bf',2172,724,'dumbbell alternate side press','0286','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f50edabb-c1a5-428c-ad32-c13a34182aa9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Stand im fließenden Wechsel
Summary: Zwei gegenläufige Druckbewegungen im Stand koordinieren
Purpose: Zwei gegenläufige Druckbewegungen im Stand koordinieren
Setup: Im stabilen Stand zwei leichte Kurzhanteln an den Schultern halten und den Rumpf anspannen.
Starting position: Im stabilen Stand zwei leichte Kurzhanteln an den Schultern halten und den Rumpf anspannen.
Ordered execution: 1. Im stabilen Stand zwei leichte Kurzhanteln an den Schultern halten und den Rumpf anspannen.
2. Eine Hantel gerade über die Schulter drücken und die andere an der Schulter lassen.
3. Beim Senken der oberen Hantel die andere gleichzeitig hochdrücken. Zum Abschluss beide an den Schultern sammeln.
Finish and reset: Beim Senken der oberen Hantel die andere gleichzeitig hochdrücken. Zum Abschluss beide an den Schultern sammeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rippen und Becken bleiben übereinander; Nur für Erwachsene mit sicherem einarmigem Drücken unter direkter Aufsicht und bei Pendeln stoppen
Quality criteria: Rippen und Becken bleiben übereinander. Nur für Erwachsene mit sicherem einarmigem Drücken unter direkter Aufsicht und bei Pendeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Rippen und Becken bleiben übereinander. Jeden Wechsel an den Schultern unterbrechen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem einarmigem Drücken unter direkter Aufsicht und bei Pendeln stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem einarmigem Drücken unter direkter Aufsicht und bei Pendeln stoppen.
Fallback: Jeden Wechsel an den Schultern unterbrechen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing alternating seesaw shoulder press
Summary: Coordinate opposing presses while standing
Purpose: Coordinate opposing presses while standing
Setup: Stand firmly with two light dumbbells at the shoulders and brace the trunk.
Starting position: Stand firmly with two light dumbbells at the shoulders and brace the trunk.
Ordered execution: 1. Stand firmly with two light dumbbells at the shoulders and brace the trunk.
2. Press one weight straight overhead while keeping the other at the shoulder.
3. As the upper weight descends press the other up simultaneously. Finish with both at shoulder height.
Finish and reset: As the upper weight descends press the other up simultaneously. Finish with both at shoulder height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs stacked over the pelvis; Only for adults with a stable single-arm press under direct supervision and stop if swaying
Quality criteria: Keep the ribs stacked over the pelvis. Only for adults with a stable single-arm press under direct supervision and stop if swaying.
Common mistakes and corrections: Control is lost. → Keep the ribs stacked over the pelvis. Pause at the shoulders between presses.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a stable single-arm press under direct supervision and stop if swaying.
Prerequisites: Understand the stop signal. Only for adults with a stable single-arm press under direct supervision and stop if swaying.
Fallback: Pause at the shoulders between presses
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with two weights. Both at shoulders, right overhead with left at shoulder, left overhead with right at shoulder.'),
  ('named/beech/seatedalt-v1.png','b941fbb0c346a65456da881b9614404e2cc16f98b142777695f20fa79e88e809',2149,732,'dumbbell seated alternate press','0388','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: df923c09-e07d-4621-992b-d058cf7aa171

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Sitz im Wechsel mit Pause
Summary: Jeweils einen Arm drücken und die Schultern vor dem Wechsel stabilisieren
Purpose: Jeweils einen Arm drücken und die Schultern vor dem Wechsel stabilisieren
Setup: Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit Handflächen nach vorn an den Schultern halten.
Starting position: Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit Handflächen nach vorn an den Schultern halten.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, Füße aufstellen und zwei leichte Kurzhanteln mit Handflächen nach vorn an den Schultern halten.
2. Eine Hantel nach oben drücken und wieder bis zur Schulter absenken. Beide Hände kurz ruhig halten.
3. Jetzt die andere Hantel hochdrücken und kontrolliert zurückführen.
Finish and reset: Jetzt die andere Hantel hochdrücken und kontrolliert zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben fest am Boden; Unter direkter Aufsicht erst nach sicherem einarmigem Drücken üben und bei Seitneigung stoppen
Quality criteria: Die Füße bleiben fest am Boden. Unter direkter Aufsicht erst nach sicherem einarmigem Drücken üben und bei Seitneigung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben fest am Boden. Die Folge mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem einarmigem Drücken üben und bei Seitneigung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem einarmigem Drücken üben und bei Seitneigung stoppen.
Fallback: Die Folge mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated alternating shoulder press with a pause
Summary: Press one arm at a time and stabilise before switching
Purpose: Press one arm at a time and stabilise before switching
Setup: Sit tall on a solid box with feet planted and two light dumbbells at the shoulders, palms forward.
Starting position: Sit tall on a solid box with feet planted and two light dumbbells at the shoulders, palms forward.
Ordered execution: 1. Sit tall on a solid box with feet planted and two light dumbbells at the shoulders, palms forward.
2. Press one weight up and lower it back to the shoulder. Pause with both hands still.
3. Press the other weight up and return under control.
Finish and reset: Press the other weight up and return under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet firmly planted; Require direct supervision and a steady one-arm press first and stop if leaning sideways
Quality criteria: Keep the feet firmly planted. Require direct supervision and a steady one-arm press first and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep the feet firmly planted. Rehearse with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady one-arm press first and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a steady one-arm press first and stop if leaning sideways.
Fallback: Rehearse with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, two weights palms forward. Both at shoulders, right overhead and left at shoulder, then opposite side.'),
  ('named/beech/seatneutral-v2.png','2578b0482a00d706ffa452ba86ab8e1b7164340588dae83405446582af733c14',2172,724,'dumbbell seated alternate shoulder','3546','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f49f8127-7eed-462b-978b-977a9b1c62c8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Sitz im fließenden Neutralgriffwechsel
Summary: Das gleichzeitige Heben und Senken im Neutralgriff abstimmen
Purpose: Das gleichzeitige Heben und Senken im Neutralgriff abstimmen
Setup: Auf einem stabilen Kasten aufrecht sitzen und die Füße aufstellen. Zwei leichte Kurzhanteln an den Schultern halten, Handflächen zueinander.
Starting position: Auf einem stabilen Kasten aufrecht sitzen und die Füße aufstellen. Zwei leichte Kurzhanteln an den Schultern halten, Handflächen zueinander.
Ordered execution: 1. Auf einem stabilen Kasten aufrecht sitzen und die Füße aufstellen. Zwei leichte Kurzhanteln an den Schultern halten, Handflächen zueinander.
2. Eine Hantel nach oben drücken, während die andere an der Schulter bleibt.
3. Die obere Hantel senken und gleichzeitig die andere heben. Am Ende beide zur Schulterhöhe bringen.
Finish and reset: Die obere Hantel senken und gleichzeitig die andere heben. Am Ende beide zur Schulterhöhe bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handflächen bleiben einander zugewandt; Unter direkter Aufsicht erst nach sicherem Wechsel mit Pause üben und bei Rumpfbewegung stoppen
Quality criteria: Die Handflächen bleiben einander zugewandt. Unter direkter Aufsicht erst nach sicherem Wechsel mit Pause üben und bei Rumpfbewegung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handflächen bleiben einander zugewandt. Zwischen den Seiten anhalten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Wechsel mit Pause üben und bei Rumpfbewegung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Wechsel mit Pause üben und bei Rumpfbewegung stoppen.
Fallback: Zwischen den Seiten anhalten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated neutral-grip seesaw press
Summary: Coordinate simultaneous lifting and lowering with a neutral grip
Purpose: Coordinate simultaneous lifting and lowering with a neutral grip
Setup: Sit tall on a stable box and plant the feet. Hold two light dumbbells at the shoulders with palms facing each other.
Starting position: Sit tall on a stable box and plant the feet. Hold two light dumbbells at the shoulders with palms facing each other.
Ordered execution: 1. Sit tall on a stable box and plant the feet. Hold two light dumbbells at the shoulders with palms facing each other.
2. Press one weight up while the other stays at the shoulder.
3. Lower the upper weight while pressing the other up. Finish with both at shoulder level.
Finish and reset: Lower the upper weight while pressing the other up. Finish with both at shoulder level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the palms facing each other; Require direct supervision and a steady paused exchange first and stop if the trunk moves
Quality criteria: Keep the palms facing each other. Require direct supervision and a steady paused exchange first and stop if the trunk moves.
Common mistakes and corrections: Control is lost. → Keep the palms facing each other. Pause between sides.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady paused exchange first and stop if the trunk moves.
Prerequisites: Understand the stop signal. Require direct supervision and a steady paused exchange first and stop if the trunk moves.
Fallback: Pause between sides
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, two weights end-on, palms inward. Both at shoulders, one overhead other at shoulder, switch. Important grip detail: strictly frontal view, circular hexagonal dumbbell end facing viewer like a single disk at each fist, in all three panels. Elbows pointing straight to viewer, never out. Both dumbbells must be end-on at all times.'),
  ('named/beech/seatturn-v1.png','5d0527084dcf09cb2035719189dae6f67d8df3716c75d4573fafd9f0ff5b881a',2172,724,'dumbbell arnold press','2137','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5a9cdb20-aa9b-4092-a73f-81897d7ed4a0

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Arnold-Drücken im Sitz mit Rückenstütze
Summary: Das Drücken mit kontrollierter Schulterdrehung verbinden
Purpose: Das Drücken mit kontrollierter Schulterdrehung verbinden
Setup: Auf einem festen Kasten mit dem Rücken an einer Wand sitzen. Zwei leichte Kurzhanteln vor den Schultern halten, Handflächen zum Gesicht.
Starting position: Auf einem festen Kasten mit dem Rücken an einer Wand sitzen. Zwei leichte Kurzhanteln vor den Schultern halten, Handflächen zum Gesicht.
Ordered execution: 1. Auf einem festen Kasten mit dem Rücken an einer Wand sitzen. Zwei leichte Kurzhanteln vor den Schultern halten, Handflächen zum Gesicht.
2. Die Ellenbogen öffnen und die Hanteln nach oben drücken. Die Arme dabei sanft drehen, bis die Handflächen nach vorn zeigen.
3. Auf demselben Weg zu den Schultern zurückkehren und die Handflächen wieder zum Gesicht drehen.
Finish and reset: Auf demselben Weg zu den Schultern zurückkehren und die Handflächen wieder zum Gesicht drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur für Erwachsene mit sicherem Schulterdrücken unter direkter Aufsicht und bei erzwungener Drehung stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur für Erwachsene mit sicherem Schulterdrücken unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Mit neutralem Griff ohne Drehung drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem Schulterdrücken unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem Schulterdrücken unter direkter Aufsicht und bei erzwungener Drehung stoppen.
Fallback: Mit neutralem Griff ohne Drehung drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Back-supported seated Arnold press
Summary: Combine pressing with controlled shoulder rotation
Purpose: Combine pressing with controlled shoulder rotation
Setup: Sit on a solid box with the back against a wall. Hold two light dumbbells in front of the shoulders with palms facing the face.
Starting position: Sit on a solid box with the back against a wall. Hold two light dumbbells in front of the shoulders with palms facing the face.
Ordered execution: 1. Sit on a solid box with the back against a wall. Hold two light dumbbells in front of the shoulders with palms facing the face.
2. Open the elbows and press upwards, gently rotating the arms until the palms face forward.
3. Retrace the path to the shoulders and turn the palms back towards the face.
Finish and reset: Retrace the path to the shoulders and turn the palms back towards the face.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Only for adults with a steady shoulder press under direct supervision and stop if rotation feels forced
Quality criteria: Keep the wrists straight. Only for adults with a steady shoulder press under direct supervision and stop if rotation feels forced.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Press with a fixed neutral grip.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a steady shoulder press under direct supervision and stop if rotation feels forced.
Prerequisites: Understand the stop signal. Only for adults with a steady shoulder press under direct supervision and stop if rotation feels forced.
Fallback: Press with a fixed neutral grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on box with back against wall throughout. Two weights close together palms toward face, arms extend overhead palms forward, return in front.'),
  ('named/beech/standturn-v1.png','6e5ec1b96731551059421784462b09b7d87e8eee9f703995c3ecc02d97e48757',2149,732,'dumbbell cuban press','0299','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 831fa605-d3ed-4b2e-86d0-c9510839d37e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Schulterdrücken im Stand mit Griffdrehung
Summary: Die Drehung beim Drücken im freien Stand kontrollieren
Purpose: Die Drehung beim Drücken im freien Stand kontrollieren
Setup: Aufrecht stehen und zwei leichte Kurzhanteln im Neutralgriff an den Schultern halten. Die Ellenbogen zeigen leicht nach vorn.
Starting position: Aufrecht stehen und zwei leichte Kurzhanteln im Neutralgriff an den Schultern halten. Die Ellenbogen zeigen leicht nach vorn.
Ordered execution: 1. Aufrecht stehen und zwei leichte Kurzhanteln im Neutralgriff an den Schultern halten. Die Ellenbogen zeigen leicht nach vorn.
2. Beide Hanteln hochdrücken und die Arme gleichzeitig so drehen, dass die Handflächen am Ende nach vorn zeigen.
3. Beim Senken die Handflächen wieder zueinander drehen und an den Schultern anhalten.
Finish and reset: Beim Senken die Handflächen wieder zueinander drehen und an den Schultern anhalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Drehung erfolgt aus den Armen bei geraden Handgelenken; Nur für Erwachsene mit sicherem Drücken im Stand unter direkter Aufsicht und bei Hohlkreuz stoppen
Quality criteria: Die Drehung erfolgt aus den Armen bei geraden Handgelenken. Nur für Erwachsene mit sicherem Drücken im Stand unter direkter Aufsicht und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Drehung erfolgt aus den Armen bei geraden Handgelenken. Ohne Drehung im Neutralgriff drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem Drücken im Stand unter direkter Aufsicht und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem Drücken im Stand unter direkter Aufsicht und bei Hohlkreuz stoppen.
Fallback: Ohne Drehung im Neutralgriff drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing rotating dumbbell shoulder press
Summary: Control grip rotation while pressing in a free stance
Purpose: Control grip rotation while pressing in a free stance
Setup: Stand tall with two light dumbbells at the shoulders in a neutral grip. Point the elbows slightly forward.
Starting position: Stand tall with two light dumbbells at the shoulders in a neutral grip. Point the elbows slightly forward.
Ordered execution: 1. Stand tall with two light dumbbells at the shoulders in a neutral grip. Point the elbows slightly forward.
2. Press both weights up while turning the arms so the palms finish facing forward.
3. Turn the palms back towards each other while lowering and stop at the shoulders.
Finish and reset: Turn the palms back towards each other while lowering and stop at the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rotate the arms with the wrists straight; Only for adults with a steady standing press under direct supervision and stop if the back arches
Quality criteria: Rotate the arms with the wrists straight. Only for adults with a steady standing press under direct supervision and stop if the back arches.
Common mistakes and corrections: Control is lost. → Rotate the arms with the wrists straight. Keep a fixed neutral grip.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a steady standing press under direct supervision and stop if the back arches.
Prerequisites: Understand the stop signal. Only for adults with a steady standing press under direct supervision and stop if the back arches.
Fallback: Keep a fixed neutral grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, two weights with palms inward at shoulder height, press both overhead with palms facing forward, return with palms inward.'),
  ('named/beech/snatch-v1.png','2fca10ee20503f62f982af7f26dc56143bc5874ee88e9310fabf4c545e7cb753',2172,724,'dumbbell one arm snatch','3888','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 59a9330f-be94-4319-be0c-bc557902d4ab

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Fangen / Catch, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Kurzhantelreißen aus dem Hang
Summary: Hüftstreckung und einarmiges Abfangen über Kopf verbinden
Purpose: Hüftstreckung und einarmiges Abfangen über Kopf verbinden
Setup: Auf freier ebener Fläche mit einer leichten Kurzhantel zwischen den Knien aus der Hüfte vorbeugen. Die Knie sind gebeugt und der Rücken bleibt lang.
Starting position: Auf freier ebener Fläche mit einer leichten Kurzhantel zwischen den Knien aus der Hüfte vorbeugen. Die Knie sind gebeugt und der Rücken bleibt lang.
Ordered execution: 1. Auf freier ebener Fläche mit einer leichten Kurzhantel zwischen den Knien aus der Hüfte vorbeugen. Die Knie sind gebeugt und der Rücken bleibt lang.
2. Hüfte und Knie zügig strecken und die Hantel körpernah nach oben führen. Den Arm unter die Hantel bringen und sie mit weichen Knien über der Schulter abfangen.
3. Stabil aufrichten, die Hantel über die Schulter zum Hang senken und vor dem Handwechsel sicher ablegen.
Finish and reset: Stabil aufrichten, die Hantel über die Schulter zum Hang senken und vor dem Handwechsel sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hantel bleibt dicht am Körper; Nur für erfahrene Erwachsene nach sicherem Hüftzug und Überkopfhalt unter direkter Einzelaufsicht und bei unsicherem Abfangen sofort stoppen
Quality criteria: Die Hantel bleibt dicht am Körper. Nur für erfahrene Erwachsene nach sicherem Hüftzug und Überkopfhalt unter direkter Einzelaufsicht und bei unsicherem Abfangen sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hantel bleibt dicht am Körper. Hüftstreckung und Überkopfhalt getrennt ohne Last üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für erfahrene Erwachsene nach sicherem Hüftzug und Überkopfhalt unter direkter Einzelaufsicht und bei unsicherem Abfangen sofort stoppen.
Prerequisites: Stoppsignal verstehen. Nur für erfahrene Erwachsene nach sicherem Hüftzug und Überkopfhalt unter direkter Einzelaufsicht und bei unsicherem Abfangen sofort stoppen.
Fallback: Hüftstreckung und Überkopfhalt getrennt ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm dumbbell hang snatch
Summary: Connect hip extension with a single-arm overhead catch
Purpose: Connect hip extension with a single-arm overhead catch
Setup: On clear level ground hinge with one light dumbbell between the knees. Bend the knees and keep a long back.
Starting position: On clear level ground hinge with one light dumbbell between the knees. Bend the knees and keep a long back.
Ordered execution: 1. On clear level ground hinge with one light dumbbell between the knees. Bend the knees and keep a long back.
2. Extend hips and knees briskly and guide the weight close to the body. Move the arm under the weight and receive it above the shoulder with soft knees.
3. Stand tall and steady, lower via the shoulder to the hang and set down securely before switching hands.
Finish and reset: Stand tall and steady, lower via the shoulder to the hang and set down securely before switching hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weight close to the body; Only for experienced adults with a sound hip pull and overhead hold under direct one-to-one supervision and stop immediately for an unstable catch
Quality criteria: Keep the weight close to the body. Only for experienced adults with a sound hip pull and overhead hold under direct one-to-one supervision and stop immediately for an unstable catch.
Common mistakes and corrections: Control is lost. → Keep the weight close to the body. Separate the hip extension and overhead hold without load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for experienced adults with a sound hip pull and overhead hold under direct one-to-one supervision and stop immediately for an unstable catch.
Prerequisites: Understand the stop signal. Only for experienced adults with a sound hip pull and overhead hold under direct one-to-one supervision and stop immediately for an unstable catch.
Fallback: Separate the hip extension and overhead hold without load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single weight always in right hand. Hinge with weight between knees, tall fast hip extension with weight close to chest, stand tall with right arm straight overhead. Left hand empty throughout.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (126,'shoulders_and_rows');

COMMIT;
