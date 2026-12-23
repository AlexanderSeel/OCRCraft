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
  ('barbell alternate biceps curl','74cb86095f1dae987588bb65597f9a958581a80937bcde18d80cbfdc5c29e1ea','0023','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell bent arm pullover - powerful variation','7304d8bddf9ced797d6e0d05fb2b0fad1c02e367db08a82a519936a20035a685','EnPivTL','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell biceps curl (with arm blaster)','c54c760e53ac8e20494e246981ff76dec9b7d1cf1dae3fb35fb70bb3e585bdb6','2407','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell curl','9a446828d6bce084c6fc7e7e3525fbf58f96f790fc18bc1c7277a13689adc5ab','0031','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell drag curl','94f238ca352b97a003ae897b030c988c5a93abb36b107490a656576b109967ae','0038','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell jm bench press','3926f4732f4d1c4dc563d554821f6a93e9448c21b818c711e8730b3763b65afd','0052','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lying close-grip press','349aac33677d729b5f9f756427488e5f6e45f00da19c9e0da34d960a882496c8','0055','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lying close-grip triceps extension','7e559a671f7ab5b6bb90b83dc5bf8947c8c3645c6e4163f8b1b4e6911abcd458','0056','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lying triceps extension','2bc08d7f17c7cc4224eeee4af3228acad539e7a265aa73c1c785a0abf51284aa','0057','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell lying triceps extension skull crusher','e8afd3fa3129883a2347bade923e36361f6d91d70bb5a595df85fef51dfeeb2d','0060','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell palms down wrist curl over a bench','ae2746fbb47a0d835eb6653eba038c0d1d03d1182c2b6be277e792c42af5fb4e','1411','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell palms up wrist curl over a bench','7d4712277ad50e4e92304a1026487797e85c8c03844f5a865f920a91c50f98f7','1412','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell pullover','293a19c33c7b563ff399b96a591913d7402c69b0c11a8936ecb7c985d741e886','0073','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell reverse curl','2a599b0c66df4497948981652251c986aa7bfc96279b592fdc473c1676d39845','0080','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell reverse grip skullcrusher','6367c22a735363e363a092b57be0dbcdb5bb60cb59bbd58e4daa1988e637172a','1721','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated close grip behind neck triceps extension','4f63687e3994f021f285df7f867e86696d4f5762666f5cf4a91a57103a4a6f1b','1718','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated close-grip concentration curl','fbd9091ef3f8aa30768f1b4e9e819936c382cde474cdb4950cdfc31273338c6c','0089','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell seated overhead triceps extension','bc53b8ae25252439ad049676dc3aa5681fcfffc050ad466b2c252e15b5069366','0092','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing back wrist curl','e1412674a61ce6eaa6f30c879439f5997fe9adc1c2efebccc3b3194775e07ec4','0104','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing close grip curl','72d2fbe9445607fafbd99490ddd6a0544581ede386fa4d2450b48813032e2dda','0106','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing concentration curl','f4c9d93356335c2076cefb2d072d8da2f7c69d780d70646ed7ffe7474094bdf9','2414','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing overhead triceps extension','6db806a102e73fb02d5c23457fc89a931e53f16453487ec18fc16f949e8b2382','0109','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing reverse grip curl resistance','692ec4fb822bb6b0682820966f3952b0d0b9444dd04c1b77c9a454d0cf22961c','0110','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell standing wide-grip curl','422d4a400f4b252fdc25dc76ca1bbfde7b1b4984d34ac46faab8c8147d9b8d79','0113','external-barbell',NULL,'approved','sandbag','low'),
  ('complete style ez bar lying close grip triceps extension behind head','c5da191a895607bd5dca57bca004e8088e2d4484712effaa982318167ef6ca8f','1748','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('dynamic style barbell lying back of the head tricep extension','fdc5142127da6350e050542677672966e732ce17e603a666370c8a6138e5d4c3','1720','external-barbell',NULL,'approved','sandbag','low'),
  ('ez bar french press on exercise ball','2f49dc7832aa095d7c913d6751d248167f9fe89c6f0d1b168945ff7843f17ad9','1747','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez bar lying bent arms pullover','896b3239a7d644d953d06146dbed2dbb350d0214438edab09f45dd221e04edf9','3010','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez bar seated close grip concentration curl','86667ecd2b75a39a7b062164da5d7449d097a2bc0820d12f7255df6072a32058','1682','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez bar standing french press','a5b468ff9021927c48d548b86a7228924938abfaae950f45bece6712a6ede082','1749','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell curl','850753b88c462156dfac82b62041737f03549deb2eddc5c8443bde3e5543db0e','0447','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell jm bench press','6af4ff941bac423298632f8ef4480a305f3628b85c0e540227843ca1c337cca5','0450','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell reverse grip curl','edddd0adf0c1ec492f74fe601350524fed6b672d312056b80f5fd9254c446952','0451','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell seated curls','c4225c17bd2643632217c5af65c25427f9a68d7c059d38677b42ac1e512a6c6b','1458','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez barbell seated triceps extension','92a913c7712f2dac308e339eebdd973f8d5cf67d5f7d5e3b537cc3052ec7dfb3','0453','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez-bar biceps curl (with arm blaster)','bf2fa11443dbeb67e8ef9dfd61bf33a3249c2e3986b4c205b544d0dc1a455d07','2404','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez-bar close-grip bench press','75f64224a739933176834e96fbe58611a3aaced8511abf6a446b258dfb333fa4','2432','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('ez-barbell standing wide grip biceps curl','a3ff6b79bf8b815ff8490d880d7b9f9cf90bc0138fdb44608561990dc3db0f2c','2741','external-ez-barbell',NULL,'approved','resistance-band','low'),
  ('finger curls','16ee6d174d84cd10fea588af06c7c907577cdbc89cc47315d982fbb4956a7011','0455','external-barbell',NULL,'approved','sandbag','low'),
  ('olympic barbell hammer curl','91544118bdadca4d3b43b1aafd5cd9fdee85018e9814c0373ee19a88393ca49b','0636','external-olympic-barbell',NULL,'approved','sandbag','low'),
  ('olympic barbell triceps extension','53b2223bc355e6b19be670065294d481ae0e66f966953c26f1fae8a42a979042','0637','external-olympic-barbell',NULL,'approved','sandbag','low')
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
  ('barbell reverse wrist curl - prone variation','b4b27f038f98d758c09aff756fb0ecbcc79ba0deeaa715b7e2999a3b13d6fd87',NULL,16,'box,external-barbell'),
  ('dumbbell alternate biceps curl (with arm blaster)','7c10830513a43a948a809eff025662c57fb04c307c5317444c03ab4ef59365bd',NULL,14,'external-dumbbell'),
  ('dumbbell standing one arm concentration curl','e69fc873c0be2521af801b37a2399c376077e544cfd4c8e19ae34bab28c0cde0',NULL,16,'external-dumbbell')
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
  ('barbell curl','barbell standing reverse grip curl resistance','Beide Anleitungen nennen ausdrücklich den Untergriff. Das Wort Reverse im Titel ist durch die Schritte nicht belegt.'),
  ('barbell lying triceps extension','barbell lying triceps extension skull crusher','Der Obergriff und das isolierte Beugen und Strecken in Rückenlage stimmen überein. Kein eigenes Bewegungsmerkmal in der zweiten Anleitung.'),
  ('ez barbell curl','ez barbell reverse grip curl','Beide Schrittfolgen nennen den Untergriff an der SZ-Stange und die körpernahe Oberarmposition trotz des widersprüchlichen Titels.'),
  ('barbell reverse grip skullcrusher','barbell lying close-grip triceps extension','Die Handflächen zeigen im schulterbreiten Griff zum Gesicht. Beide Vorlagen beschreiben dasselbe Ellenbogenstrecken in Rückenlage.'),
  ('barbell reverse wrist curl - prone variation','barbell palms down wrist curl over a bench','Die Unterarme liegen laut Schritten auf den Oberschenkeln auf. Beide Anleitungen beschreiben das Strecken der Handgelenke im Obergriff.'),
  ('dumbbell alternate biceps curl (with arm blaster)','barbell alternate biceps curl','Im Wechsel eine Hantel je Hand anheben. Die unplausible Angabe einer Langhantel in jeder Hand wird durch die passende Kurzhantelübung ersetzt.'),
  ('dumbbell standing one arm concentration curl','barbell standing concentration curl','Einarmiger Untergriff im Stand mit der freien Hand am Oberschenkel. Für die beschriebene einseitige Ausführung ist bereits die Kurzhantelvariante vorhanden.')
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
  ('roll','0455','finger curls','16ee6d174d84cd10fea588af06c7c907577cdbc89cc47315d982fbb4956a7011',9,'warmup','skill','balance-agility','coordination,strength_endurance','brace','forearms-grip,upper-arms','bilateral','sagittal',1,'box,hand-towel','low','low','low'),
  ('wrists','0104','barbell standing back wrist curl','e1412674a61ce6eaa6f30c879439f5997fe9adc1c2efebccc3b3194775e07ec4',12,'main','skill','balance-agility','balance,coordination','brace','forearms-grip','bilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('palms','1412','barbell palms up wrist curl over a bench','7d4712277ad50e4e92304a1026487797e85c8c03844f5a865f920a91c50f98f7',14,'main','strength','grip-rig','grip,strength','brace','forearms-grip','bilateral','sagittal',1,'box,flat-bench,hand-towel','low','medium','low'),
  ('wall','2407','barbell biceps curl (with arm blaster)','c54c760e53ac8e20494e246981ff76dec9b7d1cf1dae3fb35fb70bb3e585bdb6',14,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'wall,hand-towel','low','medium','low'),
  ('wallangle','2404','ez-bar biceps curl (with arm blaster)','bf2fa11443dbeb67e8ef9dfd61bf33a3249c2e3986b4c205b544d0dc1a455d07',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'wall,external-ez-barbell','low','medium','low'),
  ('inner','0089','barbell seated close-grip concentration curl','fbd9091ef3f8aa30768f1b4e9e819936c382cde474cdb4950cdfc31273338c6c',16,'main','strength','strength','strength','pull,hinge','biceps,forearms-grip,core','bilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('inside','1682','ez bar seated close grip concentration curl','86667ecd2b75a39a7b062164da5d7449d097a2bc0820d12f7255df6072a32058',14,'main','strength','strength','strength','pull,hinge','biceps,forearms-grip,core','unilateral','sagittal',1,'box,soft-play-ball','low','medium','low'),
  ('thigh','1458','ez barbell seated curls','c4225c17bd2643632217c5af65c25427f9a68d7c059d38677b42ac1e512a6c6b',16,'main','strength','strength','strength','pull,hinge','biceps,forearms-grip,core','bilateral','sagittal',1,'box,external-ez-barbell','low','medium','low'),
  ('curl','0031','barbell curl','9a446828d6bce084c6fc7e7e3525fbf58f96f790fc18bc1c7277a13689adc5ab',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('drag','0038','barbell drag curl','94f238ca352b97a003ae897b030c988c5a93abb36b107490a656576b109967ae',16,'main','strength','strength','strength','pull','biceps,forearms-grip,rear-delts','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('reverse','0080','barbell reverse curl','2a599b0c66df4497948981652251c986aa7bfc96279b592fdc473c1676d39845',16,'main','strength','strength','strength','pull','forearms-grip,biceps','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('close','0106','barbell standing close grip curl','72d2fbe9445607fafbd99490ddd6a0544581ede386fa4d2450b48813032e2dda',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('wide','0113','barbell standing wide-grip curl','422d4a400f4b252fdc25dc76ca1bbfde7b1b4984d34ac46faab8c8147d9b8d79',16,'main','strength','strength','strength','pull','forearms-grip,biceps','bilateral','sagittal',1,'external-barbell','low','medium','low'),
  ('angled','0447','ez barbell curl','850753b88c462156dfac82b62041737f03549deb2eddc5c8443bde3e5543db0e',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-ez-barbell','low','medium','low'),
  ('wideangle','2741','ez-barbell standing wide grip biceps curl','a3ff6b79bf8b815ff8490d880d7b9f9cf90bc0138fdb44608561990dc3db0f2c',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-ez-barbell','low','medium','low'),
  ('olympic','0636','olympic barbell hammer curl','91544118bdadca4d3b43b1aafd5cd9fdee85018e9814c0373ee19a88393ca49b',18,'main','strength','strength','strength','pull,brace','forearms-grip,biceps,core','bilateral','sagittal',1,'external-olympic-barbell','low','high','low'),
  ('bent','EnPivTL','barbell bent arm pullover - powerful variation','7304d8bddf9ced797d6e0d05fb2b0fad1c02e367db08a82a519936a20035a685',14,'main','strength','strength','strength','pull,brace','lats,chest,shoulders,core','bilateral','sagittal',1,'flat-bench,hand-towel','low','medium','low'),
  ('straight','0073','barbell pullover','293a19c33c7b563ff399b96a591913d7402c69b0c11a8936ecb7c985d741e886',16,'main','strength','strength','strength','pull,brace','lats,chest,shoulders,core','bilateral','sagittal',1,'flat-bench,hand-towel','low','medium','low'),
  ('arc','3010','ez bar lying bent arms pullover','896b3239a7d644d953d06146dbed2dbb350d0214438edab09f45dd221e04edf9',14,'main','strength','strength','strength','pull,brace','lats,chest,shoulders,core','bilateral','sagittal',1,'mat,hand-towel','low','medium','low'),
  ('over','0057','barbell lying triceps extension','2bc08d7f17c7cc4224eeee4af3228acad539e7a265aa73c1c785a0abf51284aa',14,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'mat,hand-towel','low','medium','low'),
  ('under','1721','barbell reverse grip skullcrusher','6367c22a735363e363a092b57be0dbcdb5bb60cb59bbd58e4daa1988e637172a',16,'main','strength','strength','strength','push','triceps,forearms-grip,shoulders','bilateral','sagittal',1,'mat,hand-towel','low','medium','low'),
  ('underclose','1748','complete style ez bar lying close grip triceps extension behind head','c5da191a895607bd5dca57bca004e8088e2d4484712effaa982318167ef6ca8f',16,'main','strength','strength','strength','push','triceps,forearms-grip,shoulders','bilateral','sagittal',1,'flat-bench,hand-towel','low','medium','low'),
  ('behind','1720','dynamic style barbell lying back of the head tricep extension','fdc5142127da6350e050542677672966e732ce17e603a666370c8a6138e5d4c3',16,'main','strength','strength','strength','push','triceps,shoulders','bilateral','sagittal',1,'flat-bench,hand-towel','low','medium','low'),
  ('ball','1747','ez bar french press on exercise ball','2f49dc7832aa095d7c913d6751d248167f9fe89c6f0d1b168945ff7843f17ad9',14,'main','skill','balance-agility','balance,coordination','push,balance','triceps,shoulders,core','bilateral','sagittal',1,'external-stability-ball,wall,hand-towel','low','medium','low'),
  ('seatedclose','1718','barbell seated close grip behind neck triceps extension','4f63687e3994f021f285df7f867e86696d4f5762666f5cf4a91a57103a4a6f1b',14,'main','strength','strength','strength','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('seated','0092','barbell seated overhead triceps extension','bc53b8ae25252439ad049676dc3aa5681fcfffc050ad466b2c252e15b5069366',16,'main','strength','strength','strength','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'box,hand-towel','low','medium','low'),
  ('angledseat','0453','ez barbell seated triceps extension','92a913c7712f2dac308e339eebdd973f8d5cf67d5f7d5e3b537cc3052ec7dfb3',16,'main','strength','strength','strength','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'box,soft-play-ball','low','medium','low'),
  ('stand','0109','barbell standing overhead triceps extension','6db806a102e73fb02d5c23457fc89a931e53f16453487ec18fc16f949e8b2382',16,'main','strength','strength','strength','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'hand-towel','low','medium','low'),
  ('angledstand','1749','ez bar standing french press','a5b468ff9021927c48d548b86a7228924938abfaae950f45bece6712a6ede082',16,'main','strength','strength','strength','push,brace','triceps,shoulders,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('split','0637','olympic barbell triceps extension','53b2223bc355e6b19be670065294d481ae0e66f966953c26f1fae8a42a979042',18,'main','strength','strength','strength','push,brace','triceps,shoulders,core','unilateral','sagittal',1,'hand-towel','low','high','low'),
  ('press','0052','barbell jm bench press','3926f4732f4d1c4dc563d554821f6a93e9448c21b818c711e8730b3763b65afd',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'flat-bench,external-barbell','low','high','low'),
  ('tight','0055','barbell lying close-grip press','349aac33677d729b5f9f756427488e5f6e45f00da19c9e0da34d960a882496c8',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'mat,external-barbell','low','high','low'),
  ('ezpress','0450','ez barbell jm bench press','6af4ff941bac423298632f8ef4480a305f3628b85c0e540227843ca1c337cca5',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'flat-bench,external-ez-barbell','low','high','low'),
  ('eztight','2432','ez-bar close-grip bench press','75f64224a739933176834e96fbe58611a3aaced8511abf6a446b258dfb333fa4',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'mat,external-ez-barbell','low','high','low')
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
  ('roll','de','Handtuch mit beiden Händen einrollen','Das Schließen der Finger im Sitz koordinieren','Auf einem festen Kasten sitzen und beide Unterarme auf den Oberschenkeln ablegen. Ein kleines gerolltes Handtuch mit den Handflächen nach oben an den Fingern halten.','Die Finger nacheinander schließen und das Tuch in beide Handflächen einrollen.','Die Finger langsam öffnen, bis das Tuch wieder an den Fingern liegt.','Die Unterarme bleiben auf den Beinen','Unter Aufsicht ohne Gewichte üben und bei verkrampften Händen pausieren','Das Tuch locker mit der ganzen Hand fassen','Die Finger langsamer öffnen'),
  ('roll','en','Two-hand towel finger roll','Coordinate finger closure while seated','Sit on a solid box and rest both forearms on the thighs. Hold a small rolled towel across the fingers with palms up.','Close the fingers in sequence to roll the towel into both palms.','Open the fingers slowly until the towel rests across them again.','Keep the forearms on the thighs','Practise under supervision without weights and pause if the hands cramp','Hold the towel loosely in the whole hand','Open the fingers more slowly'),
  ('wrists','de','Handrücken im Stand mit Handtuch anheben','Die Handgelenke bei ruhigen Unterarmen strecken','Aufrecht stehen und die Ellenbogen dicht an der Taille rechtwinklig beugen. Ein gerolltes Handtuch mit beiden Händen im Obergriff waagerecht halten.','Die Handrücken leicht anheben und dabei die Unterarme ruhig lassen.','Die Hände zur geraden Linie mit den Unterarmen zurückführen.','Das Tuch locker greifen','Unter direkter Aufsicht erst nach freier Handbewegung ohne Tuch üben und bei Handgelenksdruck stoppen','Die Bewegung mit leeren Händen üben','Am oberen Punkt kurz halten'),
  ('wrists','en','Standing towel wrist extension','Extend both wrists with steady forearms','Stand tall with elbows bent at right angles close to the waist. Hold a rolled towel horizontally with both hands in an overhand grip.','Lift the backs of the hands a little while keeping the forearms still.','Return the hands into line with the forearms.','Grip the towel gently','Require direct supervision and free hand movement without a towel first and stop for wrist pressure','Practise with empty hands','Pause briefly at the top'),
  ('palms','de','Handgelenke mit Unterarmauflage auf der Flachbank beugen','Die Handflächen aus der abgestützten Position anheben','Auf einem niedrigen festen Kasten vor einer Flachbank sitzen. Beide Unterarme bequem auf die Bank legen, Hände über der Kante und ein gerolltes Handtuch im Untergriff halten.','Die Handflächen leicht nach oben führen und das Tuch mit beiden Händen sichern.','Die Handgelenke langsam in eine gerade Linie mit den Unterarmen zurückführen.','Die Unterarme bleiben flächig auf der Bank','Unter direkter Aufsicht erst bei passender Auflagehöhe üben und bei Druck an der Kante stoppen','Ohne Tuch beugen','Den Rückweg verlangsamen'),
  ('palms','en','Palms-up wrist curl with bench support','Lift the palms from a supported position','Sit on a low solid box facing a flat bench. Rest both forearms comfortably on the bench with hands beyond the edge holding a rolled towel in an underhand grip.','Lift the palms slightly while keeping the towel secure in both hands.','Return the wrists slowly into line with the forearms.','Keep the forearms flat on the bench','Require direct supervision and suitable support height first and stop for pressure at the edge','Curl without the towel','Slow the return'),
  ('wall','de','Handtuchcurl mit Oberarmkontakt an der Wand','Die Ellenbogen mit ruhigen Oberarmen beugen','Mit dem Rücken an einer festen Wand stehen, die Füße etwas vorgesetzt. Beide Oberarme anlegen und ein gerolltes Handtuch im Untergriff vor den Oberschenkeln halten.','Die Ellenbogen beugen und das Tuch zur Brust führen, während die Oberarme an der Wand bleiben.','Die Arme langsam wieder bis vor die Beine strecken.','Die Schultern locker lassen','Unter direkter Aufsicht erst nach sicherem Stand üben und bei Druck am Ellenbogen stoppen','Ohne Tuch beugen','Oben kurz die Spannung halten'),
  ('wall','en','Wall-supported towel curl','Bend the elbows while keeping upper arms still','Stand with the back against a solid wall and feet slightly forward. Rest both upper arms against the wall and hold a rolled towel palms up in front of the thighs.','Bend the elbows and bring the towel to the chest while the upper arms stay against the wall.','Slowly extend the arms back in front of the legs.','Keep the shoulders relaxed','Require direct supervision and steady footing first and stop for elbow pressure','Curl without a towel','Pause briefly at the top'),
  ('wallangle','de','SZ-Curl mit Oberarmkontakt an der Wand','Den schrägen Untergriff ohne Schwung führen','Mit dem Rücken an einer festen Wand stehen und die Füße etwas vorsetzen. Eine leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und die Oberarme an die Wand legen.','Die Ellenbogen beugen und die Stange in einem Bogen bis vor die Brust führen.','Die Stange langsam zu den Oberschenkeln senken und nach dem Satz abgeben.','Die Handgelenke bleiben in Verlängerung der Unterarme','Erst nach sauberem Curl ohne Last unter direkter Aufsicht üben und bei abhebenden Oberarmen stoppen','Den Griff mit leeren Händen nachstellen','Die Stange langsamer senken'),
  ('wallangle','en','Wall-supported EZ-bar curl','Use the angled underhand grip without swinging','Stand with the back against a solid wall and feet slightly forward. Hold a light unplated EZ practice bar from beneath at the angled grips and rest the upper arms against the wall.','Bend the elbows and curl the bar in an arc to the front of the chest.','Lower slowly to the thighs and hand off the bar after the set.','Keep the wrists in line with the forearms','Require direct supervision and a smooth unloaded curl first and stop if upper arms leave the wall','Rehearse the grip with empty hands','Lower the bar more slowly'),
  ('inner','de','Beidarmiger Konzentrationscurl mit Handtuch im Sitz','Die Ellenbogen zwischen den Oberschenkeln stabilisieren','Auf einem festen Kasten breit sitzen und aus der Hüfte vorbeugen. Die Oberarme innen an den Oberschenkeln abstützen und ein kurzes gerolltes Handtuch mit beiden Händen von unten fassen.','Die Ellenbogen beugen und das Tuch zwischen den Knien zur Brust führen.','Die Arme langsam strecken und erst nach dem Durchgang wieder aufrichten.','Beide Schulterblätter bleiben ruhig','Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rundrücken stoppen','Mit leeren Händen beugen','Die obere Position kurz halten'),
  ('inner','en','Seated two-hand towel concentration curl','Steady the elbows between the thighs','Sit wide on a solid box and hinge forward. Brace the upper arms against the inner thighs and hold a short rolled towel with both palms up.','Bend the elbows and curl the towel from between the knees towards the chest.','Extend the arms slowly and sit upright only after the set.','Keep both shoulder blades steady','Require direct supervision and a stable hinge first and stop if the back rounds','Curl empty hands','Pause briefly at the top'),
  ('inside','de','Einarmiger Konzentrationscurl mit Softball','Den einseitigen Zug mit abgestütztem Oberarm steuern','Breit auf einem festen Kasten sitzen und leicht vorbeugen. Einen Oberarm innen am Oberschenkel ablegen und einen kleinen Softball in der nach oben offenen Hand halten.','Den Ellenbogen beugen und den Ball in Richtung Schulter führen.','Den Unterarm langsam senken und nach dem Durchgang die Seite wechseln.','Den Oberarm oberhalb des Knies abstützen','Erst nach stabiler Sitzposition unter direkter Aufsicht üben und bei Schulterausweichen stoppen','Mit leerer Hand beugen','Den Rückweg verlangsamen'),
  ('inside','en','Single-arm soft ball concentration curl','Control one curl with upper arm support','Sit wide on a solid box and lean forward slightly. Rest one upper arm against the inner thigh and hold a small soft ball in the upturned palm.','Bend the elbow and bring the ball towards the shoulder.','Lower the forearm slowly and switch sides after the set.','Support the upper arm above the knee','Require direct supervision and a stable seat first and stop if the shoulder shifts','Curl an empty hand','Slow the return'),
  ('thigh','de','SZ-Curl im Sitz mit Oberarmen auf den Oberschenkeln','Beide Ellenbogen bei abgestützten Oberarmen gleichzeitig beugen','Auf einem festen Kasten sitzen, aus der Hüfte vorbeugen und die Oberarme auf den Oberschenkeln ablegen. Eine leichte SZ-Übungsstange ohne Scheiben im Untergriff vor den Knien halten.','Die Stange durch Beugen der Ellenbogen zur Brust führen und die Oberarme aufliegen lassen.','Die Stange kontrolliert vor die Knie senken und vor dem Aufrichten abgeben.','Die Stange bewegt sich frei vor den Knien','Erst nach sicherer Auflage unter direkter Aufsicht üben und bei Rundrücken stoppen','Die Bewegung ohne Stange üben','Vor dem Senken kurz halten'),
  ('thigh','en','Seated EZ-bar curl with upper arms on thighs','Bend both elbows together with the upper arms supported','Sit on a firm box, hinge forward and rest the upper arms on the thighs. Hold a light unplated EZ practice bar palms up in front of the knees.','Curl the bar towards the chest while the upper arms stay supported.','Lower the bar under control in front of the knees and hand it off before sitting tall.','Keep the bar clear of the knees','Require direct supervision and secure support first and stop if the back rounds','Practise without a bar','Pause briefly before lowering'),
  ('curl','de','Langhantelcurl im schulterbreiten Untergriff','Die Ellenbogen beidseitig gegen eine leichte Last beugen','Aufrecht stehen und eine leichte Übungsstange ohne Scheiben schulterbreit im Untergriff vor den Oberschenkeln halten.','Beide Ellenbogen beugen und die Stange in einem Bogen Richtung Schultern führen.','Die Stange ruhig vor die Oberschenkel absenken und die Arme lang werden lassen.','Die Oberarme bleiben an den Seiten','Unter direkter Aufsicht erst nach stabiler Probe ohne Last üben und bei Rücklage stoppen','Mit leeren Händen beugen','Die Stange langsamer absenken'),
  ('curl','en','Shoulder-width underhand barbell curl','Bend both elbows against a light load','Stand tall holding a light unplated practice bar palms up at shoulder width in front of the thighs.','Bend both elbows and guide the bar in an arc towards the shoulders.','Lower the bar smoothly to the thighs and lengthen the arms.','Keep the upper arms beside the body','Require direct supervision and a stable unloaded rehearsal first and stop if leaning back','Curl empty hands','Lower the bar more slowly'),
  ('drag','de','Körpernaher Langhantelcurl','Die Stange beim Beugen nah am Rumpf nach oben führen','Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Untergriff vor den Oberschenkeln halten.','Die Stange dicht am Körper bis zum unteren Brustkorb hochziehen. Die Ellenbogen gleiten dabei leicht nach hinten.','Die Stange kontrolliert am Rumpf entlang zurückführen und die Ellenbogen neben dem Körper sammeln.','Die Handgelenke bleiben gerade','Erst nach sicherem Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen','Den Weg ohne Stange üben','Am unteren Brustkorb kurz halten'),
  ('drag','en','Close-path barbell drag curl','Guide the bar close to the trunk as the elbows bend','Stand tall holding a light unplated practice bar in front of the thighs with palms forward.','Draw the bar up close to the body towards the lower chest. Let the elbows glide slightly back.','Return the bar close to the trunk under control and finish with elbows beside the body.','Keep the wrists straight','Require direct supervision and a steady curl first and stop for shoulder pressure','Practise the path without a bar','Pause briefly at the lower chest'),
  ('reverse','de','Langhantelcurl im schulterbreiten Obergriff','Die Unterarme beim Beugen im Obergriff kräftigen','Hüftbreit stehen und eine leichte Übungsstange ohne Scheiben schulterbreit vor den Oberschenkeln greifen. Die Handrücken zeigen nach vorn.','Mit ruhigen Oberarmen die Stange vor die Brust führen. Die Handrücken bleiben oben.','Die Stange kontrolliert zu den Oberschenkeln zurückführen.','Die Unterarme und Hände bilden eine Linie','Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei knickenden Handgelenken stoppen','Mit leeren Händen üben','Den Rückweg verlangsamen'),
  ('reverse','en','Shoulder-width overhand barbell curl','Strengthen the forearms during an overhand curl','Stand hip-width apart and grasp a light unplated practice bar at shoulder width in front of the thighs. Face the backs of the hands forward.','With upper arms still bring the bar towards the chest. Keep the backs of the hands uppermost.','Guide the bar back to the thighs under control.','Align the hands and forearms','Require direct supervision and a secure overhand grip first and stop if wrists bend','Rehearse empty-handed','Slow the return'),
  ('close','de','Langhantelcurl im engen Untergriff','Eine engere Handposition beim beidarmigen Beugen kontrollieren','Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas enger als schulterbreit im Untergriff halten. Die Füße stehen hüftbreit.','Die Ellenbogen am Rumpf beugen und die Stange im Bogen Richtung Brust führen.','Die Stange langsam wieder vor die Oberschenkel senken.','Die Hände nur so eng setzen, wie die Handgelenke gerade bleiben','Erst nach sicherem schulterbreitem Curl unter direkter Aufsicht üben und bei Druck im Handgelenk abbrechen','Die Hände etwas weiter auseinander setzen','Kurz vor der Brust halten'),
  ('close','en','Narrow underhand barbell curl','Control a closer hand position while bending both elbows','Hold a light unplated practice bar palms up with hands just inside shoulder width. Stand hip-width apart.','Bend the elbows next to the trunk and curl the bar towards the chest.','Slowly lower the bar to the front of the thighs.','Use only a width that keeps the wrists straight','Require direct supervision and a steady shoulder-width curl first and stop for wrist pressure','Space the hands slightly wider','Pause just before the chest'),
  ('wide','de','Langhantelcurl im weiten Obergriff','Die Unterarme bei breiterer Griffposition kontrollieren','Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas weiter als schulterbreit von oben greifen. Die Stange ruht vor den Oberschenkeln.','Die Ellenbogen beugen und die Stange ohne Schwung bis vor die unteren Rippen führen.','Die Stange auf demselben Weg langsam zurückführen.','Die Schultern bleiben tief und die Handgelenke gerade','Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei Ellenbogendruck stoppen','Schulterbreit greifen','Das Absenken verlangsamen'),
  ('wide','en','Wide overhand barbell curl','Control the forearms with a wider grip','Grasp a light unplated practice bar from above with hands just outside shoulder width. Rest the bar in front of the thighs.','Bend both elbows and curl the bar towards the lower ribs without swinging.','Lower the bar slowly along the same path.','Keep shoulders low and wrists straight','Require direct supervision and a steady overhand grip first and stop for elbow pressure','Use shoulder-width spacing','Slow the descent'),
  ('angled','de','SZ-Curl im schrägen Untergriff','Die Ellenbogen mit entspannten Handgelenken beugen','Hüftbreit stehen und eine leichte SZ-Übungsstange ohne Scheiben schulterbreit an den schrägen Griffen von unten fassen.','Die Ellenbogen körpernah beugen und die Stange in Richtung Schultern führen.','Die Stange gleichmäßig vor die Oberschenkel zurückführen.','Die Handflächen zeigen schräg nach oben','Unter direkter Aufsicht erst nach sicherem Griff üben und bei Schwung stoppen','Die Bewegung ohne Stange üben','Oben kurz ruhig halten'),
  ('angled','en','Standing angled underhand EZ-bar curl','Bend the elbows with relaxed wrists','Stand hip-width apart and grasp the angled sections of a light unplated EZ practice bar from below at shoulder width.','Keep the elbows close and curl the bar towards the shoulders.','Lower evenly to the front of the thighs.','Angle the palms diagonally up','Require direct supervision and a secure grip first and stop if swinging','Rehearse without a bar','Pause briefly at the top'),
  ('wideangle','de','SZ-Curl im weiten Untergriff','Den äußeren Griff der SZ-Stange kontrolliert führen','Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von unten fassen. Die Hände stehen etwas weiter als schulterbreit.','Mit ruhigen Oberarmen die Stange vor die Brust führen.','Die Stange langsam vor die Beine senken und sicher abgeben.','Die Handgelenke folgen der Griffschräge','Erst nach stabilem SZ-Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen','Die inneren Griffstellen nutzen','Die Rückkehr verlangsamen'),
  ('wideangle','en','Wide underhand EZ-bar curl','Control the outer grips of an EZ bar','Stand tall and hold the outer angled sections of a light unplated EZ practice bar from below. Space the hands slightly outside shoulder width.','With steady upper arms curl the bar towards the chest.','Lower slowly in front of the legs and hand off securely.','Align the wrists with the angled grips','Require direct supervision and a steady EZ-bar curl first and stop for shoulder pressure','Use the inner grips','Slow the return'),
  ('olympic','de','Obergriffcurl mit leerer Olympiastange','Die längere Stange beim Beugen im Gleichgewicht halten','Mit viel Platz auf beiden Seiten eine geeignete leere Olympiastange unter direkter Hilfestellung mittig im schulterbreiten Obergriff übernehmen. Die Stange vor den Beinen ausbalancieren.','Bei ruhigem Rumpf beide Ellenbogen beugen und die Stange nur bis zu den unteren Rippen führen.','Die Stange gleichmäßig vor die Beine senken und mit Hilfe abgeben.','Beide Stangenenden bleiben auf gleicher Höhe','Nur für erfahrene Erwachsene nach Prüfung des Eigengewichts und sicherem Obergriff unter direkter Einzelaufsicht und bei Kippen sofort abbrechen','Eine kurze leichte Übungsstange verwenden','In der Mitte kurz stabilisieren'),
  ('olympic','en','Overhand curl with an empty Olympic bar','Balance a longer bar during elbow flexion','With clear space on both sides receive a suitable empty Olympic bar from a spotter in a centred shoulder-width overhand grip. Balance it in front of the legs.','Keep the trunk still and bend both elbows to raise the bar only to the lower ribs.','Lower evenly in front of the legs and hand it back with assistance.','Keep the ends of the bar level','Only for experienced adults after checking bar weight and grip under direct one-to-one supervision and stop immediately for tilting','Use a short light practice bar','Steady the bar briefly halfway'),
  ('bent','de','Überzug mit gebeugten Armen und Handtuch auf der Bank','Die Schultern mit kurzem Hebel kontrolliert bewegen','Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein Handtuch mit beiden Händen über der Brust halten und die Ellenbogen deutlich beugen.','Bei festem Ellenbogenwinkel das Tuch in einem kleinen Bogen zum Scheitel führen.','Das Tuch aus den Schultern wieder über die Brust ziehen.','Die Rippen bleiben unten','Unter direkter Aufsicht erst nach stabiler Rückenlage üben und bei Schulterdruck stoppen','Den Bogen verkürzen','Das Tuch sanft nach außen spannen'),
  ('bent','en','Bent-arm towel pullover on a bench','Control shoulder movement with a short lever','Rest the head and back on a firm flat bench and plant both feet. Hold a towel in both hands over the chest with a clear bend in the elbows.','Keep the elbow angle fixed and sweep the towel a short way towards the crown of the head.','Draw the towel back above the chest from the shoulders.','Keep the ribs down','Require direct supervision and a stable supine position first and stop for shoulder pressure','Shorten the arc','Add gentle outward tension to the towel'),
  ('straight','de','Langarmiger Handtuchüberzug auf der Bank','Den Bewegungsbogen mit langen Armen kontrollieren','In Rückenlage Kopf und Rücken auf einer festen Flachbank ablegen, beide Füße aufstellen und das Handtuch mit langen Armen über die Brust strecken.','Das Tuch mit weichen Ellenbogen in einem weiten Bogen bis höchstens neben die Ohren führen.','Beide Arme gemeinsam im selben Bogen über die Brust zurückführen.','Den unteren Rücken ruhig halten','Erst nach sicherem kurzem Überzug unter direkter Aufsicht üben und bei abhebenden Rippen umkehren','Die Ellenbogen stärker beugen','Den Rückweg verlangsamen'),
  ('straight','en','Long-arm towel pullover on a bench','Control the arc with long arms','Lie face up with head and back supported on a solid flat bench, plant both feet and reach a towel above the chest on long arms.','Sweep the towel in a wide arc with soft elbows no further than the ears.','Guide both arms back above the chest along the same arc.','Keep the lower back steady','Require direct supervision and a steady short pullover first and turn back if the ribs lift','Bend the elbows further','Slow the return'),
  ('arc','de','Handtuchüberzug auf der Matte mit schrägem Griff','Den Überzug mit leicht eingedrehten Händen führen','Auf einer Matte in Rückenlage die Füße aufstellen. Beide Enden eines Handtuchs leicht schräg greifen und das Tuch mit weichen Ellenbogen über die Brust halten.','Das Tuch mit gleichbleibendem Ellenbogenwinkel Richtung Scheitel führen, solange der Rumpf ruhig bleibt.','Das Handtuch im Bogen über die Brust zurückziehen.','Der Griff lässt die Handgelenke gerade','Erst nach freier Schulterbewegung unter direkter Aufsicht üben und bei Hohlkreuz stoppen','Das Tuch nur bis über die Augen führen','Das Tuch leicht auseinanderziehen'),
  ('arc','en','Angled-grip towel pullover on a mat','Guide a pullover with the hands turned slightly inward','Lie face up on a mat with feet planted. Grasp the ends of a towel at a slight angle and hold it above the chest with soft elbows.','Maintain the elbow angle and guide the towel towards the crown of the head only while the trunk stays still.','Sweep the towel back above the chest.','Choose a grip that keeps the wrists straight','Require direct supervision and free shoulder movement first and stop if the back arches','Move the towel only above the eyes','Apply a gentle outward pull'),
  ('over','de','Trizepsstrecken im Obergriff mit Handtuch auf der Matte','Die Ellenbogen in Rückenlage bei ruhigen Oberarmen strecken','Auf der Matte in Rückenlage die Füße aufstellen. Ein gerolltes Handtuch im schulterbreiten Obergriff mit den Händen über den Schultern halten.','Die Ellenbogen beugen und das Tuch nur ein kleines Stück zur Stirn führen. Reichlich Abstand zum Gesicht lassen.','Beide Ellenbogen ruhig strecken und das Tuch wieder über die Schultern bringen.','Die Oberarme bleiben senkrecht','Unter direkter Aufsicht nur mit weichem Tuch nach sicherem Griff üben und bei Kontrollverlust stoppen','Die Bewegung mit leeren Händen üben','Beim Strecken das Tuch leicht spannen'),
  ('over','en','Supine overhand towel triceps extension on a mat','Straighten the elbows with steady upper arms while lying down','Lie on the back on a mat and plant both feet. Hold a rolled towel shoulder-width apart with an overhand grip above the shoulders.','Bend both elbows to move the towel a short way towards the forehead. Leave ample space above the face.','Straighten both elbows smoothly and return the towel above the shoulders.','Keep upper arms vertical','Require direct supervision and a secure grip first and use only a soft towel and stop for loss of control','Rehearse empty-handed','Apply light tension as the elbows straighten'),
  ('under','de','Trizepsstrecken im Untergriff mit Handtuch auf der Matte','Das Strecken der Ellenbogen mit zum Gesicht gerichteten Handflächen üben','In Rückenlage auf der Matte die Füße aufstellen und ein gerolltes Handtuch im Untergriff über den Schultern halten. Der Griff ist schulterbreit.','Die Ellenbogen leicht beugen und die Handflächen zum Gesicht richten. Das Tuch bleibt weit oberhalb der Stirn.','Die Ellenbogen strecken und das Tuch wieder über die Schultern bringen.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht erst nach sicherem Untergriff üben und bei erzwungener Drehung stoppen','Die Bewegung ohne Tuch üben','Die Beugung verlangsamen'),
  ('under','en','Supine underhand towel triceps extension on a mat','Practise elbow extension with palms towards the face','Lie on the back on a mat with feet planted and hold a rolled towel above the shoulders in a shoulder-width underhand grip.','Bend the elbows a little with palms facing the face. Keep the towel well above the forehead.','Straighten the elbows to return the towel above the shoulders.','Keep wrists straight','Require direct supervision and a secure underhand grip first and stop if rotation feels forced','Rehearse without the towel','Slow the bend'),
  ('underclose','de','Enges Trizepsstrecken im Untergriff mit Handtuch auf der Bank','Bei enger Handstellung den Ellenbogenwinkel kontrollieren','Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein weiches gerolltes Handtuch im Untergriff etwas enger als schulterbreit über den Schultern halten.','Die Oberarme leicht zum Kopf neigen und die Ellenbogen beugen, bis das Tuch mit sicherem Abstand über dem Scheitel steht.','Die Ellenbogen langsam strecken und das Tuch zurück über die Schultern bringen.','Das Tuch bleibt frei vom Kopf','Erst nach sicherer Probe auf dem Boden unter direkter Aufsicht üben und bei Handgelenksdruck stoppen','Schulterbreit greifen','Kurz vor dem Strecken innehalten'),
  ('underclose','en','Narrow underhand towel triceps extension on a bench','Control elbow flexion with a closer grip','Rest the head and back on a firm flat bench and plant both feet. Hold a soft rolled towel above the shoulders palms up just inside shoulder width.','Angle the upper arms slightly towards the head and bend the elbows until the towel is safely above the crown.','Slowly straighten the elbows and bring the towel back above the shoulders.','Keep the towel clear of the head','Require direct supervision and a secure floor rehearsal first and stop for wrist pressure','Use shoulder-width spacing','Pause before extending'),
  ('behind','de','Trizepsstrecken zum Scheitel mit Handtuch auf der Bank','Das Strecken mit leicht geneigten Oberarmen führen','Kopf und Rücken auf einer stabilen Flachbank auflegen und beide Füße aufstellen. Ein Handtuch schulterbreit von oben greifen und die Oberarme aus der Senkrechten leicht zum Kopf neigen.','Die Ellenbogen langsam beugen und das Tuch in einem kurzen Bogen mit Abstand über den Scheitel führen.','Beide Ellenbogen strecken und die Oberarme in der leichten Schräglage lassen.','Der Nacken bleibt entspannt auf der Bank','Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei ausweichenden Oberarmen stoppen','Mit senkrechten Oberarmen beginnen','Den Rückweg verlangsamen'),
  ('behind','en','Bench towel triceps extension towards the crown','Extend the elbows with the upper arms slightly inclined','Rest the head and back on a stable flat bench and plant both feet. Take a shoulder-width overhand towel grip and angle the upper arms slightly towards the head from vertical.','Bend the elbows slowly and guide the towel in a short arc well clear of the crown.','Extend both elbows while keeping the slight upper arm angle.','Rest the neck comfortably on the bench','Require direct supervision and a steady supine position first and stop if upper arms drift','Begin with upper arms vertical','Slow the return'),
  ('ball','de','Handtuchstrecken über Kopf im Ballsitz','Beim Strecken der Ellenbogen im Sitz stabil bleiben','Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Ein gerolltes Handtuch mit beiden Händen bequem über den Kopf führen.','Die Ellenbogen beugen und das weiche Tuch ein kleines Stück hinter den Scheitel führen.','Die Arme nach oben strecken und das Tuch zum Abschluss vor die Brust senken.','Die Rippen bleiben über dem Becken','Erst nach stabilem Ballsitz und freier Armhebung unter direkter Aufsicht üben und bei Rollen sofort aufhören','Die Arme ohne Tuch nur leicht beugen','Das Tuch beim Strecken sanft spannen'),
  ('ball','en','Overhead towel extension seated on a stability ball','Stay steady in a seated position while extending the elbows','Sit on a stability ball secured against a wall by the coach and plant the feet wide. Raise a rolled towel comfortably overhead with both hands.','Bend the elbows and guide the soft towel a short way behind the crown.','Straighten the arms overhead and finish by lowering the towel in front of the chest.','Keep ribs over pelvis','Require direct supervision, a steady ball seat and free arm elevation first and stop immediately if the ball rolls','Bend the elbows slightly with empty hands','Apply gentle towel tension during extension'),
  ('seatedclose','de','Enges Handtuchstrecken im Sitz über Kopf','Das Strecken mit eng geführten Händen im Sitz üben','Auf einem festen Kasten aufrecht sitzen und die Füße aufstellen. Ein gerolltes Handtuch etwas enger als schulterbreit mit beiden Händen über Kopf halten.','Die Ellenbogen langsam beugen und das Tuch ein kleines Stück hinter den Scheitel führen.','Das Tuch nach oben strecken und vor dem Aufstehen nach vorn absenken.','Beide Ellenbogen zeigen nach vorn','Unter direkter Aufsicht erst nach freier Armhebung üben und bei Nackendruck stoppen','Etwas breiter greifen','Beim Strecken sanft nach außen ziehen'),
  ('seatedclose','en','Narrow seated overhead towel extension','Practise extension with the hands close together while seated','Sit tall on a solid box and plant both feet. Hold a rolled towel overhead with both hands just inside shoulder width.','Slowly bend the elbows and take the towel a little behind the crown.','Extend upwards and lower the towel in front before standing.','Point both elbows forward','Require direct supervision and comfortable overhead reach first and stop for neck pressure','Use a slightly wider grip','Pull outwards gently while extending'),
  ('seated','de','Schulterbreites Handtuchstrecken über Kopf im Sitz','Die Oberarme beim beidseitigen Strecken im Sitz stabilisieren','Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und ein Handtuch schulterbreit über Kopf halten.','Die Oberarme neben den Ohren lassen und das Tuch durch Beugen der Ellenbogen in einem kurzen Bogen nach hinten führen.','Die Ellenbogen strecken und das Tuch über dem Kopf ruhig halten.','Die Hände bleiben schulterbreit auseinander','Erst nach stabiler Überkopfposition unter direkter Aufsicht üben und bei Hohlkreuz stoppen','Mit leeren Händen strecken','Das Tuch dabei sanft auseinanderziehen'),
  ('seated','en','Shoulder-width seated overhead towel extension','Stabilise the upper arms during seated two-arm extension','Sit tall on a solid box, plant both feet and hold a towel shoulder-width apart overhead.','Keep the upper arms beside the ears and bend the elbows to move the towel back in a short arc.','Extend the elbows and steady the towel overhead.','Keep the hands shoulder-width apart','Require direct supervision and a stable overhead position first and stop if the back arches','Extend empty hands','Gently pull the towel apart'),
  ('angledseat','de','Beidarmiges Trizepsstrecken mit Softball im Sitz','Den Ball mit leicht schrägem Griff über Kopf führen','Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und einen kleinen Softball mit beiden Händen über Kopf halten. Die Handflächen zeigen schräg zueinander.','Die Ellenbogen leicht beugen und den Ball mit Abstand ein Stück hinter den Scheitel führen.','Den Ball wieder hochführen und mit beiden Händen vor dem Körper absenken.','Die Schultern bleiben entspannt','Erst nach stabilem Überkopfgriff unter direkter Aufsicht üben und bei Rücklage stoppen','Mit leeren Händen strecken','Die Beugung verlangsamen'),
  ('angledseat','en','Seated two-hand soft ball triceps extension','Guide a ball overhead with a slightly angled grip','Sit tall on a solid box, plant both feet and hold a small soft ball overhead with both hands. Angle the palms towards each other.','Bend the elbows slightly and guide the ball just behind the crown with room to spare.','Lift the ball again and lower it in front of the body with both hands.','Keep the shoulders relaxed','Require direct supervision and a steady overhead grip first and stop if leaning back','Extend empty hands','Slow the bend'),
  ('stand','de','Handtuchstrecken über Kopf im parallelen Stand','Die Ellenbogen im freien Stand beugen und strecken','Hüftbreit mit parallelen Füßen stehen und ein Handtuch schulterbreit über Kopf halten.','Den Bauch anspannen und die Ellenbogen beugen, bis das Tuch knapp hinter dem Scheitel steht.','Die Ellenbogen wieder strecken und das Tuch zum Abschluss nach vorn absenken.','Die Oberarme bleiben nahe an den Ohren','Unter direkter Aufsicht erst nach sicherem Strecken im Sitz üben und bei Hohlkreuz stoppen','Die Bewegung im Sitz üben','Beim Strecken das Tuch sanft spannen'),
  ('stand','en','Standing parallel-stance overhead towel extension','Bend and straighten both elbows while standing freely','Stand hip-width apart with feet parallel and hold a towel shoulder-width apart overhead.','Brace the trunk and bend the elbows until the towel is just behind the crown.','Straighten the elbows and finish by lowering the towel in front.','Keep the upper arms close to the ears','Require direct supervision and steady seated extension first and stop if the back arches','Practise seated','Apply gentle towel tension while extending'),
  ('angledstand','de','Trizepsstrecken mit Softball über Kopf im Stand','Den Softball im freien Stand über Kopf stabilisieren','Mit parallelen Füßen hüftbreit stehen und einen kleinen Softball mit beiden Händen über Kopf halten.','Beide Ellenbogen beugen und den Ball mit Abstand ein kleines Stück hinter den Scheitel führen.','Den Ball durch Strecken der Ellenbogen wieder nach oben führen und vor der Brust absenken.','Die Handflächen zeigen schräg zueinander','Erst nach stabiler Streckung im Sitz unter direkter Aufsicht üben und bei Rücklage abbrechen','Mit leeren Händen beginnen','Die Beugung langsamer führen'),
  ('angledstand','en','Standing overhead soft ball triceps extension','Steady a soft ball overhead in a free stance','Stand hip-width apart with feet parallel and hold a small soft ball overhead in both hands.','Bend both elbows to guide the ball slightly behind the crown with clear space.','Straighten the elbows to lift the ball and lower it in front of the chest.','Angle the palms towards each other','Require direct supervision and stable seated extension first and stop if leaning back','Begin empty-handed','Slow the bend'),
  ('split','de','Handtuchstrecken über Kopf im Schrittstand','Bei versetzten Füßen den Rumpf gegen Ausweichen sichern','Einen stabilen Schrittstand einnehmen und ein gerolltes Handtuch mit beiden Händen schulterbreit über den Kopf führen.','Die Ellenbogen beugen und das Tuch leicht hinter den Scheitel führen, ohne die Hüfte zu verschieben.','Die Arme wieder strecken, das Tuch vor der Brust absenken und die Fußstellung wechseln.','Das Becken bleibt gerade nach vorn gerichtet','Nur für Erwachsene mit sicherer Überkopfstreckung unter direkter Aufsicht und bei Ausweichen stoppen','Mit parallelen Füßen üben','Das Tuch beim Strecken sanft spannen'),
  ('split','en','Split-stance overhead towel extension','Resist trunk movement with staggered feet','Take a stable split stance and reach a rolled towel overhead with both hands shoulder-width apart.','Bend the elbows and take the towel just behind the crown without shifting the hips.','Straighten the arms, lower the towel in front of the chest and switch the stagger.','Face the pelvis straight ahead','Only for adults with secure overhead extension under direct supervision and stop if shifting','Practise with feet parallel','Apply gentle tension to the towel while extending'),
  ('press','de','Bankdrücken mit Übungsstange und engen Ellenbogen','Die Stange mit körpernahen Ellenbogen zur Brust führen','Auf einer stabilen Flachbank Kopf und Rücken auflegen und beide Füße aufstellen. Eine leichte Übungsstange ohne Scheiben mit Hilfestellung etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.','Die Stange zur unteren Brust führen, bis die Oberarme höchstens auf Rumpfhöhe sind. Die Ellenbogen bleiben nah am Körper.','Die Stange gleichmäßig nach oben drücken und an die Hilfestellung abgeben.','Die Handgelenke stehen über den Ellenbogen','Nur für Erwachsene mit sicherem Bankdrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen der Stange stoppen','Den Weg ohne Stange üben','Die Abwärtsbewegung verlangsamen'),
  ('press','en','Tucked-elbow bench press with a practice bar','Guide the bar towards the chest with elbows close to the body','Rest the head and back on a steady flat bench and plant both feet. Receive a light unplated practice bar above the chest from a spotter in an overhand grip just outside shoulder width.','Lower towards the lower chest with upper arms no lower than the trunk. Keep elbows close to the sides.','Press evenly upwards and hand back to the spotter.','Stack wrists over elbows','Only for adults with a secure bench press under direct one-to-one spotting and stop if the bar tilts','Rehearse without a bar','Slow the descent'),
  ('tight','de','Enges Bodendrücken mit gerader Übungsstange','Die Ellenbogen aus kurzer Bodenauflage strecken','In Rückenlage auf der Matte beide Füße aufstellen und mit Hilfestellung eine leichte Übungsstange ohne Scheiben schulterbreit über der Brust im Obergriff übernehmen.','Die Stange mit körpernahen Ellenbogen senken, bis die Oberarme sanft auf der Matte aufliegen.','Die Stange gerade hochdrücken und an die Hilfestellung abgeben.','Den Griff mit den Daumen schließen','Nur für Erwachsene nach sicherem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei unsicherem Griff stoppen','Mit leeren Händen drücken','Die Arme vor dem Drücken kurz auflegen'),
  ('tight','en','Close-grip floor press with a straight practice bar','Extend the elbows from a short rest on the ground','Lie face up on a mat with feet planted and receive a light unplated straight practice bar from a spotter above the chest in a shoulder-width overhand grip.','Lower with elbows close until the upper arms rest gently on the mat.','Press straight up and hand the bar back to the spotter.','Wrap thumbs around the bar','Only for adults with secure floor press technique under direct one-to-one spotting and stop if grip slips','Press with empty hands','Pause briefly on the ground before pressing'),
  ('ezpress','de','Bankdrücken mit SZ-Stange und engen Ellenbogen','Die Brust mit schrägem Griff und enger Ellenbogenführung kräftigen','Kopf und Rücken auf einer festen Flachbank ablegen und die Füße aufstellen. Eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von oben mit Hilfestellung übernehmen.','Die Stange über der Brust senken und die Ellenbogen körpernah bis höchstens auf Rumpfhöhe beugen.','Die Stange gleichmäßig nach oben drücken und der Hilfestellung zurückgeben.','Die Hände bleiben symmetrisch auf den Griffen','Nur für Erwachsene nach sicherem SZ-Griff unter direkter Einzelaufsicht mit Hilfestellung und bei Schulterdruck stoppen','Die Bewegung ohne Stange üben','Den Rückweg zur Brust verlangsamen'),
  ('ezpress','en','Tucked-elbow EZ-bar bench press','Press with angled grips and tucked elbows','Rest the head and back on a solid flat bench and plant both feet. Receive a light unplated EZ practice bar from a spotter with an overhand grip on the outer angles.','Lower the bar above the chest and bend the elbows close to the body no lower than torso level.','Press evenly upwards and hand the bar back to the spotter.','Position hands symmetrically on the grips','Only for adults with a secure EZ grip under direct one-to-one spotting and stop for shoulder pressure','Rehearse without the bar','Slow the return towards the chest'),
  ('eztight','de','Enges Bodendrücken mit SZ-Stange','Aus der Bodenauflage mit engem schrägem Griff drücken','Auf der Matte in Rückenlage beide Füße aufstellen. Mit Hilfestellung eine leichte SZ-Übungsstange ohne Scheiben an den inneren Schrägen im Obergriff über der Brust übernehmen.','Die Ellenbogen körpernah beugen und beide Oberarme sanft auf der Matte ablegen.','Die Stange nach oben drücken und an die Hilfestellung abgeben.','Die Handgelenke bleiben gerade','Nur für Erwachsene nach stabilem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen stoppen','Mit leeren Händen drücken','Vor dem Drücken kurz auf der Matte pausieren'),
  ('eztight','en','Close-grip EZ-bar floor press','Press from the ground with a narrow angled grip','Lie face up on a mat and plant both feet. Receive a light unplated EZ practice bar above the chest from a spotter with an overhand grip on the inner angles.','Bend the elbows close to the body and rest both upper arms gently on the mat.','Press the bar up and hand it back to the spotter.','Keep the wrists straight','Only for adults with a steady floor press under direct one-to-one spotting and stop if the bar tilts','Press empty hands','Pause briefly on the mat before pressing')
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
  ('named/spruce/roll-v1.png','95df247d60dae3c74ac8c0537a9e8f177d4a3304ec75da564e3859f2022e9981',2172,724,'finger curls','0455','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 57580698-6f6c-44db-8e41-3550635f7f97

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Handtuch mit beiden Händen einrollen
Summary: Das Schließen der Finger im Sitz koordinieren
Purpose: Das Schließen der Finger im Sitz koordinieren
Setup: Auf einem festen Kasten sitzen und beide Unterarme auf den Oberschenkeln ablegen. Ein kleines gerolltes Handtuch mit den Handflächen nach oben an den Fingern halten.
Starting position: Auf einem festen Kasten sitzen und beide Unterarme auf den Oberschenkeln ablegen. Ein kleines gerolltes Handtuch mit den Handflächen nach oben an den Fingern halten.
Ordered execution: 1. Auf einem festen Kasten sitzen und beide Unterarme auf den Oberschenkeln ablegen. Ein kleines gerolltes Handtuch mit den Handflächen nach oben an den Fingern halten.
2. Die Finger nacheinander schließen und das Tuch in beide Handflächen einrollen.
3. Die Finger langsam öffnen, bis das Tuch wieder an den Fingern liegt.
Finish and reset: Die Finger langsam öffnen, bis das Tuch wieder an den Fingern liegt.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben auf den Beinen; Unter Aufsicht ohne Gewichte üben und bei verkrampften Händen pausieren
Quality criteria: Die Unterarme bleiben auf den Beinen. Unter Aufsicht ohne Gewichte üben und bei verkrampften Händen pausieren.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben auf den Beinen. Das Tuch locker mit der ganzen Hand fassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter Aufsicht ohne Gewichte üben und bei verkrampften Händen pausieren.
Prerequisites: Stoppsignal verstehen. Unter Aufsicht ohne Gewichte üben und bei verkrampften Händen pausieren.
Fallback: Das Tuch locker mit der ganzen Hand fassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand towel finger roll
Summary: Coordinate finger closure while seated
Purpose: Coordinate finger closure while seated
Setup: Sit on a solid box and rest both forearms on the thighs. Hold a small rolled towel across the fingers with palms up.
Starting position: Sit on a solid box and rest both forearms on the thighs. Hold a small rolled towel across the fingers with palms up.
Ordered execution: 1. Sit on a solid box and rest both forearms on the thighs. Hold a small rolled towel across the fingers with palms up.
2. Close the fingers in sequence to roll the towel into both palms.
3. Open the fingers slowly until the towel rests across them again.
Finish and reset: Open the fingers slowly until the towel rests across them again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms on the thighs; Practise under supervision without weights and pause if the hands cramp
Quality criteria: Keep the forearms on the thighs. Practise under supervision without weights and pause if the hands cramp.
Common mistakes and corrections: Control is lost. → Keep the forearms on the thighs. Hold the towel loosely in the whole hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise under supervision without weights and pause if the hands cramp.
Prerequisites: Understand the stop signal. Practise under supervision without weights and pause if the hands cramp.
Fallback: Hold the towel loosely in the whole hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box with both forearms on thighs. One short rolled hand towel across palms up on fingers, curl fingers around it, open fingers. Emphasise finger position.'),
  ('named/spruce/wrists-v1.png','c28329edb0a30f384a3b5488ab04c3f76cfd731d06df24fbcb1dd1be0c5b214f',2149,732,'barbell standing back wrist curl','0104','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 56cf224c-9a6a-4dc3-8447-ff197068c3fb

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Handrücken im Stand mit Handtuch anheben
Summary: Die Handgelenke bei ruhigen Unterarmen strecken
Purpose: Die Handgelenke bei ruhigen Unterarmen strecken
Setup: Aufrecht stehen und die Ellenbogen dicht an der Taille rechtwinklig beugen. Ein gerolltes Handtuch mit beiden Händen im Obergriff waagerecht halten.
Starting position: Aufrecht stehen und die Ellenbogen dicht an der Taille rechtwinklig beugen. Ein gerolltes Handtuch mit beiden Händen im Obergriff waagerecht halten.
Ordered execution: 1. Aufrecht stehen und die Ellenbogen dicht an der Taille rechtwinklig beugen. Ein gerolltes Handtuch mit beiden Händen im Obergriff waagerecht halten.
2. Die Handrücken leicht anheben und dabei die Unterarme ruhig lassen.
3. Die Hände zur geraden Linie mit den Unterarmen zurückführen.
Finish and reset: Die Hände zur geraden Linie mit den Unterarmen zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch locker greifen; Unter direkter Aufsicht erst nach freier Handbewegung ohne Tuch üben und bei Handgelenksdruck stoppen
Quality criteria: Das Tuch locker greifen. Unter direkter Aufsicht erst nach freier Handbewegung ohne Tuch üben und bei Handgelenksdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch locker greifen. Die Bewegung mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Handbewegung ohne Tuch üben und bei Handgelenksdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Handbewegung ohne Tuch üben und bei Handgelenksdruck stoppen.
Fallback: Die Bewegung mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing towel wrist extension
Summary: Extend both wrists with steady forearms
Purpose: Extend both wrists with steady forearms
Setup: Stand tall with elbows bent at right angles close to the waist. Hold a rolled towel horizontally with both hands in an overhand grip.
Starting position: Stand tall with elbows bent at right angles close to the waist. Hold a rolled towel horizontally with both hands in an overhand grip.
Ordered execution: 1. Stand tall with elbows bent at right angles close to the waist. Hold a rolled towel horizontally with both hands in an overhand grip.
2. Lift the backs of the hands a little while keeping the forearms still.
3. Return the hands into line with the forearms.
Finish and reset: Return the hands into line with the forearms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Grip the towel gently; Require direct supervision and free hand movement without a towel first and stop for wrist pressure
Quality criteria: Grip the towel gently. Require direct supervision and free hand movement without a towel first and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Grip the towel gently. Practise with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free hand movement without a towel first and stop for wrist pressure.
Prerequisites: Understand the stop signal. Require direct supervision and free hand movement without a towel first and stop for wrist pressure.
Fallback: Practise with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, elbows tucked bent 90 degrees horizontal forearms palms down, short rolled towel in hands. Hands level, backs of hands tip upwards a little, level.'),
  ('named/spruce/palms-v2.png','4ffa0ea7e186754ce313bb8b601bbe3f3cef6eaf67e314da54031cb633fd8b33',2172,724,'barbell palms up wrist curl over a bench','1412','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d566ac6b-6af0-4f21-83f4-abf9e8afb67c

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Handgelenke mit Unterarmauflage auf der Flachbank beugen
Summary: Die Handflächen aus der abgestützten Position anheben
Purpose: Die Handflächen aus der abgestützten Position anheben
Setup: Auf einem niedrigen festen Kasten vor einer Flachbank sitzen. Beide Unterarme bequem auf die Bank legen, Hände über der Kante und ein gerolltes Handtuch im Untergriff halten.
Starting position: Auf einem niedrigen festen Kasten vor einer Flachbank sitzen. Beide Unterarme bequem auf die Bank legen, Hände über der Kante und ein gerolltes Handtuch im Untergriff halten.
Ordered execution: 1. Auf einem niedrigen festen Kasten vor einer Flachbank sitzen. Beide Unterarme bequem auf die Bank legen, Hände über der Kante und ein gerolltes Handtuch im Untergriff halten.
2. Die Handflächen leicht nach oben führen und das Tuch mit beiden Händen sichern.
3. Die Handgelenke langsam in eine gerade Linie mit den Unterarmen zurückführen.
Finish and reset: Die Handgelenke langsam in eine gerade Linie mit den Unterarmen zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben flächig auf der Bank; Unter direkter Aufsicht erst bei passender Auflagehöhe üben und bei Druck an der Kante stoppen
Quality criteria: Die Unterarme bleiben flächig auf der Bank. Unter direkter Aufsicht erst bei passender Auflagehöhe üben und bei Druck an der Kante stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben flächig auf der Bank. Ohne Tuch beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst bei passender Auflagehöhe üben und bei Druck an der Kante stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst bei passender Auflagehöhe üben und bei Druck an der Kante stoppen.
Fallback: Ohne Tuch beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Palms-up wrist curl with bench support
Summary: Lift the palms from a supported position
Purpose: Lift the palms from a supported position
Setup: Sit on a low solid box facing a flat bench. Rest both forearms comfortably on the bench with hands beyond the edge holding a rolled towel in an underhand grip.
Starting position: Sit on a low solid box facing a flat bench. Rest both forearms comfortably on the bench with hands beyond the edge holding a rolled towel in an underhand grip.
Ordered execution: 1. Sit on a low solid box facing a flat bench. Rest both forearms comfortably on the bench with hands beyond the edge holding a rolled towel in an underhand grip.
2. Lift the palms slightly while keeping the towel secure in both hands.
3. Return the wrists slowly into line with the forearms.
Finish and reset: Return the wrists slowly into line with the forearms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms flat on the bench; Require direct supervision and suitable support height first and stop for pressure at the edge
Quality criteria: Keep the forearms flat on the bench. Require direct supervision and suitable support height first and stop for pressure at the edge.
Common mistakes and corrections: Control is lost. → Keep the forearms flat on the bench. Curl without the towel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and suitable support height first and stop for pressure at the edge.
Prerequisites: Understand the stop signal. Require direct supervision and suitable support height first and stop for pressure at the edge.
Fallback: Curl without the towel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on box facing flat bench, forearms on bench and hands beyond edge palms up holding rolled towel. Hands neutral, curl wrists, neutral. Important both palms facing the sky with curled fingers seen coming up under front of rolled towel. Hands and rolled towel extend PAST bench edge in air. Do not cover the hands with a towel on top of bench.'),
  ('named/spruce/wall-v1.png','5a62ba7c5aea206ffb25da5b203832dfdee6091efbf09c9f6ab418c77b74ccdb',2172,724,'barbell biceps curl (with arm blaster)','2407','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5c5a6c2c-1785-4f54-932a-83e17279fb83

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handtuchcurl mit Oberarmkontakt an der Wand
Summary: Die Ellenbogen mit ruhigen Oberarmen beugen
Purpose: Die Ellenbogen mit ruhigen Oberarmen beugen
Setup: Mit dem Rücken an einer festen Wand stehen, die Füße etwas vorgesetzt. Beide Oberarme anlegen und ein gerolltes Handtuch im Untergriff vor den Oberschenkeln halten.
Starting position: Mit dem Rücken an einer festen Wand stehen, die Füße etwas vorgesetzt. Beide Oberarme anlegen und ein gerolltes Handtuch im Untergriff vor den Oberschenkeln halten.
Ordered execution: 1. Mit dem Rücken an einer festen Wand stehen, die Füße etwas vorgesetzt. Beide Oberarme anlegen und ein gerolltes Handtuch im Untergriff vor den Oberschenkeln halten.
2. Die Ellenbogen beugen und das Tuch zur Brust führen, während die Oberarme an der Wand bleiben.
3. Die Arme langsam wieder bis vor die Beine strecken.
Finish and reset: Die Arme langsam wieder bis vor die Beine strecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern locker lassen; Unter direkter Aufsicht erst nach sicherem Stand üben und bei Druck am Ellenbogen stoppen
Quality criteria: Die Schultern locker lassen. Unter direkter Aufsicht erst nach sicherem Stand üben und bei Druck am Ellenbogen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern locker lassen. Ohne Tuch beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Stand üben und bei Druck am Ellenbogen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Stand üben und bei Druck am Ellenbogen stoppen.
Fallback: Ohne Tuch beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported towel curl
Summary: Bend the elbows while keeping upper arms still
Purpose: Bend the elbows while keeping upper arms still
Setup: Stand with the back against a solid wall and feet slightly forward. Rest both upper arms against the wall and hold a rolled towel palms up in front of the thighs.
Starting position: Stand with the back against a solid wall and feet slightly forward. Rest both upper arms against the wall and hold a rolled towel palms up in front of the thighs.
Ordered execution: 1. Stand with the back against a solid wall and feet slightly forward. Rest both upper arms against the wall and hold a rolled towel palms up in front of the thighs.
2. Bend the elbows and bring the towel to the chest while the upper arms stay against the wall.
3. Slowly extend the arms back in front of the legs.
Finish and reset: Slowly extend the arms back in front of the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders relaxed; Require direct supervision and steady footing first and stop for elbow pressure
Quality criteria: Keep the shoulders relaxed. Require direct supervision and steady footing first and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders relaxed. Curl without a towel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady footing first and stop for elbow pressure.
Prerequisites: Understand the stop signal. Require direct supervision and steady footing first and stop for elbow pressure.
Fallback: Curl without a towel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Back and upper arms against wall standing. Short rolled towel in hands palms up, thighs to chest and back.'),
  ('named/spruce/wallangle-v1.png','fc6abed2a9ece39fe1bc1b25474adfb72f2b181e782339b6a7969c9a7edeaa50',2172,724,'ez-bar biceps curl (with arm blaster)','2404','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 37578d43-390a-4eac-8c90-50ca6c70fb48

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: SZ-Curl mit Oberarmkontakt an der Wand
Summary: Den schrägen Untergriff ohne Schwung führen
Purpose: Den schrägen Untergriff ohne Schwung führen
Setup: Mit dem Rücken an einer festen Wand stehen und die Füße etwas vorsetzen. Eine leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und die Oberarme an die Wand legen.
Starting position: Mit dem Rücken an einer festen Wand stehen und die Füße etwas vorsetzen. Eine leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und die Oberarme an die Wand legen.
Ordered execution: 1. Mit dem Rücken an einer festen Wand stehen und die Füße etwas vorsetzen. Eine leichte SZ-Übungsstange ohne Scheiben an den schrägen Griffen von unten fassen und die Oberarme an die Wand legen.
2. Die Ellenbogen beugen und die Stange in einem Bogen bis vor die Brust führen.
3. Die Stange langsam zu den Oberschenkeln senken und nach dem Satz abgeben.
Finish and reset: Die Stange langsam zu den Oberschenkeln senken und nach dem Satz abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben in Verlängerung der Unterarme; Erst nach sauberem Curl ohne Last unter direkter Aufsicht üben und bei abhebenden Oberarmen stoppen
Quality criteria: Die Handgelenke bleiben in Verlängerung der Unterarme. Erst nach sauberem Curl ohne Last unter direkter Aufsicht üben und bei abhebenden Oberarmen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben in Verlängerung der Unterarme. Den Griff mit leeren Händen nachstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sauberem Curl ohne Last unter direkter Aufsicht üben und bei abhebenden Oberarmen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sauberem Curl ohne Last unter direkter Aufsicht üben und bei abhebenden Oberarmen stoppen.
Fallback: Den Griff mit leeren Händen nachstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported EZ-bar curl
Summary: Use the angled underhand grip without swinging
Purpose: Use the angled underhand grip without swinging
Setup: Stand with the back against a solid wall and feet slightly forward. Hold a light unplated EZ practice bar from beneath at the angled grips and rest the upper arms against the wall.
Starting position: Stand with the back against a solid wall and feet slightly forward. Hold a light unplated EZ practice bar from beneath at the angled grips and rest the upper arms against the wall.
Ordered execution: 1. Stand with the back against a solid wall and feet slightly forward. Hold a light unplated EZ practice bar from beneath at the angled grips and rest the upper arms against the wall.
2. Bend the elbows and curl the bar in an arc to the front of the chest.
3. Lower slowly to the thighs and hand off the bar after the set.
Finish and reset: Lower slowly to the thighs and hand off the bar after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists in line with the forearms; Require direct supervision and a smooth unloaded curl first and stop if upper arms leave the wall
Quality criteria: Keep the wrists in line with the forearms. Require direct supervision and a smooth unloaded curl first and stop if upper arms leave the wall.
Common mistakes and corrections: Control is lost. → Keep the wrists in line with the forearms. Rehearse the grip with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a smooth unloaded curl first and stop if upper arms leave the wall.
Prerequisites: Understand the stop signal. Require direct supervision and a smooth unloaded curl first and stop if upper arms leave the wall.
Fallback: Rehearse the grip with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Back and upper arms against wall standing. Single bare zigzag EZ curl bar held with both hands, thighs to chest, lower. No weight plates.'),
  ('named/spruce/inner-v1.png','eb6e301a5f9b73f31e6f9394dce578bde01bf631fdd00fce41dec640ae04e7f7',2172,724,'barbell seated close-grip concentration curl','0089','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6b016b56-5e9c-4b67-b68e-022a541c434a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Beidarmiger Konzentrationscurl mit Handtuch im Sitz
Summary: Die Ellenbogen zwischen den Oberschenkeln stabilisieren
Purpose: Die Ellenbogen zwischen den Oberschenkeln stabilisieren
Setup: Auf einem festen Kasten breit sitzen und aus der Hüfte vorbeugen. Die Oberarme innen an den Oberschenkeln abstützen und ein kurzes gerolltes Handtuch mit beiden Händen von unten fassen.
Starting position: Auf einem festen Kasten breit sitzen und aus der Hüfte vorbeugen. Die Oberarme innen an den Oberschenkeln abstützen und ein kurzes gerolltes Handtuch mit beiden Händen von unten fassen.
Ordered execution: 1. Auf einem festen Kasten breit sitzen und aus der Hüfte vorbeugen. Die Oberarme innen an den Oberschenkeln abstützen und ein kurzes gerolltes Handtuch mit beiden Händen von unten fassen.
2. Die Ellenbogen beugen und das Tuch zwischen den Knien zur Brust führen.
3. Die Arme langsam strecken und erst nach dem Durchgang wieder aufrichten.
Finish and reset: Die Arme langsam strecken und erst nach dem Durchgang wieder aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schulterblätter bleiben ruhig; Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rundrücken stoppen
Quality criteria: Beide Schulterblätter bleiben ruhig. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schulterblätter bleiben ruhig. Mit leeren Händen beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Vorneigung unter direkter Aufsicht üben und bei Rundrücken stoppen.
Fallback: Mit leeren Händen beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-hand towel concentration curl
Summary: Steady the elbows between the thighs
Purpose: Steady the elbows between the thighs
Setup: Sit wide on a solid box and hinge forward. Brace the upper arms against the inner thighs and hold a short rolled towel with both palms up.
Starting position: Sit wide on a solid box and hinge forward. Brace the upper arms against the inner thighs and hold a short rolled towel with both palms up.
Ordered execution: 1. Sit wide on a solid box and hinge forward. Brace the upper arms against the inner thighs and hold a short rolled towel with both palms up.
2. Bend the elbows and curl the towel from between the knees towards the chest.
3. Extend the arms slowly and sit upright only after the set.
Finish and reset: Extend the arms slowly and sit upright only after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulder blades steady; Require direct supervision and a stable hinge first and stop if the back rounds
Quality criteria: Keep both shoulder blades steady. Require direct supervision and a stable hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep both shoulder blades steady. Curl empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge first and stop if the back rounds.
Fallback: Curl empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box leaning forward elbows against inner thighs. Both hands hold single short towel between knees, curl toward chest, lower.'),
  ('named/spruce/inside-v1.png','dc94f62b5eefdb4fc3ea15b060bb679a90db99e235d2e48dd0c16b1bd1c6e0a8',2172,724,'ez bar seated close grip concentration curl','1682','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cc835480-775b-467b-bb9f-9ec1392774be

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiger Konzentrationscurl mit Softball
Summary: Den einseitigen Zug mit abgestütztem Oberarm steuern
Purpose: Den einseitigen Zug mit abgestütztem Oberarm steuern
Setup: Breit auf einem festen Kasten sitzen und leicht vorbeugen. Einen Oberarm innen am Oberschenkel ablegen und einen kleinen Softball in der nach oben offenen Hand halten.
Starting position: Breit auf einem festen Kasten sitzen und leicht vorbeugen. Einen Oberarm innen am Oberschenkel ablegen und einen kleinen Softball in der nach oben offenen Hand halten.
Ordered execution: 1. Breit auf einem festen Kasten sitzen und leicht vorbeugen. Einen Oberarm innen am Oberschenkel ablegen und einen kleinen Softball in der nach oben offenen Hand halten.
2. Den Ellenbogen beugen und den Ball in Richtung Schulter führen.
3. Den Unterarm langsam senken und nach dem Durchgang die Seite wechseln.
Finish and reset: Den Unterarm langsam senken und nach dem Durchgang die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberarm oberhalb des Knies abstützen; Erst nach stabiler Sitzposition unter direkter Aufsicht üben und bei Schulterausweichen stoppen
Quality criteria: Den Oberarm oberhalb des Knies abstützen. Erst nach stabiler Sitzposition unter direkter Aufsicht üben und bei Schulterausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberarm oberhalb des Knies abstützen. Mit leerer Hand beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Sitzposition unter direkter Aufsicht üben und bei Schulterausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Sitzposition unter direkter Aufsicht üben und bei Schulterausweichen stoppen.
Fallback: Mit leerer Hand beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm soft ball concentration curl
Summary: Control one curl with upper arm support
Purpose: Control one curl with upper arm support
Setup: Sit wide on a solid box and lean forward slightly. Rest one upper arm against the inner thigh and hold a small soft ball in the upturned palm.
Starting position: Sit wide on a solid box and lean forward slightly. Rest one upper arm against the inner thigh and hold a small soft ball in the upturned palm.
Ordered execution: 1. Sit wide on a solid box and lean forward slightly. Rest one upper arm against the inner thigh and hold a small soft ball in the upturned palm.
2. Bend the elbow and bring the ball towards the shoulder.
3. Lower the forearm slowly and switch sides after the set.
Finish and reset: Lower the forearm slowly and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Support the upper arm above the knee; Require direct supervision and a stable seat first and stop if the shoulder shifts
Quality criteria: Support the upper arm above the knee. Require direct supervision and a stable seat first and stop if the shoulder shifts.
Common mistakes and corrections: Control is lost. → Support the upper arm above the knee. Curl an empty hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable seat first and stop if the shoulder shifts.
Prerequisites: Understand the stop signal. Require direct supervision and a stable seat first and stop if the shoulder shifts.
Fallback: Curl an empty hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit wide on box leaning forward, one upper arm against inner thigh; one small foam ball palm up between knees, curl towards shoulder, lower.'),
  ('named/spruce/thigh-v1.png','fbd16392d8f8d28877f86d1c448784fbc3de2fc91d9b2c8090735071fc530d75',2172,724,'ez barbell seated curls','1458','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 53eca59d-471a-4b06-bc04-55e04326f85b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: SZ-Curl im Sitz mit Oberarmen auf den Oberschenkeln
Summary: Beide Ellenbogen bei abgestützten Oberarmen gleichzeitig beugen
Purpose: Beide Ellenbogen bei abgestützten Oberarmen gleichzeitig beugen
Setup: Auf einem festen Kasten sitzen, aus der Hüfte vorbeugen und die Oberarme auf den Oberschenkeln ablegen. Eine leichte SZ-Übungsstange ohne Scheiben im Untergriff vor den Knien halten.
Starting position: Auf einem festen Kasten sitzen, aus der Hüfte vorbeugen und die Oberarme auf den Oberschenkeln ablegen. Eine leichte SZ-Übungsstange ohne Scheiben im Untergriff vor den Knien halten.
Ordered execution: 1. Auf einem festen Kasten sitzen, aus der Hüfte vorbeugen und die Oberarme auf den Oberschenkeln ablegen. Eine leichte SZ-Übungsstange ohne Scheiben im Untergriff vor den Knien halten.
2. Die Stange durch Beugen der Ellenbogen zur Brust führen und die Oberarme aufliegen lassen.
3. Die Stange kontrolliert vor die Knie senken und vor dem Aufrichten abgeben.
Finish and reset: Die Stange kontrolliert vor die Knie senken und vor dem Aufrichten abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bewegt sich frei vor den Knien; Erst nach sicherer Auflage unter direkter Aufsicht üben und bei Rundrücken stoppen
Quality criteria: Die Stange bewegt sich frei vor den Knien. Erst nach sicherer Auflage unter direkter Aufsicht üben und bei Rundrücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bewegt sich frei vor den Knien. Die Bewegung ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Auflage unter direkter Aufsicht üben und bei Rundrücken stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Auflage unter direkter Aufsicht üben und bei Rundrücken stoppen.
Fallback: Die Bewegung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated EZ-bar curl with upper arms on thighs
Summary: Bend both elbows together with the upper arms supported
Purpose: Bend both elbows together with the upper arms supported
Setup: Sit on a firm box, hinge forward and rest the upper arms on the thighs. Hold a light unplated EZ practice bar palms up in front of the knees.
Starting position: Sit on a firm box, hinge forward and rest the upper arms on the thighs. Hold a light unplated EZ practice bar palms up in front of the knees.
Ordered execution: 1. Sit on a firm box, hinge forward and rest the upper arms on the thighs. Hold a light unplated EZ practice bar palms up in front of the knees.
2. Curl the bar towards the chest while the upper arms stay supported.
3. Lower the bar under control in front of the knees and hand it off before sitting tall.
Finish and reset: Lower the bar under control in front of the knees and hand it off before sitting tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar clear of the knees; Require direct supervision and secure support first and stop if the back rounds
Quality criteria: Keep the bar clear of the knees. Require direct supervision and secure support first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the bar clear of the knees. Practise without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and secure support first and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and secure support first and stop if the back rounds.
Fallback: Practise without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit leaning forward on box with upper arms on thighs, single light W-shaped EZ bar without plates. Lower arms hang in front of knees, curl upwards, lower.'),
  ('named/spruce/curl-v1.png','df07d35834fd005626f96257f3db44887e7a7a3fda6123f37ea932a2cb147d2b',2172,724,'barbell curl','0031','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89ea7d0d-b0c2-41a3-a8fe-371223d8ef89

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl im schulterbreiten Untergriff
Summary: Die Ellenbogen beidseitig gegen eine leichte Last beugen
Purpose: Die Ellenbogen beidseitig gegen eine leichte Last beugen
Setup: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben schulterbreit im Untergriff vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben schulterbreit im Untergriff vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und eine leichte Übungsstange ohne Scheiben schulterbreit im Untergriff vor den Oberschenkeln halten.
2. Beide Ellenbogen beugen und die Stange in einem Bogen Richtung Schultern führen.
3. Die Stange ruhig vor die Oberschenkel absenken und die Arme lang werden lassen.
Finish and reset: Die Stange ruhig vor die Oberschenkel absenken und die Arme lang werden lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben an den Seiten; Unter direkter Aufsicht erst nach stabiler Probe ohne Last üben und bei Rücklage stoppen
Quality criteria: Die Oberarme bleiben an den Seiten. Unter direkter Aufsicht erst nach stabiler Probe ohne Last üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben an den Seiten. Mit leeren Händen beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Probe ohne Last üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Probe ohne Last üben und bei Rücklage stoppen.
Fallback: Mit leeren Händen beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width underhand barbell curl
Summary: Bend both elbows against a light load
Purpose: Bend both elbows against a light load
Setup: Stand tall holding a light unplated practice bar palms up at shoulder width in front of the thighs.
Starting position: Stand tall holding a light unplated practice bar palms up at shoulder width in front of the thighs.
Ordered execution: 1. Stand tall holding a light unplated practice bar palms up at shoulder width in front of the thighs.
2. Bend both elbows and guide the bar in an arc towards the shoulders.
3. Lower the bar smoothly to the thighs and lengthen the arms.
Finish and reset: Lower the bar smoothly to the thighs and lengthen the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms beside the body; Require direct supervision and a stable unloaded rehearsal first and stop if leaning back
Quality criteria: Keep the upper arms beside the body. Require direct supervision and a stable unloaded rehearsal first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the upper arms beside the body. Curl empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable unloaded rehearsal first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a stable unloaded rehearsal first and stop if leaning back.
Fallback: Curl empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bare straight bar palms up shoulder width. Stand, bar at thighs, curl to chest, lower. No discs.'),
  ('named/spruce/drag-v1.png','008b8dd9c6530d9883ff8d69cc2be8efb3145ac7c71a15f62306076dbfcef75e',2172,724,'barbell drag curl','0038','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7fd1697c-95b6-4b71-a57a-8bd5f45ba82d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Körpernaher Langhantelcurl
Summary: Die Stange beim Beugen nah am Rumpf nach oben führen
Purpose: Die Stange beim Beugen nah am Rumpf nach oben führen
Setup: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Untergriff vor den Oberschenkeln halten.
Starting position: Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Untergriff vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht stehen und eine leichte Übungsstange ohne Scheiben im Untergriff vor den Oberschenkeln halten.
2. Die Stange dicht am Körper bis zum unteren Brustkorb hochziehen. Die Ellenbogen gleiten dabei leicht nach hinten.
3. Die Stange kontrolliert am Rumpf entlang zurückführen und die Ellenbogen neben dem Körper sammeln.
Finish and reset: Die Stange kontrolliert am Rumpf entlang zurückführen und die Ellenbogen neben dem Körper sammeln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Erst nach sicherem Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen
Quality criteria: Die Handgelenke bleiben gerade. Erst nach sicherem Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Weg ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Fallback: Den Weg ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-path barbell drag curl
Summary: Guide the bar close to the trunk as the elbows bend
Purpose: Guide the bar close to the trunk as the elbows bend
Setup: Stand tall holding a light unplated practice bar in front of the thighs with palms forward.
Starting position: Stand tall holding a light unplated practice bar in front of the thighs with palms forward.
Ordered execution: 1. Stand tall holding a light unplated practice bar in front of the thighs with palms forward.
2. Draw the bar up close to the body towards the lower chest. Let the elbows glide slightly back.
3. Return the bar close to the trunk under control and finish with elbows beside the body.
Finish and reset: Return the bar close to the trunk under control and finish with elbows beside the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Require direct supervision and a steady curl first and stop for shoulder pressure
Quality criteria: Keep the wrists straight. Require direct supervision and a steady curl first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Practise the path without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady curl first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a steady curl first and stop for shoulder pressure.
Fallback: Practise the path without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Straight bare bar held palms up against thighs, slides close up torso to ribs with elbows slightly back, returns.'),
  ('named/spruce/reverse-v1.png','d96c940ff70d77652bcb3c1236b4547d0a9c2784eb1393055e7464885b175b19',2172,724,'barbell reverse curl','0080','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1589ffd3-4974-4061-87ad-81bc48e89969

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl im schulterbreiten Obergriff
Summary: Die Unterarme beim Beugen im Obergriff kräftigen
Purpose: Die Unterarme beim Beugen im Obergriff kräftigen
Setup: Hüftbreit stehen und eine leichte Übungsstange ohne Scheiben schulterbreit vor den Oberschenkeln greifen. Die Handrücken zeigen nach vorn.
Starting position: Hüftbreit stehen und eine leichte Übungsstange ohne Scheiben schulterbreit vor den Oberschenkeln greifen. Die Handrücken zeigen nach vorn.
Ordered execution: 1. Hüftbreit stehen und eine leichte Übungsstange ohne Scheiben schulterbreit vor den Oberschenkeln greifen. Die Handrücken zeigen nach vorn.
2. Mit ruhigen Oberarmen die Stange vor die Brust führen. Die Handrücken bleiben oben.
3. Die Stange kontrolliert zu den Oberschenkeln zurückführen.
Finish and reset: Die Stange kontrolliert zu den Oberschenkeln zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme und Hände bilden eine Linie; Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei knickenden Handgelenken stoppen
Quality criteria: Die Unterarme und Hände bilden eine Linie. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei knickenden Handgelenken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme und Hände bilden eine Linie. Mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei knickenden Handgelenken stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei knickenden Handgelenken stoppen.
Fallback: Mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width overhand barbell curl
Summary: Strengthen the forearms during an overhand curl
Purpose: Strengthen the forearms during an overhand curl
Setup: Stand hip-width apart and grasp a light unplated practice bar at shoulder width in front of the thighs. Face the backs of the hands forward.
Starting position: Stand hip-width apart and grasp a light unplated practice bar at shoulder width in front of the thighs. Face the backs of the hands forward.
Ordered execution: 1. Stand hip-width apart and grasp a light unplated practice bar at shoulder width in front of the thighs. Face the backs of the hands forward.
2. With upper arms still bring the bar towards the chest. Keep the backs of the hands uppermost.
3. Guide the bar back to the thighs under control.
Finish and reset: Guide the bar back to the thighs under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the hands and forearms; Require direct supervision and a secure overhand grip first and stop if wrists bend
Quality criteria: Align the hands and forearms. Require direct supervision and a secure overhand grip first and stop if wrists bend.
Common mistakes and corrections: Control is lost. → Align the hands and forearms. Rehearse empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure overhand grip first and stop if wrists bend.
Prerequisites: Understand the stop signal. Require direct supervision and a secure overhand grip first and stop if wrists bend.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands knuckles UP overhand grip straight bar shoulder-width. Thighs, curl to chest, lower. No plates.'),
  ('named/spruce/close-v2.png','edd9f6c90993863e08fd33eb35cff299fae89b56ea1ffd0ee2cddffab02f8f77',2172,724,'barbell standing close grip curl','0106','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 167ec200-9e2f-4505-990b-994a1d422588

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl im engen Untergriff
Summary: Eine engere Handposition beim beidarmigen Beugen kontrollieren
Purpose: Eine engere Handposition beim beidarmigen Beugen kontrollieren
Setup: Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas enger als schulterbreit im Untergriff halten. Die Füße stehen hüftbreit.
Starting position: Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas enger als schulterbreit im Untergriff halten. Die Füße stehen hüftbreit.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas enger als schulterbreit im Untergriff halten. Die Füße stehen hüftbreit.
2. Die Ellenbogen am Rumpf beugen und die Stange im Bogen Richtung Brust führen.
3. Die Stange langsam wieder vor die Oberschenkel senken.
Finish and reset: Die Stange langsam wieder vor die Oberschenkel senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände nur so eng setzen, wie die Handgelenke gerade bleiben; Erst nach sicherem schulterbreitem Curl unter direkter Aufsicht üben und bei Druck im Handgelenk abbrechen
Quality criteria: Die Hände nur so eng setzen, wie die Handgelenke gerade bleiben. Erst nach sicherem schulterbreitem Curl unter direkter Aufsicht üben und bei Druck im Handgelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände nur so eng setzen, wie die Handgelenke gerade bleiben. Die Hände etwas weiter auseinander setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem schulterbreitem Curl unter direkter Aufsicht üben und bei Druck im Handgelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem schulterbreitem Curl unter direkter Aufsicht üben und bei Druck im Handgelenk abbrechen.
Fallback: Die Hände etwas weiter auseinander setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow underhand barbell curl
Summary: Control a closer hand position while bending both elbows
Purpose: Control a closer hand position while bending both elbows
Setup: Hold a light unplated practice bar palms up with hands just inside shoulder width. Stand hip-width apart.
Starting position: Hold a light unplated practice bar palms up with hands just inside shoulder width. Stand hip-width apart.
Ordered execution: 1. Hold a light unplated practice bar palms up with hands just inside shoulder width. Stand hip-width apart.
2. Bend the elbows next to the trunk and curl the bar towards the chest.
3. Slowly lower the bar to the front of the thighs.
Finish and reset: Slowly lower the bar to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use only a width that keeps the wrists straight; Require direct supervision and a steady shoulder-width curl first and stop for wrist pressure
Quality criteria: Use only a width that keeps the wrists straight. Require direct supervision and a steady shoulder-width curl first and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Use only a width that keeps the wrists straight. Space the hands slightly wider.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady shoulder-width curl first and stop for wrist pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a steady shoulder-width curl first and stop for wrist pressure.
Fallback: Space the hands slightly wider
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight bare bar, hands very close together palms up inside shoulder-width, curl both arms to chest, lower. Grip should be narrow: hands nearly touch each other on the center of the straight bar, about ONE fist gap apart in EVERY view. Elbows close at ribs.'),
  ('named/spruce/wide-v1.png','bc48cab265c4cf94abee8043c40aef991cd27c45661ca283aa12d73523821263',2172,724,'barbell standing wide-grip curl','0113','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0e4c8af2-abf6-4f7c-a90f-5097e8c50214

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Langhantelcurl im weiten Obergriff
Summary: Die Unterarme bei breiterer Griffposition kontrollieren
Purpose: Die Unterarme bei breiterer Griffposition kontrollieren
Setup: Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas weiter als schulterbreit von oben greifen. Die Stange ruht vor den Oberschenkeln.
Starting position: Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas weiter als schulterbreit von oben greifen. Die Stange ruht vor den Oberschenkeln.
Ordered execution: 1. Eine leichte Übungsstange ohne Scheiben mit beiden Händen etwas weiter als schulterbreit von oben greifen. Die Stange ruht vor den Oberschenkeln.
2. Die Ellenbogen beugen und die Stange ohne Schwung bis vor die unteren Rippen führen.
3. Die Stange auf demselben Weg langsam zurückführen.
Finish and reset: Die Stange auf demselben Weg langsam zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief und die Handgelenke gerade; Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei Ellenbogendruck stoppen
Quality criteria: Die Schultern bleiben tief und die Handgelenke gerade. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief und die Handgelenke gerade. Schulterbreit greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Obergriff unter direkter Aufsicht üben und bei Ellenbogendruck stoppen.
Fallback: Schulterbreit greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide overhand barbell curl
Summary: Control the forearms with a wider grip
Purpose: Control the forearms with a wider grip
Setup: Grasp a light unplated practice bar from above with hands just outside shoulder width. Rest the bar in front of the thighs.
Starting position: Grasp a light unplated practice bar from above with hands just outside shoulder width. Rest the bar in front of the thighs.
Ordered execution: 1. Grasp a light unplated practice bar from above with hands just outside shoulder width. Rest the bar in front of the thighs.
2. Bend both elbows and curl the bar towards the lower ribs without swinging.
3. Lower the bar slowly along the same path.
Finish and reset: Lower the bar slowly along the same path.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low and wrists straight; Require direct supervision and a steady overhand grip first and stop for elbow pressure
Quality criteria: Keep shoulders low and wrists straight. Require direct supervision and a steady overhand grip first and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Keep shoulders low and wrists straight. Use shoulder-width spacing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady overhand grip first and stop for elbow pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a steady overhand grip first and stop for elbow pressure.
Fallback: Use shoulder-width spacing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight bare bar held with wide overhand grip outside shoulder width, knuckles up. Thighs, curl to lower ribs, return.'),
  ('named/spruce/angled-v1.png','6977dffa66a05000e434dc2be9bc3a7f12d2e4634aa22cb2400d80678c3ce909',2172,724,'ez barbell curl','0447','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 12cb3f62-1a54-4d9a-8b48-9314eb95f77f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: SZ-Curl im schrägen Untergriff
Summary: Die Ellenbogen mit entspannten Handgelenken beugen
Purpose: Die Ellenbogen mit entspannten Handgelenken beugen
Setup: Hüftbreit stehen und eine leichte SZ-Übungsstange ohne Scheiben schulterbreit an den schrägen Griffen von unten fassen.
Starting position: Hüftbreit stehen und eine leichte SZ-Übungsstange ohne Scheiben schulterbreit an den schrägen Griffen von unten fassen.
Ordered execution: 1. Hüftbreit stehen und eine leichte SZ-Übungsstange ohne Scheiben schulterbreit an den schrägen Griffen von unten fassen.
2. Die Ellenbogen körpernah beugen und die Stange in Richtung Schultern führen.
3. Die Stange gleichmäßig vor die Oberschenkel zurückführen.
Finish and reset: Die Stange gleichmäßig vor die Oberschenkel zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handflächen zeigen schräg nach oben; Unter direkter Aufsicht erst nach sicherem Griff üben und bei Schwung stoppen
Quality criteria: Die Handflächen zeigen schräg nach oben. Unter direkter Aufsicht erst nach sicherem Griff üben und bei Schwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handflächen zeigen schräg nach oben. Die Bewegung ohne Stange üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Griff üben und bei Schwung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Griff üben und bei Schwung stoppen.
Fallback: Die Bewegung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing angled underhand EZ-bar curl
Summary: Bend the elbows with relaxed wrists
Purpose: Bend the elbows with relaxed wrists
Setup: Stand hip-width apart and grasp the angled sections of a light unplated EZ practice bar from below at shoulder width.
Starting position: Stand hip-width apart and grasp the angled sections of a light unplated EZ practice bar from below at shoulder width.
Ordered execution: 1. Stand hip-width apart and grasp the angled sections of a light unplated EZ practice bar from below at shoulder width.
2. Keep the elbows close and curl the bar towards the shoulders.
3. Lower evenly to the front of the thighs.
Finish and reset: Lower evenly to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Angle the palms diagonally up; Require direct supervision and a secure grip first and stop if swinging
Quality criteria: Angle the palms diagonally up. Require direct supervision and a secure grip first and stop if swinging.
Common mistakes and corrections: Control is lost. → Angle the palms diagonally up. Rehearse without a bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure grip first and stop if swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a secure grip first and stop if swinging.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One distinct zigzag EZ curl bar without plates, shoulder width underhand grip. Thighs, curl toward chest, return.'),
  ('named/spruce/wideangle-v1.png','0cece0b0b9ee11dc00d49142543b3e905d0d84d268e29fd834a83f09bf4fa149',2172,724,'ez-barbell standing wide grip biceps curl','2741','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c6dbb7de-435e-4f9d-a9c4-fa3351ebdcf7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: SZ-Curl im weiten Untergriff
Summary: Den äußeren Griff der SZ-Stange kontrolliert führen
Purpose: Den äußeren Griff der SZ-Stange kontrolliert führen
Setup: Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von unten fassen. Die Hände stehen etwas weiter als schulterbreit.
Starting position: Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von unten fassen. Die Hände stehen etwas weiter als schulterbreit.
Ordered execution: 1. Aufrecht stehen und eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von unten fassen. Die Hände stehen etwas weiter als schulterbreit.
2. Mit ruhigen Oberarmen die Stange vor die Brust führen.
3. Die Stange langsam vor die Beine senken und sicher abgeben.
Finish and reset: Die Stange langsam vor die Beine senken und sicher abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke folgen der Griffschräge; Erst nach stabilem SZ-Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen
Quality criteria: Die Handgelenke folgen der Griffschräge. Erst nach stabilem SZ-Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke folgen der Griffschräge. Die inneren Griffstellen nutzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem SZ-Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem SZ-Curl unter direkter Aufsicht üben und bei Schulterdruck stoppen.
Fallback: Die inneren Griffstellen nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide underhand EZ-bar curl
Summary: Control the outer grips of an EZ bar
Purpose: Control the outer grips of an EZ bar
Setup: Stand tall and hold the outer angled sections of a light unplated EZ practice bar from below. Space the hands slightly outside shoulder width.
Starting position: Stand tall and hold the outer angled sections of a light unplated EZ practice bar from below. Space the hands slightly outside shoulder width.
Ordered execution: 1. Stand tall and hold the outer angled sections of a light unplated EZ practice bar from below. Space the hands slightly outside shoulder width.
2. With steady upper arms curl the bar towards the chest.
3. Lower slowly in front of the legs and hand off securely.
Finish and reset: Lower slowly in front of the legs and hand off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the wrists with the angled grips; Require direct supervision and a steady EZ-bar curl first and stop for shoulder pressure
Quality criteria: Align the wrists with the angled grips. Require direct supervision and a steady EZ-bar curl first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Align the wrists with the angled grips. Use the inner grips.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady EZ-bar curl first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a steady EZ-bar curl first and stop for shoulder pressure.
Fallback: Use the inner grips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Broad outer underhand grip on bare zigzag EZ bar, hands visibly outside shoulders. Thighs, up to chest, down.'),
  ('named/spruce/olympic-v1.png','b07e29c5c439181a2dc99260d74aa418cba53065b3d5ae471ca1966484c91f14',2172,724,'olympic barbell hammer curl','0636','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 36479c11-de56-4ea5-8b48-3eda8d5387e7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Olympische Langhantel / Olympic barbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Obergriffcurl mit leerer Olympiastange
Summary: Die längere Stange beim Beugen im Gleichgewicht halten
Purpose: Die längere Stange beim Beugen im Gleichgewicht halten
Setup: Mit viel Platz auf beiden Seiten eine geeignete leere Olympiastange unter direkter Hilfestellung mittig im schulterbreiten Obergriff übernehmen. Die Stange vor den Beinen ausbalancieren.
Starting position: Mit viel Platz auf beiden Seiten eine geeignete leere Olympiastange unter direkter Hilfestellung mittig im schulterbreiten Obergriff übernehmen. Die Stange vor den Beinen ausbalancieren.
Ordered execution: 1. Mit viel Platz auf beiden Seiten eine geeignete leere Olympiastange unter direkter Hilfestellung mittig im schulterbreiten Obergriff übernehmen. Die Stange vor den Beinen ausbalancieren.
2. Bei ruhigem Rumpf beide Ellenbogen beugen und die Stange nur bis zu den unteren Rippen führen.
3. Die Stange gleichmäßig vor die Beine senken und mit Hilfe abgeben.
Finish and reset: Die Stange gleichmäßig vor die Beine senken und mit Hilfe abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Stangenenden bleiben auf gleicher Höhe; Nur für erfahrene Erwachsene nach Prüfung des Eigengewichts und sicherem Obergriff unter direkter Einzelaufsicht und bei Kippen sofort abbrechen
Quality criteria: Beide Stangenenden bleiben auf gleicher Höhe. Nur für erfahrene Erwachsene nach Prüfung des Eigengewichts und sicherem Obergriff unter direkter Einzelaufsicht und bei Kippen sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Stangenenden bleiben auf gleicher Höhe. Eine kurze leichte Übungsstange verwenden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für erfahrene Erwachsene nach Prüfung des Eigengewichts und sicherem Obergriff unter direkter Einzelaufsicht und bei Kippen sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Nur für erfahrene Erwachsene nach Prüfung des Eigengewichts und sicherem Obergriff unter direkter Einzelaufsicht und bei Kippen sofort abbrechen.
Fallback: Eine kurze leichte Übungsstange verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand curl with an empty Olympic bar
Summary: Balance a longer bar during elbow flexion
Purpose: Balance a longer bar during elbow flexion
Setup: With clear space on both sides receive a suitable empty Olympic bar from a spotter in a centred shoulder-width overhand grip. Balance it in front of the legs.
Starting position: With clear space on both sides receive a suitable empty Olympic bar from a spotter in a centred shoulder-width overhand grip. Balance it in front of the legs.
Ordered execution: 1. With clear space on both sides receive a suitable empty Olympic bar from a spotter in a centred shoulder-width overhand grip. Balance it in front of the legs.
2. Keep the trunk still and bend both elbows to raise the bar only to the lower ribs.
3. Lower evenly in front of the legs and hand it back with assistance.
Finish and reset: Lower evenly in front of the legs and hand it back with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ends of the bar level; Only for experienced adults after checking bar weight and grip under direct one-to-one supervision and stop immediately for tilting
Quality criteria: Keep the ends of the bar level. Only for experienced adults after checking bar weight and grip under direct one-to-one supervision and stop immediately for tilting.
Common mistakes and corrections: Control is lost. → Keep the ends of the bar level. Use a short light practice bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for experienced adults after checking bar weight and grip under direct one-to-one supervision and stop immediately for tilting.
Prerequisites: Understand the stop signal. Only for experienced adults after checking bar weight and grip under direct one-to-one supervision and stop immediately for tilting.
Fallback: Use a short light practice bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Long EMPTY Olympic bar with thick end sleeves, no plates, knuckles up. Stand, bar at thighs, curl to lower ribs, return.'),
  ('named/spruce/bent-v3.png','d17d6e67bc66089632496a8931f357cf12dacbafab8a7f8d71d5b92bb62b42e1',2172,724,'barbell bent arm pullover - powerful variation','EnPivTL','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: abbe65c6-7d99-4c56-880b-10bf580a4038

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Überzug mit gebeugten Armen und Handtuch auf der Bank
Summary: Die Schultern mit kurzem Hebel kontrolliert bewegen
Purpose: Die Schultern mit kurzem Hebel kontrolliert bewegen
Setup: Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein Handtuch mit beiden Händen über der Brust halten und die Ellenbogen deutlich beugen.
Starting position: Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein Handtuch mit beiden Händen über der Brust halten und die Ellenbogen deutlich beugen.
Ordered execution: 1. Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein Handtuch mit beiden Händen über der Brust halten und die Ellenbogen deutlich beugen.
2. Bei festem Ellenbogenwinkel das Tuch in einem kleinen Bogen zum Scheitel führen.
3. Das Tuch aus den Schultern wieder über die Brust ziehen.
Finish and reset: Das Tuch aus den Schultern wieder über die Brust ziehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben unten; Unter direkter Aufsicht erst nach stabiler Rückenlage üben und bei Schulterdruck stoppen
Quality criteria: Die Rippen bleiben unten. Unter direkter Aufsicht erst nach stabiler Rückenlage üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben unten. Den Bogen verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach stabiler Rückenlage üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach stabiler Rückenlage üben und bei Schulterdruck stoppen.
Fallback: Den Bogen verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-arm towel pullover on a bench
Summary: Control shoulder movement with a short lever
Purpose: Control shoulder movement with a short lever
Setup: Rest the head and back on a firm flat bench and plant both feet. Hold a towel in both hands over the chest with a clear bend in the elbows.
Starting position: Rest the head and back on a firm flat bench and plant both feet. Hold a towel in both hands over the chest with a clear bend in the elbows.
Ordered execution: 1. Rest the head and back on a firm flat bench and plant both feet. Hold a towel in both hands over the chest with a clear bend in the elbows.
2. Keep the elbow angle fixed and sweep the towel a short way towards the crown of the head.
3. Draw the towel back above the chest from the shoulders.
Finish and reset: Draw the towel back above the chest from the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs down; Require direct supervision and a stable supine position first and stop for shoulder pressure
Quality criteria: Keep the ribs down. Require direct supervision and a stable supine position first and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the ribs down. Shorten the arc.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable supine position first and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a stable supine position first and stop for shoulder pressure.
Fallback: Shorten the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on flat bench, two hands hold ONE towel above chest. Elbows deeply bent and fixed. Short sweep to above head then back. Essential: TOWEL PULLOVER. Hands and elbows move TOGETHER. Maintain fixed slightly bent elbow throughout; move from shoulders so upper arms themselves rotate from vertical above chest to 45 degrees towards floor alongside ears. Not an elbow extension. In the MIDDLE FRAME show BOTH ELBOW JOINTS clearly to the LEFT of the face beyond the crown, with towel rolled tightly like a cylinder held far beyond the head. No fabric over the eyes. Shoulders rotate. Upper arms should point towards top left instead of vertical in frame two, elbows bend by 30 degrees only.'),
  ('named/spruce/straight-v1.png','f7558b6ab85acc379859f9bef07fa5b233e9ba063e58312c9fd5d14d2e84c244',2172,724,'barbell pullover','0073','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 23631aa5-b265-4b84-8afd-ae9a80c737d3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Langarmiger Handtuchüberzug auf der Bank
Summary: Den Bewegungsbogen mit langen Armen kontrollieren
Purpose: Den Bewegungsbogen mit langen Armen kontrollieren
Setup: In Rückenlage Kopf und Rücken auf einer festen Flachbank ablegen, beide Füße aufstellen und das Handtuch mit langen Armen über die Brust strecken.
Starting position: In Rückenlage Kopf und Rücken auf einer festen Flachbank ablegen, beide Füße aufstellen und das Handtuch mit langen Armen über die Brust strecken.
Ordered execution: 1. In Rückenlage Kopf und Rücken auf einer festen Flachbank ablegen, beide Füße aufstellen und das Handtuch mit langen Armen über die Brust strecken.
2. Das Tuch mit weichen Ellenbogen in einem weiten Bogen bis höchstens neben die Ohren führen.
3. Beide Arme gemeinsam im selben Bogen über die Brust zurückführen.
Finish and reset: Beide Arme gemeinsam im selben Bogen über die Brust zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den unteren Rücken ruhig halten; Erst nach sicherem kurzem Überzug unter direkter Aufsicht üben und bei abhebenden Rippen umkehren
Quality criteria: Den unteren Rücken ruhig halten. Erst nach sicherem kurzem Überzug unter direkter Aufsicht üben und bei abhebenden Rippen umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Den unteren Rücken ruhig halten. Die Ellenbogen stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem kurzem Überzug unter direkter Aufsicht üben und bei abhebenden Rippen umkehren.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem kurzem Überzug unter direkter Aufsicht üben und bei abhebenden Rippen umkehren.
Fallback: Die Ellenbogen stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long-arm towel pullover on a bench
Summary: Control the arc with long arms
Purpose: Control the arc with long arms
Setup: Lie face up with head and back supported on a solid flat bench, plant both feet and reach a towel above the chest on long arms.
Starting position: Lie face up with head and back supported on a solid flat bench, plant both feet and reach a towel above the chest on long arms.
Ordered execution: 1. Lie face up with head and back supported on a solid flat bench, plant both feet and reach a towel above the chest on long arms.
2. Sweep the towel in a wide arc with soft elbows no further than the ears.
3. Guide both arms back above the chest along the same arc.
Finish and reset: Guide both arms back above the chest along the same arc.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the lower back steady; Require direct supervision and a steady short pullover first and turn back if the ribs lift
Quality criteria: Keep the lower back steady. Require direct supervision and a steady short pullover first and turn back if the ribs lift.
Common mistakes and corrections: Control is lost. → Keep the lower back steady. Bend the elbows further.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady short pullover first and turn back if the ribs lift.
Prerequisites: Understand the stop signal. Require direct supervision and a steady short pullover first and turn back if the ribs lift.
Fallback: Bend the elbows further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on flat bench face up holding one small towel over chest, long straight arms arc towards ears, back.'),
  ('named/spruce/arc-v1.png','8d339c18faac4602531755f035ef001a598975af30dfbd389dea9e7f473471a4',2172,724,'ez bar lying bent arms pullover','3010','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 571bd7e4-fe13-4173-aa52-bf01a0032d94

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Handtuchüberzug auf der Matte mit schrägem Griff
Summary: Den Überzug mit leicht eingedrehten Händen führen
Purpose: Den Überzug mit leicht eingedrehten Händen führen
Setup: Auf einer Matte in Rückenlage die Füße aufstellen. Beide Enden eines Handtuchs leicht schräg greifen und das Tuch mit weichen Ellenbogen über die Brust halten.
Starting position: Auf einer Matte in Rückenlage die Füße aufstellen. Beide Enden eines Handtuchs leicht schräg greifen und das Tuch mit weichen Ellenbogen über die Brust halten.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße aufstellen. Beide Enden eines Handtuchs leicht schräg greifen und das Tuch mit weichen Ellenbogen über die Brust halten.
2. Das Tuch mit gleichbleibendem Ellenbogenwinkel Richtung Scheitel führen, solange der Rumpf ruhig bleibt.
3. Das Handtuch im Bogen über die Brust zurückziehen.
Finish and reset: Das Handtuch im Bogen über die Brust zurückziehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Griff lässt die Handgelenke gerade; Erst nach freier Schulterbewegung unter direkter Aufsicht üben und bei Hohlkreuz stoppen
Quality criteria: Der Griff lässt die Handgelenke gerade. Erst nach freier Schulterbewegung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Griff lässt die Handgelenke gerade. Das Tuch nur bis über die Augen führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach freier Schulterbewegung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach freier Schulterbewegung unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Fallback: Das Tuch nur bis über die Augen führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Angled-grip towel pullover on a mat
Summary: Guide a pullover with the hands turned slightly inward
Purpose: Guide a pullover with the hands turned slightly inward
Setup: Lie face up on a mat with feet planted. Grasp the ends of a towel at a slight angle and hold it above the chest with soft elbows.
Starting position: Lie face up on a mat with feet planted. Grasp the ends of a towel at a slight angle and hold it above the chest with soft elbows.
Ordered execution: 1. Lie face up on a mat with feet planted. Grasp the ends of a towel at a slight angle and hold it above the chest with soft elbows.
2. Maintain the elbow angle and guide the towel towards the crown of the head only while the trunk stays still.
3. Sweep the towel back above the chest.
Finish and reset: Sweep the towel back above the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Choose a grip that keeps the wrists straight; Require direct supervision and free shoulder movement first and stop if the back arches
Quality criteria: Choose a grip that keeps the wrists straight. Require direct supervision and free shoulder movement first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Choose a grip that keeps the wrists straight. Move the towel only above the eyes.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and free shoulder movement first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and free shoulder movement first and stop if the back arches.
Fallback: Move the towel only above the eyes
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on back on mat, two hands with angled grip on one white towel. Long arms reach above chest, sweep toward crown, return.'),
  ('named/spruce/over-v1.png','d85638f3b62fa0150162c64153c0612b849b5718a3ccfd25a370edf3177c0240',2172,724,'barbell lying triceps extension','0057','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0aaa2d10-57b2-4b01-b132-f5152dd3a7c4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken im Obergriff mit Handtuch auf der Matte
Summary: Die Ellenbogen in Rückenlage bei ruhigen Oberarmen strecken
Purpose: Die Ellenbogen in Rückenlage bei ruhigen Oberarmen strecken
Setup: Auf der Matte in Rückenlage die Füße aufstellen. Ein gerolltes Handtuch im schulterbreiten Obergriff mit den Händen über den Schultern halten.
Starting position: Auf der Matte in Rückenlage die Füße aufstellen. Ein gerolltes Handtuch im schulterbreiten Obergriff mit den Händen über den Schultern halten.
Ordered execution: 1. Auf der Matte in Rückenlage die Füße aufstellen. Ein gerolltes Handtuch im schulterbreiten Obergriff mit den Händen über den Schultern halten.
2. Die Ellenbogen beugen und das Tuch nur ein kleines Stück zur Stirn führen. Reichlich Abstand zum Gesicht lassen.
3. Beide Ellenbogen ruhig strecken und das Tuch wieder über die Schultern bringen.
Finish and reset: Beide Ellenbogen ruhig strecken und das Tuch wieder über die Schultern bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben senkrecht; Unter direkter Aufsicht nur mit weichem Tuch nach sicherem Griff üben und bei Kontrollverlust stoppen
Quality criteria: Die Oberarme bleiben senkrecht. Unter direkter Aufsicht nur mit weichem Tuch nach sicherem Griff üben und bei Kontrollverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben senkrecht. Die Bewegung mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur mit weichem Tuch nach sicherem Griff üben und bei Kontrollverlust stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur mit weichem Tuch nach sicherem Griff üben und bei Kontrollverlust stoppen.
Fallback: Die Bewegung mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine overhand towel triceps extension on a mat
Summary: Straighten the elbows with steady upper arms while lying down
Purpose: Straighten the elbows with steady upper arms while lying down
Setup: Lie on the back on a mat and plant both feet. Hold a rolled towel shoulder-width apart with an overhand grip above the shoulders.
Starting position: Lie on the back on a mat and plant both feet. Hold a rolled towel shoulder-width apart with an overhand grip above the shoulders.
Ordered execution: 1. Lie on the back on a mat and plant both feet. Hold a rolled towel shoulder-width apart with an overhand grip above the shoulders.
2. Bend both elbows to move the towel a short way towards the forehead. Leave ample space above the face.
3. Straighten both elbows smoothly and return the towel above the shoulders.
Finish and reset: Straighten both elbows smoothly and return the towel above the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms vertical; Require direct supervision and a secure grip first and use only a soft towel and stop for loss of control
Quality criteria: Keep upper arms vertical. Require direct supervision and a secure grip first and use only a soft towel and stop for loss of control.
Common mistakes and corrections: Control is lost. → Keep upper arms vertical. Rehearse empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure grip first and use only a soft towel and stop for loss of control.
Prerequisites: Understand the stop signal. Require direct supervision and a secure grip first and use only a soft towel and stop for loss of control.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back on mat. Short rolled towel with knuckles towards head, arms vertical, bend elbows a little toward forehead keeping towel far from face, extend.'),
  ('named/spruce/under-v2.png','e78d43f5db303bf031cb8a0dc4c3ac5634b01099f9a5b3d1271ac435b96ca79e',2172,724,'barbell reverse grip skullcrusher','1721','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5305f0e7-2ecc-477a-bef3-9b04592b6231

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken im Untergriff mit Handtuch auf der Matte
Summary: Das Strecken der Ellenbogen mit zum Gesicht gerichteten Handflächen üben
Purpose: Das Strecken der Ellenbogen mit zum Gesicht gerichteten Handflächen üben
Setup: In Rückenlage auf der Matte die Füße aufstellen und ein gerolltes Handtuch im Untergriff über den Schultern halten. Der Griff ist schulterbreit.
Starting position: In Rückenlage auf der Matte die Füße aufstellen und ein gerolltes Handtuch im Untergriff über den Schultern halten. Der Griff ist schulterbreit.
Ordered execution: 1. In Rückenlage auf der Matte die Füße aufstellen und ein gerolltes Handtuch im Untergriff über den Schultern halten. Der Griff ist schulterbreit.
2. Die Ellenbogen leicht beugen und die Handflächen zum Gesicht richten. Das Tuch bleibt weit oberhalb der Stirn.
3. Die Ellenbogen strecken und das Tuch wieder über die Schultern bringen.
Finish and reset: Die Ellenbogen strecken und das Tuch wieder über die Schultern bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht erst nach sicherem Untergriff üben und bei erzwungener Drehung stoppen
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht erst nach sicherem Untergriff üben und bei erzwungener Drehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Bewegung ohne Tuch üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Untergriff üben und bei erzwungener Drehung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Untergriff üben und bei erzwungener Drehung stoppen.
Fallback: Die Bewegung ohne Tuch üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine underhand towel triceps extension on a mat
Summary: Practise elbow extension with palms towards the face
Purpose: Practise elbow extension with palms towards the face
Setup: Lie on the back on a mat with feet planted and hold a rolled towel above the shoulders in a shoulder-width underhand grip.
Starting position: Lie on the back on a mat with feet planted and hold a rolled towel above the shoulders in a shoulder-width underhand grip.
Ordered execution: 1. Lie on the back on a mat with feet planted and hold a rolled towel above the shoulders in a shoulder-width underhand grip.
2. Bend the elbows a little with palms facing the face. Keep the towel well above the forehead.
3. Straighten the elbows to return the towel above the shoulders.
Finish and reset: Straighten the elbows to return the towel above the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a secure underhand grip first and stop if rotation feels forced
Quality criteria: Keep wrists straight. Require direct supervision and a secure underhand grip first and stop if rotation feels forced.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Rehearse without the towel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure underhand grip first and stop if rotation feels forced.
Prerequisites: Understand the stop signal. Require direct supervision and a secure underhand grip first and stop if rotation feels forced.
Fallback: Rehearse without the towel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on back on mat, rolled towel gripped palms toward face. Keep upper arms upright. Bend elbows a little then extend. Correction: viewed from side at a slight angle. First position upper arms AND forearms vertical. Middle: keep elbows vertically above shoulders completely still. ONLY forearms tip towards face, elbows bent 55 degrees. Towel above forehead. Palms towards face. Then return to vertical.'),
  ('named/spruce/underclose-v1.png','5e0cd5250f4b0324c5883db3cc3afac34921172aa029a480eeff3c2acb77228d',2172,724,'complete style ez bar lying close grip triceps extension behind head','1748','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b95ba412-e0fd-4673-a49d-88f6a5d6da93

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Trizepsstrecken im Untergriff mit Handtuch auf der Bank
Summary: Bei enger Handstellung den Ellenbogenwinkel kontrollieren
Purpose: Bei enger Handstellung den Ellenbogenwinkel kontrollieren
Setup: Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein weiches gerolltes Handtuch im Untergriff etwas enger als schulterbreit über den Schultern halten.
Starting position: Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein weiches gerolltes Handtuch im Untergriff etwas enger als schulterbreit über den Schultern halten.
Ordered execution: 1. Kopf und Rücken auf einer festen Flachbank ablegen und beide Füße aufstellen. Ein weiches gerolltes Handtuch im Untergriff etwas enger als schulterbreit über den Schultern halten.
2. Die Oberarme leicht zum Kopf neigen und die Ellenbogen beugen, bis das Tuch mit sicherem Abstand über dem Scheitel steht.
3. Die Ellenbogen langsam strecken und das Tuch zurück über die Schultern bringen.
Finish and reset: Die Ellenbogen langsam strecken und das Tuch zurück über die Schultern bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Tuch bleibt frei vom Kopf; Erst nach sicherer Probe auf dem Boden unter direkter Aufsicht üben und bei Handgelenksdruck stoppen
Quality criteria: Das Tuch bleibt frei vom Kopf. Erst nach sicherer Probe auf dem Boden unter direkter Aufsicht üben und bei Handgelenksdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Tuch bleibt frei vom Kopf. Schulterbreit greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Probe auf dem Boden unter direkter Aufsicht üben und bei Handgelenksdruck stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Probe auf dem Boden unter direkter Aufsicht üben und bei Handgelenksdruck stoppen.
Fallback: Schulterbreit greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow underhand towel triceps extension on a bench
Summary: Control elbow flexion with a closer grip
Purpose: Control elbow flexion with a closer grip
Setup: Rest the head and back on a firm flat bench and plant both feet. Hold a soft rolled towel above the shoulders palms up just inside shoulder width.
Starting position: Rest the head and back on a firm flat bench and plant both feet. Hold a soft rolled towel above the shoulders palms up just inside shoulder width.
Ordered execution: 1. Rest the head and back on a firm flat bench and plant both feet. Hold a soft rolled towel above the shoulders palms up just inside shoulder width.
2. Angle the upper arms slightly towards the head and bend the elbows until the towel is safely above the crown.
3. Slowly straighten the elbows and bring the towel back above the shoulders.
Finish and reset: Slowly straighten the elbows and bring the towel back above the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the towel clear of the head; Require direct supervision and a secure floor rehearsal first and stop for wrist pressure
Quality criteria: Keep the towel clear of the head. Require direct supervision and a secure floor rehearsal first and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep the towel clear of the head. Use shoulder-width spacing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a secure floor rehearsal first and stop for wrist pressure.
Prerequisites: Understand the stop signal. Require direct supervision and a secure floor rehearsal first and stop for wrist pressure.
Fallback: Use shoulder-width spacing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine flat bench, underhand narrow grip on rolled towel, arms up, bend elbows to bring towel well above top of head, extend.'),
  ('named/spruce/behind-v1.png','f6ddb59f12def492380cae007c75034ed647aa70c35fbe7fc6dd1883dfa2f09f',2172,724,'dynamic style barbell lying back of the head tricep extension','1720','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0cab4c32-e068-41d8-a174-fd619c1fff24

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken zum Scheitel mit Handtuch auf der Bank
Summary: Das Strecken mit leicht geneigten Oberarmen führen
Purpose: Das Strecken mit leicht geneigten Oberarmen führen
Setup: Kopf und Rücken auf einer stabilen Flachbank auflegen und beide Füße aufstellen. Ein Handtuch schulterbreit von oben greifen und die Oberarme aus der Senkrechten leicht zum Kopf neigen.
Starting position: Kopf und Rücken auf einer stabilen Flachbank auflegen und beide Füße aufstellen. Ein Handtuch schulterbreit von oben greifen und die Oberarme aus der Senkrechten leicht zum Kopf neigen.
Ordered execution: 1. Kopf und Rücken auf einer stabilen Flachbank auflegen und beide Füße aufstellen. Ein Handtuch schulterbreit von oben greifen und die Oberarme aus der Senkrechten leicht zum Kopf neigen.
2. Die Ellenbogen langsam beugen und das Tuch in einem kurzen Bogen mit Abstand über den Scheitel führen.
3. Beide Ellenbogen strecken und die Oberarme in der leichten Schräglage lassen.
Finish and reset: Beide Ellenbogen strecken und die Oberarme in der leichten Schräglage lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Nacken bleibt entspannt auf der Bank; Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei ausweichenden Oberarmen stoppen
Quality criteria: Der Nacken bleibt entspannt auf der Bank. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei ausweichenden Oberarmen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Nacken bleibt entspannt auf der Bank. Mit senkrechten Oberarmen beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei ausweichenden Oberarmen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherer Rückenlage üben und bei ausweichenden Oberarmen stoppen.
Fallback: Mit senkrechten Oberarmen beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bench towel triceps extension towards the crown
Summary: Extend the elbows with the upper arms slightly inclined
Purpose: Extend the elbows with the upper arms slightly inclined
Setup: Rest the head and back on a stable flat bench and plant both feet. Take a shoulder-width overhand towel grip and angle the upper arms slightly towards the head from vertical.
Starting position: Rest the head and back on a stable flat bench and plant both feet. Take a shoulder-width overhand towel grip and angle the upper arms slightly towards the head from vertical.
Ordered execution: 1. Rest the head and back on a stable flat bench and plant both feet. Take a shoulder-width overhand towel grip and angle the upper arms slightly towards the head from vertical.
2. Bend the elbows slowly and guide the towel in a short arc well clear of the crown.
3. Extend both elbows while keeping the slight upper arm angle.
Finish and reset: Extend both elbows while keeping the slight upper arm angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the neck comfortably on the bench; Require direct supervision and a steady supine position first and stop if upper arms drift
Quality criteria: Rest the neck comfortably on the bench. Require direct supervision and a steady supine position first and stop if upper arms drift.
Common mistakes and corrections: Control is lost. → Rest the neck comfortably on the bench. Begin with upper arms vertical.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady supine position first and stop if upper arms drift.
Prerequisites: Understand the stop signal. Require direct supervision and a steady supine position first and stop if upper arms drift.
Fallback: Begin with upper arms vertical
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On back flat bench, overhand towel shoulder-width grip, upper arms angled towards head and still, bend elbows above crown then straighten.'),
  ('named/spruce/ball-v2.png','1a7d20a1ac93f9b75772a16fe48990d0d52a8c49a5de06e7979540070330abf6',2172,724,'ez bar french press on exercise ball','1747','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 683bf56f-5f70-47cb-a465-0697b05cb297

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Handtuch / Hand towel (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Handtuchstrecken über Kopf im Ballsitz
Summary: Beim Strecken der Ellenbogen im Sitz stabil bleiben
Purpose: Beim Strecken der Ellenbogen im Sitz stabil bleiben
Setup: Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Ein gerolltes Handtuch mit beiden Händen bequem über den Kopf führen.
Starting position: Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Ein gerolltes Handtuch mit beiden Händen bequem über den Kopf führen.
Ordered execution: 1. Auf einem von der Aufsicht an der Wand gesicherten Gymnastikball sitzen und die Füße breit aufstellen. Ein gerolltes Handtuch mit beiden Händen bequem über den Kopf führen.
2. Die Ellenbogen beugen und das weiche Tuch ein kleines Stück hinter den Scheitel führen.
3. Die Arme nach oben strecken und das Tuch zum Abschluss vor die Brust senken.
Finish and reset: Die Arme nach oben strecken und das Tuch zum Abschluss vor die Brust senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Erst nach stabilem Ballsitz und freier Armhebung unter direkter Aufsicht üben und bei Rollen sofort aufhören
Quality criteria: Die Rippen bleiben über dem Becken. Erst nach stabilem Ballsitz und freier Armhebung unter direkter Aufsicht üben und bei Rollen sofort aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Die Arme ohne Tuch nur leicht beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Ballsitz und freier Armhebung unter direkter Aufsicht üben und bei Rollen sofort aufhören.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Ballsitz und freier Armhebung unter direkter Aufsicht üben und bei Rollen sofort aufhören.
Fallback: Die Arme ohne Tuch nur leicht beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhead towel extension seated on a stability ball
Summary: Stay steady in a seated position while extending the elbows
Purpose: Stay steady in a seated position while extending the elbows
Setup: Sit on a stability ball secured against a wall by the coach and plant the feet wide. Raise a rolled towel comfortably overhead with both hands.
Starting position: Sit on a stability ball secured against a wall by the coach and plant the feet wide. Raise a rolled towel comfortably overhead with both hands.
Ordered execution: 1. Sit on a stability ball secured against a wall by the coach and plant the feet wide. Raise a rolled towel comfortably overhead with both hands.
2. Bend the elbows and guide the soft towel a short way behind the crown.
3. Straighten the arms overhead and finish by lowering the towel in front of the chest.
Finish and reset: Straighten the arms overhead and finish by lowering the towel in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over pelvis; Require direct supervision, a steady ball seat and free arm elevation first and stop immediately if the ball rolls
Quality criteria: Keep ribs over pelvis. Require direct supervision, a steady ball seat and free arm elevation first and stop immediately if the ball rolls.
Common mistakes and corrections: Control is lost. → Keep ribs over pelvis. Bend the elbows slightly with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady ball seat and free arm elevation first and stop immediately if the ball rolls.
Prerequisites: Understand the stop signal. Require direct supervision, a steady ball seat and free arm elevation first and stop immediately if the ball rolls.
Fallback: Bend the elbows slightly with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit tall on large ball secured at wall throughout, both hands hold white towel overhead, elbows bend to lower towel slightly behind head, straighten overhead. Strict profile view from SIDE to show that elbows both keep pointing UP throughout movement. Forearms bend back BEHIND crown, NOT out to the sides. Hands close together with short rolled washcloth. NO shoulder abduction. Keep both elbows above ears.'),
  ('named/spruce/seatedclose-v1.png','940196c7c7c2367ba0a9e5b1f6eea76b18eba9f5d416b13a476630508a14c912',2172,724,'barbell seated close grip behind neck triceps extension','1718','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4ebe1e0e-ed49-422c-9d61-647bd272d636

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enges Handtuchstrecken im Sitz über Kopf
Summary: Das Strecken mit eng geführten Händen im Sitz üben
Purpose: Das Strecken mit eng geführten Händen im Sitz üben
Setup: Auf einem festen Kasten aufrecht sitzen und die Füße aufstellen. Ein gerolltes Handtuch etwas enger als schulterbreit mit beiden Händen über Kopf halten.
Starting position: Auf einem festen Kasten aufrecht sitzen und die Füße aufstellen. Ein gerolltes Handtuch etwas enger als schulterbreit mit beiden Händen über Kopf halten.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen und die Füße aufstellen. Ein gerolltes Handtuch etwas enger als schulterbreit mit beiden Händen über Kopf halten.
2. Die Ellenbogen langsam beugen und das Tuch ein kleines Stück hinter den Scheitel führen.
3. Das Tuch nach oben strecken und vor dem Aufstehen nach vorn absenken.
Finish and reset: Das Tuch nach oben strecken und vor dem Aufstehen nach vorn absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Ellenbogen zeigen nach vorn; Unter direkter Aufsicht erst nach freier Armhebung üben und bei Nackendruck stoppen
Quality criteria: Beide Ellenbogen zeigen nach vorn. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Ellenbogen zeigen nach vorn. Etwas breiter greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach freier Armhebung üben und bei Nackendruck stoppen.
Fallback: Etwas breiter greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Narrow seated overhead towel extension
Summary: Practise extension with the hands close together while seated
Purpose: Practise extension with the hands close together while seated
Setup: Sit tall on a solid box and plant both feet. Hold a rolled towel overhead with both hands just inside shoulder width.
Starting position: Sit tall on a solid box and plant both feet. Hold a rolled towel overhead with both hands just inside shoulder width.
Ordered execution: 1. Sit tall on a solid box and plant both feet. Hold a rolled towel overhead with both hands just inside shoulder width.
2. Slowly bend the elbows and take the towel a little behind the crown.
3. Extend upwards and lower the towel in front before standing.
Finish and reset: Extend upwards and lower the towel in front before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point both elbows forward; Require direct supervision and comfortable overhead reach first and stop for neck pressure
Quality criteria: Point both elbows forward. Require direct supervision and comfortable overhead reach first and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Point both elbows forward. Use a slightly wider grip.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and comfortable overhead reach first and stop for neck pressure.
Prerequisites: Understand the stop signal. Require direct supervision and comfortable overhead reach first and stop for neck pressure.
Fallback: Use a slightly wider grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box. Hands close together with small towel overhead, elbows bend behind head, extend. Keep towel visible throughout.'),
  ('named/spruce/seated-v1.png','067e351057c36696f5a508883903ca32038bdd3be0625dddb466cc71bf8b3aac',2172,724,'barbell seated overhead triceps extension','0092','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b988b0cd-9b17-460c-a7b3-b16ae89c93ed

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterbreites Handtuchstrecken über Kopf im Sitz
Summary: Die Oberarme beim beidseitigen Strecken im Sitz stabilisieren
Purpose: Die Oberarme beim beidseitigen Strecken im Sitz stabilisieren
Setup: Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und ein Handtuch schulterbreit über Kopf halten.
Starting position: Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und ein Handtuch schulterbreit über Kopf halten.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und ein Handtuch schulterbreit über Kopf halten.
2. Die Oberarme neben den Ohren lassen und das Tuch durch Beugen der Ellenbogen in einem kurzen Bogen nach hinten führen.
3. Die Ellenbogen strecken und das Tuch über dem Kopf ruhig halten.
Finish and reset: Die Ellenbogen strecken und das Tuch über dem Kopf ruhig halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben schulterbreit auseinander; Erst nach stabiler Überkopfposition unter direkter Aufsicht üben und bei Hohlkreuz stoppen
Quality criteria: Die Hände bleiben schulterbreit auseinander. Erst nach stabiler Überkopfposition unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben schulterbreit auseinander. Mit leeren Händen strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Überkopfposition unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Überkopfposition unter direkter Aufsicht üben und bei Hohlkreuz stoppen.
Fallback: Mit leeren Händen strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width seated overhead towel extension
Summary: Stabilise the upper arms during seated two-arm extension
Purpose: Stabilise the upper arms during seated two-arm extension
Setup: Sit tall on a solid box, plant both feet and hold a towel shoulder-width apart overhead.
Starting position: Sit tall on a solid box, plant both feet and hold a towel shoulder-width apart overhead.
Ordered execution: 1. Sit tall on a solid box, plant both feet and hold a towel shoulder-width apart overhead.
2. Keep the upper arms beside the ears and bend the elbows to move the towel back in a short arc.
3. Extend the elbows and steady the towel overhead.
Finish and reset: Extend the elbows and steady the towel overhead.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hands shoulder-width apart; Require direct supervision and a stable overhead position first and stop if the back arches
Quality criteria: Keep the hands shoulder-width apart. Require direct supervision and a stable overhead position first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the hands shoulder-width apart. Extend empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable overhead position first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and a stable overhead position first and stop if the back arches.
Fallback: Extend empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on box, short towel held shoulder-width above head, bend elbows to take towel behind head, straighten arms.'),
  ('named/spruce/angledseat-v1.png','6ecf9558a2f282a1443b16d89d822125390cc02128b7d47ebd2a8af5bbf54d25',2172,724,'ez barbell seated triceps extension','0453','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 046f7b1d-9a71-4313-925e-c7a7a165a14f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Beidarmiges Trizepsstrecken mit Softball im Sitz
Summary: Den Ball mit leicht schrägem Griff über Kopf führen
Purpose: Den Ball mit leicht schrägem Griff über Kopf führen
Setup: Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und einen kleinen Softball mit beiden Händen über Kopf halten. Die Handflächen zeigen schräg zueinander.
Starting position: Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und einen kleinen Softball mit beiden Händen über Kopf halten. Die Handflächen zeigen schräg zueinander.
Ordered execution: 1. Auf einem festen Kasten aufrecht sitzen, beide Füße aufstellen und einen kleinen Softball mit beiden Händen über Kopf halten. Die Handflächen zeigen schräg zueinander.
2. Die Ellenbogen leicht beugen und den Ball mit Abstand ein Stück hinter den Scheitel führen.
3. Den Ball wieder hochführen und mit beiden Händen vor dem Körper absenken.
Finish and reset: Den Ball wieder hochführen und mit beiden Händen vor dem Körper absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben entspannt; Erst nach stabilem Überkopfgriff unter direkter Aufsicht üben und bei Rücklage stoppen
Quality criteria: Die Schultern bleiben entspannt. Erst nach stabilem Überkopfgriff unter direkter Aufsicht üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben entspannt. Mit leeren Händen strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Überkopfgriff unter direkter Aufsicht üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Überkopfgriff unter direkter Aufsicht üben und bei Rücklage stoppen.
Fallback: Mit leeren Händen strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-hand soft ball triceps extension
Summary: Guide a ball overhead with a slightly angled grip
Purpose: Guide a ball overhead with a slightly angled grip
Setup: Sit tall on a solid box, plant both feet and hold a small soft ball overhead with both hands. Angle the palms towards each other.
Starting position: Sit tall on a solid box, plant both feet and hold a small soft ball overhead with both hands. Angle the palms towards each other.
Ordered execution: 1. Sit tall on a solid box, plant both feet and hold a small soft ball overhead with both hands. Angle the palms towards each other.
2. Bend the elbows slightly and guide the ball just behind the crown with room to spare.
3. Lift the ball again and lower it in front of the body with both hands.
Finish and reset: Lift the ball again and lower it in front of the body with both hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders relaxed; Require direct supervision and a steady overhead grip first and stop if leaning back
Quality criteria: Keep the shoulders relaxed. Require direct supervision and a steady overhead grip first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the shoulders relaxed. Extend empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady overhead grip first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and a steady overhead grip first and stop if leaning back.
Fallback: Extend empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on box holding one red foam ball both hands overhead, elbows bend so ball behind crown, extend again.'),
  ('named/spruce/stand-v1.png','ffb829099f05871d325042ae4411297c0f2bbdf9bd9a802e8cb441579a813395',2172,724,'barbell standing overhead triceps extension','0109','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 373ca556-4434-4d31-aec3-fa7ddadad559

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Handtuchstrecken über Kopf im parallelen Stand
Summary: Die Ellenbogen im freien Stand beugen und strecken
Purpose: Die Ellenbogen im freien Stand beugen und strecken
Setup: Hüftbreit mit parallelen Füßen stehen und ein Handtuch schulterbreit über Kopf halten.
Starting position: Hüftbreit mit parallelen Füßen stehen und ein Handtuch schulterbreit über Kopf halten.
Ordered execution: 1. Hüftbreit mit parallelen Füßen stehen und ein Handtuch schulterbreit über Kopf halten.
2. Den Bauch anspannen und die Ellenbogen beugen, bis das Tuch knapp hinter dem Scheitel steht.
3. Die Ellenbogen wieder strecken und das Tuch zum Abschluss nach vorn absenken.
Finish and reset: Die Ellenbogen wieder strecken und das Tuch zum Abschluss nach vorn absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben nahe an den Ohren; Unter direkter Aufsicht erst nach sicherem Strecken im Sitz üben und bei Hohlkreuz stoppen
Quality criteria: Die Oberarme bleiben nahe an den Ohren. Unter direkter Aufsicht erst nach sicherem Strecken im Sitz üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben nahe an den Ohren. Die Bewegung im Sitz üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht erst nach sicherem Strecken im Sitz üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht erst nach sicherem Strecken im Sitz üben und bei Hohlkreuz stoppen.
Fallback: Die Bewegung im Sitz üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing parallel-stance overhead towel extension
Summary: Bend and straighten both elbows while standing freely
Purpose: Bend and straighten both elbows while standing freely
Setup: Stand hip-width apart with feet parallel and hold a towel shoulder-width apart overhead.
Starting position: Stand hip-width apart with feet parallel and hold a towel shoulder-width apart overhead.
Ordered execution: 1. Stand hip-width apart with feet parallel and hold a towel shoulder-width apart overhead.
2. Brace the trunk and bend the elbows until the towel is just behind the crown.
3. Straighten the elbows and finish by lowering the towel in front.
Finish and reset: Straighten the elbows and finish by lowering the towel in front.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms close to the ears; Require direct supervision and steady seated extension first and stop if the back arches
Quality criteria: Keep the upper arms close to the ears. Require direct supervision and steady seated extension first and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep the upper arms close to the ears. Practise seated.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and steady seated extension first and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision and steady seated extension first and stop if the back arches.
Fallback: Practise seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand feet parallel. Both hands shoulder width on short towel overhead, bend elbows to lower towel just behind crown, reach up again.'),
  ('named/spruce/angledstand-v1.png','0539ad60a199e1772a3a3c554779038c920c9a8b65315957fd9bf752a6c0fe3c',2172,724,'ez bar standing french press','1749','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fe293569-dbec-41b7-a306-c6f4cecc8a94

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Trizepsstrecken mit Softball über Kopf im Stand
Summary: Den Softball im freien Stand über Kopf stabilisieren
Purpose: Den Softball im freien Stand über Kopf stabilisieren
Setup: Mit parallelen Füßen hüftbreit stehen und einen kleinen Softball mit beiden Händen über Kopf halten.
Starting position: Mit parallelen Füßen hüftbreit stehen und einen kleinen Softball mit beiden Händen über Kopf halten.
Ordered execution: 1. Mit parallelen Füßen hüftbreit stehen und einen kleinen Softball mit beiden Händen über Kopf halten.
2. Beide Ellenbogen beugen und den Ball mit Abstand ein kleines Stück hinter den Scheitel führen.
3. Den Ball durch Strecken der Ellenbogen wieder nach oben führen und vor der Brust absenken.
Finish and reset: Den Ball durch Strecken der Ellenbogen wieder nach oben führen und vor der Brust absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handflächen zeigen schräg zueinander; Erst nach stabiler Streckung im Sitz unter direkter Aufsicht üben und bei Rücklage abbrechen
Quality criteria: Die Handflächen zeigen schräg zueinander. Erst nach stabiler Streckung im Sitz unter direkter Aufsicht üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handflächen zeigen schräg zueinander. Mit leeren Händen beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabiler Streckung im Sitz unter direkter Aufsicht üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach stabiler Streckung im Sitz unter direkter Aufsicht üben und bei Rücklage abbrechen.
Fallback: Mit leeren Händen beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing overhead soft ball triceps extension
Summary: Steady a soft ball overhead in a free stance
Purpose: Steady a soft ball overhead in a free stance
Setup: Stand hip-width apart with feet parallel and hold a small soft ball overhead in both hands.
Starting position: Stand hip-width apart with feet parallel and hold a small soft ball overhead in both hands.
Ordered execution: 1. Stand hip-width apart with feet parallel and hold a small soft ball overhead in both hands.
2. Bend both elbows to guide the ball slightly behind the crown with clear space.
3. Straighten the elbows to lift the ball and lower it in front of the chest.
Finish and reset: Straighten the elbows to lift the ball and lower it in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Angle the palms towards each other; Require direct supervision and stable seated extension first and stop if leaning back
Quality criteria: Angle the palms towards each other. Require direct supervision and stable seated extension first and stop if leaning back.
Common mistakes and corrections: Control is lost. → Angle the palms towards each other. Begin empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and stable seated extension first and stop if leaning back.
Prerequisites: Understand the stop signal. Require direct supervision and stable seated extension first and stop if leaning back.
Fallback: Begin empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing feet parallel. Small red foam ball held overhead in both hands, elbows bend to lower ball slightly behind head, extend.'),
  ('named/spruce/split-v1.png','0d860f4de7a773eb6019c6fb75030117020f1a97d265f88da4bfde046297773c',2140,735,'olympic barbell triceps extension','0637','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 09266870-43d3-4fe4-a985-468d98857619

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Handtuchstrecken über Kopf im Schrittstand
Summary: Bei versetzten Füßen den Rumpf gegen Ausweichen sichern
Purpose: Bei versetzten Füßen den Rumpf gegen Ausweichen sichern
Setup: Einen stabilen Schrittstand einnehmen und ein gerolltes Handtuch mit beiden Händen schulterbreit über den Kopf führen.
Starting position: Einen stabilen Schrittstand einnehmen und ein gerolltes Handtuch mit beiden Händen schulterbreit über den Kopf führen.
Ordered execution: 1. Einen stabilen Schrittstand einnehmen und ein gerolltes Handtuch mit beiden Händen schulterbreit über den Kopf führen.
2. Die Ellenbogen beugen und das Tuch leicht hinter den Scheitel führen, ohne die Hüfte zu verschieben.
3. Die Arme wieder strecken, das Tuch vor der Brust absenken und die Fußstellung wechseln.
Finish and reset: Die Arme wieder strecken, das Tuch vor der Brust absenken und die Fußstellung wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt gerade nach vorn gerichtet; Nur für Erwachsene mit sicherer Überkopfstreckung unter direkter Aufsicht und bei Ausweichen stoppen
Quality criteria: Das Becken bleibt gerade nach vorn gerichtet. Nur für Erwachsene mit sicherer Überkopfstreckung unter direkter Aufsicht und bei Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt gerade nach vorn gerichtet. Mit parallelen Füßen üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherer Überkopfstreckung unter direkter Aufsicht und bei Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherer Überkopfstreckung unter direkter Aufsicht und bei Ausweichen stoppen.
Fallback: Mit parallelen Füßen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split-stance overhead towel extension
Summary: Resist trunk movement with staggered feet
Purpose: Resist trunk movement with staggered feet
Setup: Take a stable split stance and reach a rolled towel overhead with both hands shoulder-width apart.
Starting position: Take a stable split stance and reach a rolled towel overhead with both hands shoulder-width apart.
Ordered execution: 1. Take a stable split stance and reach a rolled towel overhead with both hands shoulder-width apart.
2. Bend the elbows and take the towel just behind the crown without shifting the hips.
3. Straighten the arms, lower the towel in front of the chest and switch the stagger.
Finish and reset: Straighten the arms, lower the towel in front of the chest and switch the stagger.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face the pelvis straight ahead; Only for adults with secure overhead extension under direct supervision and stop if shifting
Quality criteria: Face the pelvis straight ahead. Only for adults with secure overhead extension under direct supervision and stop if shifting.
Common mistakes and corrections: Control is lost. → Face the pelvis straight ahead. Practise with feet parallel.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with secure overhead extension under direct supervision and stop if shifting.
Prerequisites: Understand the stop signal. Only for adults with secure overhead extension under direct supervision and stop if shifting.
Fallback: Practise with feet parallel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stable stance one foot forward one back. Short white towel in both hands overhead, elbows bend, straighten again.'),
  ('named/spruce/press-v2.png','89398b2df35f34830ab4db48fb8e6da468be71eb4d8d8daf123215f845516711',2172,724,'barbell jm bench press','0052','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 223579d6-6a96-49e8-a784-85fc2cbc7931

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Bankdrücken mit Übungsstange und engen Ellenbogen
Summary: Die Stange mit körpernahen Ellenbogen zur Brust führen
Purpose: Die Stange mit körpernahen Ellenbogen zur Brust führen
Setup: Auf einer stabilen Flachbank Kopf und Rücken auflegen und beide Füße aufstellen. Eine leichte Übungsstange ohne Scheiben mit Hilfestellung etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
Starting position: Auf einer stabilen Flachbank Kopf und Rücken auflegen und beide Füße aufstellen. Eine leichte Übungsstange ohne Scheiben mit Hilfestellung etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
Ordered execution: 1. Auf einer stabilen Flachbank Kopf und Rücken auflegen und beide Füße aufstellen. Eine leichte Übungsstange ohne Scheiben mit Hilfestellung etwas weiter als schulterbreit im Obergriff über der Brust übernehmen.
2. Die Stange zur unteren Brust führen, bis die Oberarme höchstens auf Rumpfhöhe sind. Die Ellenbogen bleiben nah am Körper.
3. Die Stange gleichmäßig nach oben drücken und an die Hilfestellung abgeben.
Finish and reset: Die Stange gleichmäßig nach oben drücken und an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke stehen über den Ellenbogen; Nur für Erwachsene mit sicherem Bankdrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen der Stange stoppen
Quality criteria: Die Handgelenke stehen über den Ellenbogen. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen der Stange stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke stehen über den Ellenbogen. Den Weg ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen der Stange stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene mit sicherem Bankdrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen der Stange stoppen.
Fallback: Den Weg ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tucked-elbow bench press with a practice bar
Summary: Guide the bar towards the chest with elbows close to the body
Purpose: Guide the bar towards the chest with elbows close to the body
Setup: Rest the head and back on a steady flat bench and plant both feet. Receive a light unplated practice bar above the chest from a spotter in an overhand grip just outside shoulder width.
Starting position: Rest the head and back on a steady flat bench and plant both feet. Receive a light unplated practice bar above the chest from a spotter in an overhand grip just outside shoulder width.
Ordered execution: 1. Rest the head and back on a steady flat bench and plant both feet. Receive a light unplated practice bar above the chest from a spotter in an overhand grip just outside shoulder width.
2. Lower towards the lower chest with upper arms no lower than the trunk. Keep elbows close to the sides.
3. Press evenly upwards and hand back to the spotter.
Finish and reset: Press evenly upwards and hand back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack wrists over elbows; Only for adults with a secure bench press under direct one-to-one spotting and stop if the bar tilts
Quality criteria: Stack wrists over elbows. Only for adults with a secure bench press under direct one-to-one spotting and stop if the bar tilts.
Common mistakes and corrections: Control is lost. → Stack wrists over elbows. Rehearse without a bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a secure bench press under direct one-to-one spotting and stop if the bar tilts.
Prerequisites: Understand the stop signal. Only for adults with a secure bench press under direct one-to-one spotting and stop if the bar tilts.
Fallback: Rehearse without a bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine flat bench, one light straight bare bar above chest overhand slightly wide, elbows tucked lower towards ribs, press up again. Side profile camera, shows trajectory of bare metal bar that stays directly above LOWER CHEST in all views, safely away from face. Follow the torso, not the head. Spotter attentive at head. Hands holding bar, NEVER bar resting on neck or face.'),
  ('named/spruce/tight-v2.png','7666fc3c5877d0d2529ffed7caef8f8676240cce3af82517e864f21264aa5898',2172,724,'barbell lying close-grip press','0055','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6797df13-d29c-45aa-b365-4bd9c2bbe2e3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Bodendrücken mit gerader Übungsstange
Summary: Die Ellenbogen aus kurzer Bodenauflage strecken
Purpose: Die Ellenbogen aus kurzer Bodenauflage strecken
Setup: In Rückenlage auf der Matte beide Füße aufstellen und mit Hilfestellung eine leichte Übungsstange ohne Scheiben schulterbreit über der Brust im Obergriff übernehmen.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen und mit Hilfestellung eine leichte Übungsstange ohne Scheiben schulterbreit über der Brust im Obergriff übernehmen.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen und mit Hilfestellung eine leichte Übungsstange ohne Scheiben schulterbreit über der Brust im Obergriff übernehmen.
2. Die Stange mit körpernahen Ellenbogen senken, bis die Oberarme sanft auf der Matte aufliegen.
3. Die Stange gerade hochdrücken und an die Hilfestellung abgeben.
Finish and reset: Die Stange gerade hochdrücken und an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Griff mit den Daumen schließen; Nur für Erwachsene nach sicherem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei unsicherem Griff stoppen
Quality criteria: Den Griff mit den Daumen schließen. Nur für Erwachsene nach sicherem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei unsicherem Griff stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Griff mit den Daumen schließen. Mit leeren Händen drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach sicherem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei unsicherem Griff stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach sicherem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei unsicherem Griff stoppen.
Fallback: Mit leeren Händen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip floor press with a straight practice bar
Summary: Extend the elbows from a short rest on the ground
Purpose: Extend the elbows from a short rest on the ground
Setup: Lie face up on a mat with feet planted and receive a light unplated straight practice bar from a spotter above the chest in a shoulder-width overhand grip.
Starting position: Lie face up on a mat with feet planted and receive a light unplated straight practice bar from a spotter above the chest in a shoulder-width overhand grip.
Ordered execution: 1. Lie face up on a mat with feet planted and receive a light unplated straight practice bar from a spotter above the chest in a shoulder-width overhand grip.
2. Lower with elbows close until the upper arms rest gently on the mat.
3. Press straight up and hand the bar back to the spotter.
Finish and reset: Press straight up and hand the bar back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Wrap thumbs around the bar; Only for adults with secure floor press technique under direct one-to-one spotting and stop if grip slips
Quality criteria: Wrap thumbs around the bar. Only for adults with secure floor press technique under direct one-to-one spotting and stop if grip slips.
Common mistakes and corrections: Control is lost. → Wrap thumbs around the bar. Press with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with secure floor press technique under direct one-to-one spotting and stop if grip slips.
Prerequisites: Understand the stop signal. Only for adults with secure floor press technique under direct one-to-one spotting and stop if grip slips.
Fallback: Press with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on back on mat feet planted, straight bare practice bar above chest shoulder-width grip, upper arms touch mat, press up again. Three-quarter side view. Single straight practice bar NEVER above head or face, the bar travels straight above the lower CHEST and is centered on the sternum, below shoulders. Forearms vertical, tucked elbows. Kneeling spotter behind head.'),
  ('named/spruce/ezpress-v1.png','1027f405d602a4971a06ebfaae1eb95ee00086cc09e440427fd709341e7b94f6',2172,724,'ez barbell jm bench press','0450','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cd3d042f-7fb1-4b33-b7f0-e3de473f2a55

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Bankdrücken mit SZ-Stange und engen Ellenbogen
Summary: Die Brust mit schrägem Griff und enger Ellenbogenführung kräftigen
Purpose: Die Brust mit schrägem Griff und enger Ellenbogenführung kräftigen
Setup: Kopf und Rücken auf einer festen Flachbank ablegen und die Füße aufstellen. Eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von oben mit Hilfestellung übernehmen.
Starting position: Kopf und Rücken auf einer festen Flachbank ablegen und die Füße aufstellen. Eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von oben mit Hilfestellung übernehmen.
Ordered execution: 1. Kopf und Rücken auf einer festen Flachbank ablegen und die Füße aufstellen. Eine leichte SZ-Übungsstange ohne Scheiben an den äußeren Schrägen von oben mit Hilfestellung übernehmen.
2. Die Stange über der Brust senken und die Ellenbogen körpernah bis höchstens auf Rumpfhöhe beugen.
3. Die Stange gleichmäßig nach oben drücken und der Hilfestellung zurückgeben.
Finish and reset: Die Stange gleichmäßig nach oben drücken und der Hilfestellung zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben symmetrisch auf den Griffen; Nur für Erwachsene nach sicherem SZ-Griff unter direkter Einzelaufsicht mit Hilfestellung und bei Schulterdruck stoppen
Quality criteria: Die Hände bleiben symmetrisch auf den Griffen. Nur für Erwachsene nach sicherem SZ-Griff unter direkter Einzelaufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben symmetrisch auf den Griffen. Die Bewegung ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach sicherem SZ-Griff unter direkter Einzelaufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach sicherem SZ-Griff unter direkter Einzelaufsicht mit Hilfestellung und bei Schulterdruck stoppen.
Fallback: Die Bewegung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tucked-elbow EZ-bar bench press
Summary: Press with angled grips and tucked elbows
Purpose: Press with angled grips and tucked elbows
Setup: Rest the head and back on a solid flat bench and plant both feet. Receive a light unplated EZ practice bar from a spotter with an overhand grip on the outer angles.
Starting position: Rest the head and back on a solid flat bench and plant both feet. Receive a light unplated EZ practice bar from a spotter with an overhand grip on the outer angles.
Ordered execution: 1. Rest the head and back on a solid flat bench and plant both feet. Receive a light unplated EZ practice bar from a spotter with an overhand grip on the outer angles.
2. Lower the bar above the chest and bend the elbows close to the body no lower than torso level.
3. Press evenly upwards and hand the bar back to the spotter.
Finish and reset: Press evenly upwards and hand the bar back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Position hands symmetrically on the grips; Only for adults with a secure EZ grip under direct one-to-one spotting and stop for shoulder pressure
Quality criteria: Position hands symmetrically on the grips. Only for adults with a secure EZ grip under direct one-to-one spotting and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Position hands symmetrically on the grips. Rehearse without the bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a secure EZ grip under direct one-to-one spotting and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Only for adults with a secure EZ grip under direct one-to-one spotting and stop for shoulder pressure.
Fallback: Rehearse without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine flat bench, one light zigzag W-shaped EZ bar without plates above chest hands on outer angles, elbows tucked bend to ribs, press up again.'),
  ('named/spruce/eztight-v1.png','7df07397d9b680e0dcdb186ad8d3cd0d2329bd2f61799930571229100880f072',2172,724,'ez-bar close-grip bench press','2432','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0431503a-aed5-4777-a60e-57dad98e5199

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: SZ-Stange / EZ bar (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Enges Bodendrücken mit SZ-Stange
Summary: Aus der Bodenauflage mit engem schrägem Griff drücken
Purpose: Aus der Bodenauflage mit engem schrägem Griff drücken
Setup: Auf der Matte in Rückenlage beide Füße aufstellen. Mit Hilfestellung eine leichte SZ-Übungsstange ohne Scheiben an den inneren Schrägen im Obergriff über der Brust übernehmen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen. Mit Hilfestellung eine leichte SZ-Übungsstange ohne Scheiben an den inneren Schrägen im Obergriff über der Brust übernehmen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen. Mit Hilfestellung eine leichte SZ-Übungsstange ohne Scheiben an den inneren Schrägen im Obergriff über der Brust übernehmen.
2. Die Ellenbogen körpernah beugen und beide Oberarme sanft auf der Matte ablegen.
3. Die Stange nach oben drücken und an die Hilfestellung abgeben.
Finish and reset: Die Stange nach oben drücken und an die Hilfestellung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur für Erwachsene nach stabilem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur für Erwachsene nach stabilem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Mit leeren Händen drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur für Erwachsene nach stabilem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur für Erwachsene nach stabilem Bodendrücken unter direkter Einzelaufsicht mit Hilfestellung und bei Kippen stoppen.
Fallback: Mit leeren Händen drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-grip EZ-bar floor press
Summary: Press from the ground with a narrow angled grip
Purpose: Press from the ground with a narrow angled grip
Setup: Lie face up on a mat and plant both feet. Receive a light unplated EZ practice bar above the chest from a spotter with an overhand grip on the inner angles.
Starting position: Lie face up on a mat and plant both feet. Receive a light unplated EZ practice bar above the chest from a spotter with an overhand grip on the inner angles.
Ordered execution: 1. Lie face up on a mat and plant both feet. Receive a light unplated EZ practice bar above the chest from a spotter with an overhand grip on the inner angles.
2. Bend the elbows close to the body and rest both upper arms gently on the mat.
3. Press the bar up and hand it back to the spotter.
Finish and reset: Press the bar up and hand it back to the spotter.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Only for adults with a steady floor press under direct one-to-one spotting and stop if the bar tilts
Quality criteria: Keep the wrists straight. Only for adults with a steady floor press under direct one-to-one spotting and stop if the bar tilts.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Press empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only for adults with a steady floor press under direct one-to-one spotting and stop if the bar tilts.
Prerequisites: Understand the stop signal. Only for adults with a steady floor press under direct one-to-one spotting and stop if the bar tilts.
Fallback: Press empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back on mat, bent knees. Bare W-shaped zigzag EZ curl bar overhead above chest close grip, elbows tucked touch mat, press up.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (129,'barbell_arms');

COMMIT;
