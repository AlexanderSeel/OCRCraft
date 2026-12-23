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

INSERT INTO equipment (seed_key,name_de,name_en,quantity_available)
SELECT 'cable-cuff','Fußschlaufe für Kabelzug','Cable ankle cuff',0
WHERE NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key='cable-cuff');

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('cable assisted inverse leg curl','e78ded4649dacf6f117b896c7e52208d07b7dd12411fb53c8db91819e8a32618','3235','external-cable',NULL,'approved','resistance-band','low'),
  ('cable deadlift','ce7414f0378fe234f2feb95d50690142e9f99f5cfd73f6ea5d7aa197dfdc6839','0157','external-cable',NULL,'approved','resistance-band','low'),
  ('cable hip adduction','b580bb9e2dbf62e7e20d8eacb2c10cfff4c14c1f29b92397ae958289c69b96fd','0168','external-cable',NULL,'approved','resistance-band','low'),
  ('cable judo flip','c5aff9cc49434b1f4433c92ef70e4fbe225b3f206e83c6791686a7077a2f7776','0174','external-cable',NULL,'approved','resistance-band','low'),
  ('cable kneeling crunch','076ac17fa86db4cdb5fc6b1661bb78e599332ef0e2de43caa2c64ca64b032ab1','0175','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pull through (with rope)','ed5eedd64be32609ddc2db3cc409305f0da534cc93315d2bbfcd60e9e92498fc','0196','external-cable',NULL,'approved','resistance-band','low'),
  ('cable russian twists (on stability ball)','9d7d6c28b9ce4d4f5b9e8ddb3e718e00c7a9e0266589fbbe15f422a0311dbc3a','0211','external-cable,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable seated crunch','f2e1ad7aa0c28357ac46f42a93e333b77830d48b0a6bc2e259fd3180ff43101d','0212','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated twist','814315c8539010b848d90aa8ef5cca542c1ef4be7c4476daf3068d72decdc4d3','2399','external-cable',NULL,'approved','resistance-band','low'),
  ('cable side bend','9651c3112723a87299a62fe93b0b7b2873d2b186c22fa8b3fea5038b50395f88','0222','external-cable',NULL,'approved','resistance-band','low'),
  ('cable side bend crunch (bosu ball)','5f46ea099ec601cd7715d7b54f278e4ae4fd00f8e2ac3bb96f802a7fd8f94491','0221','external-cable',NULL,'approved','resistance-band','low'),
  ('cable side crunch','8c690b7ed6706c50eb7668a706300d6e42ddc99adb4fa117814398138649e769','0223','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing calf raise','c2a3d42214058efc21328076c955167a3da08ee03d86d521996a0323666734ea','1375','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing crunch','c554da056b0d7f9b4ed5b76597718179c46740e52a4d0f4a2a8fec2e9d049d82','0226','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing crunch (with rope attachment)','072430c255d49c4209efcd929597a15c08bb1a2e72cea41457294bca29101a3b','0874','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing hip extension','5060c35c9b97a70bcbdc062a6779ccb5a6fa76b532201eec5e3341e2d5d6aac9','0228','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing lift','512683ed729b0fb68e92d80fd757dc2588a3c1d25157dd510aab3ff2b3647dbb','0230','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing one leg calf raise','1324d2c10716be10c95bd5f4637de47d431efa56d882cedc39b01528dc0180c1','1376','external-cable',NULL,'approved','resistance-band','low'),
  ('cable tuck reverse crunch','cd97a793232195170750da13812d457cc53925b63aa7b91841bc0e741e3542bb','0242','external-cable',NULL,'approved','resistance-band','low'),
  ('cable twist','18ca21dcc69b67c8db21deeada0edac466d8d4385e3e522fb3ceaf2197ebe19a','0243','external-cable',NULL,'approved','resistance-band','low'),
  ('cable twist (up-down)','47382addd53a465f4e911e5e8e385fbc2ea84952f2b6de9df59756b1110c67c1','0862','external-cable',NULL,'approved','resistance-band','low'),
  ('inverse leg curl (on pull-up cable machine)','f2f7ce8bde47d98faafb428bbaa92bfd97d77fccb19d39c205401e73b47c4b06','2400','external-cable',NULL,'catalog','external-body-weight','low')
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
  ('cable assisted inverse leg curl','inverse leg curl (on pull-up cable machine)','Beide führen in Bauchlage eine beidbeinige Kniebeugung mit Schlaufen am tiefen Kabel aus.'),
  ('cable side bend','cable side bend crunch (bosu ball)','Die Halbkugel ist nur im Namen der Quelle enthalten. Beide Anleitungen beschreiben dieselbe Seitneigung auf festem Boden zur Griffseite.'),
  ('cable twist','cable twist (up-down)','Der Richtungszusatz im Titel wird in keinem Schritt ausgeführt. Beide Hände führen den Griff auf Brusthöhe aus der Mitte zur Seite.')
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
  ('curl','3235','cable assisted inverse leg curl','e78ded4649dacf6f117b896c7e52208d07b7dd12411fb53c8db91819e8a32618',18,'main','strength','strength','strength','pull','hamstrings,calves','bilateral','sagittal',1,'cable-cuff,external-cable,flat-bench','low','high','low'),
  ('lift','0157','cable deadlift','ce7414f0378fe234f2feb95d50690142e9f99f5cfd73f6ea5d7aa197dfdc6839',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,quadriceps,lower-back,core,forearms-grip','bilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('inner','0168','cable hip adduction','b580bb9e2dbf62e7e20d8eacb2c10cfff4c14c1f29b92397ae958289c69b96fd',16,'main','strength','strength','strength','pull,balance','adductors,hips,core','unilateral','frontal',1,'cable-cuff,external-cable','low','medium','low'),
  ('back','0228','cable standing hip extension','5060c35c9b97a70bcbdc062a6779ccb5a6fa76b532201eec5e3341e2d5d6aac9',16,'main','strength','strength','strength','hinge,balance','glutes,hamstrings,core','unilateral','sagittal',1,'cable-cuff,external-cable','low','medium','low'),
  ('through','0196','cable pull through (with rope)','ed5eedd64be32609ddc2db3cc409305f0da534cc93315d2bbfcd60e9e92498fc',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,lower-back,core','bilateral','sagittal',1,'cable-rope,external-cable','low','high','low'),
  ('calves','1375','cable standing calf raise','c2a3d42214058efc21328076c955167a3da08ee03d86d521996a0323666734ea',16,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-cable','low','medium','low'),
  ('balance','1376','cable standing one leg calf raise','1324d2c10716be10c95bd5f4637de47d431efa56d882cedc39b01528dc0180c1',16,'main','strength','strength','strength','push,balance','calves,ankles-feet,core','unilateral','sagittal',1,'external-cable','low','medium','low'),
  ('pivot','0174','cable judo flip','c5aff9cc49434b1f4433c92ef70e4fbe225b3f206e83c6791686a7077a2f7776',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core,glutes,shoulders','alternating','multiplanar',1,'cable-rope,external-cable','low','high','low'),
  ('rise','0230','cable standing lift','512683ed729b0fb68e92d80fd757dc2588a3c1d25157dd510aab3ff2b3647dbb',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,shoulders,glutes,core','alternating','multiplanar',1,'cable-rope,external-cable','low','high','low'),
  ('turn','0243','cable twist','18ca21dcc69b67c8db21deeada0edac466d8d4385e3e522fb3ceaf2197ebe19a',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core','alternating','transverse',1,'cable-rope,external-cable','low','high','low'),
  ('hold','0211','cable russian twists (on stability ball)','9d7d6c28b9ce4d4f5b9e8ddb3e718e00c7a9e0266589fbbe15f422a0311dbc3a',18,'main','strength','core','strength_endurance,strength','brace','obliques,core','unilateral','transverse',1,'cable-rope,external-cable,flat-bench','low','high','low'),
  ('seated','2399','cable seated twist','814315c8539010b848d90aa8ef5cca542c1ef4be7c4476daf3068d72decdc4d3',18,'main','strength','core','strength_endurance,strength','rotate','obliques,core','alternating','transverse',1,'cable-rope,external-cable','low','high','low'),
  ('side','0222','cable side bend','9651c3112723a87299a62fe93b0b7b2873d2b186c22fa8b3fea5038b50395f88',18,'main','strength','core','strength_endurance,strength','brace','obliques,core','unilateral','frontal',1,'cable-handle,external-cable','low','high','low'),
  ('bend','0223','cable side crunch','8c690b7ed6706c50eb7668a706300d6e42ddc99adb4fa117814398138649e769',18,'main','strength','core','strength_endurance,strength','brace','obliques,abs,core','unilateral','frontal',1,'cable-handle,external-cable','low','high','low'),
  ('kneel','0175','cable kneeling crunch','076ac17fa86db4cdb5fc6b1661bb78e599332ef0e2de43caa2c64ca64b032ab1',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'cable-rope,external-cable,mat','low','high','low'),
  ('sit','0212','cable seated crunch','f2e1ad7aa0c28357ac46f42a93e333b77830d48b0a6bc2e259fd3180ff43101d',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'cable-rope,external-cable','low','high','low'),
  ('high','0226','cable standing crunch','c554da056b0d7f9b4ed5b76597718179c46740e52a4d0f4a2a8fec2e9d049d82',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('press','0874','cable standing crunch (with rope attachment)','072430c255d49c4209efcd929597a15c08bb1a2e72cea41457294bca29101a3b',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'cable-rope,external-cable','low','high','low'),
  ('tuck','0242','cable tuck reverse crunch','cd97a793232195170750da13812d457cc53925b63aa7b91841bc0e741e3542bb',18,'main','strength','core','strength_endurance,strength','brace,pull','abs,hip-flexors,core','bilateral','sagittal',1,'cable-rope,external-cable,mat','low','high','low')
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
  ('curl','de','Beinbeugen in Bauchlage am tiefen Doppelkabel','Die Knie gegen einen leichten Zug beugen','Auf einer fixierten Flachbank in Bauchlage beide Fußschlaufen an getrennten tiefen Rollen sichern lassen und die Griffe der Bank halten.','Beide Fersen gleichmäßig zum Gesäß führen und das Becken aufliegen lassen.','Die Unterschenkel langsam fast bis zur Streckung senken und vor dem Lösen die Last absetzen.','Beide Knie bleiben frei hinter der Bankkante','Nur nach unbelasteter Probe mit direkter Aufsicht üben und bei rutschenden Schlaufen stoppen','Die Knie ohne Zug beugen','Kurz in der Beugung halten'),
  ('curl','en','Prone twin-cable leg curl','Bend both knees against light tension','Lie face down on a fixed flat bench with both ankle cuffs secured to separate low pulleys and grip the bench handles.','Bring both heels evenly toward the buttocks keeping the pelvis down.','Lower the shins slowly almost to straight and park the load before releasing the cuffs.','Keep both knees just beyond the end of the bench','Rehearse unloaded under direct supervision and stop if a cuff slips','Bend the knees without resistance','Pause with the knees bent'),
  ('lift','de','Kreuzheben mit zwei tiefen Kabelgriffen','Hüfte und Knie gemeinsam strecken','Vor zwei tiefen Rollen hüftbreit stehen und aus der Hüftbeuge mit gebeugten Knien beide Griffe neben den Schienbeinen fassen.','Die Füße in den Boden drücken und mit langem Rücken bis zum aufrechten Stand kommen.','Die Hüfte zurückschieben und beide Griffe körpernah absenken.','Beide Arme bleiben lang','Erst nach sicherer Hüftbeuge unter direkter Aufsicht mit geringer Last üben und bei Rundrücken stoppen','Mit höherer Griffposition beginnen','Die Abwärtsbewegung verlangsamen'),
  ('lift','en','Twin low cable deadlift','Extend hips and knees together','Stand hip width facing two low pulleys and hinge with bent knees to grasp the handles beside the shins.','Push the feet into the floor and rise to standing with a long back.','Send the hips back and lower both handles close to the legs.','Keep both arms long','Master an unloaded hinge before using light resistance under direct supervision and stop for back rounding','Begin with the handles higher','Slow the descent'),
  ('inner','de','Bein nach innen führen am Kabel mit Stütze','Den inneren Oberschenkel kontrolliert einsetzen','Seitlich zur tiefen Rolle am festen Rahmen abstützen und die Fußschlaufe am näheren Bein sichern lassen.','Das leicht abgespreizte Bein bis vor den Standfuß führen und das Becken waagerecht halten.','Das Bein langsam zur Seite zurückführen und vor dem Seitenwechsel die Last absetzen.','Die Fußspitze zeigt nach vorn','Nach sicherem Einbeinstand mit direkter Aufsicht bei kleinstem Zug üben und bei Kippen stoppen','Ohne Zug zur Mitte tippen','Kurz in der Mitte halten'),
  ('inner','en','Supported cable hip adduction','Control the inward pull of the inner thigh','Stand side on to a low pulley holding the fixed frame with the nearer ankle cuffed to the cable.','Draw the slightly abducted leg just in front of the supporting foot keeping the pelvis level.','Return slowly to the side and park the load before switching sides.','Point the toes forward','Require stable single-leg support and direct supervision at minimum resistance and stop for leaning','Tap toward the center without tension','Pause in the middle'),
  ('back','de','Hüftstrecken am tiefen Kabel mit Stütze','Das Bein aus der Hüfte nach hinten führen','Mit Blick zur tiefen Rolle am festen Rahmen halten und eine Fußschlaufe am Arbeitsbein sichern lassen.','Das Bein bei weichem Standknie ein kleines Stück nach hinten führen.','Den Fuß kontrolliert neben das Standbein zurückbringen und den Zug vor dem Wechsel lösen.','Der Rücken bleibt ruhig','Nach unbelasteter Probe unter direkter Aufsicht mit kleinstem Zug üben und bei Hohlkreuz stoppen','Ohne Kabel nach hinten tippen','Das Bein kurz hinter dem Körper halten'),
  ('back','en','Supported low cable hip extension','Move the leg back from the hip','Face the low pulley holding a fixed rail with a cuff secured around the working ankle.','With the supporting knee soft move the working leg a short distance back.','Return the foot alongside the standing leg under control and release tension before switching.','Keep the trunk still','Rehearse unloaded under direct supervision with minimal resistance added only if steady and stop for back arching','Tap back without a cable','Pause with the leg behind the body'),
  ('through','de','Hüftstrecken mit Seildurchzug','Die Hüfte gegen Zug von hinten strecken','Mit dem Rücken zur tiefen Rolle breit stehen und bei gebeugter Hüfte beide Seilenden zwischen den Beinen halten.','Die Hüfte nach vorn strecken und aufrecht stehen ohne die Arme zu beugen.','Die Hüfte langsam zurückführen und das Seil frei zwischen den Beinen zurückgleiten lassen.','Den Stand bis zum Absetzen beibehalten','Nach sicherer Hüftbeuge mit direkter Aufsicht und leichtem Zug üben und bei Gleichgewichtsverlust stoppen','Den Beugeweg verkürzen','Die Rückführung verlangsamen'),
  ('through','en','Low cable rope pull-through','Extend the hips against a rearward pull','Stand wide facing away from a low pulley with hips hinged and both rope ends between the legs.','Extend the hips forward to stand tall with straight arms.','Move the hips slowly back allowing the rope to pass freely between the legs.','Maintain the stance until the weight is parked','Require a steady hinge and direct supervision with light tension and stop for loss of balance','Shorten the hinge','Slow the return'),
  ('calves','de','Beidbeiniges Wadenheben am festen Geräterahmen','Beide Fersen gleichmäßig heben','Vor der gesicherten Kabelstation hüftbreit stehen und die festen Stützen ohne Kabelzug greifen.','Beide Fersen anheben und den Druck über die Fußballen verteilen.','Die Fersen gemeinsam langsam bis zum Boden senken.','Die Knöchel bleiben über den Füßen','Mit direkter Aufsicht nur bei stillgelegtem Zug und festem Stand üben und bei Wegknicken stoppen','Die Fersen nur wenig anheben','Oben kurz halten'),
  ('calves','en','Double-leg calf raise at a fixed machine rail','Raise both heels evenly','Stand hip width facing a secured cable station and hold the fixed rails without cable tension.','Lift both heels and spread pressure across the balls of the feet.','Lower both heels together slowly to the floor.','Align ankles over the feet','Require direct supervision with the stack parked and stable footing and stop if ankles roll','Raise the heels slightly','Pause at the top'),
  ('balance','de','Einbeiniges Wadenheben mit fester Stütze','Auf einem Vorfuß stabil aufsteigen','Am festen Rahmen der gesicherten Kabelstation mit beiden Händen abstützen und einen Fuß ohne Kabelzug leicht anheben.','Die Ferse des Standbeins bei waagerechtem Becken anheben.','Die Ferse langsam senken und vor dem Wechsel beide Füße aufsetzen.','Die freie Fußspitze bleibt dicht am Boden','Nach sicherem beidbeinigem Heben bei stillgelegtem Zug unter direkter Aufsicht üben und bei Wackeln stoppen','Beide Füße belasten','Den einbeinigen Abstieg verlangsamen'),
  ('balance','en','Supported single-leg calf raise at a fixed rail','Rise steadily on one forefoot','Hold the fixed rails of a secured cable station with both hands and lift one foot slightly without cable tension.','Raise the supporting heel with the pelvis level.','Lower the heel slowly and plant both feet before switching.','Keep the free toes close to the floor','Master two-leg raises first and use direct supervision with the stack parked and stop for wobbling','Load both feet','Slow the single-leg descent'),
  ('pivot','de','Drehzug mit Fußdrehung am Kabel','Hüfte und Brustkorb gemeinsam drehen','Im Schrittstand seitlich vor der Rolle auf Brusthöhe beide Seilenden vor der Brust halten.','Mit wenig Zug vom Gerät wegdrehen und die hintere Ferse mitdrehen lassen während beide Hände nach vorn wandern.','Langsam in den Schrittstand zurückkehren und erst bei entlastetem Seil die Seite wechseln.','Knie und Fuß folgen derselben Richtung','Erst nach freier Drehprobe unter direkter Aufsicht üben und bei blockiertem Fuß stoppen','Nur die Fußdrehung ohne Zug üben','Am Ende kurz stabilisieren'),
  ('pivot','en','Cable pivot with forward reach','Turn the hips and rib cage together','Stand staggered side on to a chest-height pulley holding the rope ends near the chest.','With light tension turn away from the pulley pivoting on the rear forefoot as both hands reach forward.','Return slowly to the split stance and unload before switching sides.','Turn the knee and foot together','Rehearse the pivot freely under direct supervision and stop if a foot sticks','Practice the foot pivot without resistance','Stabilize briefly at the end'),
  ('rise','de','Diagonaler Kabelzug von der Hüfte zur Schulter','Eine aufsteigende Diagonale kontrollieren','Seitlich zur tiefen Rolle mit beiden Händen das Seil an der nahen Hüfte halten.','Das Seil mit leicht gebeugten Armen zur gegenüberliegenden Schulter führen und Hüfte und hinteren Fuß mitdrehen.','Die gleiche Diagonale langsam absenken und nach dem Absetzen die Seite wechseln.','Die Hände enden auf Schulterhöhe','Nach freier Diagonalbewegung mit direkter Aufsicht bei kleinstem Zug üben und bei Schulterdruck stoppen','Nur bis Brusthöhe führen','Das Absenken verlangsamen'),
  ('rise','en','Diagonal cable lift from hip to shoulder','Control an upward diagonal path','Stand sideways to a low pulley holding the rope with both hands at the near hip.','With elbows soft lift toward the opposite shoulder allowing the hips and rear foot to pivot.','Lower slowly along the same diagonal and switch sides once unloaded.','Finish with hands at shoulder height','Rehearse freely before using minimum tension with direct supervision and stop for shoulder pressure','Lift only to chest height','Slow the lowering phase'),
  ('turn','de','Kurze Rumpfdrehung im Stand am Kabel','Die Brustwirbelsäule bei ruhiger Hüfte drehen','Seitlich zur mittleren Rolle breit stehen und das Seil mit beiden Händen vor dem Brustbein halten.','Den Brustkorb mit beiden Händen wenige Grad vom Gerät wegdrehen.','Gebremst zur Mitte zurückkehren und den Griff vor dem Wechsel entlasten.','Das Becken bleibt nach vorn gerichtet','Erst nach sicherem Halten gegen seitlichen Zug unter direkter Aufsicht üben und bei Ausweichen im Becken stoppen','Die Mitte ohne Drehung halten','Kurz in der kleinen Drehung halten'),
  ('turn','en','Short standing cable rotation','Turn the upper trunk with quiet hips','Stand wide side on to a mid-level pulley holding the rope with both hands in front of the sternum.','Rotate the chest and hands a few degrees away from the machine.','Return slowly to center and unload before switching sides.','Keep the pelvis facing forward','First master a steady hold against side tension under direct supervision and stop for hip drift','Hold center without turning','Pause in the short turn'),
  ('hold','de','Seitlichem Kabelzug auf der Flachbank widerstehen','Den Rumpf im Sitz gegen Drehung stabilisieren','Seitlich zur Rolle auf einer fixierten Flachbank sitzen und das Seil mit beiden Händen am Brustbein halten.','Die Hände etwas nach vorn schieben und den Brustkorb mittig über dem Becken halten.','Die Hände zum Brustbein zurückholen und vor dem Seitenwechsel die Last absetzen.','Beide Füße drücken gleichmäßig in den Boden','Mit direkter Aufsicht und festem Sitz bei kleinstem Zug üben und bei Verdrehung stoppen','Die Hände an der Brust halten','Den kurzen Vorhalt verlängern'),
  ('hold','en','Seated cable anti-rotation press on a flat bench','Resist rotation in a stable seat','Sit on a secured flat bench side on to the pulley holding the rope with both hands at the sternum.','Press the hands slightly forward keeping the chest centered over the pelvis.','Return the hands to the sternum and park the load before changing sides.','Press both feet evenly into the floor','Use direct supervision with a stable seat at minimum tension and stop for twisting','Keep hands against the chest','Extend the short hold'),
  ('seated','de','Kurze Drehung am Kabel im Gerätesitz','Den Brustkorb bei festem Sitz drehen','Im festen Gerätesitz seitlich zur mittleren Rolle die Füße aufstellen und das Seil mit beiden Händen vor der Brust halten.','Den Brustkorb mit den Händen ein kleines Stück vom Kabel wegdrehen.','Zur Mitte zurückdrehen und vor dem Wechsel das Gewicht absetzen.','Beide Sitzbeinhöcker bleiben belastet','Nach sicherem Sitz gegen leichten Zug mit direkter Aufsicht üben und bei Beckenbewegung stoppen','Nur die Mitte halten','Langsamer zur Mitte zurückdrehen'),
  ('seated','en','Short seated cable station twist','Turn the chest from a stable seat','Sit on the built-in seat side on to the mid pulley with feet planted and both hands holding the rope in front of the chest.','Rotate the chest and hands a short way away from the pulley.','Turn back to center and park the load before changing sides.','Keep both sitting bones weighted','Require a steady seat against light tension with direct supervision and stop for pelvic motion','Hold center only','Slow the return to center'),
  ('side','de','Seitneigung zur Griffseite am tiefen Kabel','Aus kleiner Seitneigung aufrichten','Seitlich zur tiefen Rolle stehen und den Einzelgriff mit der nahen Hand neben dem Oberschenkel halten.','Den Griff durch eine kleine Neigung zur Rolle am Oberschenkel abwärts führen.','Den Rumpf bis zur Mitte aufrichten und vor dem Wechsel den Zug lösen.','Beide Schultern zeigen nach vorn','Nach freier Seitneigung mit direkter Aufsicht und geringem Zug üben und bei Rückenbeschwerden stoppen','Nur den aufrechten Stand halten','Die Rückkehr zur Mitte verlangsamen'),
  ('side','en','Near-hand low cable side bend','Rise from a small side bend','Stand side on to a low pulley holding the handle in the near hand beside the thigh.','Incline slightly toward the pulley sliding the handle down the thigh.','Rise back to center and release tension before switching sides.','Keep both shoulders facing forward','Rehearse unloaded before using light tension with direct supervision and stop for back discomfort','Hold upright only','Slow the return to center'),
  ('bend','de','Seitlicher Rumpfzug mit entfernter Hand am Kabel','Den Rumpf gegen seitlichen Zug verkürzen','Seitlich zur tiefen Rolle breit stehen und den Griff mit der fernen Hand vor der Hüfte halten.','Die fernen Rippen leicht zum gleichseitigen Beckenkamm führen und das Kabel frei vor dem Körper lassen.','Kontrolliert aufrichten und vor dem Wechsel die Last absetzen.','Die Hüfte bleibt mittig über den Füßen','Unter direkter Aufsicht erst mit freier Kabelbahn und minimaler Last üben und bei Beinkontakt stoppen','Ohne Zug zur Seite neigen','Die kurze Neigung halten'),
  ('bend','en','Far-hand low cable side crunch','Shorten one side of the trunk against lateral tension','Stand wide side on to a low pulley holding the handle in the far hand in front of the hip.','Draw the far ribs slightly toward the same hip keeping the cable clear in front of the body.','Rise under control and park the load before changing sides.','Center the hips over the feet','Require a clear cable path under direct supervision with minimum load and stop for leg contact','Bend sideways without tension','Hold the short bend'),
  ('kneel','de','Kurzer Seilcrunch im hohen Kniestand','Im Kniestand die Rippen zum Becken führen','Auf einer Matte mit dem Rücken zur hohen Rolle knien und die Seilenden neben den Schultern halten.','Mit ruhiger Hüfte ausatmen und die unteren Rippen leicht zum Becken rollen.','Langsam in den hohen Kniestand zurückkehren und das Seil gesichert abgeben.','Der Nacken bleibt frei','Erst nach stabilem Kniestand unter direkter Aufsicht mit leichtem Zug üben und bei Kniedruck stoppen','Die Bewegung ohne Seil üben','Die Rückkehr verlangsamen'),
  ('kneel','en','Tall-kneeling rope crunch','Draw the ribs toward the pelvis while kneeling','Kneel tall on a mat facing away from the high pulley holding the rope ends beside the shoulders.','Exhale with steady hips and curl the lower ribs slightly toward the pelvis.','Return slowly to tall kneeling and hand off the rope securely.','Keep the neck clear','Master stable kneeling before using light tension under direct supervision and stop for knee pressure','Practice without the rope','Slow the return'),
  ('sit','de','Seilcrunch im festen Gerätesitz','Den Bauch im gestützten Sitz anspannen','Im Gerätesitz mit dem Rücken zur hohen Rolle beide Füße aufstellen und die Seilenden neben den Schultern halten.','Den Brustkorb leicht nach vorn einrollen ohne an den Seilenden zu ziehen.','Langsam wieder aufrichten und das Seil gesichert abgeben.','Die Füße bleiben am Boden','Nur nach stabiler Sitzprobe unter direkter Aufsicht mit leichtem Zug üben und bei Nackendruck stoppen','Das Einrollen ohne Zug üben','In der kurzen Beugung halten'),
  ('sit','en','Seated high rope crunch','Engage the abdominals from a stable seat','Sit on the built-in seat facing away from the high pulley with feet planted and rope ends beside the shoulders.','Curl the chest slightly forward without pulling with the arms.','Sit back up slowly and hand off the rope securely.','Keep feet on the floor','Require a stable trial sit before adding light tension under direct supervision and stop for neck pressure','Practice curling without tension','Pause in the short curl'),
  ('high','de','Stehender Crunch mit kurzer Stange am hohen Kabel','Den Brustkorb gegen Zug von oben einrollen','Mit Blick zur hohen Rolle stabil stehen und die kurze Stange mit beiden Händen vor dem oberen Brustkorb übernehmen.','Mit weichen Knien und ruhigen Armen die Rippen leicht zum Becken führen.','Den Rumpf langsam aufrichten und die Stange kontrolliert abgeben.','Die Stange bleibt vor dem Körper','Nur mit direkter Aufsicht und sicherer Griffübergabe bei geringer Last üben und bei Griffverlust sofort abbrechen','Ohne Stange einrollen','Die Aufrichtung verlangsamen'),
  ('high','en','Standing high cable crunch with a short bar','Curl the chest against upward resistance','Stand firmly facing the high pulley receiving the short bar with both hands in front of the upper chest.','With soft knees and still arms draw the ribs slightly toward the pelvis.','Rise slowly and hand off the bar under control.','Keep the bar in front of the body','Require direct supervision with a secure handoff at low resistance and stop immediately for a slipping grip','Curl without the bar','Slow the rise'),
  ('press','de','Seilcrunch im Schrittstand mit Zug von hinten','Den Bauch im Schrittstand gegen rückwärtigen Zug einsetzen','Mit dem Rücken zur brusthohen Rolle einen kurzen Schrittstand einnehmen und die Seilenden neben den Schultern halten.','Die unteren Rippen bei ruhiger Hüfte leicht nach vorn einrollen.','Langsam aufrichten und das Seil vor dem Fußwechsel gesichert abgeben.','Beide Füße bleiben fest am Boden','Erst nach sicherem Schrittstand mit direkter Aufsicht und leichtem Zug üben und bei Rücklage stoppen','Ohne Zug beginnen','Kurz in der Beugung halten'),
  ('press','en','Split-stance rope crunch with rear tension','Engage the abdominals against a rearward pull','Stand in a short split stance facing away from a chest-height pulley holding the rope ends beside the shoulders.','Curl the lower ribs slightly forward while the hips stay still.','Rise slowly and hand off the rope securely before switching the feet.','Keep both feet firmly planted','Require a steady split stance under direct supervision with light tension and stop for backward lean','Begin unloaded','Pause in the curl'),
  ('tuck','de','Umgekehrter Crunch mit ruhigem Seilhalt','Das Becken bei ruhigen Armen einrollen','Auf der Matte in Rückenlage mit dem Kopf zur tiefen Rolle die Seilenden über der Brust halten und die Knie angewinkelt anheben.','Die Knie etwas zur Brust ziehen und das Becken wenige Zentimeter einrollen.','Das Becken langsam auflegen und die Füße vor der gesicherten Seilabgabe abstellen.','Kopf und Schultern bleiben auf der Matte','Nach sicherem Beckenrollen ohne Last mit direkter Aufsicht und freier Seilbahn üben und bei Zug am Kopf stoppen','Die Füße aufgestellt lassen und das Becken kippen','Das Becken langsamer ablegen'),
  ('tuck','en','Reverse crunch with a steady cable hold','Curl the pelvis with quiet arms','Lie face up on a mat with the head toward the low pulley holding the rope ends above the chest and lifting the bent knees.','Draw the knees slightly toward the chest and curl the pelvis a few centimeters up.','Set the pelvis down slowly and plant the feet before handing off the rope securely.','Keep the head and shoulders on the mat','Master unloaded pelvic curls before working under direct supervision with a clear rope path and stop for tension at the head','Tilt the pelvis with feet planted','Lower the pelvis more slowly')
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
SELECT p.id,q.id,IF((q.seed_key='cable-cuff' AND p.code='curl') OR (q.seed_key='cable-handle' AND p.code='lift'),2,1)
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
  ('named/juniper/curl-v2.png','c871f0345f8074fa92847214e23061059ba105f729b0b0e0db831451fbbf4454',2172,724,'cable assisted inverse leg curl','3235','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 350265a9-8177-49e7-8b31-9c30b6b41b65

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Fußschlaufe für Kabelzug / Cable ankle cuff (quantity 2), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beinbeugen in Bauchlage am tiefen Doppelkabel
Summary: Die Knie gegen einen leichten Zug beugen
Purpose: Die Knie gegen einen leichten Zug beugen
Setup: Auf einer fixierten Flachbank in Bauchlage beide Fußschlaufen an getrennten tiefen Rollen sichern lassen und die Griffe der Bank halten.
Starting position: Auf einer fixierten Flachbank in Bauchlage beide Fußschlaufen an getrennten tiefen Rollen sichern lassen und die Griffe der Bank halten.
Ordered execution: 1. Auf einer fixierten Flachbank in Bauchlage beide Fußschlaufen an getrennten tiefen Rollen sichern lassen und die Griffe der Bank halten.
2. Beide Fersen gleichmäßig zum Gesäß führen und das Becken aufliegen lassen.
3. Die Unterschenkel langsam fast bis zur Streckung senken und vor dem Lösen die Last absetzen.
Finish and reset: Die Unterschenkel langsam fast bis zur Streckung senken und vor dem Lösen die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Knie bleiben frei hinter der Bankkante; Nur nach unbelasteter Probe mit direkter Aufsicht üben und bei rutschenden Schlaufen stoppen
Quality criteria: Beide Knie bleiben frei hinter der Bankkante. Nur nach unbelasteter Probe mit direkter Aufsicht üben und bei rutschenden Schlaufen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Knie bleiben frei hinter der Bankkante. Die Knie ohne Zug beugen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach unbelasteter Probe mit direkter Aufsicht üben und bei rutschenden Schlaufen stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach unbelasteter Probe mit direkter Aufsicht üben und bei rutschenden Schlaufen stoppen.
Fallback: Die Knie ohne Zug beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone twin-cable leg curl
Summary: Bend both knees against light tension
Purpose: Bend both knees against light tension
Setup: Lie face down on a fixed flat bench with both ankle cuffs secured to separate low pulleys and grip the bench handles.
Starting position: Lie face down on a fixed flat bench with both ankle cuffs secured to separate low pulleys and grip the bench handles.
Ordered execution: 1. Lie face down on a fixed flat bench with both ankle cuffs secured to separate low pulleys and grip the bench handles.
2. Bring both heels evenly toward the buttocks keeping the pelvis down.
3. Lower the shins slowly almost to straight and park the load before releasing the cuffs.
Finish and reset: Lower the shins slowly almost to straight and park the load before releasing the cuffs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both knees just beyond the end of the bench; Rehearse unloaded under direct supervision and stop if a cuff slips
Quality criteria: Keep both knees just beyond the end of the bench. Rehearse unloaded under direct supervision and stop if a cuff slips.
Common mistakes and corrections: Control is lost. → Keep both knees just beyond the end of the bench. Bend the knees without resistance.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Rehearse unloaded under direct supervision and stop if a cuff slips.
Prerequisites: Understand the stop signal. Rehearse unloaded under direct supervision and stop if a cuff slips.
Fallback: Bend the knees without resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Face down, legs nearly straight then both knees bend lifting heels up, then legs lengthen again. Low pulleys behind feet with two ankle straps. No leg roller.
Important pose detail: Feet toward the left tower. The short flat bench must END directly under the thighs, before the knees. Both knees and shins hang past the left edge, never resting on the pad. Both hands hold handles on the front edge of the bench. Use side profile. Both heels lift together.'),
  ('named/juniper/lift-v1.png','bb686e0b1d86214a9c5bcceff57a8f1f6ed29827cb324d753196e188d42d0d26',2172,724,'cable deadlift','0157','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9e2f4812-17b5-4744-a504-df860d18dd38

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kreuzheben mit zwei tiefen Kabelgriffen
Summary: Hüfte und Knie gemeinsam strecken
Purpose: Hüfte und Knie gemeinsam strecken
Setup: Vor zwei tiefen Rollen hüftbreit stehen und aus der Hüftbeuge mit gebeugten Knien beide Griffe neben den Schienbeinen fassen.
Starting position: Vor zwei tiefen Rollen hüftbreit stehen und aus der Hüftbeuge mit gebeugten Knien beide Griffe neben den Schienbeinen fassen.
Ordered execution: 1. Vor zwei tiefen Rollen hüftbreit stehen und aus der Hüftbeuge mit gebeugten Knien beide Griffe neben den Schienbeinen fassen.
2. Die Füße in den Boden drücken und mit langem Rücken bis zum aufrechten Stand kommen.
3. Die Hüfte zurückschieben und beide Griffe körpernah absenken.
Finish and reset: Die Hüfte zurückschieben und beide Griffe körpernah absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Arme bleiben lang; Erst nach sicherer Hüftbeuge unter direkter Aufsicht mit geringer Last üben und bei Rundrücken stoppen
Quality criteria: Beide Arme bleiben lang. Erst nach sicherer Hüftbeuge unter direkter Aufsicht mit geringer Last üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Arme bleiben lang. Mit höherer Griffposition beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Hüftbeuge unter direkter Aufsicht mit geringer Last üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Hüftbeuge unter direkter Aufsicht mit geringer Last üben und bei Rundrücken stoppen.
Fallback: Mit höherer Griffposition beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Twin low cable deadlift
Summary: Extend hips and knees together
Purpose: Extend hips and knees together
Setup: Stand hip width facing two low pulleys and hinge with bent knees to grasp the handles beside the shins.
Starting position: Stand hip width facing two low pulleys and hinge with bent knees to grasp the handles beside the shins.
Ordered execution: 1. Stand hip width facing two low pulleys and hinge with bent knees to grasp the handles beside the shins.
2. Push the feet into the floor and rise to standing with a long back.
3. Send the hips back and lower both handles close to the legs.
Finish and reset: Send the hips back and lower both handles close to the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both arms long; Master an unloaded hinge before using light resistance under direct supervision and stop for back rounding
Quality criteria: Keep both arms long. Master an unloaded hinge before using light resistance under direct supervision and stop for back rounding.
Common mistakes and corrections: Control is lost. → Keep both arms long. Begin with the handles higher.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Master an unloaded hinge before using light resistance under direct supervision and stop for back rounding.
Prerequisites: Understand the stop signal. Master an unloaded hinge before using light resistance under direct supervision and stop for back rounding.
Fallback: Begin with the handles higher
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter side view facing low twin pulleys. Hip hinge with long arms down, stand upright, hinge again. Two grips throughout.'),
  ('named/juniper/inner-v2.png','856366ab8ba52552233aded7bf7ff350b58c315a5c6eb3940e828d1ad523d163',2149,732,'cable hip adduction','0168','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 64689a42-b98f-4f27-ad39-cfcc4fc43efe

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Fußschlaufe für Kabelzug / Cable ankle cuff (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Ziehen / Pull

German exercise reference
Name: Bein nach innen führen am Kabel mit Stütze
Summary: Den inneren Oberschenkel kontrolliert einsetzen
Purpose: Den inneren Oberschenkel kontrolliert einsetzen
Setup: Seitlich zur tiefen Rolle am festen Rahmen abstützen und die Fußschlaufe am näheren Bein sichern lassen.
Starting position: Seitlich zur tiefen Rolle am festen Rahmen abstützen und die Fußschlaufe am näheren Bein sichern lassen.
Ordered execution: 1. Seitlich zur tiefen Rolle am festen Rahmen abstützen und die Fußschlaufe am näheren Bein sichern lassen.
2. Das leicht abgespreizte Bein bis vor den Standfuß führen und das Becken waagerecht halten.
3. Das Bein langsam zur Seite zurückführen und vor dem Seitenwechsel die Last absetzen.
Finish and reset: Das Bein langsam zur Seite zurückführen und vor dem Seitenwechsel die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fußspitze zeigt nach vorn; Nach sicherem Einbeinstand mit direkter Aufsicht bei kleinstem Zug üben und bei Kippen stoppen
Quality criteria: Die Fußspitze zeigt nach vorn. Nach sicherem Einbeinstand mit direkter Aufsicht bei kleinstem Zug üben und bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fußspitze zeigt nach vorn. Ohne Zug zur Mitte tippen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach sicherem Einbeinstand mit direkter Aufsicht bei kleinstem Zug üben und bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nach sicherem Einbeinstand mit direkter Aufsicht bei kleinstem Zug üben und bei Kippen stoppen.
Fallback: Ohne Zug zur Mitte tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported cable hip adduction
Summary: Control the inward pull of the inner thigh
Purpose: Control the inward pull of the inner thigh
Setup: Stand side on to a low pulley holding the fixed frame with the nearer ankle cuffed to the cable.
Starting position: Stand side on to a low pulley holding the fixed frame with the nearer ankle cuffed to the cable.
Ordered execution: 1. Stand side on to a low pulley holding the fixed frame with the nearer ankle cuffed to the cable.
2. Draw the slightly abducted leg just in front of the supporting foot keeping the pelvis level.
3. Return slowly to the side and park the load before switching sides.
Finish and reset: Return slowly to the side and park the load before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point the toes forward; Require stable single-leg support and direct supervision at minimum resistance and stop for leaning
Quality criteria: Point the toes forward. Require stable single-leg support and direct supervision at minimum resistance and stop for leaning.
Common mistakes and corrections: Control is lost. → Point the toes forward. Tap toward the center without tension.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require stable single-leg support and direct supervision at minimum resistance and stop for leaning.
Prerequisites: Understand the stop signal. Require stable single-leg support and direct supervision at minimum resistance and stop for leaning.
Fallback: Tap toward the center without tension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, machine on viewer left. Nearest ankle cuff stays on same working leg, which starts out to side, moves inward across other shin, then returns out. Work from a light stance with hand support.
Important pose detail: View from the front. Tower is on the LEFT edge in every frame. The leg on the viewer RIGHT remains vertical and planted, UNCUFFED, directly under hip in every frame. The working leg on viewer LEFT has the ankle strap and starts EXTENDED TOWARD THE LEFT TOWER, with short gap to the low pulley. Middle frame shows the same cuffed foot sweeping RIGHTWARD in front of the planted foot. Last frame cuffed foot returns LEFT toward tower. Do not cable the leg farther from the machine.'),
  ('named/juniper/back-v1.png','9476805736e4ab2e63f7896746a13e2c9dbff43750c81ade73c77a42a344d2a6',2172,724,'cable standing hip extension','0228','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5faed9e1-e6fc-4560-a68c-cb6701d15a0b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Fußschlaufe für Kabelzug / Cable ankle cuff (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Hüftstrecken am tiefen Kabel mit Stütze
Summary: Das Bein aus der Hüfte nach hinten führen
Purpose: Das Bein aus der Hüfte nach hinten führen
Setup: Mit Blick zur tiefen Rolle am festen Rahmen halten und eine Fußschlaufe am Arbeitsbein sichern lassen.
Starting position: Mit Blick zur tiefen Rolle am festen Rahmen halten und eine Fußschlaufe am Arbeitsbein sichern lassen.
Ordered execution: 1. Mit Blick zur tiefen Rolle am festen Rahmen halten und eine Fußschlaufe am Arbeitsbein sichern lassen.
2. Das Bein bei weichem Standknie ein kleines Stück nach hinten führen.
3. Den Fuß kontrolliert neben das Standbein zurückbringen und den Zug vor dem Wechsel lösen.
Finish and reset: Den Fuß kontrolliert neben das Standbein zurückbringen und den Zug vor dem Wechsel lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt ruhig; Nach unbelasteter Probe unter direkter Aufsicht mit kleinstem Zug üben und bei Hohlkreuz stoppen
Quality criteria: Der Rücken bleibt ruhig. Nach unbelasteter Probe unter direkter Aufsicht mit kleinstem Zug üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt ruhig. Ohne Kabel nach hinten tippen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach unbelasteter Probe unter direkter Aufsicht mit kleinstem Zug üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nach unbelasteter Probe unter direkter Aufsicht mit kleinstem Zug üben und bei Hohlkreuz stoppen.
Fallback: Ohne Kabel nach hinten tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported low cable hip extension
Summary: Move the leg back from the hip
Purpose: Move the leg back from the hip
Setup: Face the low pulley holding a fixed rail with a cuff secured around the working ankle.
Starting position: Face the low pulley holding a fixed rail with a cuff secured around the working ankle.
Ordered execution: 1. Face the low pulley holding a fixed rail with a cuff secured around the working ankle.
2. With the supporting knee soft move the working leg a short distance back.
3. Return the foot alongside the standing leg under control and release tension before switching.
Finish and reset: Return the foot alongside the standing leg under control and release tension before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk still; Rehearse unloaded under direct supervision with minimal resistance added only if steady and stop for back arching
Quality criteria: Keep the trunk still. Rehearse unloaded under direct supervision with minimal resistance added only if steady and stop for back arching.
Common mistakes and corrections: Control is lost. → Keep the trunk still. Tap back without a cable.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Rehearse unloaded under direct supervision with minimal resistance added only if steady and stop for back arching.
Prerequisites: Understand the stop signal. Rehearse unloaded under direct supervision with minimal resistance added only if steady and stop for back arching.
Fallback: Tap back without a cable
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Strict side view facing tower, hands on rail, low line to near ankle. Bring straight working leg backward a little then return foot beside planted leg.'),
  ('named/juniper/through-v1.png','c6b614596dceb004900e9f7eb986f943575ea630f6d86370561cc595647374eb',2172,724,'cable pull through (with rope)','0196','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 88b0ab6b-cc7e-48da-b129-76ee2955491b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftstrecken mit Seildurchzug
Summary: Die Hüfte gegen Zug von hinten strecken
Purpose: Die Hüfte gegen Zug von hinten strecken
Setup: Mit dem Rücken zur tiefen Rolle breit stehen und bei gebeugter Hüfte beide Seilenden zwischen den Beinen halten.
Starting position: Mit dem Rücken zur tiefen Rolle breit stehen und bei gebeugter Hüfte beide Seilenden zwischen den Beinen halten.
Ordered execution: 1. Mit dem Rücken zur tiefen Rolle breit stehen und bei gebeugter Hüfte beide Seilenden zwischen den Beinen halten.
2. Die Hüfte nach vorn strecken und aufrecht stehen ohne die Arme zu beugen.
3. Die Hüfte langsam zurückführen und das Seil frei zwischen den Beinen zurückgleiten lassen.
Finish and reset: Die Hüfte langsam zurückführen und das Seil frei zwischen den Beinen zurückgleiten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Stand bis zum Absetzen beibehalten; Nach sicherer Hüftbeuge mit direkter Aufsicht und leichtem Zug üben und bei Gleichgewichtsverlust stoppen
Quality criteria: Den Stand bis zum Absetzen beibehalten. Nach sicherer Hüftbeuge mit direkter Aufsicht und leichtem Zug üben und bei Gleichgewichtsverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Stand bis zum Absetzen beibehalten. Den Beugeweg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach sicherer Hüftbeuge mit direkter Aufsicht und leichtem Zug üben und bei Gleichgewichtsverlust stoppen.
Prerequisites: Stoppsignal verstehen. Nach sicherer Hüftbeuge mit direkter Aufsicht und leichtem Zug üben und bei Gleichgewichtsverlust stoppen.
Fallback: Den Beugeweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low cable rope pull-through
Summary: Extend the hips against a rearward pull
Purpose: Extend the hips against a rearward pull
Setup: Stand wide facing away from a low pulley with hips hinged and both rope ends between the legs.
Starting position: Stand wide facing away from a low pulley with hips hinged and both rope ends between the legs.
Ordered execution: 1. Stand wide facing away from a low pulley with hips hinged and both rope ends between the legs.
2. Extend the hips forward to stand tall with straight arms.
3. Move the hips slowly back allowing the rope to pass freely between the legs.
Finish and reset: Move the hips slowly back allowing the rope to pass freely between the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain the stance until the weight is parked; Require a steady hinge and direct supervision with light tension and stop for loss of balance
Quality criteria: Maintain the stance until the weight is parked. Require a steady hinge and direct supervision with light tension and stop for loss of balance.
Common mistakes and corrections: Control is lost. → Maintain the stance until the weight is parked. Shorten the hinge.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require a steady hinge and direct supervision with light tension and stop for loss of balance.
Prerequisites: Understand the stop signal. Require a steady hinge and direct supervision with light tension and stop for loss of balance.
Fallback: Shorten the hinge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Low cable behind athlete through legs up to rope held in both hands near groin. Hips back, stand up tall, hips back. Arms stay long.'),
  ('named/juniper/calves-v1.png','e6769edc0934fcd51cb418b81987febb94e04fa97c69b958f8f4ce9a2ea4096e',2172,724,'cable standing calf raise','1375','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 041dea85-bbed-4f44-bfbf-fcda510f13fd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Beidbeiniges Wadenheben am festen Geräterahmen
Summary: Beide Fersen gleichmäßig heben
Purpose: Beide Fersen gleichmäßig heben
Setup: Vor der gesicherten Kabelstation hüftbreit stehen und die festen Stützen ohne Kabelzug greifen.
Starting position: Vor der gesicherten Kabelstation hüftbreit stehen und die festen Stützen ohne Kabelzug greifen.
Ordered execution: 1. Vor der gesicherten Kabelstation hüftbreit stehen und die festen Stützen ohne Kabelzug greifen.
2. Beide Fersen anheben und den Druck über die Fußballen verteilen.
3. Die Fersen gemeinsam langsam bis zum Boden senken.
Finish and reset: Die Fersen gemeinsam langsam bis zum Boden senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knöchel bleiben über den Füßen; Mit direkter Aufsicht nur bei stillgelegtem Zug und festem Stand üben und bei Wegknicken stoppen
Quality criteria: Die Knöchel bleiben über den Füßen. Mit direkter Aufsicht nur bei stillgelegtem Zug und festem Stand üben und bei Wegknicken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knöchel bleiben über den Füßen. Die Fersen nur wenig anheben.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Mit direkter Aufsicht nur bei stillgelegtem Zug und festem Stand üben und bei Wegknicken stoppen.
Prerequisites: Stoppsignal verstehen. Mit direkter Aufsicht nur bei stillgelegtem Zug und festem Stand üben und bei Wegknicken stoppen.
Fallback: Die Fersen nur wenig anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double-leg calf raise at a fixed machine rail
Summary: Raise both heels evenly
Purpose: Raise both heels evenly
Setup: Stand hip width facing a secured cable station and hold the fixed rails without cable tension.
Starting position: Stand hip width facing a secured cable station and hold the fixed rails without cable tension.
Ordered execution: 1. Stand hip width facing a secured cable station and hold the fixed rails without cable tension.
2. Lift both heels and spread pressure across the balls of the feet.
3. Lower both heels together slowly to the floor.
Finish and reset: Lower both heels together slowly to the floor.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align ankles over the feet; Require direct supervision with the stack parked and stable footing and stop if ankles roll
Quality criteria: Align ankles over the feet. Require direct supervision with the stack parked and stable footing and stop if ankles roll.
Common mistakes and corrections: Control is lost. → Align ankles over the feet. Raise the heels slightly.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with the stack parked and stable footing and stop if ankles roll.
Prerequisites: Understand the stop signal. Require direct supervision with the stack parked and stable footing and stop if ankles roll.
Fallback: Raise the heels slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Profile view. Both hands hold a solid upright rail at chest height, no moving cable attached. Both feet flat, then BOTH heels visibly high with toes still on floor, then both flat again.'),
  ('named/juniper/balance-v1.png','ea43ced9e6c291cf64c0320e771176c78d6a8a91feaf8d1d854ae18796b91309',2172,724,'cable standing one leg calf raise','1376','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e3efc65f-0cbe-4631-a442-0d0589d55a85

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Einbeiniges Wadenheben mit fester Stütze
Summary: Auf einem Vorfuß stabil aufsteigen
Purpose: Auf einem Vorfuß stabil aufsteigen
Setup: Am festen Rahmen der gesicherten Kabelstation mit beiden Händen abstützen und einen Fuß ohne Kabelzug leicht anheben.
Starting position: Am festen Rahmen der gesicherten Kabelstation mit beiden Händen abstützen und einen Fuß ohne Kabelzug leicht anheben.
Ordered execution: 1. Am festen Rahmen der gesicherten Kabelstation mit beiden Händen abstützen und einen Fuß ohne Kabelzug leicht anheben.
2. Die Ferse des Standbeins bei waagerechtem Becken anheben.
3. Die Ferse langsam senken und vor dem Wechsel beide Füße aufsetzen.
Finish and reset: Die Ferse langsam senken und vor dem Wechsel beide Füße aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Fußspitze bleibt dicht am Boden; Nach sicherem beidbeinigem Heben bei stillgelegtem Zug unter direkter Aufsicht üben und bei Wackeln stoppen
Quality criteria: Die freie Fußspitze bleibt dicht am Boden. Nach sicherem beidbeinigem Heben bei stillgelegtem Zug unter direkter Aufsicht üben und bei Wackeln stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Fußspitze bleibt dicht am Boden. Beide Füße belasten.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach sicherem beidbeinigem Heben bei stillgelegtem Zug unter direkter Aufsicht üben und bei Wackeln stoppen.
Prerequisites: Stoppsignal verstehen. Nach sicherem beidbeinigem Heben bei stillgelegtem Zug unter direkter Aufsicht üben und bei Wackeln stoppen.
Fallback: Beide Füße belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported single-leg calf raise at a fixed rail
Summary: Rise steadily on one forefoot
Purpose: Rise steadily on one forefoot
Setup: Hold the fixed rails of a secured cable station with both hands and lift one foot slightly without cable tension.
Starting position: Hold the fixed rails of a secured cable station with both hands and lift one foot slightly without cable tension.
Ordered execution: 1. Hold the fixed rails of a secured cable station with both hands and lift one foot slightly without cable tension.
2. Raise the supporting heel with the pelvis level.
3. Lower the heel slowly and plant both feet before switching.
Finish and reset: Lower the heel slowly and plant both feet before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the free toes close to the floor; Master two-leg raises first and use direct supervision with the stack parked and stop for wobbling
Quality criteria: Keep the free toes close to the floor. Master two-leg raises first and use direct supervision with the stack parked and stop for wobbling.
Common mistakes and corrections: Control is lost. → Keep the free toes close to the floor. Load both feet.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Master two-leg raises first and use direct supervision with the stack parked and stop for wobbling.
Prerequisites: Understand the stop signal. Master two-leg raises first and use direct supervision with the stack parked and stop for wobbling.
Fallback: Load both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Profile view. Both hands hold fixed rail, no cable attached. Stand on ONE foot, the other knee flexed with free foot hovering. Flat heel, rise onto toes, lower heel.'),
  ('named/juniper/pivot-v2.png','5ab665038263f02155271292c5b89762a96fa42297680aef69165f65599b877d',2172,724,'cable judo flip','0174','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 18a8c615-1488-4245-86ed-78fe4d4ab374

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Drehzug mit Fußdrehung am Kabel
Summary: Hüfte und Brustkorb gemeinsam drehen
Purpose: Hüfte und Brustkorb gemeinsam drehen
Setup: Im Schrittstand seitlich vor der Rolle auf Brusthöhe beide Seilenden vor der Brust halten.
Starting position: Im Schrittstand seitlich vor der Rolle auf Brusthöhe beide Seilenden vor der Brust halten.
Ordered execution: 1. Im Schrittstand seitlich vor der Rolle auf Brusthöhe beide Seilenden vor der Brust halten.
2. Mit wenig Zug vom Gerät wegdrehen und die hintere Ferse mitdrehen lassen während beide Hände nach vorn wandern.
3. Langsam in den Schrittstand zurückkehren und erst bei entlastetem Seil die Seite wechseln.
Finish and reset: Langsam in den Schrittstand zurückkehren und erst bei entlastetem Seil die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie und Fuß folgen derselben Richtung; Erst nach freier Drehprobe unter direkter Aufsicht üben und bei blockiertem Fuß stoppen
Quality criteria: Knie und Fuß folgen derselben Richtung. Erst nach freier Drehprobe unter direkter Aufsicht üben und bei blockiertem Fuß stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Knie und Fuß folgen derselben Richtung. Nur die Fußdrehung ohne Zug üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach freier Drehprobe unter direkter Aufsicht üben und bei blockiertem Fuß stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach freier Drehprobe unter direkter Aufsicht üben und bei blockiertem Fuß stoppen.
Fallback: Nur die Fußdrehung ohne Zug üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cable pivot with forward reach
Summary: Turn the hips and rib cage together
Purpose: Turn the hips and rib cage together
Setup: Stand staggered side on to a chest-height pulley holding the rope ends near the chest.
Starting position: Stand staggered side on to a chest-height pulley holding the rope ends near the chest.
Ordered execution: 1. Stand staggered side on to a chest-height pulley holding the rope ends near the chest.
2. With light tension turn away from the pulley pivoting on the rear forefoot as both hands reach forward.
3. Return slowly to the split stance and unload before switching sides.
Finish and reset: Return slowly to the split stance and unload before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Turn the knee and foot together; Rehearse the pivot freely under direct supervision and stop if a foot sticks
Quality criteria: Turn the knee and foot together. Rehearse the pivot freely under direct supervision and stop if a foot sticks.
Common mistakes and corrections: Control is lost. → Turn the knee and foot together. Practice the foot pivot without resistance.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Rehearse the pivot freely under direct supervision and stop if a foot sticks.
Prerequisites: Understand the stop signal. Rehearse the pivot freely under direct supervision and stop if a foot sticks.
Fallback: Practice the foot pivot without resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter front. Staggered stance. Both hands hold short rope on left, rotate and reach right allowing rear heel to lift, then return. No throwing.
Important pose detail: Same foot positions in all three panels. The foot on the viewer RIGHT is always forward, bent knee. Foot on the viewer LEFT is always rear. Only the heel of this rear foot pivots up in middle frame. No steps or jumps. Show the pivot with a red curved arrow.'),
  ('named/juniper/rise-v1.png','ad5aae4ba5c7e67ddddfc0f71fb17cc45ca5c4239e60d689b9faac3db47e78a2',2172,724,'cable standing lift','0230','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5374fbd2-2e64-4219-98ce-82cc569bd279

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Diagonaler Kabelzug von der Hüfte zur Schulter
Summary: Eine aufsteigende Diagonale kontrollieren
Purpose: Eine aufsteigende Diagonale kontrollieren
Setup: Seitlich zur tiefen Rolle mit beiden Händen das Seil an der nahen Hüfte halten.
Starting position: Seitlich zur tiefen Rolle mit beiden Händen das Seil an der nahen Hüfte halten.
Ordered execution: 1. Seitlich zur tiefen Rolle mit beiden Händen das Seil an der nahen Hüfte halten.
2. Das Seil mit leicht gebeugten Armen zur gegenüberliegenden Schulter führen und Hüfte und hinteren Fuß mitdrehen.
3. Die gleiche Diagonale langsam absenken und nach dem Absetzen die Seite wechseln.
Finish and reset: Die gleiche Diagonale langsam absenken und nach dem Absetzen die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände enden auf Schulterhöhe; Nach freier Diagonalbewegung mit direkter Aufsicht bei kleinstem Zug üben und bei Schulterdruck stoppen
Quality criteria: Die Hände enden auf Schulterhöhe. Nach freier Diagonalbewegung mit direkter Aufsicht bei kleinstem Zug üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände enden auf Schulterhöhe. Nur bis Brusthöhe führen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach freier Diagonalbewegung mit direkter Aufsicht bei kleinstem Zug üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nach freier Diagonalbewegung mit direkter Aufsicht bei kleinstem Zug üben und bei Schulterdruck stoppen.
Fallback: Nur bis Brusthöhe führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal cable lift from hip to shoulder
Summary: Control an upward diagonal path
Purpose: Control an upward diagonal path
Setup: Stand sideways to a low pulley holding the rope with both hands at the near hip.
Starting position: Stand sideways to a low pulley holding the rope with both hands at the near hip.
Ordered execution: 1. Stand sideways to a low pulley holding the rope with both hands at the near hip.
2. With elbows soft lift toward the opposite shoulder allowing the hips and rear foot to pivot.
3. Lower slowly along the same diagonal and switch sides once unloaded.
Finish and reset: Lower slowly along the same diagonal and switch sides once unloaded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Finish with hands at shoulder height; Rehearse freely before using minimum tension with direct supervision and stop for shoulder pressure
Quality criteria: Finish with hands at shoulder height. Rehearse freely before using minimum tension with direct supervision and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Finish with hands at shoulder height. Lift only to chest height.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Rehearse freely before using minimum tension with direct supervision and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Rehearse freely before using minimum tension with direct supervision and stop for shoulder pressure.
Fallback: Lift only to chest height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Cable from low left, hands together at left hip, lift diagonally toward right shoulder then reverse.'),
  ('named/juniper/turn-v1.png','310c10410923fdb11aba95dc5b99f6d4fa73b56b132d3a31f2cdbec3001ffd08',2172,724,'cable twist','0243','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0b677d6-9c10-4ca7-b7fa-cc45f0858719

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kurze Rumpfdrehung im Stand am Kabel
Summary: Die Brustwirbelsäule bei ruhiger Hüfte drehen
Purpose: Die Brustwirbelsäule bei ruhiger Hüfte drehen
Setup: Seitlich zur mittleren Rolle breit stehen und das Seil mit beiden Händen vor dem Brustbein halten.
Starting position: Seitlich zur mittleren Rolle breit stehen und das Seil mit beiden Händen vor dem Brustbein halten.
Ordered execution: 1. Seitlich zur mittleren Rolle breit stehen und das Seil mit beiden Händen vor dem Brustbein halten.
2. Den Brustkorb mit beiden Händen wenige Grad vom Gerät wegdrehen.
3. Gebremst zur Mitte zurückkehren und den Griff vor dem Wechsel entlasten.
Finish and reset: Gebremst zur Mitte zurückkehren und den Griff vor dem Wechsel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt nach vorn gerichtet; Erst nach sicherem Halten gegen seitlichen Zug unter direkter Aufsicht üben und bei Ausweichen im Becken stoppen
Quality criteria: Das Becken bleibt nach vorn gerichtet. Erst nach sicherem Halten gegen seitlichen Zug unter direkter Aufsicht üben und bei Ausweichen im Becken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt nach vorn gerichtet. Die Mitte ohne Drehung halten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Halten gegen seitlichen Zug unter direkter Aufsicht üben und bei Ausweichen im Becken stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Halten gegen seitlichen Zug unter direkter Aufsicht üben und bei Ausweichen im Becken stoppen.
Fallback: Die Mitte ohne Drehung halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short standing cable rotation
Summary: Turn the upper trunk with quiet hips
Purpose: Turn the upper trunk with quiet hips
Setup: Stand wide side on to a mid-level pulley holding the rope with both hands in front of the sternum.
Starting position: Stand wide side on to a mid-level pulley holding the rope with both hands in front of the sternum.
Ordered execution: 1. Stand wide side on to a mid-level pulley holding the rope with both hands in front of the sternum.
2. Rotate the chest and hands a few degrees away from the machine.
3. Return slowly to center and unload before switching sides.
Finish and reset: Return slowly to center and unload before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis facing forward; First master a steady hold against side tension under direct supervision and stop for hip drift
Quality criteria: Keep the pelvis facing forward. First master a steady hold against side tension under direct supervision and stop for hip drift.
Common mistakes and corrections: Control is lost. → Keep the pelvis facing forward. Hold center without turning.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. First master a steady hold against side tension under direct supervision and stop for hip drift.
Prerequisites: Understand the stop signal. First master a steady hold against side tension under direct supervision and stop for hip drift.
Fallback: Hold center without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Wide stance. Rope from left at chest height. Hands together in center, turn upper trunk toward right, return center. Feet remain fixed.'),
  ('named/juniper/hold-v1.png','0f880b95e4eec0bd0cd5124fe183da5f0fb515e7e8430f2706b0170a342c3928',2172,724,'cable russian twists (on stability ball)','0211','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a6534106-5bf2-4e11-afe1-ed5d17113dcc

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seitlichem Kabelzug auf der Flachbank widerstehen
Summary: Den Rumpf im Sitz gegen Drehung stabilisieren
Purpose: Den Rumpf im Sitz gegen Drehung stabilisieren
Setup: Seitlich zur Rolle auf einer fixierten Flachbank sitzen und das Seil mit beiden Händen am Brustbein halten.
Starting position: Seitlich zur Rolle auf einer fixierten Flachbank sitzen und das Seil mit beiden Händen am Brustbein halten.
Ordered execution: 1. Seitlich zur Rolle auf einer fixierten Flachbank sitzen und das Seil mit beiden Händen am Brustbein halten.
2. Die Hände etwas nach vorn schieben und den Brustkorb mittig über dem Becken halten.
3. Die Hände zum Brustbein zurückholen und vor dem Seitenwechsel die Last absetzen.
Finish and reset: Die Hände zum Brustbein zurückholen und vor dem Seitenwechsel die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße drücken gleichmäßig in den Boden; Mit direkter Aufsicht und festem Sitz bei kleinstem Zug üben und bei Verdrehung stoppen
Quality criteria: Beide Füße drücken gleichmäßig in den Boden. Mit direkter Aufsicht und festem Sitz bei kleinstem Zug üben und bei Verdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße drücken gleichmäßig in den Boden. Die Hände an der Brust halten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Mit direkter Aufsicht und festem Sitz bei kleinstem Zug üben und bei Verdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Mit direkter Aufsicht und festem Sitz bei kleinstem Zug üben und bei Verdrehung stoppen.
Fallback: Die Hände an der Brust halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated cable anti-rotation press on a flat bench
Summary: Resist rotation in a stable seat
Purpose: Resist rotation in a stable seat
Setup: Sit on a secured flat bench side on to the pulley holding the rope with both hands at the sternum.
Starting position: Sit on a secured flat bench side on to the pulley holding the rope with both hands at the sternum.
Ordered execution: 1. Sit on a secured flat bench side on to the pulley holding the rope with both hands at the sternum.
2. Press the hands slightly forward keeping the chest centered over the pelvis.
3. Return the hands to the sternum and park the load before changing sides.
Finish and reset: Return the hands to the sternum and park the load before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press both feet evenly into the floor; Use direct supervision with a stable seat at minimum tension and stop for twisting
Quality criteria: Press both feet evenly into the floor. Use direct supervision with a stable seat at minimum tension and stop for twisting.
Common mistakes and corrections: Control is lost. → Press both feet evenly into the floor. Keep hands against the chest.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a stable seat at minimum tension and stop for twisting.
Prerequisites: Understand the stop signal. Use direct supervision with a stable seat at minimum tension and stop for twisting.
Fallback: Keep hands against the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter view. Sit tall facing forward on fixed flat bench. Cable from left at chest height. Hands together at sternum, reach forward without rotating torso, return to chest.'),
  ('named/juniper/seated-v1.png','ec7f699e270134914f03691073625c03140d386dff6bcf3f3bc58400a180bf9f',2172,724,'cable seated twist','2399','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f01b742a-f225-4ad2-9c0c-068077357fa5

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rotieren / Rotate

German exercise reference
Name: Kurze Drehung am Kabel im Gerätesitz
Summary: Den Brustkorb bei festem Sitz drehen
Purpose: Den Brustkorb bei festem Sitz drehen
Setup: Im festen Gerätesitz seitlich zur mittleren Rolle die Füße aufstellen und das Seil mit beiden Händen vor der Brust halten.
Starting position: Im festen Gerätesitz seitlich zur mittleren Rolle die Füße aufstellen und das Seil mit beiden Händen vor der Brust halten.
Ordered execution: 1. Im festen Gerätesitz seitlich zur mittleren Rolle die Füße aufstellen und das Seil mit beiden Händen vor der Brust halten.
2. Den Brustkorb mit den Händen ein kleines Stück vom Kabel wegdrehen.
3. Zur Mitte zurückdrehen und vor dem Wechsel das Gewicht absetzen.
Finish and reset: Zur Mitte zurückdrehen und vor dem Wechsel das Gewicht absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeinhöcker bleiben belastet; Nach sicherem Sitz gegen leichten Zug mit direkter Aufsicht üben und bei Beckenbewegung stoppen
Quality criteria: Beide Sitzbeinhöcker bleiben belastet. Nach sicherem Sitz gegen leichten Zug mit direkter Aufsicht üben und bei Beckenbewegung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeinhöcker bleiben belastet. Nur die Mitte halten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach sicherem Sitz gegen leichten Zug mit direkter Aufsicht üben und bei Beckenbewegung stoppen.
Prerequisites: Stoppsignal verstehen. Nach sicherem Sitz gegen leichten Zug mit direkter Aufsicht üben und bei Beckenbewegung stoppen.
Fallback: Nur die Mitte halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short seated cable station twist
Summary: Turn the chest from a stable seat
Purpose: Turn the chest from a stable seat
Setup: Sit on the built-in seat side on to the mid pulley with feet planted and both hands holding the rope in front of the chest.
Starting position: Sit on the built-in seat side on to the mid pulley with feet planted and both hands holding the rope in front of the chest.
Ordered execution: 1. Sit on the built-in seat side on to the mid pulley with feet planted and both hands holding the rope in front of the chest.
2. Rotate the chest and hands a short way away from the pulley.
3. Turn back to center and park the load before changing sides.
Finish and reset: Turn back to center and park the load before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both sitting bones weighted; Require a steady seat against light tension with direct supervision and stop for pelvic motion
Quality criteria: Keep both sitting bones weighted. Require a steady seat against light tension with direct supervision and stop for pelvic motion.
Common mistakes and corrections: Control is lost. → Keep both sitting bones weighted. Hold center only.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require a steady seat against light tension with direct supervision and stop for pelvic motion.
Prerequisites: Understand the stop signal. Require a steady seat against light tension with direct supervision and stop for pelvic motion.
Fallback: Hold center only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view seated on integrated bench. Cable from left, hands together center, turn shoulders and hands slightly to right then return center. Hips held still.'),
  ('named/juniper/side-v1.png','135693fc1a329348ef9db864f48d2a690226e911b142676d3cfc783dcd289473',2172,724,'cable side bend','0222','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 75afa35b-202e-401f-b682-eade59a418d5

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seitneigung zur Griffseite am tiefen Kabel
Summary: Aus kleiner Seitneigung aufrichten
Purpose: Aus kleiner Seitneigung aufrichten
Setup: Seitlich zur tiefen Rolle stehen und den Einzelgriff mit der nahen Hand neben dem Oberschenkel halten.
Starting position: Seitlich zur tiefen Rolle stehen und den Einzelgriff mit der nahen Hand neben dem Oberschenkel halten.
Ordered execution: 1. Seitlich zur tiefen Rolle stehen und den Einzelgriff mit der nahen Hand neben dem Oberschenkel halten.
2. Den Griff durch eine kleine Neigung zur Rolle am Oberschenkel abwärts führen.
3. Den Rumpf bis zur Mitte aufrichten und vor dem Wechsel den Zug lösen.
Finish and reset: Den Rumpf bis zur Mitte aufrichten und vor dem Wechsel den Zug lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern zeigen nach vorn; Nach freier Seitneigung mit direkter Aufsicht und geringem Zug üben und bei Rückenbeschwerden stoppen
Quality criteria: Beide Schultern zeigen nach vorn. Nach freier Seitneigung mit direkter Aufsicht und geringem Zug üben und bei Rückenbeschwerden stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern zeigen nach vorn. Nur den aufrechten Stand halten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach freier Seitneigung mit direkter Aufsicht und geringem Zug üben und bei Rückenbeschwerden stoppen.
Prerequisites: Stoppsignal verstehen. Nach freier Seitneigung mit direkter Aufsicht und geringem Zug üben und bei Rückenbeschwerden stoppen.
Fallback: Nur den aufrechten Stand halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Near-hand low cable side bend
Summary: Rise from a small side bend
Purpose: Rise from a small side bend
Setup: Stand side on to a low pulley holding the handle in the near hand beside the thigh.
Starting position: Stand side on to a low pulley holding the handle in the near hand beside the thigh.
Ordered execution: 1. Stand side on to a low pulley holding the handle in the near hand beside the thigh.
2. Incline slightly toward the pulley sliding the handle down the thigh.
3. Rise back to center and release tension before switching sides.
Finish and reset: Rise back to center and release tension before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders facing forward; Rehearse unloaded before using light tension with direct supervision and stop for back discomfort
Quality criteria: Keep both shoulders facing forward. Rehearse unloaded before using light tension with direct supervision and stop for back discomfort.
Common mistakes and corrections: Control is lost. → Keep both shoulders facing forward. Hold upright only.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Rehearse unloaded before using light tension with direct supervision and stop for back discomfort.
Prerequisites: Understand the stop signal. Rehearse unloaded before using light tension with direct supervision and stop for back discomfort.
Fallback: Hold upright only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, low tower on viewer left. Hand nearest tower holds handle at thigh, lean slightly toward tower then upright. Other hand stays on hip.'),
  ('named/juniper/bend-v1.png','21e1a5d75695e3c8cdee68aae502df0a8518adcaffa6da92baae6938f478cb02',2172,724,'cable side crunch','0223','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 35fde66a-6ac8-434f-aadb-197bb006267e

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seitlicher Rumpfzug mit entfernter Hand am Kabel
Summary: Den Rumpf gegen seitlichen Zug verkürzen
Purpose: Den Rumpf gegen seitlichen Zug verkürzen
Setup: Seitlich zur tiefen Rolle breit stehen und den Griff mit der fernen Hand vor der Hüfte halten.
Starting position: Seitlich zur tiefen Rolle breit stehen und den Griff mit der fernen Hand vor der Hüfte halten.
Ordered execution: 1. Seitlich zur tiefen Rolle breit stehen und den Griff mit der fernen Hand vor der Hüfte halten.
2. Die fernen Rippen leicht zum gleichseitigen Beckenkamm führen und das Kabel frei vor dem Körper lassen.
3. Kontrolliert aufrichten und vor dem Wechsel die Last absetzen.
Finish and reset: Kontrolliert aufrichten und vor dem Wechsel die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte bleibt mittig über den Füßen; Unter direkter Aufsicht erst mit freier Kabelbahn und minimaler Last üben und bei Beinkontakt stoppen
Quality criteria: Die Hüfte bleibt mittig über den Füßen. Unter direkter Aufsicht erst mit freier Kabelbahn und minimaler Last üben und bei Beinkontakt stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte bleibt mittig über den Füßen. Ohne Zug zur Seite neigen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst mit freier Kabelbahn und minimaler Last üben und bei Beinkontakt stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst mit freier Kabelbahn und minimaler Last üben und bei Beinkontakt stoppen.
Fallback: Ohne Zug zur Seite neigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Far-hand low cable side crunch
Summary: Shorten one side of the trunk against lateral tension
Purpose: Shorten one side of the trunk against lateral tension
Setup: Stand wide side on to a low pulley holding the handle in the far hand in front of the hip.
Starting position: Stand wide side on to a low pulley holding the handle in the far hand in front of the hip.
Ordered execution: 1. Stand wide side on to a low pulley holding the handle in the far hand in front of the hip.
2. Draw the far ribs slightly toward the same hip keeping the cable clear in front of the body.
3. Rise under control and park the load before changing sides.
Finish and reset: Rise under control and park the load before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Center the hips over the feet; Require a clear cable path under direct supervision with minimum load and stop for leg contact
Quality criteria: Center the hips over the feet. Require a clear cable path under direct supervision with minimum load and stop for leg contact.
Common mistakes and corrections: Control is lost. → Center the hips over the feet. Bend sideways without tension.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require a clear cable path under direct supervision with minimum load and stop for leg contact.
Prerequisites: Understand the stop signal. Require a clear cable path under direct supervision with minimum load and stop for leg contact.
Fallback: Bend sideways without tension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, low tower on viewer left. Far hand on viewer right holds handle against front of right thigh throughout. Diagonal cable in front of thighs. Lean a little AWAY from machine then upright.'),
  ('named/juniper/kneel-v1.png','d3a69a152fa46dbb2da65bd54a1d433f9133b303c9b40aa616a9153551652e25',2172,724,'cable kneeling crunch','0175','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 44b45df1-8e16-46db-b7ad-96e7385b8250

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzer Seilcrunch im hohen Kniestand
Summary: Im Kniestand die Rippen zum Becken führen
Purpose: Im Kniestand die Rippen zum Becken führen
Setup: Auf einer Matte mit dem Rücken zur hohen Rolle knien und die Seilenden neben den Schultern halten.
Starting position: Auf einer Matte mit dem Rücken zur hohen Rolle knien und die Seilenden neben den Schultern halten.
Ordered execution: 1. Auf einer Matte mit dem Rücken zur hohen Rolle knien und die Seilenden neben den Schultern halten.
2. Mit ruhiger Hüfte ausatmen und die unteren Rippen leicht zum Becken rollen.
3. Langsam in den hohen Kniestand zurückkehren und das Seil gesichert abgeben.
Finish and reset: Langsam in den hohen Kniestand zurückkehren und das Seil gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt frei; Erst nach stabilem Kniestand unter direkter Aufsicht mit leichtem Zug üben und bei Kniedruck stoppen
Quality criteria: Der Nacken bleibt frei. Erst nach stabilem Kniestand unter direkter Aufsicht mit leichtem Zug üben und bei Kniedruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt frei. Die Bewegung ohne Seil üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Kniestand unter direkter Aufsicht mit leichtem Zug üben und bei Kniedruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Kniestand unter direkter Aufsicht mit leichtem Zug üben und bei Kniedruck stoppen.
Fallback: Die Bewegung ohne Seil üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall-kneeling rope crunch
Summary: Draw the ribs toward the pelvis while kneeling
Purpose: Draw the ribs toward the pelvis while kneeling
Setup: Kneel tall on a mat facing away from the high pulley holding the rope ends beside the shoulders.
Starting position: Kneel tall on a mat facing away from the high pulley holding the rope ends beside the shoulders.
Ordered execution: 1. Kneel tall on a mat facing away from the high pulley holding the rope ends beside the shoulders.
2. Exhale with steady hips and curl the lower ribs slightly toward the pelvis.
3. Return slowly to tall kneeling and hand off the rope securely.
Finish and reset: Return slowly to tall kneeling and hand off the rope securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck clear; Master stable kneeling before using light tension under direct supervision and stop for knee pressure
Quality criteria: Keep the neck clear. Master stable kneeling before using light tension under direct supervision and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep the neck clear. Practice without the rope.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Master stable kneeling before using light tension under direct supervision and stop for knee pressure.
Prerequisites: Understand the stop signal. Master stable kneeling before using light tension under direct supervision and stop for knee pressure.
Fallback: Practice without the rope
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Facing away from high pulley kneeling upright on mat, small abdominal curl, return upright. Hands stay beside shoulders.'),
  ('named/juniper/sit-v1.png','d3805cecc44caf083df831b902d7c334aa657a8cd834f287c1e76efa6c777e2f',2172,724,'cable seated crunch','0212','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 62eeeca3-1bef-4f18-8c65-b3aab7c7861e

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seilcrunch im festen Gerätesitz
Summary: Den Bauch im gestützten Sitz anspannen
Purpose: Den Bauch im gestützten Sitz anspannen
Setup: Im Gerätesitz mit dem Rücken zur hohen Rolle beide Füße aufstellen und die Seilenden neben den Schultern halten.
Starting position: Im Gerätesitz mit dem Rücken zur hohen Rolle beide Füße aufstellen und die Seilenden neben den Schultern halten.
Ordered execution: 1. Im Gerätesitz mit dem Rücken zur hohen Rolle beide Füße aufstellen und die Seilenden neben den Schultern halten.
2. Den Brustkorb leicht nach vorn einrollen ohne an den Seilenden zu ziehen.
3. Langsam wieder aufrichten und das Seil gesichert abgeben.
Finish and reset: Langsam wieder aufrichten und das Seil gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben am Boden; Nur nach stabiler Sitzprobe unter direkter Aufsicht mit leichtem Zug üben und bei Nackendruck stoppen
Quality criteria: Die Füße bleiben am Boden. Nur nach stabiler Sitzprobe unter direkter Aufsicht mit leichtem Zug üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben am Boden. Das Einrollen ohne Zug üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabiler Sitzprobe unter direkter Aufsicht mit leichtem Zug üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach stabiler Sitzprobe unter direkter Aufsicht mit leichtem Zug üben und bei Nackendruck stoppen.
Fallback: Das Einrollen ohne Zug üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated high rope crunch
Summary: Engage the abdominals from a stable seat
Purpose: Engage the abdominals from a stable seat
Setup: Sit on the built-in seat facing away from the high pulley with feet planted and rope ends beside the shoulders.
Starting position: Sit on the built-in seat facing away from the high pulley with feet planted and rope ends beside the shoulders.
Ordered execution: 1. Sit on the built-in seat facing away from the high pulley with feet planted and rope ends beside the shoulders.
2. Curl the chest slightly forward without pulling with the arms.
3. Sit back up slowly and hand off the rope securely.
Finish and reset: Sit back up slowly and hand off the rope securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet on the floor; Require a stable trial sit before adding light tension under direct supervision and stop for neck pressure
Quality criteria: Keep feet on the floor. Require a stable trial sit before adding light tension under direct supervision and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep feet on the floor. Practice curling without tension.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require a stable trial sit before adding light tension under direct supervision and stop for neck pressure.
Prerequisites: Understand the stop signal. Require a stable trial sit before adding light tension under direct supervision and stop for neck pressure.
Fallback: Practice curling without tension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Seated facing away from high pulley, feet on floor. Sit tall, curl forward slightly, return. Hands beside shoulders.'),
  ('named/juniper/high-v1.png','8d45d52b743a875452c66632cb417d77f5ba42f8a0ad3404588033d814cb4a72',2172,724,'cable standing crunch','0226','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 472335ce-eb14-4945-97e5-7a36945eb1be

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Stehender Crunch mit kurzer Stange am hohen Kabel
Summary: Den Brustkorb gegen Zug von oben einrollen
Purpose: Den Brustkorb gegen Zug von oben einrollen
Setup: Mit Blick zur hohen Rolle stabil stehen und die kurze Stange mit beiden Händen vor dem oberen Brustkorb übernehmen.
Starting position: Mit Blick zur hohen Rolle stabil stehen und die kurze Stange mit beiden Händen vor dem oberen Brustkorb übernehmen.
Ordered execution: 1. Mit Blick zur hohen Rolle stabil stehen und die kurze Stange mit beiden Händen vor dem oberen Brustkorb übernehmen.
2. Mit weichen Knien und ruhigen Armen die Rippen leicht zum Becken führen.
3. Den Rumpf langsam aufrichten und die Stange kontrolliert abgeben.
Finish and reset: Den Rumpf langsam aufrichten und die Stange kontrolliert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt vor dem Körper; Nur mit direkter Aufsicht und sicherer Griffübergabe bei geringer Last üben und bei Griffverlust sofort abbrechen
Quality criteria: Die Stange bleibt vor dem Körper. Nur mit direkter Aufsicht und sicherer Griffübergabe bei geringer Last üben und bei Griffverlust sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt vor dem Körper. Ohne Stange einrollen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Aufsicht und sicherer Griffübergabe bei geringer Last üben und bei Griffverlust sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Aufsicht und sicherer Griffübergabe bei geringer Last üben und bei Griffverlust sofort abbrechen.
Fallback: Ohne Stange einrollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing high cable crunch with a short bar
Summary: Curl the chest against upward resistance
Purpose: Curl the chest against upward resistance
Setup: Stand firmly facing the high pulley receiving the short bar with both hands in front of the upper chest.
Starting position: Stand firmly facing the high pulley receiving the short bar with both hands in front of the upper chest.
Ordered execution: 1. Stand firmly facing the high pulley receiving the short bar with both hands in front of the upper chest.
2. With soft knees and still arms draw the ribs slightly toward the pelvis.
3. Rise slowly and hand off the bar under control.
Finish and reset: Rise slowly and hand off the bar under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar in front of the body; Require direct supervision with a secure handoff at low resistance and stop immediately for a slipping grip
Quality criteria: Keep the bar in front of the body. Require direct supervision with a secure handoff at low resistance and stop immediately for a slipping grip.
Common mistakes and corrections: Control is lost. → Keep the bar in front of the body. Curl without the bar.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a secure handoff at low resistance and stop immediately for a slipping grip.
Prerequisites: Understand the stop signal. Require direct supervision with a secure handoff at low resistance and stop immediately for a slipping grip.
Fallback: Curl without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view facing high pulley. Both hands hold short straight bar close in front of upper chest throughout. Stand tall, round upper trunk slightly forward, stand tall.'),
  ('named/juniper/press-v1.png','27b601b72f8a7bc9e1806e2de595c45a62cf5456b0be2b2f7113ae247143b72c',2149,732,'cable standing crunch (with rope attachment)','0874','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1bfbb427-a81e-4cbf-bb0c-78b27a68dc7e

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seilcrunch im Schrittstand mit Zug von hinten
Summary: Den Bauch im Schrittstand gegen rückwärtigen Zug einsetzen
Purpose: Den Bauch im Schrittstand gegen rückwärtigen Zug einsetzen
Setup: Mit dem Rücken zur brusthohen Rolle einen kurzen Schrittstand einnehmen und die Seilenden neben den Schultern halten.
Starting position: Mit dem Rücken zur brusthohen Rolle einen kurzen Schrittstand einnehmen und die Seilenden neben den Schultern halten.
Ordered execution: 1. Mit dem Rücken zur brusthohen Rolle einen kurzen Schrittstand einnehmen und die Seilenden neben den Schultern halten.
2. Die unteren Rippen bei ruhiger Hüfte leicht nach vorn einrollen.
3. Langsam aufrichten und das Seil vor dem Fußwechsel gesichert abgeben.
Finish and reset: Langsam aufrichten und das Seil vor dem Fußwechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße bleiben fest am Boden; Erst nach sicherem Schrittstand mit direkter Aufsicht und leichtem Zug üben und bei Rücklage stoppen
Quality criteria: Beide Füße bleiben fest am Boden. Erst nach sicherem Schrittstand mit direkter Aufsicht und leichtem Zug üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße bleiben fest am Boden. Ohne Zug beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Schrittstand mit direkter Aufsicht und leichtem Zug üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Schrittstand mit direkter Aufsicht und leichtem Zug üben und bei Rücklage stoppen.
Fallback: Ohne Zug beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split-stance rope crunch with rear tension
Summary: Engage the abdominals against a rearward pull
Purpose: Engage the abdominals against a rearward pull
Setup: Stand in a short split stance facing away from a chest-height pulley holding the rope ends beside the shoulders.
Starting position: Stand in a short split stance facing away from a chest-height pulley holding the rope ends beside the shoulders.
Ordered execution: 1. Stand in a short split stance facing away from a chest-height pulley holding the rope ends beside the shoulders.
2. Curl the lower ribs slightly forward while the hips stay still.
3. Rise slowly and hand off the rope securely before switching the feet.
Finish and reset: Rise slowly and hand off the rope securely before switching the feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet firmly planted; Require a steady split stance under direct supervision with light tension and stop for backward lean
Quality criteria: Keep both feet firmly planted. Require a steady split stance under direct supervision with light tension and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep both feet firmly planted. Begin unloaded.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require a steady split stance under direct supervision with light tension and stop for backward lean.
Prerequisites: Understand the stop signal. Require a steady split stance under direct supervision with light tension and stop for backward lean.
Fallback: Begin unloaded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Face away from chest high pulley. Short split stance, rope ends at shoulders. Stand tall, short forward curl, stand tall.'),
  ('named/juniper/tuck-v1.png','35214ba5d600b6f5c5e3fc7325b48805a0827b1fd71bd9f52822a24405df0af9',2172,724,'cable tuck reverse crunch','0242','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 20f3a7ab-dce3-4279-b407-4d8060c2b502

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Umgekehrter Crunch mit ruhigem Seilhalt
Summary: Das Becken bei ruhigen Armen einrollen
Purpose: Das Becken bei ruhigen Armen einrollen
Setup: Auf der Matte in Rückenlage mit dem Kopf zur tiefen Rolle die Seilenden über der Brust halten und die Knie angewinkelt anheben.
Starting position: Auf der Matte in Rückenlage mit dem Kopf zur tiefen Rolle die Seilenden über der Brust halten und die Knie angewinkelt anheben.
Ordered execution: 1. Auf der Matte in Rückenlage mit dem Kopf zur tiefen Rolle die Seilenden über der Brust halten und die Knie angewinkelt anheben.
2. Die Knie etwas zur Brust ziehen und das Becken wenige Zentimeter einrollen.
3. Das Becken langsam auflegen und die Füße vor der gesicherten Seilabgabe abstellen.
Finish and reset: Das Becken langsam auflegen und die Füße vor der gesicherten Seilabgabe abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Schultern bleiben auf der Matte; Nach sicherem Beckenrollen ohne Last mit direkter Aufsicht und freier Seilbahn üben und bei Zug am Kopf stoppen
Quality criteria: Kopf und Schultern bleiben auf der Matte. Nach sicherem Beckenrollen ohne Last mit direkter Aufsicht und freier Seilbahn üben und bei Zug am Kopf stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Schultern bleiben auf der Matte. Die Füße aufgestellt lassen und das Becken kippen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nach sicherem Beckenrollen ohne Last mit direkter Aufsicht und freier Seilbahn üben und bei Zug am Kopf stoppen.
Prerequisites: Stoppsignal verstehen. Nach sicherem Beckenrollen ohne Last mit direkter Aufsicht und freier Seilbahn üben und bei Zug am Kopf stoppen.
Fallback: Die Füße aufgestellt lassen und das Becken kippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse crunch with a steady cable hold
Summary: Curl the pelvis with quiet arms
Purpose: Curl the pelvis with quiet arms
Setup: Lie face up on a mat with the head toward the low pulley holding the rope ends above the chest and lifting the bent knees.
Starting position: Lie face up on a mat with the head toward the low pulley holding the rope ends above the chest and lifting the bent knees.
Ordered execution: 1. Lie face up on a mat with the head toward the low pulley holding the rope ends above the chest and lifting the bent knees.
2. Draw the knees slightly toward the chest and curl the pelvis a few centimeters up.
3. Set the pelvis down slowly and plant the feet before handing off the rope securely.
Finish and reset: Set the pelvis down slowly and plant the feet before handing off the rope securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head and shoulders on the mat; Master unloaded pelvic curls before working under direct supervision with a clear rope path and stop for tension at the head
Quality criteria: Keep the head and shoulders on the mat. Master unloaded pelvic curls before working under direct supervision with a clear rope path and stop for tension at the head.
Common mistakes and corrections: Control is lost. → Keep the head and shoulders on the mat. Tilt the pelvis with feet planted.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Master unloaded pelvic curls before working under direct supervision with a clear rope path and stop for tension at the head.
Prerequisites: Understand the stop signal. Master unloaded pelvic curls before working under direct supervision with a clear rope path and stop for tension at the head.
Fallback: Tilt the pelvis with feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Supine on mat with head near low pulley, hands hold rope over chest. Knees bent at right angles above hips, then small inward knee tuck lifting hips, then feet down. Head rests on mat throughout.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (138,'gym_cable_core');

COMMIT;
