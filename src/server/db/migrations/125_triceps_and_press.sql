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
  ('dumbbell kickback','d1403f3ce58e5ff85a7b552a2c15c7a7977fd2397a8912b5faafc11387ed8e61','0333','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell kickbacks on exercise ball','8a933d1ee92ac3f2a6580c7cdc4c6813e1318f0127d2e4f51129435639fc4606','1734','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying alternate extension','9d88b01f642d8a36774386b46c4907f24f29bc086563742a5096ca1e987f52d1','1729','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying elbow press','2e0e7f29728bfa12ab8cdcacb0d9aa700943601fb652f602a17f4648af363e8b','0338','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying extension (across face)','10564b83a5787bb0577ffc041a53839ce32a4a842645eea248fcde377afb88ad','0337','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying one arm pronated triceps extension','23a45440e1ac1edd59ec0ab5e2e0d587ff74d50c164642228d87f8141fadc994','0344','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying one arm supinated triceps extension','bb9d14c3914009431ae4c915f9786799824fb95965da3fcba190c6521f97c70f','0346','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying single extension','149d8931a4e8ab88e9e96ec841d0c60aa91fd27185f5192b5440f58c5ab05288','1735','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell lying triceps extension','d78e1570e5b21697c01b404ba1a77c8aeb0abbb2c4eccf8f0b32cf5eff0bbea7','0351','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell one arm triceps extension (on bench)','9c2f6e81f0da4511d1aeed18b7e72d1ae938d4ed18897163a3b4bee85b207768','0362','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell pronate-grip triceps extension','fca4a67f6ae1ed8854a8f726bab0ebba5ee447dd04f0e26e41873ed617cf206e','0373','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated bench extension','19889bff8f38475cbd406a071cdc5147bd4a6184de654f28f0ad1f0faa6d0e5e','0389','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated bent over alternate kickback','d9efca601c9cf1fb7b4a99d60512bcd808c5a03cbf178983e1dedc43affe1716','1730','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated bent over triceps extension','c7ec86e764bd25cdc1fb156df0472bcc935ca25c377955f9016538413f428a0d','1737','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated kickback','fe4be537cc6614a46a88fefce6c8b6a2e2d40da6084c4f2067f7aa9c6cbff0d6','0394','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated one arm kickback','3008abc627f57b0b75c564cc357b4e10fb8264b52a359cf8ee132e56c710294e','0354','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated reverse grip one arm overhead tricep extension','4b67d887a0469f203718a0c505b18eeaa4c54836ca1591a71162e1a3b66fc0cc','1738','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated triceps extension','8d755dbd7aa872ceff9a56bc4a1abf4e8a72320f1607ec5d8561e4d2563c09c0','2188','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing alternating tricep kickback','10e9c4a25f3fe34394ab719efe0b6551d6436e357e42c80da31a604a4f972fb9','1739','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing bent over one arm triceps extension','4a1a37eaf68274e3dc82504e400fb4b9a413e26903688382f70c6fea795a1d70','1740','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing kickback','d1d2be35ba0e391c4637a82a8a06db6eec46e9768cd9307db6131ee4e0322260','0420','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing one arm extension','05f7929aad5970a5d2153cd305bba572ab2f38960e744739e5e9209baa4a79d8','0423','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing triceps extension','a4b24fdae5384ab465185e4975ca2b80226286ab09a30a08f836a88b19145ef7','0430','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell tate press','d6a4403c7b84b59edaf8f8dfe0ee6d49d8fb9397265539dc258d6d0e6fce26fb','0436','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell tricep kickback with stork stance','39a4397a624cbaccbb36723841cf81ed55101cde842295e964d8fd754df792db','1742','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbells seated triceps extension','92e8fd6fd79ccc9f0465fc7220d9bdcd6524270db426c94ca0183a6abe255a1b','2189','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('exercise ball supine triceps extension','02765f93183a488d472e9c3902ea4c7adc4a869d3bc3e1dbeadb582e93dc33ed','1746','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('wall style dumbbell one arm french press on exercise ball','11a6826fe804379561572197b6ba84a526365845bc81bcf5d684162a2e924895','1736','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated shoulder press','4130d73cce560f2223c92d9853e55688fc399bff53cab1019b72bd46133b98e2','0405','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated shoulder press (parallel grip)','0e2936cbf561bdf82a7e0c34756ebf34279bd3d9b3c98052209fc2897df86e19','0404','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('dumbbell kickback','dumbbell standing kickback','Beidarmiges Strecken nach hinten mit zwei Kurzhanteln im vorgebeugten Stand. Keine zweite Technik oder andere Auflage.'),
  ('dumbbell standing bent over one arm triceps extension','dumbbell tricep kickback with stork stance','Beide Anleitungen zeigen zwei Füße am Boden und einarmiges Strecken in Vorneigung. Der im Titel genannte Einbeinstand kommt nicht vor.'),
  ('dumbbell standing one arm extension','dumbbell standing triceps extension','Beide Texte beschreiben eine Kurzhantel in einer Hand, das Senken hinter den Kopf und das Strecken im Stand.'),
  ('dumbbell seated kickback','dumbbell seated bent over triceps extension','Im vorgebeugten Sitz werden beide Arme mit zwei Hanteln nach hinten gestreckt. Der widersprüchliche Hinweis auf Ellenbogen am Kopf entfällt.'),
  ('dumbbell seated triceps extension','dumbbell seated bench extension','Sitz, eine Kurzhantel in beiden Händen und der Weg hinter den Kopf stimmen überein.'),
  ('dumbbell pronate-grip triceps extension','dumbbells seated triceps extension','In beiden Fällen ein einzelnes Gewicht im beidarmigen Obergriff im Sitz. Der Plural im Titel widerspricht dem Aufbau.'),
  ('dumbbell seated shoulder press','dumbbell seated shoulder press (parallel grip)','Die Handflächen zeigen beim Drücken laut beiden Texten nach vorne. Der Parallelgriff steht nur im Titel.'),
  ('dumbbell seated shoulder press','dumbbell tate press','Beide Beschreibungen nennen Schulterdrücken im Sitz mit Handflächen nach vorne. Der Name Tate Press ist irreführend.')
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
  ('kick','0333','dumbbell kickback','d1403f3ce58e5ff85a7b552a2c15c7a7977fd2397a8912b5faafc11387ed8e61',16,'main','strength','strength','strength','push,hinge','triceps,shoulders,core,lower-back','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('kickalt','1739','dumbbell standing alternating tricep kickback','10e9c4a25f3fe34394ab719efe0b6551d6436e357e42c80da31a604a4f972fb9',16,'main','strength','strength','strength','push,hinge','triceps,shoulders,core,obliques','alternating','sagittal',1,'external-dumbbell','low','medium','low'),
  ('kickone','1740','dumbbell standing bent over one arm triceps extension','4a1a37eaf68274e3dc82504e400fb4b9a413e26903688382f70c6fea795a1d70',14,'main','strength','strength','strength','push,hinge','triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('seat','0394','dumbbell seated kickback','fe4be537cc6614a46a88fefce6c8b6a2e2d40da6084c4f2067f7aa9c6cbff0d6',14,'main','strength','strength','strength','push,hinge','triceps,shoulders,core','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatalt','1730','dumbbell seated bent over alternate kickback','d9efca601c9cf1fb7b4a99d60512bcd808c5a03cbf178983e1dedc43affe1716',16,'main','strength','strength','strength','push,hinge','triceps,shoulders,core','alternating','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('seatone','0354','dumbbell seated one arm kickback','3008abc627f57b0b75c564cc357b4e10fb8264b52a359cf8ee132e56c710294e',14,'main','strength','strength','strength','push,hinge','triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('ballkick','1734','dumbbell kickbacks on exercise ball','8a933d1ee92ac3f2a6580c7cdc4c6813e1318f0127d2e4f51129435639fc4606',16,'main','strength','strength','strength','push,hinge,balance','triceps,shoulders,core','bilateral','sagittal',1,'external-dumbbell,external-stability-ball,wall','low','medium','low'),
  ('press','0405','dumbbell seated shoulder press','4130d73cce560f2223c92d9853e55688fc399bff53cab1019b72bd46133b98e2',16,'main','strength','strength','strength','push','shoulders,triceps,core','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('ballboth','1746','exercise ball supine triceps extension','02765f93183a488d472e9c3902ea4c7adc4a869d3bc3e1dbeadb582e93dc33ed',12,'main','skill','balance-agility','balance,coordination','push,balance','triceps,shoulders,core','bilateral','sagittal',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('ballone','1736','wall style dumbbell one arm french press on exercise ball','11a6826fe804379561572197b6ba84a526365845bc81bcf5d684162a2e924895',12,'main','skill','balance-agility','balance,coordination','push,balance','triceps,shoulders,core','unilateral','sagittal',1,'external-stability-ball,wall','low','medium','low'),
  ('turn','1738','dumbbell seated reverse grip one arm overhead tricep extension','4b67d887a0469f203718a0c505b18eeaa4c54836ca1591a71162e1a3b66fc0cc',14,'main','strength','strength','strength','push','triceps,forearms-grip,shoulders','unilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('over','0373','dumbbell pronate-grip triceps extension','fca4a67f6ae1ed8854a8f726bab0ebba5ee447dd04f0e26e41873ed617cf206e',14,'main','strength','strength','strength','push','triceps,shoulders,forearms-grip','bilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('highone','0362','dumbbell one arm triceps extension (on bench)','9c2f6e81f0da4511d1aeed18b7e72d1ae938d4ed18897163a3b4bee85b207768',18,'main','strength','strength','strength','push','triceps,shoulders,core','unilateral','sagittal',1,'box,external-dumbbell','low','high','low'),
  ('highboth','2188','dumbbell seated triceps extension','8d755dbd7aa872ceff9a56bc4a1abf4e8a72320f1607ec5d8561e4d2563c09c0',18,'main','strength','strength','strength','push','triceps,shoulders,core','bilateral','sagittal',1,'box,external-dumbbell','low','high','low'),
  ('stand','0423','dumbbell standing one arm extension','05f7929aad5970a5d2153cd305bba572ab2f38960e744739e5e9209baa4a79d8',18,'main','strength','strength','strength','push','triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('flatalt','1729','dumbbell lying alternate extension','9d88b01f642d8a36774386b46c4907f24f29bc086563742a5096ca1e987f52d1',18,'main','strength','strength','strength','push','triceps,shoulders,core','alternating','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('flatside','0338','dumbbell lying elbow press','2e0e7f29728bfa12ab8cdcacb0d9aa700943601fb652f602a17f4648af363e8b',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('arc','0337','dumbbell lying extension (across face)','10564b83a5787bb0577ffc041a53839ce32a4a842645eea248fcde377afb88ad',14,'main','strength','strength','strength','push','triceps,shoulders,core','bilateral','sagittal',1,'mat,soft-play-ball','low','medium','low'),
  ('floorover','0344','dumbbell lying one arm pronated triceps extension','23a45440e1ac1edd59ec0ab5e2e0d587ff74d50c164642228d87f8141fadc994',16,'main','strength','strength','strength','push','triceps,shoulders,forearms-grip','unilateral','sagittal',1,'mat,hand-towel','low','medium','low'),
  ('floorunder','0346','dumbbell lying one arm supinated triceps extension','bb9d14c3914009431ae4c915f9786799824fb95965da3fcba190c6521f97c70f',16,'main','strength','strength','strength','push','triceps,shoulders,forearms-grip','unilateral','sagittal',1,'mat,hand-towel','low','medium','low'),
  ('flatone','1735','dumbbell lying single extension','149d8931a4e8ab88e9e96ec841d0c60aa91fd27185f5192b5440f58c5ab05288',18,'main','strength','strength','strength','push','triceps,shoulders,core','unilateral','sagittal',1,'external-dumbbell,flat-bench','low','high','low'),
  ('floortwo','0351','dumbbell lying triceps extension','d78e1570e5b21697c01b404ba1a77c8aeb0abbb2c4eccf8f0b32cf5eff0bbea7',18,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'external-dumbbell,mat','low','high','low')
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
  ('kick','de','Beidarmiges Trizepsstrecken in Vorneigung','Beide Ellenbogen gleichzeitig gegen die Schwerkraft strecken','Mit je einer leichten Kurzhantel aus der Hüfte vorbeugen, Knie weich lassen und beide Oberarme dicht neben den Rumpf bringen. Die Unterarme hängen nach unten.','Die Ellenbogen ruhig strecken und beide Hanteln neben die Hüften führen.','Die Unterarme wieder senken und vor dem Aufrichten die Hanteln ruhig halten.','Die Oberarme bleiben neben dem Körper','Nur unter direkter Aufsicht nach stabiler Hüftbeugung üben und bei Rundrücken stoppen','Mit leeren Händen strecken','Die gestreckte Position kurz halten'),
  ('kick','en','Two-arm bent-over dumbbell kickback','Straighten both elbows together against gravity','Hold a light dumbbell in each hand, soften the knees and hinge forward with upper arms beside the trunk. Let the forearms hang down.','Straighten both elbows smoothly and guide the weights alongside the hips.','Lower the forearms again and steady the weights before standing up.','Keep the upper arms beside the body','Require direct supervision and a stable hinge first and stop if the back rounds','Extend with empty hands','Pause briefly in extension'),
  ('kickalt','de','Trizepsstrecken in Vorneigung im Wechsel','Beim einseitigen Strecken eine Rumpfdrehung vermeiden','Leicht in die Knie gehen und mit geradem Rücken aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich halten.','Den rechten Unterarm nach hinten strecken, während links die Hantel ruhig unter dem Ellenbogen bleibt.','Rechts langsam beugen und dann links strecken.','Die Schultern bleiben auf gleicher Höhe','Erst nach ruhiger beidarmiger Ausführung unter direkter Aufsicht üben und bei Drehung stoppen','Ohne Hanteln abwechseln','Vor dem Wechsel kurz warten'),
  ('kickalt','en','Alternating bent-over dumbbell kickback','Prevent trunk rotation during a one-sided extension','Soften the knees and hinge forward with a long back. Hold a light dumbbell on each side with elbows bent.','Straighten the right forearm backwards while the left weight stays still under the elbow.','Slowly bend on the right and then extend on the left.','Keep the shoulders level','Require direct supervision and a steady two-arm version first and stop if turning','Alternate without weights','Pause before changing sides'),
  ('kickone','de','Einarmiges Trizepsstrecken mit Hand am Oberschenkel','Den Ellenbogen bei abgestütztem Oberkörper strecken','Mit beiden Füßen am Boden aus der Hüfte vorbeugen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel mit gebeugtem Ellenbogen am Rumpf halten.','Den rechten Unterarm nach hinten strecken und die Hantel zur Hüfte führen.','Den Ellenbogen langsam beugen und vor dem Wechsel aufrichten.','Der rechte Oberarm bleibt am Rumpf','Unter direkter Aufsicht nach sicherer Vorneigung üben und bei Ausweichen im Rücken abbrechen','Ohne Gewicht beginnen','Kurz vor dem Zurückführen warten'),
  ('kickone','en','Single-arm dumbbell kickback with thigh support','Extend the elbow with the trunk supported','Keep both feet down, hinge at the hips and brace the left hand on the thigh. Hold a light dumbbell on the right with elbow bent beside the trunk.','Straighten the right forearm backwards and guide the weight towards the hip.','Bend the elbow slowly and stand tall before switching.','Keep the right upper arm beside the trunk','Require direct supervision and a stable forward lean first and stop if the back shifts','Begin without weight','Pause briefly before returning'),
  ('seat','de','Beidarmiges Trizepsstrecken nach hinten im Sitzen','Beide Unterarme im stabilen Sitz strecken','Auf einer festen Box mit flachen Füßen sitzen und aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich neben der Box halten.','Die Unterarme gleichzeitig nach hinten strecken und die Hanteln mit Abstand an der Box vorbeiführen.','Die Hanteln wieder unter die Ellenbogen senken.','Die Oberarme bleiben parallel zum Rumpf','Nur unter direkter Aufsicht nach Prüfung von Sitz und Freiraum üben und bei Berührung der Box stoppen','Ohne Hanteln beginnen','Die Rückkehr verlangsamen'),
  ('seat','en','Seated two-arm dumbbell kickback','Extend both forearms from a stable seat','Sit on a solid box with feet flat and hinge forward. Hold a light dumbbell at each side of the box with elbows bent.','Extend both forearms backwards together and guide the weights clear of the box.','Lower the weights back below the elbows.','Keep the upper arms parallel to the trunk','Check seat stability and clearance under direct supervision and stop if weights touch the box','Start without weights','Slow the return'),
  ('seatalt','de','Trizepsstrecken im Sitzen nach hinten im Wechsel','Die Unterarme im Wechsel strecken und den Sitz stabil halten','Vorne auf einer festen Box sitzen, beide Füße aufstellen und aus der Hüfte vorbeugen. Zwei leichte Kurzhanteln bei gebeugten Ellenbogen seitlich halten.','Nur den rechten Ellenbogen strecken und die linke Hantel ruhig neben dem Knie halten.','Rechts langsam beugen und dann links strecken.','Das Gewicht bleibt auf beiden Sitzbeinhöckern','Unter direkter Aufsicht nach sicherem beidarmigem Strecken üben und bei seitlichem Kippen stoppen','Mit leeren Händen üben','Zwischen den Seiten kurz innehalten'),
  ('seatalt','en','Alternating seated dumbbell kickback','Extend one forearm at a time while keeping a steady seat','Sit near the front of a firm box, plant both feet and hinge forward. Hold two light dumbbells at the sides with elbows bent.','Extend only the right elbow with the left weight steady beside the knee.','Slowly bend the right elbow and then extend on the left.','Keep even pressure on both sitting bones','Require direct supervision and steady two-arm extensions first and stop if tilting sideways','Practise with empty hands','Pause briefly between sides'),
  ('seatone','de','Einarmiges Trizepsstrecken im Sitzen nach hinten','Einen Unterarm im abgestützten Sitz strecken','Auf einer stabilen Box sitzen, nach vorne neigen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel unter dem gebeugten Ellenbogen halten.','Die Hantel mit ruhigem Oberarm nach hinten neben die Hüfte führen.','Die Hantel langsam zurückführen und vor dem Wechsel absetzen.','Den Nacken lang halten','Nur unter direkter Aufsicht mit sicherem Sitz und freiem Armweg üben und bei Schwung stoppen','Die Bewegung ohne Hantel üben','Die Streckung kurz halten'),
  ('seatone','en','Single-arm seated dumbbell kickback','Extend one forearm from a supported seat','Sit on a stable box, lean forward and brace the left hand on the thigh. Hold one light dumbbell below the bent right elbow.','With upper arm steady guide the weight backwards beside the hip.','Return slowly and put the weight down before switching.','Keep the neck long','Require direct supervision, a steady seat and a clear arm path and stop if swinging','Practise without the weight','Hold extension briefly'),
  ('ballkick','de','Beidarmiges Trizepsstrecken nach hinten im Ballsitz','Den Sitz beim gleichzeitigen Strecken stabil halten','Auf einem an der Wand gesicherten Gymnastikball die Füße breit aufstellen und leicht vorbeugen. Je eine sehr leichte Kurzhantel außen neben dem Ball mit gebeugtem Ellenbogen halten.','Beide Ellenbogen nur so weit strecken, wie die Hanteln seitlich frei bleiben.','Die Hanteln wieder unter die Ellenbogen führen und vor dem Aufstehen absetzen.','Beide Sohlen bleiben flach am Boden','Nur nach sicherem Ballsitz und freiem Abstand zur Wand unter direkter Aufsicht üben und bei Rollen stoppen','Ohne Last üben','Die Rückkehr verlangsamen'),
  ('ballkick','en','Seated two-arm kickback on a stability ball','Maintain balance while extending both arms','Sit on a stability ball secured against a wall with feet wide and lean forward slightly. Hold one very light dumbbell outside each side of the ball with elbows bent.','Straighten both elbows only as far as the weights have side clearance.','Return the weights under the elbows and put them down before standing.','Keep both soles flat on the ground','Require a steady ball seat, wall clearance and direct supervision and stop if the ball rolls','Practise without load','Slow the return'),
  ('press','de','Schulterdrücken im Sitzen mit zwei Kurzhanteln','Beide Arme über dem stabilen Rumpf strecken','Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel an der Schulter mit der Handfläche nach vorne halten.','Beide Hanteln auf getrennten Bahnen ruhig nach oben drücken und den Oberkörper aufrecht halten.','Die Hanteln kontrolliert bis zu den Schultern zurückführen.','Die Unterarme bleiben unter den Gewichten','Nur unter direkter Aufsicht nach freier Armhebung mit genügend Platz nach oben üben und bei Rücklage stoppen','Mit leeren Händen drücken','Die Hanteln langsamer absenken'),
  ('press','en','Seated two-dumbbell shoulder press','Extend both arms above a steady trunk','Sit on a firm box with both feet planted and one light dumbbell at each shoulder with palms forward.','Press the weights smoothly upwards on separate paths while keeping the torso upright.','Guide both weights back to the shoulders with control.','Keep the forearms under the weights','Require direct supervision, comfortable unloaded arm elevation and overhead clearance and stop if leaning back','Press with empty hands','Lower the weights more slowly'),
  ('ballboth','de','Ellenbogenstrecken mit Schaumstoffball im Ballsitz','Bei ruhigem Sitz beide Ellenbogen über Kopf strecken','Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Einen kleinen Schaumstoffball mit beiden Händen über dem Kopf halten.','Beide Ellenbogen ein wenig beugen und den kleinen Ball knapp hinter den Scheitel führen.','Die Ellenbogen wieder strecken und den Ball vor dem Aufstehen zur Brust nehmen.','Die Füße bleiben fest am Boden','Nur nach sicherem Ballsitz und freier Schulterbewegung unter direkter Aufsicht üben und bei Rollen stoppen','Den Ablauf mit leeren Händen üben','Die Arme langsamer beugen'),
  ('ballboth','en','Two-arm foam ball elbow extension on a stability ball','Straighten both elbows overhead from a steady seat','Sit on a stability ball secured against a wall with feet planted wide. Hold a small foam ball overhead in both hands.','Bend both elbows slightly to guide the small ball just behind the crown.','Straighten both elbows again and bring the ball to the chest before standing.','Keep the feet firmly planted','Require a steady ball seat, comfortable shoulder motion and direct supervision and stop if the ball rolls','Practise empty-handed','Bend the arms more slowly'),
  ('ballone','de','Einarmiges Ellenbogenstrecken ohne Last im Ballsitz','Beim einseitigen Armstrecken aufrecht bleiben','Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen. Den rechten Oberarm neben das Ohr heben und den Ellenbogen beugen. Die linke Hand liegt am Oberschenkel.','Die leere rechte Hand langsam nach oben führen und den Ellenbogen strecken.','Den Ellenbogen wieder beugen und den Arm vor dem Wechsel senken.','Die Schultern bleiben auf gleicher Höhe','Erst nach sicherem Ballsitz unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen','Den Oberarm etwas tiefer halten','Vor dem Beugen kurz innehalten'),
  ('ballone','en','Unloaded single-arm elbow extension on a stability ball','Stay upright as one arm straightens','Sit on a stability ball secured against a wall with feet wide. Raise the right upper arm beside the ear and bend the elbow. Rest the left hand on the thigh.','Move the empty right hand slowly upwards to straighten the elbow.','Bend the elbow again and lower the arm before switching sides.','Keep the shoulders level','Require direct supervision and a steady ball seat first and stop if leaning sideways','Keep the upper arm a little lower','Pause before bending'),
  ('turn','de','Einarmiges Trizepsstrecken im Sitz mit Handtuch im Untergriff','Die Handstellung beim Strecken stabil halten','Auf einer festen Box sitzen und die Füße aufstellen. Ein kurzes gerolltes Handtuch rechts im Untergriff mit gebeugtem Ellenbogen neben der Schulter halten.','Mit der Handfläche zur Schulter den rechten Oberarm anheben und den Ellenbogen langsam über Kopf strecken.','Den Ellenbogen ruhig beugen und die Hand seitlich zur Schulter zurückführen. Dann wechseln.','Das Tuch bleibt seitlich vom Kopf','Nur unter direkter Aufsicht bei freiem Armweg üben und bei Zug im Handgelenk abbrechen','Die Hand leer lassen','Die Rückkehr verlangsamen'),
  ('turn','en','Single-arm seated towel extension with an underhand grip','Keep the hand position steady during extension','Sit on a firm box with feet planted. Hold a short rolled towel on the right with an underhand grip and the elbow bent beside the shoulder.','Start with palm towards the shoulder, lift the upper arm and slowly extend the elbow overhead.','Bend the elbow smoothly and bring the hand back beside the shoulder. Then switch.','Keep the towel to the side of the head','Require direct supervision and a clear arm path and stop for wrist discomfort','Practise empty-handed','Slow the return'),
  ('over','de','Beidarmiges Trizepsstrecken im Sitz mit Handtuch im Obergriff','Die Ellenbogen bei gleichmäßigem Obergriff strecken','Auf einer festen Box mit flachen Füßen sitzen und ein gerolltes Handtuch mit beiden Händen im Obergriff über dem Kopf halten.','Die Ellenbogen wenig beugen und das Tuch knapp hinter den Scheitel führen.','Die Arme wieder strecken und das Tuch kontrolliert vor die Brust senken.','Die Hände bleiben schulterbreit auseinander','Unter direkter Aufsicht mit freier Schulterbewegung üben und das Tuch von Kopf und Hals fernhalten','Ohne Tuch üben','Am Umkehrpunkt kurz halten'),
  ('over','en','Two-arm seated towel extension with an overhand grip','Extend both elbows with an even overhand grip','Sit on a firm box with feet flat and hold a rolled towel overhead with both hands in an overhand grip.','Bend both elbows a little and move the towel just behind the crown.','Straighten the arms again and lower the towel smoothly to chest level.','Keep the hands shoulder width apart','Require direct supervision and free shoulder movement and keep the towel clear of head and neck','Practise without the towel','Pause briefly at the turning point'),
  ('highone','de','Einarmiges Trizepsstrecken über Kopf auf der Box','Den rechten Ellenbogen aus stabilem Sitz strecken','Auf einer festen Box mit flachen Füßen sitzen und links auf der Box abstützen. Rechts eine sehr leichte Kurzhantel im neutralen Griff über der Schulter halten.','Den rechten Ellenbogen langsam beugen und die Hantel mit Abstand seitlich hinter den Kopf führen.','Die Hantel wieder nach oben führen und vor dem Wechsel gesichert abgeben.','Der Oberarm bleibt neben dem Ohr','Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei unsicherem Griff stoppen','Mit leerer Hand strecken','Den Rückweg verlangsamen'),
  ('highone','en','Seated single-arm overhead extension on a box','Extend the right elbow from a stable seat','Sit with feet flat on a stable box and brace the left hand on the box. Hold a very light dumbbell above the right shoulder in a neutral grip.','Slowly bend the right elbow and guide the weight behind and to the side of the head with clearance.','Extend upwards and hand back the weight securely before changing sides.','Keep the upper arm beside the ear','Require a supervised handoff and secure unloaded movement first and stop if grip is uncertain','Extend with an empty hand','Slow the return'),
  ('highboth','de','Trizepsstrecken im Sitzen mit einer Kurzhantel in beiden Händen','Beide Ellenbogen bei stabilem Sitz gleichmäßig strecken','Auf einer festen Box mit sicherem Fußstand sitzen und eine sehr leichte Kurzhantel mit beiden Händen senkrecht über dem Kopf sichern.','Beide Ellenbogen langsam beugen und die Hantel ein kleines Stück hinter den Kopf senken.','Die Hantel wieder nach oben führen und anschließend gesichert abgeben.','Die Handgelenke bleiben gerade','Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei Rücklage abbrechen','Ohne Hantel beugen und strecken','Die Beugung verlangsamen'),
  ('highboth','en','Seated two-hand overhead extension with one dumbbell','Extend both elbows evenly from a steady seat','Sit securely on a firm box with feet planted and hold one very light dumbbell upright overhead with both hands.','Slowly bend both elbows and lower the weight a short distance behind the head.','Extend upwards and then hand the weight back securely.','Keep wrists straight','Require a supervised handoff and steady unloaded movement first and stop if leaning back','Bend and straighten without weight','Slow the elbow bend'),
  ('stand','de','Einarmiges Trizepsstrecken über Kopf im Stand','Beim Strecken den Rumpf im Stand stabilisieren','Mit hüftbreitem Stand eine sehr leichte Kurzhantel rechts über der Schulter halten. Links die Hand auf die Hüfte legen.','Den rechten Ellenbogen wenig beugen und die Hantel seitlich hinter den Kopf führen.','Den Ellenbogen wieder strecken und vor dem Wechsel die Hantel gesichert abgeben.','Die Rippen bleiben über dem Becken','Nur nach sicherem Strecken im Sitzen mit direkter Übergabe durch die Aufsicht üben und bei Rücklage stoppen','Mit leerer Hand beginnen','Die Beugung langsamer ausführen'),
  ('stand','en','Standing single-arm overhead triceps extension','Steady the trunk while extending the elbow in standing','Stand with feet hip width apart and hold a very light dumbbell above the right shoulder. Rest the left hand on the hip.','Bend the right elbow a little to move the weight behind and to the side of the head.','Extend the elbow again and hand back the weight securely before switching.','Keep ribs over the pelvis','Require a steady seated extension first and a supervised handoff and stop if leaning back','Begin empty-handed','Bend the elbow more slowly'),
  ('flatalt','de','Trizepsstrecken auf der Flachbank im Wechsel','Die Arme abwechselnd beugen und strecken','Mit gestützten Schultern und Kopf auf einer festen Flachbank liegen und die Füße aufstellen. Je eine sehr leichte Kurzhantel mit neutralem Griff über der jeweiligen Schulter halten.','Den rechten Ellenbogen beugen und die rechte Hantel außen neben die Schulter führen. Links bleibt der Arm ruhig oben.','Rechts strecken und erst dann die linke Seite beugen. Am Ende beide Hanteln gesichert abgeben.','Beide Hanteln bleiben seitlich der Kopflinie','Nur nach sicherer Vorübung mit direkter Übergabe durch die Aufsicht üben und bei seitlichem Kippen stoppen','Mit leeren Händen abwechseln','Vor dem Wechsel kurz halten'),
  ('flatalt','en','Alternating triceps extension on a flat bench','Bend and extend the elbows in turn','Lie on a firm flat bench with head and shoulders supported and feet planted. Hold a very light dumbbell in a neutral grip above each shoulder.','Bend the right elbow and guide the right weight outside the shoulder. Keep the left arm steady overhead.','Extend on the right before bending on the left. Hand both weights back securely at the end.','Keep both weights outside the line of the head','Require a steady rehearsal and supervised handoff and stop if either arm tilts sideways','Alternate with empty hands','Pause before switching'),
  ('flatside','de','Beidarmiges Trizepsstrecken neben den Schultern auf der Flachbank','Beide Ellenbogen bei ruhigen Oberarmen strecken','Auf einer festen Flachbank mit aufliegendem Kopf und festen Füßen liegen. Je eine sehr leichte Kurzhantel mit den Handflächen zueinander über der gleichseitigen Schulter halten.','Beide Ellenbogen beugen und die Hanteln gleichzeitig seitlich zu den Schultern führen.','Die Ellenbogen ruhig strecken und am Ende beide Hanteln gesichert abgeben.','Die Hanteln bleiben außerhalb der Gesichtslinie','Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Last üben und bei unsicherem Griff stoppen','Mit leeren Händen beginnen','Die Beugung verlangsamen'),
  ('flatside','en','Two-arm triceps extension beside the shoulders on a flat bench','Straighten both elbows with quiet upper arms','Lie on a firm flat bench with head supported and feet planted. Hold a very light dumbbell above each shoulder with palms facing each other.','Bend both elbows and move the weights together towards the outside of the shoulders.','Extend the elbows smoothly and hand both weights back securely at the end.','Keep the weights clear of the face','Require a supervised handoff and steady unloaded practice first and stop if grip is uncertain','Start with empty hands','Slow the elbow bend'),
  ('arc','de','Ellenbogenstrecken in Rückenlage mit einem Schaumstoffball','Den Bewegungsbogen mit einer weichen Last üben','Auf dem Rücken auf einer Matte liegen, beide Füße aufstellen und einen kleinen Schaumstoffball mit beiden Händen über der Brust halten.','Die Ellenbogen etwas beugen und den Ball im kleinen Bogen zum oberen Brustbein führen.','Die Arme ruhig strecken und den Ball zur Brust zurücknehmen.','Der Ball bleibt über dem Brustkorb','Nur unter direkter Aufsicht üben und bei Bewegung zum Gesicht den Weg verkürzen','Die Bewegung mit leeren Händen üben','Kurz vor dem Strecken innehalten'),
  ('arc','en','Supine elbow extension with one foam ball','Practise the arc with a soft load','Lie on the back on a mat with both feet planted and hold a small foam ball in both hands above the chest.','Bend the elbows slightly and guide the ball in a small arc towards the upper breastbone.','Straighten the arms smoothly and bring the ball back to the chest.','Keep the ball over the rib cage','Require direct supervision and shorten the range if the ball moves towards the face','Rehearse empty-handed','Pause just before extending'),
  ('floorover','de','Einarmiges Ellenbogenstrecken in Rückenlage mit Obergriff','Die Streckung mit nach unten gerichteter Handfläche führen','Auf einer Matte in Rückenlage die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Obergriff über der Schulter halten.','Den Ellenbogen beugen und das Tuch außen neben die rechte Schulter führen. Die Handfläche zeigt beim Beugen nach unten.','Den Ellenbogen strecken und erst nach dem Absenken die Seite wechseln.','Das Tuch bleibt seitlich vom Kopf','Unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Abknicken des Handgelenks stoppen','Mit leerer Hand üben','Langsamer beugen'),
  ('floorover','en','Single-arm supine elbow extension with an overhand grip','Guide the extension with a palm-down grip','Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder with an overhand grip.','Bend the elbow towards the outside of the right shoulder. Keep the palm down as the elbow bends.','Straighten the elbow and lower the arm before changing sides.','Keep the towel beside the head','Require direct supervision and free forearm rotation and stop if the wrist bends','Practise empty-handed','Bend more slowly'),
  ('floorunder','de','Einarmiges Ellenbogenstrecken in Rückenlage mit Untergriff','Die Streckung mit nach oben gerichteter Handfläche führen','In Rückenlage auf einer Matte die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Untergriff über der Schulter halten.','Den Ellenbogen beugen und das Tuch außen neben die rechte Schulter führen. Die Handfläche zeigt beim Beugen nach oben.','Den Ellenbogen wieder strecken und nach dem Absenken die Seite wechseln.','Der Oberarm bleibt ruhig','Nur unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Zug im Handgelenk stoppen','Mit leerer Hand beginnen','Vor dem Strecken kurz halten'),
  ('floorunder','en','Single-arm supine elbow extension with an underhand grip','Guide the extension with a palm-up grip','Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder in an underhand grip.','Bend the elbow and move the towel outside the right shoulder. Keep the palm up as the elbow bends.','Extend the elbow again and lower the arm before changing sides.','Keep the upper arm still','Require direct supervision and free forearm rotation and stop for wrist discomfort','Begin with an empty hand','Pause before straightening'),
  ('flatone','de','Einarmiges Trizepsstrecken auf der Flachbank im Neutralgriff','Die Hantel kontrolliert seitlich an der Schulter führen','Auf einer festen Flachbank mit gestütztem Kopf und flachen Füßen liegen. Rechts eine sehr leichte Kurzhantel über der Schulter im Neutralgriff halten und links die Bank fassen.','Den Ellenbogen langsam beugen und das Gewicht außen neben die rechte Schulter senken.','Den Arm ruhig strecken und die Hantel vor dem Wechsel gesichert abgeben.','Die Hantel bleibt seitlich der Gesichtslinie','Nur nach sicherem Griff und mit direkter Übergabe durch die Aufsicht üben und bei unsicherem Armweg stoppen','Mit leerer Hand üben','Die Beugung verlangsamen'),
  ('flatone','en','Single-arm neutral-grip triceps extension on a flat bench','Control the weight beside the shoulder','Lie on a stable flat bench with head supported and feet flat. Hold one very light dumbbell above the right shoulder in neutral grip and hold the bench with the left hand.','Bend the elbow slowly and lower the weight outside the right shoulder.','Straighten the arm smoothly and hand back the weight securely before changing sides.','Keep the weight to the side of the face','Require a secure grip and supervised handoff and stop if the arm path is uncertain','Rehearse empty-handed','Slow the bend'),
  ('floortwo','de','Beidarmiges Trizepsstrecken auf der Matte mit Kurzhanteln','Die Ellenbogen auf fester Unterlage gleichmäßig strecken','In Rückenlage auf einer Matte die Füße aufstellen und je eine sehr leichte Kurzhantel über der gleichseitigen Schulter im Neutralgriff halten.','Beide Ellenbogen langsam beugen und beide Hanteln seitlich neben die Schultern führen.','Wieder über den Schultern strecken und am Ende die Hanteln gesichert abgeben.','Die Gewichte bleiben von der Stirn entfernt','Nur nach sicherer Ausführung ohne Gewicht mit direkter Übergabe durch die Aufsicht üben und bei nachlassendem Griff stoppen','Ohne Gewichte üben','Die Beugung verlangsamen'),
  ('floortwo','en','Two-dumbbell triceps extension on a mat','Straighten both elbows evenly on a firm surface','Lie on the back on a mat with both feet planted and hold one very light dumbbell above each shoulder in a neutral grip.','Bend both elbows slowly to bring the weights to the sides of the shoulders.','Extend above the shoulders again and hand the weights back securely at the end.','Keep weights away from the forehead','Require steady unloaded practice first and a supervised handoff and stop if grip fades','Practise without weights','Slow the bend')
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
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('kick','kickalt','seat','seatalt','ballkick','press','flatalt','flatside','floortwo') THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('kick','kickalt','seat','seatalt','ballkick','press','flatalt','flatside','floortwo') THEN 2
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
  ('named/oak/kick-v2.png','5d58157eac331435532659ff20dadf0eb4aa0fcf4e57b05e37a7b70db9dd7542',2172,724,'dumbbell kickback','0333','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 139edf44-1240-47f8-b5a0-7c53fc38a847

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Unterer Rücken / Lower Back, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken in Vorneigung
Summary: Beide Ellenbogen gleichzeitig gegen die Schwerkraft strecken
Purpose: Beide Ellenbogen gleichzeitig gegen die Schwerkraft strecken
Setup: Mit je einer leichten Kurzhantel aus der Hüfte vorbeugen, Knie weich lassen und beide Oberarme dicht neben den Rumpf bringen. Die Unterarme hängen nach unten.
Starting position: Mit je einer leichten Kurzhantel aus der Hüfte vorbeugen, Knie weich lassen und beide Oberarme dicht neben den Rumpf bringen. Die Unterarme hängen nach unten.
Ordered execution: 1. Mit je einer leichten Kurzhantel aus der Hüfte vorbeugen, Knie weich lassen und beide Oberarme dicht neben den Rumpf bringen. Die Unterarme hängen nach unten.
2. Die Ellenbogen ruhig strecken und beide Hanteln neben die Hüften führen.
3. Die Unterarme wieder senken und vor dem Aufrichten die Hanteln ruhig halten.
Finish and reset: Die Unterarme wieder senken und vor dem Aufrichten die Hanteln ruhig halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben neben dem Körper; Nur unter direkter Aufsicht nach stabiler Hüftbeugung üben und bei Rundrücken stoppen
Quality criteria: Die Oberarme bleiben neben dem Körper. Nur unter direkter Aufsicht nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben neben dem Körper. Mit leeren Händen strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabiler Hüftbeugung üben und bei Rundrücken stoppen.
Fallback: Mit leeren Händen strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm bent-over dumbbell kickback
Summary: Straighten both elbows together against gravity
Purpose: Straighten both elbows together against gravity
Setup: Hold a light dumbbell in each hand, soften the knees and hinge forward with upper arms beside the trunk. Let the forearms hang down.
Starting position: Hold a light dumbbell in each hand, soften the knees and hinge forward with upper arms beside the trunk. Let the forearms hang down.
Ordered execution: 1. Hold a light dumbbell in each hand, soften the knees and hinge forward with upper arms beside the trunk. Let the forearms hang down.
2. Straighten both elbows smoothly and guide the weights alongside the hips.
3. Lower the forearms again and steady the weights before standing up.
Finish and reset: Lower the forearms again and steady the weights before standing up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms beside the body; Require direct supervision and a stable hinge first and stop if the back rounds
Quality criteria: Keep the upper arms beside the body. Require direct supervision and a stable hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the upper arms beside the body. Extend with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if the back rounds.
Fallback: Extend with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side three-quarter view. Standing hip hinge with two dumbbells, upper arms alongside trunk. Forearms down, both extend behind hips, bend again. Correct the posture: elbows remain HIGH beside ribs at waist height in ALL panels. Upper arms parallel to trunk pointing backwards in all three views. ONLY the forearms move like a hinge from downward to backwards and down again. Not a straight-arm shoulder swing.'),
  ('named/oak/kickalt-v5.png','19db947c0586e5a4922f267b161c81881e48070d38a9177b50ef0724ed38180a',2172,724,'dumbbell standing alternating tricep kickback','1739','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e5b1bab8-46c2-4c08-a430-b0e76444159f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Trizepsstrecken in Vorneigung im Wechsel
Summary: Beim einseitigen Strecken eine Rumpfdrehung vermeiden
Purpose: Beim einseitigen Strecken eine Rumpfdrehung vermeiden
Setup: Leicht in die Knie gehen und mit geradem Rücken aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich halten.
Starting position: Leicht in die Knie gehen und mit geradem Rücken aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich halten.
Ordered execution: 1. Leicht in die Knie gehen und mit geradem Rücken aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich halten.
2. Den rechten Unterarm nach hinten strecken, während links die Hantel ruhig unter dem Ellenbogen bleibt.
3. Rechts langsam beugen und dann links strecken.
Finish and reset: Rechts langsam beugen und dann links strecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben auf gleicher Höhe; Erst nach ruhiger beidarmiger Ausführung unter direkter Aufsicht üben und bei Drehung stoppen
Quality criteria: Die Schultern bleiben auf gleicher Höhe. Erst nach ruhiger beidarmiger Ausführung unter direkter Aufsicht üben und bei Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben auf gleicher Höhe. Ohne Hanteln abwechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach ruhiger beidarmiger Ausführung unter direkter Aufsicht üben und bei Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach ruhiger beidarmiger Ausführung unter direkter Aufsicht üben und bei Drehung stoppen.
Fallback: Ohne Hanteln abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating bent-over dumbbell kickback
Summary: Prevent trunk rotation during a one-sided extension
Purpose: Prevent trunk rotation during a one-sided extension
Setup: Soften the knees and hinge forward with a long back. Hold a light dumbbell on each side with elbows bent.
Starting position: Soften the knees and hinge forward with a long back. Hold a light dumbbell on each side with elbows bent.
Ordered execution: 1. Soften the knees and hinge forward with a long back. Hold a light dumbbell on each side with elbows bent.
2. Straighten the right forearm backwards while the left weight stays still under the elbow.
3. Slowly bend on the right and then extend on the left.
Finish and reset: Slowly bend on the right and then extend on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders level; Require direct supervision and a steady two-arm version first and stop if turning
Quality criteria: Keep the shoulders level. Require direct supervision and a steady two-arm version first and stop if turning.
Common mistakes and corrections: Control is lost. → Keep the shoulders level. Alternate without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady two-arm version first and stop if turning.
Prerequisites: Understand the stop signal. Require direct supervision and a steady two-arm version first and stop if turning.
Fallback: Alternate without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Draw three full body frames in a wide row. REAR view looking slightly down from behind athlete so we see both elbows clearly. The standing athlete is hinged forwards, elbows ALWAYS stay raised beside ribs. Frame 1 both elbows bent and weights hanging down. Frame 2 right arm extends straight back PAST her right hip, left arm bent. Frame 3 both arms return to initial bent position ready to switch (show reset before switching sides). Keep BOTH elbows behind waistline ALWAYS, and hands stay close to pelvis. No forwards reach ever. Show the anatomical RIGHT side extending, NOT left. In rear view the straight arm should be on the viewer''s RIGHT and the bent one on the viewer''s LEFT. Keep the athlete''s face pointing towards the upper LEFT of the page and show the RIGHT arm extending behind the hip towards the lower RIGHT corner. Only the RIGHT arm extends in view 2.'),
  ('named/oak/kickone-v1.png','eeaeba18d16d52cb68c2ee443206133d4903626999d88b9192d932612d202920',2172,724,'dumbbell standing bent over one arm triceps extension','1740','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c38888dd-33a7-41d8-9c4f-f3310831e1ee

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken mit Hand am Oberschenkel
Summary: Den Ellenbogen bei abgestütztem Oberkörper strecken
Purpose: Den Ellenbogen bei abgestütztem Oberkörper strecken
Setup: Mit beiden Füßen am Boden aus der Hüfte vorbeugen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel mit gebeugtem Ellenbogen am Rumpf halten.
Starting position: Mit beiden Füßen am Boden aus der Hüfte vorbeugen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel mit gebeugtem Ellenbogen am Rumpf halten.
Ordered execution: 1. Mit beiden Füßen am Boden aus der Hüfte vorbeugen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel mit gebeugtem Ellenbogen am Rumpf halten.
2. Den rechten Unterarm nach hinten strecken und die Hantel zur Hüfte führen.
3. Den Ellenbogen langsam beugen und vor dem Wechsel aufrichten.
Finish and reset: Den Ellenbogen langsam beugen und vor dem Wechsel aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der rechte Oberarm bleibt am Rumpf; Unter direkter Aufsicht nach sicherer Vorneigung üben und bei Ausweichen im Rücken abbrechen
Quality criteria: Der rechte Oberarm bleibt am Rumpf. Unter direkter Aufsicht nach sicherer Vorneigung üben und bei Ausweichen im Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der rechte Oberarm bleibt am Rumpf. Ohne Gewicht beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach sicherer Vorneigung üben und bei Ausweichen im Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach sicherer Vorneigung üben und bei Ausweichen im Rücken abbrechen.
Fallback: Ohne Gewicht beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm dumbbell kickback with thigh support
Summary: Extend the elbow with the trunk supported
Purpose: Extend the elbow with the trunk supported
Setup: Keep both feet down, hinge at the hips and brace the left hand on the thigh. Hold a light dumbbell on the right with elbow bent beside the trunk.
Starting position: Keep both feet down, hinge at the hips and brace the left hand on the thigh. Hold a light dumbbell on the right with elbow bent beside the trunk.
Ordered execution: 1. Keep both feet down, hinge at the hips and brace the left hand on the thigh. Hold a light dumbbell on the right with elbow bent beside the trunk.
2. Straighten the right forearm backwards and guide the weight towards the hip.
3. Bend the elbow slowly and stand tall before switching.
Finish and reset: Bend the elbow slowly and stand tall before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the right upper arm beside the trunk; Require direct supervision and a stable forward lean first and stop if the back shifts
Quality criteria: Keep the right upper arm beside the trunk. Require direct supervision and a stable forward lean first and stop if the back shifts.
Common mistakes and corrections: Control is lost. → Keep the right upper arm beside the trunk. Begin without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable forward lean first and stop if the back shifts.
Prerequisites: Understand the stop signal. Require direct supervision and a stable forward lean first and stop if the back shifts.
Fallback: Begin without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent over, left hand on thigh. One dumbbell in right hand under elbow then straight behind hip then below elbow.'),
  ('named/oak/seat-v1.png','d4cdf391ffeda77acb1bfe8b024b267cfaf4bf5c82d5545751cbf784c3d096b3',2172,724,'dumbbell seated kickback','0394','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3a8c15cf-5e54-41c0-b5d7-4a235a982746

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken nach hinten im Sitzen
Summary: Beide Unterarme im stabilen Sitz strecken
Purpose: Beide Unterarme im stabilen Sitz strecken
Setup: Auf einer festen Box mit flachen Füßen sitzen und aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich neben der Box halten.
Starting position: Auf einer festen Box mit flachen Füßen sitzen und aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich neben der Box halten.
Ordered execution: 1. Auf einer festen Box mit flachen Füßen sitzen und aus der Hüfte vorbeugen. Je eine leichte Kurzhantel mit gebeugten Ellenbogen seitlich neben der Box halten.
2. Die Unterarme gleichzeitig nach hinten strecken und die Hanteln mit Abstand an der Box vorbeiführen.
3. Die Hanteln wieder unter die Ellenbogen senken.
Finish and reset: Die Hanteln wieder unter die Ellenbogen senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben parallel zum Rumpf; Nur unter direkter Aufsicht nach Prüfung von Sitz und Freiraum üben und bei Berührung der Box stoppen
Quality criteria: Die Oberarme bleiben parallel zum Rumpf. Nur unter direkter Aufsicht nach Prüfung von Sitz und Freiraum üben und bei Berührung der Box stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben parallel zum Rumpf. Ohne Hanteln beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Prüfung von Sitz und Freiraum üben und bei Berührung der Box stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Prüfung von Sitz und Freiraum üben und bei Berührung der Box stoppen.
Fallback: Ohne Hanteln beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-arm dumbbell kickback
Summary: Extend both forearms from a stable seat
Purpose: Extend both forearms from a stable seat
Setup: Sit on a solid box with feet flat and hinge forward. Hold a light dumbbell at each side of the box with elbows bent.
Starting position: Sit on a solid box with feet flat and hinge forward. Hold a light dumbbell at each side of the box with elbows bent.
Ordered execution: 1. Sit on a solid box with feet flat and hinge forward. Hold a light dumbbell at each side of the box with elbows bent.
2. Extend both forearms backwards together and guide the weights clear of the box.
3. Lower the weights back below the elbows.
Finish and reset: Lower the weights back below the elbows.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms parallel to the trunk; Check seat stability and clearance under direct supervision and stop if weights touch the box
Quality criteria: Keep the upper arms parallel to the trunk. Check seat stability and clearance under direct supervision and stop if weights touch the box.
Common mistakes and corrections: Control is lost. → Keep the upper arms parallel to the trunk. Start without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check seat stability and clearance under direct supervision and stop if weights touch the box.
Prerequisites: Understand the stop signal. Check seat stability and clearance under direct supervision and stop if weights touch the box.
Fallback: Start without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. SEATED on a box, leaning forward, one dumbbell each hand below elbows, extend both forearms towards rear, lower again.'),
  ('named/oak/seatalt-v3.png','adac7322b67f23cf13dac73963f81aea041301887d24d5514d80d20c7ca235d5',2172,724,'dumbbell seated bent over alternate kickback','1730','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 011e8631-4ff6-48ae-a12c-f332f4707cc3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Trizepsstrecken im Sitzen nach hinten im Wechsel
Summary: Die Unterarme im Wechsel strecken und den Sitz stabil halten
Purpose: Die Unterarme im Wechsel strecken und den Sitz stabil halten
Setup: Vorne auf einer festen Box sitzen, beide Füße aufstellen und aus der Hüfte vorbeugen. Zwei leichte Kurzhanteln bei gebeugten Ellenbogen seitlich halten.
Starting position: Vorne auf einer festen Box sitzen, beide Füße aufstellen und aus der Hüfte vorbeugen. Zwei leichte Kurzhanteln bei gebeugten Ellenbogen seitlich halten.
Ordered execution: 1. Vorne auf einer festen Box sitzen, beide Füße aufstellen und aus der Hüfte vorbeugen. Zwei leichte Kurzhanteln bei gebeugten Ellenbogen seitlich halten.
2. Nur den rechten Ellenbogen strecken und die linke Hantel ruhig neben dem Knie halten.
3. Rechts langsam beugen und dann links strecken.
Finish and reset: Rechts langsam beugen und dann links strecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gewicht bleibt auf beiden Sitzbeinhöckern; Unter direkter Aufsicht nach sicherem beidarmigem Strecken üben und bei seitlichem Kippen stoppen
Quality criteria: Das Gewicht bleibt auf beiden Sitzbeinhöckern. Unter direkter Aufsicht nach sicherem beidarmigem Strecken üben und bei seitlichem Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gewicht bleibt auf beiden Sitzbeinhöckern. Mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach sicherem beidarmigem Strecken üben und bei seitlichem Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach sicherem beidarmigem Strecken üben und bei seitlichem Kippen stoppen.
Fallback: Mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating seated dumbbell kickback
Summary: Extend one forearm at a time while keeping a steady seat
Purpose: Extend one forearm at a time while keeping a steady seat
Setup: Sit near the front of a firm box, plant both feet and hinge forward. Hold two light dumbbells at the sides with elbows bent.
Starting position: Sit near the front of a firm box, plant both feet and hinge forward. Hold two light dumbbells at the sides with elbows bent.
Ordered execution: 1. Sit near the front of a firm box, plant both feet and hinge forward. Hold two light dumbbells at the sides with elbows bent.
2. Extend only the right elbow with the left weight steady beside the knee.
3. Slowly bend the right elbow and then extend on the left.
Finish and reset: Slowly bend the right elbow and then extend on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep even pressure on both sitting bones; Require direct supervision and steady two-arm extensions first and stop if tilting sideways
Quality criteria: Keep even pressure on both sitting bones. Require direct supervision and steady two-arm extensions first and stop if tilting sideways.
Common mistakes and corrections: Control is lost. → Keep even pressure on both sitting bones. Practise with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady two-arm extensions first and stop if tilting sideways.
Prerequisites: Understand the stop signal. Require direct supervision and steady two-arm extensions first and stop if tilting sideways.
Fallback: Practise with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. SEATED on box in forward lean with two weights. Both elbows bent then right arm extends backwards, then left only. Use a REAR three-quarter view. Keep elbows fixed at waist in all images. In frame 2 straighten right forearm BACKWARDS behind body and in frame 3 straighten left forearm BACKWARDS behind body. No arms go sideways or forwards. Correct the final panel: in the last frame the NEAR arm must be straight pointing back toward the left side of the image with weight BEHIND the pelvis, other arm bent. First show both bent, then far arm straight back, then near arm straight back.'),
  ('named/oak/seatone-v1.png','aff5721425900279d1ad8d3140d6beedfdb7b76a5a9524563c3aacd89f55e57a',2172,724,'dumbbell seated one arm kickback','0354','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 00970f4b-1f5e-4424-96e8-dd0bde284402

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken im Sitzen nach hinten
Summary: Einen Unterarm im abgestützten Sitz strecken
Purpose: Einen Unterarm im abgestützten Sitz strecken
Setup: Auf einer stabilen Box sitzen, nach vorne neigen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel unter dem gebeugten Ellenbogen halten.
Starting position: Auf einer stabilen Box sitzen, nach vorne neigen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel unter dem gebeugten Ellenbogen halten.
Ordered execution: 1. Auf einer stabilen Box sitzen, nach vorne neigen und links am Oberschenkel abstützen. Rechts eine leichte Kurzhantel unter dem gebeugten Ellenbogen halten.
2. Die Hantel mit ruhigem Oberarm nach hinten neben die Hüfte führen.
3. Die Hantel langsam zurückführen und vor dem Wechsel absetzen.
Finish and reset: Die Hantel langsam zurückführen und vor dem Wechsel absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Nur unter direkter Aufsicht mit sicherem Sitz und freiem Armweg üben und bei Schwung stoppen
Quality criteria: Den Nacken lang halten. Nur unter direkter Aufsicht mit sicherem Sitz und freiem Armweg üben und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Die Bewegung ohne Hantel üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherem Sitz und freiem Armweg üben und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherem Sitz und freiem Armweg üben und bei Schwung stoppen.
Fallback: Die Bewegung ohne Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm seated dumbbell kickback
Summary: Extend one forearm from a supported seat
Purpose: Extend one forearm from a supported seat
Setup: Sit on a stable box, lean forward and brace the left hand on the thigh. Hold one light dumbbell below the bent right elbow.
Starting position: Sit on a stable box, lean forward and brace the left hand on the thigh. Hold one light dumbbell below the bent right elbow.
Ordered execution: 1. Sit on a stable box, lean forward and brace the left hand on the thigh. Hold one light dumbbell below the bent right elbow.
2. With upper arm steady guide the weight backwards beside the hip.
3. Return slowly and put the weight down before switching.
Finish and reset: Return slowly and put the weight down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Require direct supervision, a steady seat and a clear arm path and stop if swinging
Quality criteria: Keep the neck long. Require direct supervision, a steady seat and a clear arm path and stop if swinging.
Common mistakes and corrections: Control is lost. → Keep the neck long. Practise without the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady seat and a clear arm path and stop if swinging.
Prerequisites: Understand the stop signal. Require direct supervision, a steady seat and a clear arm path and stop if swinging.
Fallback: Practise without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, torso leaning forward, left hand on left thigh. ONE weight in right hand then right elbow extends backwards then bends.'),
  ('named/oak/ballkick-v1.png','fcb8549b534d0f199687cdfde25afe2371ab096922b83c77763a68939c610439',2172,724,'dumbbell kickbacks on exercise ball','1734','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 69f663c7-8128-4ebf-98c7-d43619981a67

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken nach hinten im Ballsitz
Summary: Den Sitz beim gleichzeitigen Strecken stabil halten
Purpose: Den Sitz beim gleichzeitigen Strecken stabil halten
Setup: Auf einem an der Wand gesicherten Gymnastikball die Füße breit aufstellen und leicht vorbeugen. Je eine sehr leichte Kurzhantel außen neben dem Ball mit gebeugtem Ellenbogen halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball die Füße breit aufstellen und leicht vorbeugen. Je eine sehr leichte Kurzhantel außen neben dem Ball mit gebeugtem Ellenbogen halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball die Füße breit aufstellen und leicht vorbeugen. Je eine sehr leichte Kurzhantel außen neben dem Ball mit gebeugtem Ellenbogen halten.
2. Beide Ellenbogen nur so weit strecken, wie die Hanteln seitlich frei bleiben.
3. Die Hanteln wieder unter die Ellenbogen führen und vor dem Aufstehen absetzen.
Finish and reset: Die Hanteln wieder unter die Ellenbogen führen und vor dem Aufstehen absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sohlen bleiben flach am Boden; Nur nach sicherem Ballsitz und freiem Abstand zur Wand unter direkter Aufsicht üben und bei Rollen stoppen
Quality criteria: Beide Sohlen bleiben flach am Boden. Nur nach sicherem Ballsitz und freiem Abstand zur Wand unter direkter Aufsicht üben und bei Rollen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sohlen bleiben flach am Boden. Ohne Last üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ballsitz und freiem Abstand zur Wand unter direkter Aufsicht üben und bei Rollen stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ballsitz und freiem Abstand zur Wand unter direkter Aufsicht üben und bei Rollen stoppen.
Fallback: Ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-arm kickback on a stability ball
Summary: Maintain balance while extending both arms
Purpose: Maintain balance while extending both arms
Setup: Sit on a stability ball secured against a wall with feet wide and lean forward slightly. Hold one very light dumbbell outside each side of the ball with elbows bent.
Starting position: Sit on a stability ball secured against a wall with feet wide and lean forward slightly. Hold one very light dumbbell outside each side of the ball with elbows bent.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet wide and lean forward slightly. Hold one very light dumbbell outside each side of the ball with elbows bent.
2. Straighten both elbows only as far as the weights have side clearance.
3. Return the weights under the elbows and put them down before standing.
Finish and reset: Return the weights under the elbows and put them down before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both soles flat on the ground; Require a steady ball seat, wall clearance and direct supervision and stop if the ball rolls
Quality criteria: Keep both soles flat on the ground. Require a steady ball seat, wall clearance and direct supervision and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep both soles flat on the ground. Practise without load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat, wall clearance and direct supervision and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require a steady ball seat, wall clearance and direct supervision and stop if the ball rolls.
Fallback: Practise without load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on ball touching wall. Feet wide. Lean forward with two light dumbbells, straighten arms backwards beside hips, lower.'),
  ('named/oak/press-v1.png','34eedc6082a0dd1d63f7ff9de402fd132e92e25d684735879ac6a0329b2a6aa0',2172,724,'dumbbell seated shoulder press','0405','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 958aab50-04da-4ac2-a7fd-d6085ffc6829

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterdrücken im Sitzen mit zwei Kurzhanteln
Summary: Beide Arme über dem stabilen Rumpf strecken
Purpose: Beide Arme über dem stabilen Rumpf strecken
Setup: Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel an der Schulter mit der Handfläche nach vorne halten.
Starting position: Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel an der Schulter mit der Handfläche nach vorne halten.
Ordered execution: 1. Auf einer festen Box mit beiden Füßen am Boden sitzen und je eine leichte Kurzhantel an der Schulter mit der Handfläche nach vorne halten.
2. Beide Hanteln auf getrennten Bahnen ruhig nach oben drücken und den Oberkörper aufrecht halten.
3. Die Hanteln kontrolliert bis zu den Schultern zurückführen.
Finish and reset: Die Hanteln kontrolliert bis zu den Schultern zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben unter den Gewichten; Nur unter direkter Aufsicht nach freier Armhebung mit genügend Platz nach oben üben und bei Rücklage stoppen
Quality criteria: Die Unterarme bleiben unter den Gewichten. Nur unter direkter Aufsicht nach freier Armhebung mit genügend Platz nach oben üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben unter den Gewichten. Mit leeren Händen drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach freier Armhebung mit genügend Platz nach oben üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach freier Armhebung mit genügend Platz nach oben üben und bei Rücklage stoppen.
Fallback: Mit leeren Händen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-dumbbell shoulder press
Summary: Extend both arms above a steady trunk
Purpose: Extend both arms above a steady trunk
Setup: Sit on a firm box with both feet planted and one light dumbbell at each shoulder with palms forward.
Starting position: Sit on a firm box with both feet planted and one light dumbbell at each shoulder with palms forward.
Ordered execution: 1. Sit on a firm box with both feet planted and one light dumbbell at each shoulder with palms forward.
2. Press the weights smoothly upwards on separate paths while keeping the torso upright.
3. Guide both weights back to the shoulders with control.
Finish and reset: Guide both weights back to the shoulders with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms under the weights; Require direct supervision, comfortable unloaded arm elevation and overhead clearance and stop if leaning back
Quality criteria: Keep the forearms under the weights. Require direct supervision, comfortable unloaded arm elevation and overhead clearance and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the forearms under the weights. Press with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, comfortable unloaded arm elevation and overhead clearance and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision, comfortable unloaded arm elevation and overhead clearance and stop if leaning back.
Fallback: Press with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box with feet planted. Two weights at shoulders palms forward, press overhead then lower to shoulders.'),
  ('named/oak/ballboth-v1.png','9a5fbcb1ad335df81eeeb182197d603770f9df79fb98046d6963da69ee45502e',2172,724,'exercise ball supine triceps extension','1746','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e321b8c1-0c3e-4926-a82e-f970e9170c7c

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Ellenbogenstrecken mit Schaumstoffball im Ballsitz
Summary: Bei ruhigem Sitz beide Ellenbogen über Kopf strecken
Purpose: Bei ruhigem Sitz beide Ellenbogen über Kopf strecken
Setup: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Einen kleinen Schaumstoffball mit beiden Händen über dem Kopf halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Einen kleinen Schaumstoffball mit beiden Händen über dem Kopf halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Einen kleinen Schaumstoffball mit beiden Händen über dem Kopf halten.
2. Beide Ellenbogen ein wenig beugen und den kleinen Ball knapp hinter den Scheitel führen.
3. Die Ellenbogen wieder strecken und den Ball vor dem Aufstehen zur Brust nehmen.
Finish and reset: Die Ellenbogen wieder strecken und den Ball vor dem Aufstehen zur Brust nehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben fest am Boden; Nur nach sicherem Ballsitz und freier Schulterbewegung unter direkter Aufsicht üben und bei Rollen stoppen
Quality criteria: Die Füße bleiben fest am Boden. Nur nach sicherem Ballsitz und freier Schulterbewegung unter direkter Aufsicht üben und bei Rollen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben fest am Boden. Den Ablauf mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ballsitz und freier Schulterbewegung unter direkter Aufsicht üben und bei Rollen stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ballsitz und freier Schulterbewegung unter direkter Aufsicht üben und bei Rollen stoppen.
Fallback: Den Ablauf mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm foam ball elbow extension on a stability ball
Summary: Straighten both elbows overhead from a steady seat
Purpose: Straighten both elbows overhead from a steady seat
Setup: Sit on a stability ball secured against a wall with feet planted wide. Hold a small foam ball overhead in both hands.
Starting position: Sit on a stability ball secured against a wall with feet planted wide. Hold a small foam ball overhead in both hands.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet planted wide. Hold a small foam ball overhead in both hands.
2. Bend both elbows slightly to guide the small ball just behind the crown.
3. Straighten both elbows again and bring the ball to the chest before standing.
Finish and reset: Straighten both elbows again and bring the ball to the chest before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet firmly planted; Require a steady ball seat, comfortable shoulder motion and direct supervision and stop if the ball rolls
Quality criteria: Keep the feet firmly planted. Require a steady ball seat, comfortable shoulder motion and direct supervision and stop if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep the feet firmly planted. Practise empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady ball seat, comfortable shoulder motion and direct supervision and stop if the ball rolls.
Prerequisites: Understand the stop signal. Require a steady ball seat, comfortable shoulder motion and direct supervision and stop if the ball rolls.
Fallback: Practise empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on large ball touching wall, hold small foam ball with both hands overhead, bend elbows just behind crown, straighten.'),
  ('named/oak/ballone-v1.png','cd3a60ad83907931e4e5b801d7842c56ce52df9b9cf43558a1dc860f6a97d804',2172,724,'wall style dumbbell one arm french press on exercise ball','1736','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eac92ab4-9514-428c-bfcd-3c7c7dfe0b0f

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Einarmiges Ellenbogenstrecken ohne Last im Ballsitz
Summary: Beim einseitigen Armstrecken aufrecht bleiben
Purpose: Beim einseitigen Armstrecken aufrecht bleiben
Setup: Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen. Den rechten Oberarm neben das Ohr heben und den Ellenbogen beugen. Die linke Hand liegt am Oberschenkel.
Starting position: Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen. Den rechten Oberarm neben das Ohr heben und den Ellenbogen beugen. Die linke Hand liegt am Oberschenkel.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen. Den rechten Oberarm neben das Ohr heben und den Ellenbogen beugen. Die linke Hand liegt am Oberschenkel.
2. Die leere rechte Hand langsam nach oben führen und den Ellenbogen strecken.
3. Den Ellenbogen wieder beugen und den Arm vor dem Wechsel senken.
Finish and reset: Den Ellenbogen wieder beugen und den Arm vor dem Wechsel senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben auf gleicher Höhe; Erst nach sicherem Ballsitz unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen
Quality criteria: Die Schultern bleiben auf gleicher Höhe. Erst nach sicherem Ballsitz unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben auf gleicher Höhe. Den Oberarm etwas tiefer halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Ballsitz unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Ballsitz unter direkter Aufsicht üben und bei seitlichem Ausweichen stoppen.
Fallback: Den Oberarm etwas tiefer halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded single-arm elbow extension on a stability ball
Summary: Stay upright as one arm straightens
Purpose: Stay upright as one arm straightens
Setup: Sit on a stability ball secured against a wall with feet wide. Raise the right upper arm beside the ear and bend the elbow. Rest the left hand on the thigh.
Starting position: Sit on a stability ball secured against a wall with feet wide. Raise the right upper arm beside the ear and bend the elbow. Rest the left hand on the thigh.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet wide. Raise the right upper arm beside the ear and bend the elbow. Rest the left hand on the thigh.
2. Move the empty right hand slowly upwards to straighten the elbow.
3. Bend the elbow again and lower the arm before switching sides.
Finish and reset: Bend the elbow again and lower the arm before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders level; Require direct supervision and a steady ball seat first and stop if leaning sideways
Quality criteria: Keep the shoulders level. Require direct supervision and a steady ball seat first and stop if leaning sideways.
Common mistakes and corrections: Control is lost. → Keep the shoulders level. Keep the upper arm a little lower.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady ball seat first and stop if leaning sideways.
Prerequisites: Understand the stop signal. Require direct supervision and a steady ball seat first and stop if leaning sideways.
Fallback: Keep the upper arm a little lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ball against wall, empty hands. Right elbow bent by ear, then straight up then bend. Left hand resting on thigh.'),
  ('named/oak/turn-v2.png','ab74f177669bcbce75dc1a09b8b97445d7713adeba291ed11ee0712e6d929c70',2149,732,'dumbbell seated reverse grip one arm overhead tricep extension','1738','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48b4694d-3906-4821-a1a9-a5acd6e327e0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken im Sitz mit Handtuch im Untergriff
Summary: Die Handstellung beim Strecken stabil halten
Purpose: Die Handstellung beim Strecken stabil halten
Setup: Auf einer festen Box sitzen und die Füße aufstellen. Ein kurzes gerolltes Handtuch rechts im Untergriff mit gebeugtem Ellenbogen neben der Schulter halten.
Starting position: Auf einer festen Box sitzen und die Füße aufstellen. Ein kurzes gerolltes Handtuch rechts im Untergriff mit gebeugtem Ellenbogen neben der Schulter halten.
Ordered execution: 1. Auf einer festen Box sitzen und die Füße aufstellen. Ein kurzes gerolltes Handtuch rechts im Untergriff mit gebeugtem Ellenbogen neben der Schulter halten.
2. Mit der Handfläche zur Schulter den rechten Oberarm anheben und den Ellenbogen langsam über Kopf strecken.
3. Den Ellenbogen ruhig beugen und die Hand seitlich zur Schulter zurückführen. Dann wechseln.
Finish and reset: Den Ellenbogen ruhig beugen und die Hand seitlich zur Schulter zurückführen. Dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch bleibt seitlich vom Kopf; Nur unter direkter Aufsicht bei freiem Armweg üben und bei Zug im Handgelenk abbrechen
Quality criteria: Das Tuch bleibt seitlich vom Kopf. Nur unter direkter Aufsicht bei freiem Armweg üben und bei Zug im Handgelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch bleibt seitlich vom Kopf. Die Hand leer lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei freiem Armweg üben und bei Zug im Handgelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei freiem Armweg üben und bei Zug im Handgelenk abbrechen.
Fallback: Die Hand leer lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm seated towel extension with an underhand grip
Summary: Keep the hand position steady during extension
Purpose: Keep the hand position steady during extension
Setup: Sit on a firm box with feet planted. Hold a short rolled towel on the right with an underhand grip and the elbow bent beside the shoulder.
Starting position: Sit on a firm box with feet planted. Hold a short rolled towel on the right with an underhand grip and the elbow bent beside the shoulder.
Ordered execution: 1. Sit on a firm box with feet planted. Hold a short rolled towel on the right with an underhand grip and the elbow bent beside the shoulder.
2. Start with palm towards the shoulder, lift the upper arm and slowly extend the elbow overhead.
3. Bend the elbow smoothly and bring the hand back beside the shoulder. Then switch.
Finish and reset: Bend the elbow smoothly and bring the hand back beside the shoulder. Then switch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the towel to the side of the head; Require direct supervision and a clear arm path and stop for wrist discomfort
Quality criteria: Keep the towel to the side of the head. Require direct supervision and a clear arm path and stop for wrist discomfort.
Common mistakes and corrections: Control is lost. → Keep the towel to the side of the head. Practise empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a clear arm path and stop for wrist discomfort.
Prerequisites: Understand the stop signal. Require direct supervision and a clear arm path and stop for wrist discomfort.
Fallback: Practise empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box. ONE small rolled towel held in right hand palm up by shoulder, extend above shoulder then return. Use a clearly recognizable WHITE COTTON HAND TOWEL loosely folded with fabric folds and two dangling cloth ends, no sports weights, NO dumbbells or metal in any frame. Grip towel with palm upwards. Draw fingers clearly.'),
  ('named/oak/over-v1.png','cdcf87921dd2c8cf1bfb7d789f2a5a60de8b004b13fb6c2f44b1fd3815bd004b',2172,724,'dumbbell pronate-grip triceps extension','0373','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0edfbf4e-f30b-4d96-ae70-b1d20c5bfe15

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken im Sitz mit Handtuch im Obergriff
Summary: Die Ellenbogen bei gleichmäßigem Obergriff strecken
Purpose: Die Ellenbogen bei gleichmäßigem Obergriff strecken
Setup: Auf einer festen Box mit flachen Füßen sitzen und ein gerolltes Handtuch mit beiden Händen im Obergriff über dem Kopf halten.
Starting position: Auf einer festen Box mit flachen Füßen sitzen und ein gerolltes Handtuch mit beiden Händen im Obergriff über dem Kopf halten.
Ordered execution: 1. Auf einer festen Box mit flachen Füßen sitzen und ein gerolltes Handtuch mit beiden Händen im Obergriff über dem Kopf halten.
2. Die Ellenbogen wenig beugen und das Tuch knapp hinter den Scheitel führen.
3. Die Arme wieder strecken und das Tuch kontrolliert vor die Brust senken.
Finish and reset: Die Arme wieder strecken und das Tuch kontrolliert vor die Brust senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben schulterbreit auseinander; Unter direkter Aufsicht mit freier Schulterbewegung üben und das Tuch von Kopf und Hals fernhalten
Quality criteria: Die Hände bleiben schulterbreit auseinander. Unter direkter Aufsicht mit freier Schulterbewegung üben und das Tuch von Kopf und Hals fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben schulterbreit auseinander. Ohne Tuch üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit freier Schulterbewegung üben und das Tuch von Kopf und Hals fernhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit freier Schulterbewegung üben und das Tuch von Kopf und Hals fernhalten.
Fallback: Ohne Tuch üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm seated towel extension with an overhand grip
Summary: Extend both elbows with an even overhand grip
Purpose: Extend both elbows with an even overhand grip
Setup: Sit on a firm box with feet flat and hold a rolled towel overhead with both hands in an overhand grip.
Starting position: Sit on a firm box with feet flat and hold a rolled towel overhead with both hands in an overhand grip.
Ordered execution: 1. Sit on a firm box with feet flat and hold a rolled towel overhead with both hands in an overhand grip.
2. Bend both elbows a little and move the towel just behind the crown.
3. Straighten the arms again and lower the towel smoothly to chest level.
Finish and reset: Straighten the arms again and lower the towel smoothly to chest level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hands shoulder width apart; Require direct supervision and free shoulder movement and keep the towel clear of head and neck
Quality criteria: Keep the hands shoulder width apart. Require direct supervision and free shoulder movement and keep the towel clear of head and neck.
Common mistakes and corrections: Control is lost. → Keep the hands shoulder width apart. Practise without the towel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free shoulder movement and keep the towel clear of head and neck.
Prerequisites: Understand the stop signal. Require direct supervision and free shoulder movement and keep the towel clear of head and neck.
Fallback: Practise without the towel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, rolled towel in both hands overhead, bend elbows just behind crown, extend again.'),
  ('named/oak/highone-v1.png','8b1402898c920b73c36cfc70f8e5d23c51ce6d8d3b03c0ff0b56e2897aabd7e9',2172,724,'dumbbell one arm triceps extension (on bench)','0362','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 230e2504-63f8-4200-939a-c9a426c31e2d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken über Kopf auf der Box
Summary: Den rechten Ellenbogen aus stabilem Sitz strecken
Purpose: Den rechten Ellenbogen aus stabilem Sitz strecken
Setup: Auf einer festen Box mit flachen Füßen sitzen und links auf der Box abstützen. Rechts eine sehr leichte Kurzhantel im neutralen Griff über der Schulter halten.
Starting position: Auf einer festen Box mit flachen Füßen sitzen und links auf der Box abstützen. Rechts eine sehr leichte Kurzhantel im neutralen Griff über der Schulter halten.
Ordered execution: 1. Auf einer festen Box mit flachen Füßen sitzen und links auf der Box abstützen. Rechts eine sehr leichte Kurzhantel im neutralen Griff über der Schulter halten.
2. Den rechten Ellenbogen langsam beugen und die Hantel mit Abstand seitlich hinter den Kopf führen.
3. Die Hantel wieder nach oben führen und vor dem Wechsel gesichert abgeben.
Finish and reset: Die Hantel wieder nach oben führen und vor dem Wechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberarm bleibt neben dem Ohr; Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei unsicherem Griff stoppen
Quality criteria: Der Oberarm bleibt neben dem Ohr. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei unsicherem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberarm bleibt neben dem Ohr. Mit leerer Hand strecken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei unsicherem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei unsicherem Griff stoppen.
Fallback: Mit leerer Hand strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-arm overhead extension on a box
Summary: Extend the right elbow from a stable seat
Purpose: Extend the right elbow from a stable seat
Setup: Sit with feet flat on a stable box and brace the left hand on the box. Hold a very light dumbbell above the right shoulder in a neutral grip.
Starting position: Sit with feet flat on a stable box and brace the left hand on the box. Hold a very light dumbbell above the right shoulder in a neutral grip.
Ordered execution: 1. Sit with feet flat on a stable box and brace the left hand on the box. Hold a very light dumbbell above the right shoulder in a neutral grip.
2. Slowly bend the right elbow and guide the weight behind and to the side of the head with clearance.
3. Extend upwards and hand back the weight securely before changing sides.
Finish and reset: Extend upwards and hand back the weight securely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm beside the ear; Require a supervised handoff and secure unloaded movement first and stop if grip is uncertain
Quality criteria: Keep the upper arm beside the ear. Require a supervised handoff and secure unloaded movement first and stop if grip is uncertain.
Common mistakes and corrections: Control is lost. → Keep the upper arm beside the ear. Extend with an empty hand.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a supervised handoff and secure unloaded movement first and stop if grip is uncertain.
Prerequisites: Understand the stop signal. Require a supervised handoff and secure unloaded movement first and stop if grip is uncertain.
Fallback: Extend with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seat on box. Right arm with ONE dumbbell straight up then elbow bends behind and to the side of head then straight up. Left hand touches box.'),
  ('named/oak/highboth-v1.png','fe044eb6b3112e890ff01c0c9a6c214e34ea1c67c13081ee39ebc05f3c719c41',2172,724,'dumbbell seated triceps extension','2188','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 751a651b-ced2-4e29-a613-736262eb0b7e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken im Sitzen mit einer Kurzhantel in beiden Händen
Summary: Beide Ellenbogen bei stabilem Sitz gleichmäßig strecken
Purpose: Beide Ellenbogen bei stabilem Sitz gleichmäßig strecken
Setup: Auf einer festen Box mit sicherem Fußstand sitzen und eine sehr leichte Kurzhantel mit beiden Händen senkrecht über dem Kopf sichern.
Starting position: Auf einer festen Box mit sicherem Fußstand sitzen und eine sehr leichte Kurzhantel mit beiden Händen senkrecht über dem Kopf sichern.
Ordered execution: 1. Auf einer festen Box mit sicherem Fußstand sitzen und eine sehr leichte Kurzhantel mit beiden Händen senkrecht über dem Kopf sichern.
2. Beide Ellenbogen langsam beugen und die Hantel ein kleines Stück hinter den Kopf senken.
3. Die Hantel wieder nach oben führen und anschließend gesichert abgeben.
Finish and reset: Die Hantel wieder nach oben führen und anschließend gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei Rücklage abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Ohne Hantel beugen und strecken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Gewicht üben und bei Rücklage abbrechen.
Fallback: Ohne Hantel beugen und strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-hand overhead extension with one dumbbell
Summary: Extend both elbows evenly from a steady seat
Purpose: Extend both elbows evenly from a steady seat
Setup: Sit securely on a firm box with feet planted and hold one very light dumbbell upright overhead with both hands.
Starting position: Sit securely on a firm box with feet planted and hold one very light dumbbell upright overhead with both hands.
Ordered execution: 1. Sit securely on a firm box with feet planted and hold one very light dumbbell upright overhead with both hands.
2. Slowly bend both elbows and lower the weight a short distance behind the head.
3. Extend upwards and then hand the weight back securely.
Finish and reset: Extend upwards and then hand the weight back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require a supervised handoff and steady unloaded movement first and stop if leaning back
Quality criteria: Keep wrists straight. Require a supervised handoff and steady unloaded movement first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Bend and straighten without weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a supervised handoff and steady unloaded movement first and stop if leaning back.
Prerequisites: Understand the stop signal. Require a supervised handoff and steady unloaded movement first and stop if leaning back.
Fallback: Bend and straighten without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, ONE vertical dumbbell held in both hands overhead. Bend elbows behind head then straighten elbows.'),
  ('named/oak/stand-v1.png','603d29edf804077510c7fc2fc857419057ce62b0ab5370f2939ef3841e5cf343',2172,724,'dumbbell standing one arm extension','0423','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 354f1282-193b-4d35-9c08-557aee209501

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken über Kopf im Stand
Summary: Beim Strecken den Rumpf im Stand stabilisieren
Purpose: Beim Strecken den Rumpf im Stand stabilisieren
Setup: Mit hüftbreitem Stand eine sehr leichte Kurzhantel rechts über der Schulter halten. Links die Hand auf die Hüfte legen.
Starting position: Mit hüftbreitem Stand eine sehr leichte Kurzhantel rechts über der Schulter halten. Links die Hand auf die Hüfte legen.
Ordered execution: 1. Mit hüftbreitem Stand eine sehr leichte Kurzhantel rechts über der Schulter halten. Links die Hand auf die Hüfte legen.
2. Den rechten Ellenbogen wenig beugen und die Hantel seitlich hinter den Kopf führen.
3. Den Ellenbogen wieder strecken und vor dem Wechsel die Hantel gesichert abgeben.
Finish and reset: Den Ellenbogen wieder strecken und vor dem Wechsel die Hantel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur nach sicherem Strecken im Sitzen mit direkter Übergabe durch die Aufsicht üben und bei Rücklage stoppen
Quality criteria: Die Rippen bleiben über dem Becken. Nur nach sicherem Strecken im Sitzen mit direkter Übergabe durch die Aufsicht üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Mit leerer Hand beginnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Strecken im Sitzen mit direkter Übergabe durch die Aufsicht üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Strecken im Sitzen mit direkter Übergabe durch die Aufsicht üben und bei Rücklage stoppen.
Fallback: Mit leerer Hand beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm overhead triceps extension
Summary: Steady the trunk while extending the elbow in standing
Purpose: Steady the trunk while extending the elbow in standing
Setup: Stand with feet hip width apart and hold a very light dumbbell above the right shoulder. Rest the left hand on the hip.
Starting position: Stand with feet hip width apart and hold a very light dumbbell above the right shoulder. Rest the left hand on the hip.
Ordered execution: 1. Stand with feet hip width apart and hold a very light dumbbell above the right shoulder. Rest the left hand on the hip.
2. Bend the right elbow a little to move the weight behind and to the side of the head.
3. Extend the elbow again and hand back the weight securely before switching.
Finish and reset: Extend the elbow again and hand back the weight securely before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require a steady seated extension first and a supervised handoff and stop if leaning back
Quality criteria: Keep ribs over the pelvis. Require a steady seated extension first and a supervised handoff and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Begin empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady seated extension first and a supervised handoff and stop if leaning back.
Prerequisites: Understand the stop signal. Require a steady seated extension first and a supervised handoff and stop if leaning back.
Fallback: Begin empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, left hand hip. ONE dumbbell right arm vertical, forearm folds beside head then straightens again.'),
  ('named/oak/flatalt-v1.png','60046f873b3dcf40db5acaea650807821b3406722512d95bd2d6b4dcbd27b5e5',2172,724,'dumbbell lying alternate extension','1729','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4a1b1db2-5279-4265-b397-e562b89dbd7e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken auf der Flachbank im Wechsel
Summary: Die Arme abwechselnd beugen und strecken
Purpose: Die Arme abwechselnd beugen und strecken
Setup: Mit gestützten Schultern und Kopf auf einer festen Flachbank liegen und die Füße aufstellen. Je eine sehr leichte Kurzhantel mit neutralem Griff über der jeweiligen Schulter halten.
Starting position: Mit gestützten Schultern und Kopf auf einer festen Flachbank liegen und die Füße aufstellen. Je eine sehr leichte Kurzhantel mit neutralem Griff über der jeweiligen Schulter halten.
Ordered execution: 1. Mit gestützten Schultern und Kopf auf einer festen Flachbank liegen und die Füße aufstellen. Je eine sehr leichte Kurzhantel mit neutralem Griff über der jeweiligen Schulter halten.
2. Den rechten Ellenbogen beugen und die rechte Hantel außen neben die Schulter führen. Links bleibt der Arm ruhig oben.
3. Rechts strecken und erst dann die linke Seite beugen. Am Ende beide Hanteln gesichert abgeben.
Finish and reset: Rechts strecken und erst dann die linke Seite beugen. Am Ende beide Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hanteln bleiben seitlich der Kopflinie; Nur nach sicherer Vorübung mit direkter Übergabe durch die Aufsicht üben und bei seitlichem Kippen stoppen
Quality criteria: Beide Hanteln bleiben seitlich der Kopflinie. Nur nach sicherer Vorübung mit direkter Übergabe durch die Aufsicht üben und bei seitlichem Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hanteln bleiben seitlich der Kopflinie. Mit leeren Händen abwechseln.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Vorübung mit direkter Übergabe durch die Aufsicht üben und bei seitlichem Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Vorübung mit direkter Übergabe durch die Aufsicht üben und bei seitlichem Kippen stoppen.
Fallback: Mit leeren Händen abwechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating triceps extension on a flat bench
Summary: Bend and extend the elbows in turn
Purpose: Bend and extend the elbows in turn
Setup: Lie on a firm flat bench with head and shoulders supported and feet planted. Hold a very light dumbbell in a neutral grip above each shoulder.
Starting position: Lie on a firm flat bench with head and shoulders supported and feet planted. Hold a very light dumbbell in a neutral grip above each shoulder.
Ordered execution: 1. Lie on a firm flat bench with head and shoulders supported and feet planted. Hold a very light dumbbell in a neutral grip above each shoulder.
2. Bend the right elbow and guide the right weight outside the shoulder. Keep the left arm steady overhead.
3. Extend on the right before bending on the left. Hand both weights back securely at the end.
Finish and reset: Extend on the right before bending on the left. Hand both weights back securely at the end.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both weights outside the line of the head; Require a steady rehearsal and supervised handoff and stop if either arm tilts sideways
Quality criteria: Keep both weights outside the line of the head. Require a steady rehearsal and supervised handoff and stop if either arm tilts sideways.
Common mistakes and corrections: Control is lost. → Keep both weights outside the line of the head. Alternate with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady rehearsal and supervised handoff and stop if either arm tilts sideways.
Prerequisites: Understand the stop signal. Require a steady rehearsal and supervised handoff and stop if either arm tilts sideways.
Fallback: Alternate with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face up on bench. Two weights up, RIGHT elbow bends beside right shoulder while left stays up, then switch. Keep weights to sides clear of head.'),
  ('named/oak/flatside-v1.png','5baae08d485fc8ffdcfdb55eef1e9d96186c5d438f89ed05c79fca694e574068',2172,724,'dumbbell lying elbow press','0338','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 57c17823-844c-4eaf-b978-ffe951332d28

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken neben den Schultern auf der Flachbank
Summary: Beide Ellenbogen bei ruhigen Oberarmen strecken
Purpose: Beide Ellenbogen bei ruhigen Oberarmen strecken
Setup: Auf einer festen Flachbank mit aufliegendem Kopf und festen Füßen liegen. Je eine sehr leichte Kurzhantel mit den Handflächen zueinander über der gleichseitigen Schulter halten.
Starting position: Auf einer festen Flachbank mit aufliegendem Kopf und festen Füßen liegen. Je eine sehr leichte Kurzhantel mit den Handflächen zueinander über der gleichseitigen Schulter halten.
Ordered execution: 1. Auf einer festen Flachbank mit aufliegendem Kopf und festen Füßen liegen. Je eine sehr leichte Kurzhantel mit den Handflächen zueinander über der gleichseitigen Schulter halten.
2. Beide Ellenbogen beugen und die Hanteln gleichzeitig seitlich zu den Schultern führen.
3. Die Ellenbogen ruhig strecken und am Ende beide Hanteln gesichert abgeben.
Finish and reset: Die Ellenbogen ruhig strecken und am Ende beide Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hanteln bleiben außerhalb der Gesichtslinie; Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Last üben und bei unsicherem Griff stoppen
Quality criteria: Die Hanteln bleiben außerhalb der Gesichtslinie. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Last üben und bei unsicherem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hanteln bleiben außerhalb der Gesichtslinie. Mit leeren Händen beginnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Last üben und bei unsicherem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Übergabe durch die Aufsicht nach sicherer Ausführung ohne Last üben und bei unsicherem Griff stoppen.
Fallback: Mit leeren Händen beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm triceps extension beside the shoulders on a flat bench
Summary: Straighten both elbows with quiet upper arms
Purpose: Straighten both elbows with quiet upper arms
Setup: Lie on a firm flat bench with head supported and feet planted. Hold a very light dumbbell above each shoulder with palms facing each other.
Starting position: Lie on a firm flat bench with head supported and feet planted. Hold a very light dumbbell above each shoulder with palms facing each other.
Ordered execution: 1. Lie on a firm flat bench with head supported and feet planted. Hold a very light dumbbell above each shoulder with palms facing each other.
2. Bend both elbows and move the weights together towards the outside of the shoulders.
3. Extend the elbows smoothly and hand both weights back securely at the end.
Finish and reset: Extend the elbows smoothly and hand both weights back securely at the end.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weights clear of the face; Require a supervised handoff and steady unloaded practice first and stop if grip is uncertain
Quality criteria: Keep the weights clear of the face. Require a supervised handoff and steady unloaded practice first and stop if grip is uncertain.
Common mistakes and corrections: Control is lost. → Keep the weights clear of the face. Start with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a supervised handoff and steady unloaded practice first and stop if grip is uncertain.
Prerequisites: Understand the stop signal. Require a supervised handoff and steady unloaded practice first and stop if grip is uncertain.
Fallback: Start with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face up on bench. Two dumbbells arms extended towards ceiling, both elbows bend so weights approach outside shoulders and then extend up again. No weight above face.'),
  ('named/oak/arc-v1.png','310de1b1b7bfb882f724b89121b8a484ba57b8404337a590b3f748c454d2887f',2172,724,'dumbbell lying extension (across face)','0337','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3f767729-0dcb-4382-8d2c-dd901f1d3fd3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Ellenbogenstrecken in Rückenlage mit einem Schaumstoffball
Summary: Den Bewegungsbogen mit einer weichen Last üben
Purpose: Den Bewegungsbogen mit einer weichen Last üben
Setup: Auf dem Rücken auf einer Matte liegen, beide Füße aufstellen und einen kleinen Schaumstoffball mit beiden Händen über der Brust halten.
Starting position: Auf dem Rücken auf einer Matte liegen, beide Füße aufstellen und einen kleinen Schaumstoffball mit beiden Händen über der Brust halten.
Ordered execution: 1. Auf dem Rücken auf einer Matte liegen, beide Füße aufstellen und einen kleinen Schaumstoffball mit beiden Händen über der Brust halten.
2. Die Ellenbogen etwas beugen und den Ball im kleinen Bogen zum oberen Brustbein führen.
3. Die Arme ruhig strecken und den Ball zur Brust zurücknehmen.
Finish and reset: Die Arme ruhig strecken und den Ball zur Brust zurücknehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ball bleibt über dem Brustkorb; Nur unter direkter Aufsicht üben und bei Bewegung zum Gesicht den Weg verkürzen
Quality criteria: Der Ball bleibt über dem Brustkorb. Nur unter direkter Aufsicht üben und bei Bewegung zum Gesicht den Weg verkürzen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ball bleibt über dem Brustkorb. Die Bewegung mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht üben und bei Bewegung zum Gesicht den Weg verkürzen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht üben und bei Bewegung zum Gesicht den Weg verkürzen.
Fallback: Die Bewegung mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine elbow extension with one foam ball
Summary: Practise the arc with a soft load
Purpose: Practise the arc with a soft load
Setup: Lie on the back on a mat with both feet planted and hold a small foam ball in both hands above the chest.
Starting position: Lie on the back on a mat with both feet planted and hold a small foam ball in both hands above the chest.
Ordered execution: 1. Lie on the back on a mat with both feet planted and hold a small foam ball in both hands above the chest.
2. Bend the elbows slightly and guide the ball in a small arc towards the upper breastbone.
3. Straighten the arms smoothly and bring the ball back to the chest.
Finish and reset: Straighten the arms smoothly and bring the ball back to the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ball over the rib cage; Require direct supervision and shorten the range if the ball moves towards the face
Quality criteria: Keep the ball over the rib cage. Require direct supervision and shorten the range if the ball moves towards the face.
Common mistakes and corrections: Control is lost. → Keep the ball over the rib cage. Rehearse empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and shorten the range if the ball moves towards the face.
Prerequisites: Understand the stop signal. Require direct supervision and shorten the range if the ball moves towards the face.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat. One small soft ball in both hands over chest with arms long, bend elbows nearer chest then straighten again.'),
  ('named/oak/floorover-v1.png','60cec999bbe06ed83e93c7ae0dc60359969d674ec3b39af3a1bfdd32c7a8ef67',2172,724,'dumbbell lying one arm pronated triceps extension','0344','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bb65b9e8-99b4-4e49-808e-8de971905514

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Ellenbogenstrecken in Rückenlage mit Obergriff
Summary: Die Streckung mit nach unten gerichteter Handfläche führen
Purpose: Die Streckung mit nach unten gerichteter Handfläche führen
Setup: Auf einer Matte in Rückenlage die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Obergriff über der Schulter halten.
Starting position: Auf einer Matte in Rückenlage die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Obergriff über der Schulter halten.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Obergriff über der Schulter halten.
2. Den Ellenbogen beugen und das Tuch außen neben die rechte Schulter führen. Die Handfläche zeigt beim Beugen nach unten.
3. Den Ellenbogen strecken und erst nach dem Absenken die Seite wechseln.
Finish and reset: Den Ellenbogen strecken und erst nach dem Absenken die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch bleibt seitlich vom Kopf; Unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Abknicken des Handgelenks stoppen
Quality criteria: Das Tuch bleibt seitlich vom Kopf. Unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Abknicken des Handgelenks stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch bleibt seitlich vom Kopf. Mit leerer Hand üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Abknicken des Handgelenks stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach freier Unterarmdrehung üben und bei Abknicken des Handgelenks stoppen.
Fallback: Mit leerer Hand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm supine elbow extension with an overhand grip
Summary: Guide the extension with a palm-down grip
Purpose: Guide the extension with a palm-down grip
Setup: Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder with an overhand grip.
Starting position: Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder with an overhand grip.
Ordered execution: 1. Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder with an overhand grip.
2. Bend the elbow towards the outside of the right shoulder. Keep the palm down as the elbow bends.
3. Straighten the elbow and lower the arm before changing sides.
Finish and reset: Straighten the elbow and lower the arm before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the towel beside the head; Require direct supervision and free forearm rotation and stop if the wrist bends
Quality criteria: Keep the towel beside the head. Require direct supervision and free forearm rotation and stop if the wrist bends.
Common mistakes and corrections: Control is lost. → Keep the towel beside the head. Practise empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free forearm rotation and stop if the wrist bends.
Prerequisites: Understand the stop signal. Require direct supervision and free forearm rotation and stop if the wrist bends.
Fallback: Practise empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat. One small rolled cloth right hand OVERHAND, hand on top of cloth, palm faces down as elbow bends so towel is OUTSIDE shoulder. Include close up of hand.'),
  ('named/oak/floorunder-v1.png','f4633fb2e6e343b8a47d15fc481db931fc6eea2dd26a4e69e642b8038a0d1c9a',2172,724,'dumbbell lying one arm supinated triceps extension','0346','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eb3f309f-7867-494e-a964-fac6de115721

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Ellenbogenstrecken in Rückenlage mit Untergriff
Summary: Die Streckung mit nach oben gerichteter Handfläche führen
Purpose: Die Streckung mit nach oben gerichteter Handfläche führen
Setup: In Rückenlage auf einer Matte die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Untergriff über der Schulter halten.
Starting position: In Rückenlage auf einer Matte die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Untergriff über der Schulter halten.
Ordered execution: 1. In Rückenlage auf einer Matte die Füße aufstellen und rechts ein kurzes gerolltes Handtuch im Untergriff über der Schulter halten.
2. Den Ellenbogen beugen und das Tuch außen neben die rechte Schulter führen. Die Handfläche zeigt beim Beugen nach oben.
3. Den Ellenbogen wieder strecken und nach dem Absenken die Seite wechseln.
Finish and reset: Den Ellenbogen wieder strecken und nach dem Absenken die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberarm bleibt ruhig; Nur unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Zug im Handgelenk stoppen
Quality criteria: Der Oberarm bleibt ruhig. Nur unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Zug im Handgelenk stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberarm bleibt ruhig. Mit leerer Hand beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Zug im Handgelenk stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Zug im Handgelenk stoppen.
Fallback: Mit leerer Hand beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm supine elbow extension with an underhand grip
Summary: Guide the extension with a palm-up grip
Purpose: Guide the extension with a palm-up grip
Setup: Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder in an underhand grip.
Starting position: Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder in an underhand grip.
Ordered execution: 1. Lie on the back on a mat with feet planted and hold a short rolled towel above the right shoulder in an underhand grip.
2. Bend the elbow and move the towel outside the right shoulder. Keep the palm up as the elbow bends.
3. Extend the elbow again and lower the arm before changing sides.
Finish and reset: Extend the elbow again and lower the arm before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm still; Require direct supervision and free forearm rotation and stop for wrist discomfort
Quality criteria: Keep the upper arm still. Require direct supervision and free forearm rotation and stop for wrist discomfort.
Common mistakes and corrections: Control is lost. → Keep the upper arm still. Begin with an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free forearm rotation and stop for wrist discomfort.
Prerequisites: Understand the stop signal. Require direct supervision and free forearm rotation and stop for wrist discomfort.
Fallback: Begin with an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat. One small rolled cloth right hand UNDERHAND, hand under cloth, palm facing upward as elbow bends so towel is OUTSIDE shoulder. Include close up of hand.'),
  ('named/oak/flatone-v3.png','35c23ea5cef784fce4a4219dbb9aa681207d55bf42a89342da318bb9e282e307',2172,724,'dumbbell lying single extension','1735','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1680cf55-2023-493c-89bb-bbd66639122b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken auf der Flachbank im Neutralgriff
Summary: Die Hantel kontrolliert seitlich an der Schulter führen
Purpose: Die Hantel kontrolliert seitlich an der Schulter führen
Setup: Auf einer festen Flachbank mit gestütztem Kopf und flachen Füßen liegen. Rechts eine sehr leichte Kurzhantel über der Schulter im Neutralgriff halten und links die Bank fassen.
Starting position: Auf einer festen Flachbank mit gestütztem Kopf und flachen Füßen liegen. Rechts eine sehr leichte Kurzhantel über der Schulter im Neutralgriff halten und links die Bank fassen.
Ordered execution: 1. Auf einer festen Flachbank mit gestütztem Kopf und flachen Füßen liegen. Rechts eine sehr leichte Kurzhantel über der Schulter im Neutralgriff halten und links die Bank fassen.
2. Den Ellenbogen langsam beugen und das Gewicht außen neben die rechte Schulter senken.
3. Den Arm ruhig strecken und die Hantel vor dem Wechsel gesichert abgeben.
Finish and reset: Den Arm ruhig strecken und die Hantel vor dem Wechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hantel bleibt seitlich der Gesichtslinie; Nur nach sicherem Griff und mit direkter Übergabe durch die Aufsicht üben und bei unsicherem Armweg stoppen
Quality criteria: Die Hantel bleibt seitlich der Gesichtslinie. Nur nach sicherem Griff und mit direkter Übergabe durch die Aufsicht üben und bei unsicherem Armweg stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hantel bleibt seitlich der Gesichtslinie. Mit leerer Hand üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Griff und mit direkter Übergabe durch die Aufsicht üben und bei unsicherem Armweg stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Griff und mit direkter Übergabe durch die Aufsicht üben und bei unsicherem Armweg stoppen.
Fallback: Mit leerer Hand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm neutral-grip triceps extension on a flat bench
Summary: Control the weight beside the shoulder
Purpose: Control the weight beside the shoulder
Setup: Lie on a stable flat bench with head supported and feet flat. Hold one very light dumbbell above the right shoulder in neutral grip and hold the bench with the left hand.
Starting position: Lie on a stable flat bench with head supported and feet flat. Hold one very light dumbbell above the right shoulder in neutral grip and hold the bench with the left hand.
Ordered execution: 1. Lie on a stable flat bench with head supported and feet flat. Hold one very light dumbbell above the right shoulder in neutral grip and hold the bench with the left hand.
2. Bend the elbow slowly and lower the weight outside the right shoulder.
3. Straighten the arm smoothly and hand back the weight securely before changing sides.
Finish and reset: Straighten the arm smoothly and hand back the weight securely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the weight to the side of the face; Require a secure grip and supervised handoff and stop if the arm path is uncertain
Quality criteria: Keep the weight to the side of the face. Require a secure grip and supervised handoff and stop if the arm path is uncertain.
Common mistakes and corrections: Control is lost. → Keep the weight to the side of the face. Rehearse empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure grip and supervised handoff and stop if the arm path is uncertain.
Prerequisites: Understand the stop signal. Require a secure grip and supervised handoff and stop if the arm path is uncertain.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on bench. ONE dumbbell raised above right shoulder, bend elbow so weight travels OUTSIDE shoulder clear of head, extend up again. Safety correction. View from the foot end of the bench looking towards the athlete''s head at a 45 degree angle from above. Single dumbbell clearly outside right shoulder in the bent middle panel, never in front of face. Face and shoulder must be clearly separated in projection. Only athlete''s RIGHT arm holds weight, other hand on bench. Correction to frame 2: it must be a SINGLE JOINT triceps extension. The upper arm NEVER drops. The right elbow points at the ceiling in ALL three frames and stays vertically above the shoulder. In frame 2 elbow is the highest point of arm and forearm folds down to the OUTSIDE of right ear. End of bench camera, seen diagonally from above. Not a chest press.'),
  ('named/oak/floortwo-v1.png','8f678ec32609644593b8770dc80eef36565331f27810dc800b9a01e915bcbfb0',2172,724,'dumbbell lying triceps extension','0351','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e9c979e4-a568-4bf4-af24-395e6a0d68f2

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken auf der Matte mit Kurzhanteln
Summary: Die Ellenbogen auf fester Unterlage gleichmäßig strecken
Purpose: Die Ellenbogen auf fester Unterlage gleichmäßig strecken
Setup: In Rückenlage auf einer Matte die Füße aufstellen und je eine sehr leichte Kurzhantel über der gleichseitigen Schulter im Neutralgriff halten.
Starting position: In Rückenlage auf einer Matte die Füße aufstellen und je eine sehr leichte Kurzhantel über der gleichseitigen Schulter im Neutralgriff halten.
Ordered execution: 1. In Rückenlage auf einer Matte die Füße aufstellen und je eine sehr leichte Kurzhantel über der gleichseitigen Schulter im Neutralgriff halten.
2. Beide Ellenbogen langsam beugen und beide Hanteln seitlich neben die Schultern führen.
3. Wieder über den Schultern strecken und am Ende die Hanteln gesichert abgeben.
Finish and reset: Wieder über den Schultern strecken und am Ende die Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Gewichte bleiben von der Stirn entfernt; Nur nach sicherer Ausführung ohne Gewicht mit direkter Übergabe durch die Aufsicht üben und bei nachlassendem Griff stoppen
Quality criteria: Die Gewichte bleiben von der Stirn entfernt. Nur nach sicherer Ausführung ohne Gewicht mit direkter Übergabe durch die Aufsicht üben und bei nachlassendem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Gewichte bleiben von der Stirn entfernt. Ohne Gewichte üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Ausführung ohne Gewicht mit direkter Übergabe durch die Aufsicht üben und bei nachlassendem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Ausführung ohne Gewicht mit direkter Übergabe durch die Aufsicht üben und bei nachlassendem Griff stoppen.
Fallback: Ohne Gewichte üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-dumbbell triceps extension on a mat
Summary: Straighten both elbows evenly on a firm surface
Purpose: Straighten both elbows evenly on a firm surface
Setup: Lie on the back on a mat with both feet planted and hold one very light dumbbell above each shoulder in a neutral grip.
Starting position: Lie on the back on a mat with both feet planted and hold one very light dumbbell above each shoulder in a neutral grip.
Ordered execution: 1. Lie on the back on a mat with both feet planted and hold one very light dumbbell above each shoulder in a neutral grip.
2. Bend both elbows slowly to bring the weights to the sides of the shoulders.
3. Extend above the shoulders again and hand the weights back securely at the end.
Finish and reset: Extend above the shoulders again and hand the weights back securely at the end.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weights away from the forehead; Require steady unloaded practice first and a supervised handoff and stop if grip fades
Quality criteria: Keep weights away from the forehead. Require steady unloaded practice first and a supervised handoff and stop if grip fades.
Common mistakes and corrections: Control is lost. → Keep weights away from the forehead. Practise without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady unloaded practice first and a supervised handoff and stop if grip fades.
Prerequisites: Understand the stop signal. Require steady unloaded practice first and a supervised handoff and stop if grip fades.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat. Two dumbbells overhead arms vertical, bend elbows so weights are outside shoulders clear of face then extend up.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (125,'triceps_and_press');
COMMIT;
